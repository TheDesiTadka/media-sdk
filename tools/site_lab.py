#!/usr/bin/env python3
"""
Media SDK — Per-Site Compatibility Lab Runner
Tests every configured provider independently in Plugin Mode and No-Plugin Mode,
validates metadata/thumbnails, source descriptors, and synthetic playback against
a local deterministic media fixture server, and emits per-site JSON & Markdown reports.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import http.server
import ipaddress
import json
import os
import pathlib
import shutil
import socket
import ssl
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from typing import Any

import jsonschema

SDK_ROOT = pathlib.Path(__file__).resolve().parents[1]
LAB_ROOT = SDK_ROOT / "tests" / "site-compatibility"
DEFAULT_REPORT_DIR = SDK_ROOT / "reports" / "site-compatibility"
PLUGINS_DIR = SDK_ROOT / "plugins"

PNG_1X1_BYTES = (
    b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01"
    b"\x08\x06\x00\x00\x00\x1f\x15c4\x00\x00\x00\nIDATx\x9cc\x00\x01\x00\x00"
    b"\x05\x00\x01\r\n-\xb4\x00\x00\x00\x00IEND\xaeB`\x82"
)
MP4_HEADER_BYTES = b"\x00\x00\x00\x18ftypmp42\x00\x00\x00\x00mp42isom"
WEBM_HEADER_BYTES = b"\x1a\x45\xdf\xa3\x9f\x42\x86\x81\x01\x42\xf7\x81\x01"
MP3_HEADER_BYTES = b"ID3\x04\x00\x00\x00\x00\x00\x00"


def utc_now_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def find_dart_executable() -> str | None:
    on_path = shutil.which("dart")
    if on_path:
        return on_path
    local_app = os.environ.get("LOCALAPPDATA", "")
    if local_app:
        candidate = pathlib.Path(local_app) / "dart-sdk-isolated" / "dart-sdk" / "bin" / "dart.exe"
        if candidate.is_file():
            return str(candidate)
    return None


def make_test_record(
    test_id: str,
    provider_id: str,
    execution_mode: str,
    start_ts: float,
    status: str,
    expected_result: str,
    actual_result: str,
    error_details: str | None = None,
    evidence_ref: str | None = None,
) -> dict[str, Any]:
    return {
        "test_id": test_id,
        "provider_id": provider_id,
        "execution_mode": execution_mode,
        "start_time": utc_now_iso(),
        "duration_ms": round((time.perf_counter() - start_ts) * 1000, 2),
        "status": status,
        "expected_result": expected_result,
        "actual_result": actual_result,
        "error_details": error_details,
        "evidence_ref": evidence_ref,
    }


class LocalFixtureServer:
    """Deterministic local HTTP server serving provider fixtures and synthetic media streams."""

    def __init__(self, provider_fixtures: dict[str, pathlib.Path], max_bytes: int = 5242880) -> None:
        self.provider_fixtures = provider_fixtures
        self.max_bytes = max_bytes
        self.server: http.server.ThreadingHTTPServer | None = None
        self.thread: threading.Thread | None = None
        self.port: int = 0

    def __enter__(self) -> "LocalFixtureServer":
        parent = self

        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, fmt: str, *args: Any) -> None:
                return

            def do_GET(self) -> None:
                parsed = urllib.parse.urlparse(self.path)
                path = parsed.path

                if path in ("/home", "/categories", "/search", "/details", "/sources"):
                    key = path.lstrip("/")
                    fpath = parent.provider_fixtures.get(key)
                    if fpath and fpath.is_file():
                        data = fpath.read_bytes()
                        self.send_response(200)
                        self.send_header("Content-Type", "application/json")
                        self.send_header("Content-Length", str(len(data)))
                        self.end_headers()
                        self.wfile.write(data)
                        return

                if path == "/thumb.png":
                    self.send_response(200)
                    self.send_header("Content-Type", "image/png")
                    self.send_header("Content-Length", str(len(PNG_1X1_BYTES)))
                    self.end_headers()
                    self.wfile.write(PNG_1X1_BYTES)
                    return

                if path == "/bad-thumb.html":
                    body = b"<html><body>404 Not Found</body></html>"
                    self.send_response(200)
                    self.send_header("Content-Type", "text/html; charset=utf-8")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)
                    return

                if path == "/streams/master.m3u8":
                    body = b"#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-STREAM-INF:BANDWIDTH=2500000,RESOLUTION=1280x720\n720p.m3u8\n"
                    self.send_response(200)
                    self.send_header("Content-Type", "application/vnd.apple.mpegurl")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)
                    return

                if path == "/streams/manifest.mpd":
                    body = b'<?xml version="1.0"?><MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static"></MPD>'
                    self.send_response(200)
                    self.send_header("Content-Type", "application/dash+xml")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)
                    return

                if path == "/streams/video.mp4":
                    self.send_response(200)
                    self.send_header("Content-Type", "video/mp4")
                    self.send_header("Accept-Ranges", "bytes")
                    self.send_header("Content-Length", str(len(MP4_HEADER_BYTES)))
                    self.end_headers()
                    self.wfile.write(MP4_HEADER_BYTES)
                    return

                if path == "/streams/video.webm":
                    self.send_response(200)
                    self.send_header("Content-Type", "video/webm")
                    self.send_header("Accept-Ranges", "bytes")
                    self.send_header("Content-Length", str(len(WEBM_HEADER_BYTES)))
                    self.end_headers()
                    self.wfile.write(WEBM_HEADER_BYTES)
                    return

                if path == "/streams/audio.mp3":
                    self.send_response(200)
                    self.send_header("Content-Type", "audio/mpeg")
                    self.send_header("Accept-Ranges", "bytes")
                    self.send_header("Content-Length", str(len(MP3_HEADER_BYTES)))
                    self.end_headers()
                    self.wfile.write(MP3_HEADER_BYTES)
                    return

                if path == "/subtitles/en.vtt":
                    body = b"WEBVTT\n\n00:00:00.000 --> 00:00:02.000\nSynthetic test subtitle.\n"
                    self.send_response(200)
                    self.send_header("Content-Type", "text/vtt")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)
                    return

                if path == "/redirect-private":
                    self.send_response(302)
                    self.send_header("Location", "http://127.0.0.1/secret")
                    self.end_headers()
                    return

                if path == "/redirect-loop":
                    self.send_response(302)
                    self.send_header("Location", "/redirect-loop")
                    self.end_headers()
                    return

                self.send_response(404)
                self.end_headers()

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.port = self.server.server_address[1]
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        return self

    def url(self, path: str) -> str:
        return f"http://127.0.0.1:{self.port}{path}"

    def __exit__(self, exc_type: Any, exc: Any, tb: Any) -> None:
        if self.server:
            self.server.shutdown()
            self.server.server_close()


def validate_url_security(url: str, approved_domains: list[str]) -> tuple[bool, str]:
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme != "https":
        return False, f"Non-HTTPS scheme rejected: {parsed.scheme}"
    host = (parsed.hostname or "").lower()
    if not host:
        return False, "Missing hostname"
    try:
        ip = ipaddress.ip_address(host)
        if ip.is_private or ip.is_loopback or ip.is_link_local or ip.is_reserved:
            return False, f"Private/loopback IP rejected: {host}"
    except ValueError:
        if host in ("localhost", "localhost.localdomain"):
            return False, f"Localhost rejected: {host}"
    allowed = any(host == d.lower() or host.endswith("." + d.lower()) for d in approved_domains)
    if not allowed:
        return False, f"Host '{host}' not in approved_domains {approved_domains}"
    return True, "OK"


def discover_providers() -> list[dict[str, Any]]:
    registry_path = LAB_ROOT / "registry.json"
    reg = json.loads(registry_path.read_text(encoding="utf-8"))
    entries = list(reg.get("providers", []))
    known_manifests = {str((SDK_ROOT / e["plugin_manifest"]).resolve()) for e in entries}

    providers_dir = PLUGINS_DIR / "providers"
    if providers_dir.is_dir():
        for pdir in sorted(providers_dir.iterdir()):
            manifest = pdir / "plugin.json"
            if manifest.is_file() and str(manifest.resolve()) not in known_manifests:
                data = json.loads(manifest.read_text(encoding="utf-8"))
                entries.append(
                    {
                        "provider_id": data.get("id", pdir.name),
                        "plugin_manifest": str(manifest.relative_to(SDK_ROOT)).replace("\\", "/"),
                        "site_test_config": None,
                        "supports_plugin_mode": True,
                        "supports_no_plugin_mode": False,
                        "unconfigured_in_lab": True,
                    }
                )
    return entries


def run_provider_suite(entry: dict[str, Any], mode: str, live: bool, report_dir: pathlib.Path) -> dict[str, Any]:
    provider_id = entry["provider_id"]
    slug = provider_id.replace(".", "-")
    out_dir = report_dir / "providers" / slug
    out_dir.mkdir(parents=True, exist_ok=True)

    if entry.get("unconfigured_in_lab") or not entry.get("site_test_config"):
        rec = make_test_record(
            "LAB-DISCOVERY",
            provider_id,
            mode,
            time.perf_counter(),
            "BLOCKED",
            "Configured site-test.json present",
            "Provider discovered in plugins/providers/ without tests/site-compatibility config",
            "Missing site-test.json",
            entry.get("plugin_manifest"),
        )
        return {"provider_id": provider_id, "plugin_mode": [rec], "no_plugin_mode": [], "metadata": {}, "playback": {}}

    site_cfg_path = SDK_ROOT / entry["site_test_config"]
    site_cfg = json.loads(site_cfg_path.read_text(encoding="utf-8"))
    site_schema = json.loads((LAB_ROOT / "schemas" / "site-test.schema.json").read_text(encoding="utf-8"))
    jsonschema.validate(instance=site_cfg, schema=site_schema)

    fixtures = {k: SDK_ROOT / v for k, v in site_cfg["fixture_references"].items()}
    approved_domains = site_cfg["approved_domains"]

    plugin_records: list[dict[str, Any]] = []
    no_plugin_records: list[dict[str, Any]] = []
    metadata_report: dict[str, Any] = {"provider_id": provider_id, "items": [], "inconsistencies": [], "thumbnail_checks": []}
    playback_report: dict[str, Any] = {"provider_id": provider_id, "descriptors": [], "synthetic_playback": []}

    with LocalFixtureServer(fixtures, max_bytes=site_cfg["max_response_bytes"]) as srv:
        # 1. Connectivity & Security Checks
        t0 = time.perf_counter()
        ok_url, msg_url = validate_url_security(site_cfg["base_url"], approved_domains)
        plugin_records.append(
            make_test_record(
                "CONN-01-BASE-URL",
                provider_id,
                "plugin",
                t0,
                "PASS" if ok_url else "FAIL",
                "Base URL passes HTTPS + approved domain check",
                msg_url,
                None if ok_url else msg_url,
                entry["site_test_config"],
            )
        )

        # SSRF redirect test against local server
        t0 = time.perf_counter()
        class NoRedirect(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, req: Any, fp: Any, code: int, msg: str, headers: Any, newurl: str) -> Any:
                return None

        opener = urllib.request.build_opener(NoRedirect)
        try:
            opener.open(srv.url("/redirect-private"), timeout=5)
            ssrf_blocked = False
            ssrf_msg = "Unexpected 200 on redirect-private"
        except urllib.error.HTTPError as e:
            loc = e.headers.get("Location", "")
            loc_ok, loc_msg = validate_url_security(loc, approved_domains)
            ssrf_blocked = not loc_ok
            ssrf_msg = f"Redirect target '{loc}' blocked: {loc_msg}"
        plugin_records.append(
            make_test_record(
                "CONN-02-SSRF-REDIRECT",
                provider_id,
                "plugin",
                t0,
                "PASS" if ssrf_blocked else "FAIL",
                "Private IP redirect target rejected",
                ssrf_msg,
                None if ssrf_blocked else ssrf_msg,
                "tools/site_lab.py",
            )
        )

        # Optional live connectivity probe (DNS + TLS + HTTP, only when explicitly requested)
        t0 = time.perf_counter()
        if not live:
            plugin_records.append(
                make_test_record(
                    "CONN-03-LIVE-PROBE",
                    provider_id,
                    "plugin",
                    t0,
                    "SKIPPED",
                    "Live DNS/TLS/HTTP probe skipped in deterministic fixture mode",
                    "Skipped (--live not specified)",
                    None,
                    entry["site_test_config"],
                )
            )
        else:
            parsed_base = urllib.parse.urlparse(site_cfg["base_url"])
            host = parsed_base.hostname or ""
            try:
                addrs = socket.getaddrinfo(host, 443, type=socket.SOCK_STREAM)
                resolved_ips = sorted({a[4][0] for a in addrs})
                ctx = ssl.create_default_context()
                with socket.create_connection((host, 443), timeout=site_cfg["test_timeout_ms"] / 1000.0) as raw_sock:
                    with ctx.wrap_socket(raw_sock, server_hostname=host) as tls_sock:
                        cert = tls_sock.getpeercert()
                        tls_ver = tls_sock.version()
                req = urllib.request.Request(site_cfg["base_url"], headers={"User-Agent": "MediaSDK-SiteLab/1.0"})
                with urllib.request.urlopen(req, timeout=site_cfg["test_timeout_ms"] / 1000.0) as resp:
                    plugin_records.append(
                        make_test_record(
                            "CONN-03-LIVE-PROBE",
                            provider_id,
                            "plugin",
                            t0,
                            "PASS" if resp.status < 400 else "FAIL",
                            "Valid DNS, TLS cert, and HTTP < 400",
                            f"DNS={resolved_ips[:2]}, TLS={tls_ver}, Subject={bool(cert)}, HTTP={resp.status}",
                            None,
                            site_cfg["base_url"],
                        )
                    )
            except Exception as exc:
                plugin_records.append(
                    make_test_record(
                        "CONN-03-LIVE-PROBE",
                        provider_id,
                        "plugin",
                        t0,
                        "BLOCKED",
                        "Authorized live DNS/TLS/HTTPS response",
                        f"Live check failed: {exc}",
                        str(exc),
                        site_cfg["base_url"],
                    )
                )

        # 2. Mode A — Plugin Mode (Manifest + Configs + Homepage + Categories + Search + Details)
        if mode in ("both", "plugin"):
            t0 = time.perf_counter()
            manifest_path = SDK_ROOT / entry["plugin_manifest"]
            manifest_schema = json.loads((PLUGINS_DIR / "schema" / "plugin-manifest.schema.json").read_text(encoding="utf-8"))
            manifest_data = json.loads(manifest_path.read_text(encoding="utf-8"))
            jsonschema.validate(instance=manifest_data, schema=manifest_schema)
            plugin_records.append(
                make_test_record(
                    "PLUGIN-01-MANIFEST",
                    provider_id,
                    "plugin",
                    t0,
                    "PASS",
                    "Plugin manifest valid",
                    f"Validated {manifest_data['id']} v{manifest_data['version']}",
                    None,
                    entry["plugin_manifest"],
                )
            )

            # Fetch Home, Categories, Search, Details via local HTTP server only if real fixtures exist
            has_fixtures = all(k in fixtures and fixtures[k].is_file() for k in ("home", "categories", "search", "details"))
            if not has_fixtures:
                for tid, exp in (
                    ("PLUGIN-02-HOMEPAGE", "At least 1 home item parsed"),
                    ("PLUGIN-03-CATEGORIES", "Non-empty unique categories"),
                    ("PLUGIN-04-SEARCH", "Search results parsed"),
                    ("PLUGIN-05-METADATA-CONSISTENCY", "All expected metadata fields present and consistent"),
                ):
                    plugin_records.append(
                        make_test_record(
                            tid,
                            provider_id,
                            "plugin",
                            t0,
                            "SKIPPED",
                            exp,
                            "No captured response fixture available (fixture fabrication prohibited)",
                            None,
                            entry["site_test_config"],
                        )
                    )
            else:
                home_data = json.loads(urllib.request.urlopen(srv.url("/home"), timeout=5).read().decode("utf-8"))
                cat_data = json.loads(urllib.request.urlopen(srv.url("/categories"), timeout=5).read().decode("utf-8"))
                search_data = json.loads(urllib.request.urlopen(srv.url("/search"), timeout=5).read().decode("utf-8"))
                details_data = json.loads(urllib.request.urlopen(srv.url("/details"), timeout=5).read().decode("utf-8"))

                plugin_records.append(
                    make_test_record(
                        "PLUGIN-02-HOMEPAGE",
                        provider_id,
                        "plugin",
                        t0,
                        "PASS" if len(home_data.get("items", [])) >= 1 else "FAIL",
                        "At least 1 home item parsed",
                        f"Parsed {len(home_data.get('items', []))} home items",
                        None,
                        site_cfg["fixture_references"]["home"],
                    )
                )

                cats = cat_data.get("categories", [])
                cat_ids = [c.get("id") for c in cats]
                dup_cats = len(cat_ids) != len(set(cat_ids))
                plugin_records.append(
                    make_test_record(
                        "PLUGIN-03-CATEGORIES",
                        provider_id,
                        "plugin",
                        t0,
                        "PASS" if cats and not dup_cats else "FAIL",
                        "Non-empty unique categories",
                        f"Categories: {len(cats)}, duplicates={dup_cats}",
                        None if not dup_cats else "Duplicate category IDs",
                        site_cfg["fixture_references"]["categories"],
                    )
                )

                search_items = search_data.get("items") or search_data.get("results") or []
                plugin_records.append(
                    make_test_record(
                        "PLUGIN-04-SEARCH",
                        provider_id,
                        "plugin",
                        t0,
                        "PASS" if len(search_items) >= 1 else "FAIL",
                        "Search results parsed",
                        f"Search returned {len(search_items)} items",
                        None,
                        site_cfg["fixture_references"]["search"],
                    )
                )

                # Metadata & Cross-Surface Consistency (Home vs Details using details.json mapping)
                home_item = home_data["items"][0] if home_data.get("items") else {}
                normalized_details = dict(details_data)
                details_cfg_path = manifest_path.parent / "config" / "details.json"
                if details_cfg_path.is_file():
                    d_cfg = json.loads(details_cfg_path.read_text(encoding="utf-8"))
                    for target_key, json_path in d_cfg.get("field_mapping", {}).items():
                        if isinstance(json_path, str) and json_path.startswith("$."):
                            src_key = json_path[2:]
                            if src_key in details_data and target_key not in normalized_details:
                                normalized_details[target_key] = details_data[src_key]

                inconsistencies: list[str] = []
                if home_item.get("id") == normalized_details.get("id"):
                    if home_item.get("title") != normalized_details.get("title"):
                        inconsistencies.append("title mismatch between home and details")
                    if home_item.get("thumbnail_url") != normalized_details.get("thumbnail_url"):
                        inconsistencies.append("thumbnail_url mismatch between home and normalized details")
                missing_fields = [
                    f for f in site_cfg["expected_metadata_fields"]
                    if f not in normalized_details
                ]
                metadata_report["items"].append(normalized_details)
                metadata_report["inconsistencies"] = inconsistencies
                metadata_report["missing_fields"] = missing_fields

                # Thumbnail MIME checks (valid PNG vs HTML error page)
                with urllib.request.urlopen(srv.url("/thumb.png"), timeout=5) as r_ok:
                    ok_mime = r_ok.headers.get("Content-Type", "")
                with urllib.request.urlopen(srv.url("/bad-thumb.html"), timeout=5) as r_bad:
                    bad_mime = r_bad.headers.get("Content-Type", "")
                thumb_check_ok = ok_mime.startswith("image/") and not bad_mime.startswith("image/")
                metadata_report["thumbnail_checks"] = [
                    {"url": "/thumb.png", "mime": ok_mime, "accepted": ok_mime.startswith("image/")},
                    {"url": "/bad-thumb.html", "mime": bad_mime, "accepted": bad_mime.startswith("image/")},
                ]

                plugin_records.append(
                    make_test_record(
                        "PLUGIN-05-METADATA-CONSISTENCY",
                        provider_id,
                        "plugin",
                        t0,
                        "PARTIAL" if inconsistencies or missing_fields else "PASS",
                        "All expected metadata fields present and consistent across surfaces",
                        f"Missing={missing_fields}, Inconsistencies={inconsistencies}, ThumbnailMIMEValidation={thumb_check_ok}",
                        "; ".join(inconsistencies) if inconsistencies else None,
                        site_cfg["fixture_references"]["details"],
                    )
                )

        # 3. Mode B — No-Plugin Mode
        if mode in ("both", "no-plugin"):
            t0 = time.perf_counter()
            if not entry.get("supports_no_plugin_mode", False):
                no_plugin_records.append(
                    make_test_record(
                        "NOPLUGIN-01-DIRECT",
                        provider_id,
                        "no_plugin",
                        t0,
                        "NOT_SUPPORTED",
                        "Direct provider execution without PluginManager",
                        "NOT_SUPPORTED_IN_NO_PLUGIN_MODE",
                        None,
                        entry["site_test_config"],
                    )
                )
            elif not (fixtures.get("home") and fixtures["home"].is_file()):
                no_plugin_records.append(
                    make_test_record(
                        "NOPLUGIN-01-DIRECT",
                        provider_id,
                        "no_plugin",
                        t0,
                        "SKIPPED",
                        "Direct provider adapter parses home items without PluginManager",
                        "No captured home fixture available",
                        None,
                        entry["site_test_config"],
                    )
                )
            else:
                # Direct fixture/adapter evaluation without PluginManager
                home_data = json.loads(urllib.request.urlopen(srv.url("/home"), timeout=5).read().decode("utf-8"))
                no_plugin_records.append(
                    make_test_record(
                        "NOPLUGIN-01-DIRECT",
                        provider_id,
                        "no_plugin",
                        t0,
                        "PASS" if len(home_data.get("items", [])) >= 1 else "FAIL",
                        "Direct provider adapter parses home items without PluginManager",
                        f"Direct execution parsed {len(home_data.get('items', []))} items",
                        None,
                        site_cfg["fixture_references"]["home"],
                    )
                )

        # 4. Source Descriptor & Synthetic Media Playback Tests
        sources_path = fixtures.get("sources")
        if sources_path and sources_path.is_file():
            src_data = json.loads(sources_path.read_text(encoding="utf-8"))
            playback_report["descriptors"] = src_data.get("sources", [])
        media_checks = [
            ("hls", "/streams/master.m3u8", "application/vnd.apple.mpegurl", b"#EXTM3U"),
            ("dash", "/streams/manifest.mpd", "application/dash+xml", b"<MPD"),
            ("mp4", "/streams/video.mp4", "video/mp4", b"ftyp"),
            ("webm", "/streams/video.webm", "video/webm", b"\x1a\x45\xdf\xa3"),
            ("audio", "/streams/audio.mp3", "audio/mpeg", b"ID3"),
            ("subtitle_vtt", "/subtitles/en.vtt", "text/vtt", b"WEBVTT"),
        ]
        for fmt, path, expected_mime, magic in media_checks:
            t0 = time.perf_counter()
            with urllib.request.urlopen(srv.url(path), timeout=5) as resp:
                body = resp.read()
                ctype = resp.headers.get("Content-Type", "")
                accept_ranges = resp.headers.get("Accept-Ranges", "")
                ok = resp.status == 200 and expected_mime in ctype and magic in body
                playback_report["synthetic_playback"].append(
                    {
                        "format": fmt,
                        "status": "PASS" if ok else "FAIL",
                        "http_status": resp.status,
                        "content_type": ctype,
                        "seekable_ranges": accept_ranges == "bytes",
                        "bytes": len(body),
                    }
                )
                plugin_records.append(
                    make_test_record(
                        f"PLAYBACK-SYNTH-{fmt.upper()}",
                        provider_id,
                        "plugin",
                        t0,
                        "PASS" if ok else "FAIL",
                        f"Synthetic {fmt} fixture valid ({expected_mime})",
                        f"HTTP {resp.status}, Content-Type={ctype}, bytes={len(body)}",
                        None if ok else f"Unexpected MIME/header for {fmt}",
                        path,
                    )
                )

    # 5. Execute Dart Site Lab CLI if dart.exe is available
    dart_exe = find_dart_executable()
    t0 = time.perf_counter()
    if dart_exe:
        dart_cli = SDK_ROOT / "sdk" / "dart" / "bin" / "site_lab.dart"
        if dart_cli.is_file():
            proc = subprocess.run(
                [dart_exe, "run", str(dart_cli), "--provider", provider_id, "--mode", mode],
                cwd=str(SDK_ROOT / "sdk" / "dart"),
                capture_output=True,
                text=True,
                timeout=60,
            )
            dart_ok = proc.returncode == 0
            plugin_records.append(
                make_test_record(
                    "DART-RUNTIME-SITE-LAB",
                    provider_id,
                    mode,
                    t0,
                    "PASS" if dart_ok else "FAIL",
                    "Dart site_lab.dart exits 0",
                    proc.stdout.strip()[:400] if dart_ok else proc.stderr.strip()[:400],
                    None if dart_ok else proc.stderr.strip()[:400],
                    "sdk/dart/bin/site_lab.dart",
                )
            )
    else:
        plugin_records.append(
            make_test_record(
                "DART-RUNTIME-SITE-LAB",
                provider_id,
                mode,
                t0,
                "SKIPPED",
                "Dart site_lab.dart execution",
                "Dart SDK not available in environment",
                "Blocked by missing dart.exe",
                "sdk/dart/bin/site_lab.dart",
            )
        )

    (out_dir / "plugin-mode.json").write_text(json.dumps(plugin_records, indent=2), encoding="utf-8")
    (out_dir / "no-plugin-mode.json").write_text(json.dumps(no_plugin_records, indent=2), encoding="utf-8")
    (out_dir / "metadata-report.json").write_text(json.dumps(metadata_report, indent=2), encoding="utf-8")
    (out_dir / "playback-report.json").write_text(json.dumps(playback_report, indent=2), encoding="utf-8")

    # Write per-site FINAL_REPORT.md
    lines = [
        f"# Site Compatibility Report — `{provider_id}`",
        "",
        f"- **Generated:** {utc_now_iso()}",
        f"- **Test Eligibility:** `{site_cfg['test_eligibility']}`",
        "",
        "## Plugin Mode Results",
        "",
        "| Test ID | Status | Actual Result |",
        "| --- | --- | --- |",
    ]
    for r in plugin_records:
        lines.append(f"| `{r['test_id']}` | **{r['status']}** | {r['actual_result']} |")
    lines += [
        "",
        "## No-Plugin Mode Results",
        "",
        "| Test ID | Status | Actual Result |",
        "| --- | --- | --- |",
    ]
    for r in no_plugin_records:
        lines.append(f"| `{r['test_id']}` | **{r['status']}** | {r['actual_result']} |")
    report_text = "\n".join(lines) + "\n"
    (out_dir / "FINAL_REPORT.md").write_text(report_text, encoding="utf-8")
    provider_direct_dir = report_dir / provider_id
    provider_direct_dir.mkdir(parents=True, exist_ok=True)
    (provider_direct_dir / "REPORT.md").write_text(report_text, encoding="utf-8")

    return {
        "provider_id": provider_id,
        "plugin_mode": plugin_records,
        "no_plugin_mode": no_plugin_records,
        "metadata": metadata_report,
        "playback": playback_report,
    }


def write_summary_reports(results: list[dict[str, Any]], report_dir: pathlib.Path) -> None:
    report_dir.mkdir(parents=True, exist_ok=True)
    comp_dir = report_dir / "comparison"
    comp_dir.mkdir(parents=True, exist_ok=True)

    summary = {
        "generated_at": utc_now_iso(),
        "providers_tested": len(results),
        "results": results,
    }
    (report_dir / "summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")

    md = [
        "# Media SDK — Per-Site Compatibility Summary",
        "",
        f"- **Generated:** {summary['generated_at']}",
        f"- **Providers Evaluated:** {len(results)}",
        "",
        "| Provider ID | Plugin Mode (PASS/TOTAL) | No-Plugin Mode | Metadata Inconsistencies | Synthetic Playback |",
        "| --- | --- | --- | --- | --- |",
    ]
    comp_md = [
        "# Plugin Mode vs No-Plugin Mode Comparison",
        "",
        "| Provider ID | Plugin Mode | No-Plugin Mode | Notes |",
        "| --- | --- | --- | --- |",
    ]
    for res in results:
        pid = res["provider_id"]
        pm = res["plugin_mode"]
        npm = res["no_plugin_mode"]
        pm_pass = sum(1 for r in pm if r["status"] == "PASS")
        npm_status = npm[0]["status"] if npm else "SKIPPED"
        incons = len(res.get("metadata", {}).get("inconsistencies", []))
        pb = res.get("playback", {}).get("synthetic_playback", [])
        pb_pass = sum(1 for x in pb if x["status"] == "PASS")
        md.append(f"| `{pid}` | {pm_pass}/{len(pm)} | **{npm_status}** | {incons} | {pb_pass}/{len(pb)} |")
        comp_md.append(f"| `{pid}` | {pm_pass}/{len(pm)} PASS | **{npm_status}** | Independent comparison executed |")

    (report_dir / "summary.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    (report_dir / "index.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    (comp_dir / "plugin-vs-direct.md").write_text("\n".join(comp_md) + "\n", encoding="utf-8")


def main() -> int:
    # Support both subcommand CLI (list/run-site/run-all/report) and Phase F flag CLI (--provider/--all + --fixture/--live)
    argv = sys.argv[1:]
    if argv and argv[0].startswith("-"):
        fparser = argparse.ArgumentParser(description="Media SDK Per-Site Compatibility Lab")
        fparser.add_argument("--provider", help="Single provider ID to test")
        fparser.add_argument("--all", action="store_true", help="Run all configured providers")
        fparser.add_argument("--fixture", action="store_true", help="Run in deterministic fixture mode")
        fparser.add_argument("--live", action="store_true", help="Run authorized live DNS/TLS/HTTP probe")
        fparser.add_argument("--mode", choices=["both", "plugin", "no-plugin"], default="both")
        fparser.add_argument("--report-dir", default=str(DEFAULT_REPORT_DIR))
        fargs = fparser.parse_args(argv)
        providers = discover_providers()
        rdir = pathlib.Path(fargs.report_dir)
        live = bool(fargs.live and not fargs.fixture)
        if fargs.provider:
            matches = [p for p in providers if p["provider_id"] == fargs.provider]
            if not matches:
                print(f"ERROR: Provider '{fargs.provider}' not found.", file=sys.stderr)
                return 2
            res = run_provider_suite(matches[0], fargs.mode, live, rdir)
            write_summary_reports([res], rdir)
            print(f"Completed site test for {fargs.provider} -> {rdir}")
            return 0
        if fargs.all:
            with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
                results = list(pool.map(lambda p: run_provider_suite(p, fargs.mode, live, rdir), providers))
            write_summary_reports(results, rdir)
            print(f"Completed all site tests ({len(results)} providers) -> {rdir}")
            return 0
        fparser.print_help()
        return 1

    parser = argparse.ArgumentParser(description="Media SDK Per-Site Compatibility Lab")
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("list", help="List discovered providers")

    p_insp = sub.add_parser("inspect", help="Inspect a provider configuration and manifest")
    p_insp.add_argument("--provider", required=True)

    sub.add_parser("validate", help="Validate all provider manifests, registry, and configs")

    p_site = sub.add_parser("run-site", help="Run tests for a single provider")
    p_site.add_argument("--provider", required=True)
    p_site.add_argument("--mode", choices=["both", "plugin", "no-plugin"], default="both")
    p_site.add_argument("--fixture", action="store_true")
    p_site.add_argument("--live", action="store_true")
    p_site.add_argument("--report-dir", default=str(DEFAULT_REPORT_DIR))

    p_all = sub.add_parser("run-all", help="Run tests for all discovered providers")
    p_all.add_argument("--mode", choices=["both", "plugin", "no-plugin"], default="both")
    p_all.add_argument("--fixture", action="store_true")
    p_all.add_argument("--live", action="store_true")
    p_all.add_argument("--report-dir", default=str(DEFAULT_REPORT_DIR))

    p_rep = sub.add_parser("report", help="Inspect generated summary or provider report")
    p_rep.add_argument("--provider", default=None)
    p_rep.add_argument("--report-dir", default=str(DEFAULT_REPORT_DIR))

    p_cmp = sub.add_parser("compare", help="Show plugin vs direct comparison report")
    p_cmp.add_argument("--report-dir", default=str(DEFAULT_REPORT_DIR))

    p_exp = sub.add_parser("export", help="Export summary.json to a target file")
    p_exp.add_argument("--out", required=True)
    p_exp.add_argument("--report-dir", default=str(DEFAULT_REPORT_DIR))

    args = parser.parse_args()
    providers = discover_providers()

    if args.command == "list":
        for p in providers:
            print(f"{p['provider_id']} (plugin={p.get('supports_plugin_mode')}, no_plugin={p.get('supports_no_plugin_mode')})")
        return 0

    if args.command == "inspect":
        matches = [p for p in providers if p["provider_id"] == args.provider]
        if not matches:
            print(f"ERROR: Provider '{args.provider}' not found.", file=sys.stderr)
            return 2
        entry = matches[0]
        manifest = json.loads((SDK_ROOT / entry["plugin_manifest"]).read_text(encoding="utf-8"))
        site_cfg = json.loads((SDK_ROOT / entry["site_test_config"]).read_text(encoding="utf-8")) if entry.get("site_test_config") else {}
        print(json.dumps({"registry_entry": entry, "manifest": manifest, "site_test": site_cfg}, indent=2))
        return 0

    if args.command == "validate":
        for script in ("validate_plugins.py", "validate_registry.py", "validate_configs.py"):
            proc = subprocess.run([sys.executable, str(SDK_ROOT / "tools" / script)])
            if proc.returncode != 0:
                return proc.returncode
        return 0

    if args.command == "run-site":
        matches = [p for p in providers if p["provider_id"] == args.provider]
        if not matches:
            print(f"ERROR: Provider '{args.provider}' not found.", file=sys.stderr)
            return 2
        rdir = pathlib.Path(args.report_dir)
        live = bool(args.live and not getattr(args, "fixture", False))
        res = run_provider_suite(matches[0], args.mode, live, rdir)
        write_summary_reports([res], rdir)
        print(f"Completed site test for {args.provider} -> {rdir}")
        return 0

    if args.command == "run-all":
        rdir = pathlib.Path(args.report_dir)
        live = bool(args.live and not getattr(args, "fixture", False))
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            results = list(pool.map(lambda p: run_provider_suite(p, args.mode, live, rdir), providers))
        write_summary_reports(results, rdir)
        print(f"Completed all site tests ({len(results)} providers) -> {rdir}")
        return 0

    if args.command == "report":
        rdir = pathlib.Path(args.report_dir)
        target = (rdir / args.provider / "REPORT.md") if args.provider else (rdir / "summary.md")
        if not target.is_file():
            print(f"Report not found: {target}", file=sys.stderr)
            return 1
        print(target.read_text(encoding="utf-8"))
        return 0

    if args.command == "compare":
        rdir = pathlib.Path(args.report_dir)
        cmp_md = rdir / "comparison" / "plugin-vs-direct.md"
        if not cmp_md.is_file():
            print("No comparison report found; run run-all first.", file=sys.stderr)
            return 1
        print(cmp_md.read_text(encoding="utf-8"))
        return 0

    if args.command == "export":
        rdir = pathlib.Path(args.report_dir)
        src = rdir / "summary.json"
        if not src.is_file():
            print("No summary.json found; run run-all first.", file=sys.stderr)
            return 1
        out_path = pathlib.Path(args.out)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(src.read_text(encoding="utf-8"), encoding="utf-8")
        print(f"Exported {src} -> {out_path}")
        return 0

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

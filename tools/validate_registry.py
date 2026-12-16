#!/usr/bin/env python3
"""Validate plugins/registry.json against plugin-registry.schema.json and verify plugin consistency."""

import json
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import List, Set

from jsonschema import Draft202012Validator, FormatChecker


SDK_ROOT = Path(__file__).resolve().parent.parent
PLUGINS_ROOT = SDK_ROOT / "plugins"
REGISTRY_PATH = PLUGINS_ROOT / "registry.json"
REGISTRY_SCHEMA_PATH = PLUGINS_ROOT / "schema" / "plugin-registry.schema.json"


def main() -> int:
    schema = json.loads(REGISTRY_SCHEMA_PATH.read_text(encoding="utf-8"))
    Draft202012Validator.check_schema(schema)
    validator = Draft202012Validator(schema, format_checker=FormatChecker())

    registry = json.loads(REGISTRY_PATH.read_text(encoding="utf-8"))
    errors: List[str] = []

    try:
        validator.validate(registry)
    except Exception as exc:
        print(f"Registry schema validation failed: {exc}")
        return 1

    expires_at = registry.get("expires_at")
    if expires_at:
        exp_dt = datetime.fromisoformat(expires_at.replace("Z", "+00:00"))
        if exp_dt <= datetime.now(timezone.utc):
            errors.append(f"Registry expired at {expires_at}")

    seen_ids: Set[str] = set()
    for entry in registry.get("plugins", []):
        pid = entry["id"]
        if pid in seen_ids:
            errors.append(f"Duplicate plugin id in registry: {pid}")
            continue
        seen_ids.add(pid)

        mpath = (PLUGINS_ROOT / entry["manifest_path"]).resolve()
        if not str(mpath).startswith(str(PLUGINS_ROOT.resolve())):
            errors.append(f"Path traversal in manifest_path for {pid}")
            continue
        if not mpath.exists():
            errors.append(f"Missing manifest file for {pid}: {entry['manifest_path']}")
            continue

        manifest = json.loads(mpath.read_text(encoding="utf-8"))
        for field in ("id", "type", "version", "spec_compatibility"):
            if manifest.get(field) != entry.get(field):
                errors.append(f"Mismatch in '{field}' for {pid}: registry={entry.get(field)} vs manifest={manifest.get(field)}")

    print(f"Registry entries checked: {len(registry.get('plugins', []))}")
    if errors:
        print("REGISTRY VALIDATION ERRORS:")
        for err in errors:
            print(f"  - {err}")
        return 1

    print("PLUGIN REGISTRY VALIDATION PASSED.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

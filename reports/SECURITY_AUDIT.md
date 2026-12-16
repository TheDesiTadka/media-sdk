# Security Regression Report — `media-sdk`

## 1. Python Security & Registry Regression (`tests/security/test_security_and_registry.py`)
- `test_rejects_http_and_ssrf_urls_in_provider_config` — **PASS**
- `test_rejects_path_traversal_and_remote_entrypoint` — **PASS**
- `test_rejects_script_injection_in_selectors` — **PASS**
- `test_rejects_unsupported_permissions_and_unknown_plugin_type` — **PASS**
- `test_tools_validate_configs`, `test_tools_validate_plugins`, `test_tools_validate_registry` — **PASS**

## 2. Dart Runtime Security Regression (`sdk/dart/test/synthetic_plugins_test.dart` & `sdk_test.dart`)
- Rejects non-HTTPS URLs, malformed URLs, private IPv4 (`127.0.0.1`, `10.0.0.5`), and private/loopback IPv6 (`[::1]`) — **PASS**
- Rejects SSRF redirect targets (`https://example.org/redirect-local` -> `http://127.0.0.1/secret`) — **PASS**
- Rejects expired manifests and `configVersion` rollback — **PASS**
- Rejects unsupported permissions (`shell:execute`) and sanitizes path traversal (`../../etc/passwd`) and Windows reserved filenames (`CON`) — **PASS**
- Enforces `CancellationToken` (`OperationCancelledException`) — **PASS**

# Security Guide

Enforce all controls in [SECURITY.md](../SECURITY.md):
- `UrlSecurityValidator.isUrlSafe()` before every HTTP request and on every `3xx` redirect.
- `FileNameSanitizer.sanitize()` before writing any downloaded media file.
- `PluginRegistry.register()` to reject duplicate IDs, unsupported permissions, and invalid SHA-256 digests.
- Anti-rollback (`config_version`) and `expires_at` checks on all configuration and registry bundles.

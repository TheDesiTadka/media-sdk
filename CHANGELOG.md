# Changelog

All notable changes to **Universal Media SDK (`media-sdk`)** will be documented in this file.

## [0.1.0] - 2026-12-16

### Added
- Language-independent SDK & Plugin Architecture (`specification/`, `core/`).
- Draft 2020-12 JSON Schemas for plugin manifests, 11 plugin configuration contracts, and `plugin-registry.schema.json`.
- Isolated plugin registry (`plugins/registry.json`) and 5 safe example plugins (`example-provider`, `example-source-resolver`, `example-metadata-provider`, `example-subtitle-provider`, `example-storage-adapter`).
- Working Dart core SDK (`sdk/dart/`) compatible with `media-spec` v1.0.0.
- Python validation tools (`validate_plugins.py`, `validate_registry.py`, `validate_configs.py`, `generate_plugin_report.py`), security/conformance tests, and TypeScript/Node.js interoperability consumer.
- GitHub Actions CI workflow (`.github/workflows/ci.yml`), developer documentation (`docs/`), and audit reports (`reports/`).

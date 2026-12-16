# Plugin Development Guide

1. Create a dedicated directory under `plugins/<type>/<plugin-id>/`.
2. Add `plugin.json` conforming to [plugin-manifest.schema.json](../plugins/schema/plugin-manifest.schema.json).
3. Declare minimal `permissions` (`network:approved_domains`, `storage:plugin_cache`, `catalog:read`, `metadata:read`, `playback:request`, `download:request`).
4. Add declarative JSON configs under `config/`, synthetic fixtures under `fixtures/`, and `tests/valid-config.json` + `tests/invalid-config.json`.
5. Register the plugin in [plugins/registry.json](../plugins/registry.json) and validate with:
   ```bash
   python tools/validate_plugins.py
   python tools/validate_registry.py
   python tools/validate_configs.py
   ```

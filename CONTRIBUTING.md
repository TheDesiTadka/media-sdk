# Contributing to `media-sdk`

1. All contracts MUST remain compatible with [`media-spec` v1.0.0](https://github.com/TheDesiTadka/media-spec).
2. Every plugin MUST be placed in its own directory under `plugins/<kind>/<plugin-id>/` with `plugin.json`, `config/`, `fixtures/`, `tests/`, and `README.md`.
3. Do NOT submit unauthorized provider configurations, scraping targets, DRM circumvention, or anti-bot bypasses.
4. Run all validators before opening a Pull Request:
   ```bash
   python tools/validate_plugins.py
   python tools/validate_registry.py
   python tools/validate_configs.py
   python -m unittest discover -s tests -v
   ```

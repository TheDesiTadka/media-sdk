#!/usr/bin/env python3
"""Validate all plugin.json manifests, configuration file references, and dependency compatibility."""

import json
import sys
from pathlib import Path
from typing import Dict, List

from jsonschema import Draft202012Validator, FormatChecker


SDK_ROOT = Path(__file__).resolve().parent.parent
PLUGINS_ROOT = SDK_ROOT / "plugins"
MANIFEST_SCHEMA_PATH = PLUGINS_ROOT / "schema" / "plugin-manifest.schema.json"


def main() -> int:
    schema = json.loads(MANIFEST_SCHEMA_PATH.read_text(encoding="utf-8"))
    Draft202012Validator.check_schema(schema)
    validator = Draft202012Validator(schema, format_checker=FormatChecker())

    manifests: Dict[str, dict] = {}
    errors: List[str] = []

    plugin_files = sorted(PLUGINS_ROOT.rglob("plugin.json"))
    for pfile in plugin_files:
        rel = pfile.relative_to(SDK_ROOT)
        try:
            data = json.loads(pfile.read_text(encoding="utf-8"))
            validator.validate(data)
        except Exception as exc:
            errors.append(f"{rel}: manifest schema validation failed: {exc}")
            continue

        pid = data["id"]
        if pid in manifests:
            errors.append(f"Duplicate plugin id '{pid}' in {rel}")
            continue
        manifests[pid] = data

        plugin_dir = pfile.parent.resolve()
        for cfg_key, cfg_rel in data.get("configuration_files", {}).items():
            cfg_path = (plugin_dir / cfg_rel).resolve()
            if not str(cfg_path).startswith(str(plugin_dir)):
                errors.append(f"{rel}: path traversal in configuration_files['{cfg_key}']: {cfg_rel}")
            elif not cfg_path.exists():
                errors.append(f"{rel}: missing configuration file '{cfg_rel}' for '{cfg_key}'")

    # Check dependency references
    for pid, data in manifests.items():
        for dep in data.get("dependencies", []):
            dep_id = dep["plugin_id"]
            if dep_id not in manifests:
                errors.append(f"Plugin '{pid}' depends on missing plugin '{dep_id}'")

    print(f"Plugin manifests validated: {len(plugin_files)}")
    if errors:
        print("PLUGIN VALIDATION ERRORS:")
        for err in errors:
            print(f"  - {err}")
        return 1

    print("ALL PLUGIN MANIFESTS PASSED.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

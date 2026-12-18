#!/usr/bin/env python3
"""Validate all plugin configuration schemas, plugin config files, and positive/negative test configs."""

import json
import sys
from pathlib import Path
from typing import Dict, List

from jsonschema import Draft202012Validator, FormatChecker, ValidationError


SDK_ROOT = Path(__file__).resolve().parent.parent
PLUGINS_ROOT = SDK_ROOT / "plugins"
SCHEMA_ROOT = PLUGINS_ROOT / "schema"

CONFIG_KEY_TO_SCHEMA: Dict[str, str] = {
    "provider": "provider-config.schema.json",
    "categories": "category-config.schema.json",
    "search": "search-config.schema.json",
    "details": "details-config.schema.json",
    "pagination": "pagination-config.schema.json",
    "selectors": "selector-config.schema.json",
    "universal": "universal-provider-config.schema.json",
    "source_resolver": "source-resolver-config.schema.json",
    "metadata": "metadata-config.schema.json",
    "playback_adapter": "playback-adapter-config.schema.json",
    "subtitle_provider": "subtitle-provider-config.schema.json",
    "storage_adapter": "storage-adapter-config.schema.json",
}

TYPE_TO_PRIMARY_SCHEMA: Dict[str, str] = {
    "provider": "provider-config.schema.json",
    "source_resolver": "source-resolver-config.schema.json",
    "metadata_provider": "metadata-config.schema.json",
    "subtitle_provider": "subtitle-provider-config.schema.json",
    "storage_adapter": "storage-adapter-config.schema.json",
    "playback_adapter": "playback-adapter-config.schema.json",
}


def load_validators() -> Dict[str, Draft202012Validator]:
    validators: Dict[str, Draft202012Validator] = {}
    for sfile in sorted(SCHEMA_ROOT.glob("*.schema.json")):
        schema = json.loads(sfile.read_text(encoding="utf-8"))
        Draft202012Validator.check_schema(schema)
        validators[sfile.name] = Draft202012Validator(schema, format_checker=FormatChecker())
    return validators


def main() -> int:
    validators = load_validators()
    errors: List[str] = []
    configs_ok = 0
    valid_tests_ok = 0
    invalid_tests_caught = 0

    for pfile in sorted(PLUGINS_ROOT.rglob("plugin.json")):
        manifest = json.loads(pfile.read_text(encoding="utf-8"))
        pdir = pfile.parent

        for cfg_key, cfg_rel in manifest.get("configuration_files", {}).items():
            schema_name = CONFIG_KEY_TO_SCHEMA.get(cfg_key)
            if not schema_name:
                errors.append(f"No schema mapped for config key '{cfg_key}' in {pfile.relative_to(SDK_ROOT)}")
                continue
            try:
                cfg_data = json.loads((pdir / cfg_rel).read_text(encoding="utf-8"))
                validators[schema_name].validate(cfg_data)
                configs_ok += 1
            except Exception as exc:
                errors.append(f"Config validation failed [{pdir.name}/{cfg_rel}]: {exc}")

        primary_schema = TYPE_TO_PRIMARY_SCHEMA.get(manifest["type"])
        valid_test = pdir / "tests" / "valid-config.json"
        invalid_test = pdir / "tests" / "invalid-config.json"

        if primary_schema and valid_test.exists():
            try:
                validators[primary_schema].validate(json.loads(valid_test.read_text(encoding="utf-8")))
                valid_tests_ok += 1
            except Exception as exc:
                errors.append(f"Valid test config failed [{pdir.name}]: {exc}")

        if primary_schema and invalid_test.exists():
            try:
                validators[primary_schema].validate(json.loads(invalid_test.read_text(encoding="utf-8")))
                errors.append(f"Invalid test config unexpectedly passed [{pdir.name}]")
            except ValidationError:
                invalid_tests_caught += 1

    print(f"Schemas checked: {len(validators)}")
    print(f"Plugin configs validated: {configs_ok}")
    print(f"Plugin valid test configs passed: {valid_tests_ok}")
    print(f"Plugin invalid test configs caught: {invalid_tests_caught}")

    if errors:
        print("CONFIG VALIDATION ERRORS:")
        for err in errors:
            print(f"  - {err}")
        return 1

    print("ALL PLUGIN SCHEMAS AND CONFIGURATIONS PASSED.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

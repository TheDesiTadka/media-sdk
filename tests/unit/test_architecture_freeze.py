import json
import re
import unittest
from pathlib import Path


SDK_ROOT = Path(__file__).resolve().parent.parent.parent
SPEC_ROOT = SDK_ROOT.parent / "media-spec"


class TestArchitectureFreezeConformance(unittest.TestCase):
    def test_required_specification_and_docs_exist(self):
        required = [
            "specification/SDK_ARCHITECTURE.md",
            "specification/PLUGIN_ARCHITECTURE.md",
            "specification/RUNTIME_CONTRACTS.md",
            "specification/PLUGIN_LIFECYCLE.md",
            "specification/PLUGIN_PERMISSION_MODEL.md",
            "specification/SECURITY_ARCHITECTURE.md",
            "docs/MEDIA_SPEC_COMPATIBILITY.md",
            "docs/PLUGIN_DEVELOPMENT.md",
            "docs/SDK_INTEGRATION.md",
        ]
        for rel in required:
            self.assertTrue((SDK_ROOT / rel).exists(), f"Missing required document: {rel}")

    def test_dart_sdk_has_no_flutter_imports(self):
        for dart_file in (SDK_ROOT / "sdk" / "dart" / "lib").rglob("*.dart"):
            txt = dart_file.read_text(encoding="utf-8")
            self.assertNotIn("package:flutter/", txt, f"Flutter import found in pure Dart file: {dart_file}")

    def test_error_codes_match_media_spec_1_to_1(self):
        spec_err = json.loads((SPEC_ROOT / "schemas/v1.0.0/errors/error-object.schema.json").read_text(encoding="utf-8"))
        spec_codes = set(spec_err["properties"]["code"]["enum"])

        dart_err_txt = (SDK_ROOT / "sdk/dart/lib/src/models/error_object.dart").read_text(encoding="utf-8")
        dart_codes = set(re.findall(r"\('([A-Z_]+)'\)", dart_err_txt))
        self.assertEqual(dart_codes, spec_codes)

    def test_dart_permissions_match_plugin_schema_1_to_1(self):
        schema = json.loads((SDK_ROOT / "plugins/schema/plugin-manifest.schema.json").read_text(encoding="utf-8"))
        schema_perms = set(schema["properties"]["permissions"]["items"]["enum"])

        reg_txt = (SDK_ROOT / "sdk/dart/lib/src/registry/plugin_registry.dart").read_text(encoding="utf-8")
        m = re.search(r"allowedPermissions\s*=\s*\{(.*?)\}", reg_txt, re.S)
        self.assertIsNotNone(m)
        dart_perms = set(re.findall(r"'([^']+)'", m.group(1)))
        self.assertEqual(dart_perms, schema_perms)


if __name__ == "__main__":
    unittest.main()

import json
import subprocess
import sys
import unittest
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker, ValidationError


SDK_ROOT = Path(__file__).resolve().parent.parent.parent
SCHEMA_ROOT = SDK_ROOT / "plugins" / "schema"


class TestMediaSdkValidationAndSecurity(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        manifest_schema = json.loads((SCHEMA_ROOT / "plugin-manifest.schema.json").read_text(encoding="utf-8"))
        cls.manifest_validator = Draft202012Validator(manifest_schema, format_checker=FormatChecker())

        sel_schema = json.loads((SCHEMA_ROOT / "selector-config.schema.json").read_text(encoding="utf-8"))
        cls.selector_validator = Draft202012Validator(sel_schema, format_checker=FormatChecker())

        prov_schema = json.loads((SCHEMA_ROOT / "provider-config.schema.json").read_text(encoding="utf-8"))
        cls.provider_validator = Draft202012Validator(prov_schema, format_checker=FormatChecker())

    def test_tools_validate_plugins(self):
        res = subprocess.run([sys.executable, str(SDK_ROOT / "tools" / "validate_plugins.py")], capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)

    def test_tools_validate_registry(self):
        res = subprocess.run([sys.executable, str(SDK_ROOT / "tools" / "validate_registry.py")], capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)

    def test_tools_validate_configs(self):
        res = subprocess.run([sys.executable, str(SDK_ROOT / "tools" / "validate_configs.py")], capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, msg=res.stdout + res.stderr)

    def test_rejects_path_traversal_and_remote_entrypoint(self):
        base = json.loads((SDK_ROOT / "plugins/providers/example-provider/plugin.json").read_text(encoding="utf-8"))

        bad_traversal = dict(base, configuration_files={"provider": "../../secrets.json"})
        with self.assertRaises(ValidationError):
            self.manifest_validator.validate(bad_traversal)

        bad_remote_entry = dict(base, entrypoint={"kind": "declarative_json", "target": "https://evil.example/run.js"})
        with self.assertRaises(ValidationError):
            self.manifest_validator.validate(bad_remote_entry)

    def test_rejects_unsupported_permissions_and_unknown_plugin_type(self):
        base = json.loads((SDK_ROOT / "plugins/providers/example-provider/plugin.json").read_text(encoding="utf-8"))

        bad_perm = dict(base, permissions=["shell:arbitrary_exec"])
        with self.assertRaises(ValidationError):
            self.manifest_validator.validate(bad_perm)

        bad_type = dict(base, type="torrent_scraper")
        with self.assertRaises(ValidationError):
            self.manifest_validator.validate(bad_type)

    def test_rejects_script_injection_in_selectors(self):
        for bad in ["javascript:alert(1)", "<script>eval(1)</script>", "__proto__.pollute"]:
            with self.assertRaises(ValidationError):
                self.selector_validator.validate({"item": bad, "title": "h2", "detail_url": "a"})

    def test_rejects_http_and_ssrf_urls_in_provider_config(self):
        base = json.loads((SDK_ROOT / "plugins/providers/example-provider/config/provider.json").read_text(encoding="utf-8"))
        bad_http = dict(base, base_url="http://example.org")
        with self.assertRaises(ValidationError):
            self.provider_validator.validate(bad_http)


if __name__ == "__main__":
    unittest.main()

import pathlib
import re
import unittest

SDK_ROOT = pathlib.Path(__file__).resolve().parents[2]
DART_LIB = SDK_ROOT / "sdk" / "dart" / "lib"
PLUGINS_DIR = SDK_ROOT / "plugins"


class ThirdStageConformanceTests(unittest.TestCase):
    def _all_dart_source(self) -> str:
        parts = []
        for path in sorted(DART_LIB.rglob("*.dart")):
            parts.append(path.read_text(encoding="utf-8"))
        return "\n".join(parts)

    def test_pure_dart_has_no_flutter_imports(self):
        for path in sorted(DART_LIB.rglob("*.dart")):
            content = path.read_text(encoding="utf-8")
            self.assertNotIn(
                "package:flutter/",
                content,
                f"Flutter import leaked into pure Dart core: {path}",
            )

    def test_required_engine_and_model_contracts_exist(self):
        src = self._all_dart_source()
        required_symbols = [
            "class PluginManager",
            "class ProviderEngine",
            "class SearchOrchestrator",
            "class SourceResolverEngine",
            "class PlaybackNegotiator",
            "class UniversalMediaClient",
            "class MediaItem",
            "class Category",
            "class CatalogPage",
            "class SearchRequest",
            "class SearchResponse",
            "class MediaSource",
            "class PlaybackRequest",
            "class SubtitleDescriptor",
            "class AudioTrackDescriptor",
            "class Playlist",
            "class DownloadMetadata",
            "class ProviderHealth",
            "class PluginManifest",
            "class ConfigurationManifest",
            "class SdkError",
        ]
        for sym in required_symbols:
            self.assertIn(sym, src, f"Missing required Dart symbol: {sym}")

    def test_universal_media_client_shares_single_provider_engine(self):
        client_src = (
            DART_LIB / "src" / "client" / "universal_media_client.dart"
        ).read_text(encoding="utf-8")
        self.assertRegex(
            client_src,
            r"late\s+final\s+SearchOrchestrator\s+searchOrchestrator\s*=\s*SearchOrchestrator\(providerEngine\);",
        )

    def test_series_season_episode_excluded_from_dart_models(self):
        models_dir = DART_LIB / "src" / "models"
        for path in sorted(models_dir.rglob("*.dart")):
            content = path.read_text(encoding="utf-8")
            self.assertIsNone(
                re.search(r"\bclass\s+(Series|Season|Episode)\b", content),
                f"Out-of-scope OTT class found in {path}",
            )

    def test_five_example_plugins_have_required_structure(self):
        expected_plugins = [
            PLUGINS_DIR / "providers" / "example-provider",
            PLUGINS_DIR / "source-resolvers" / "example-source-resolver",
            PLUGINS_DIR / "metadata" / "example-metadata-provider",
            PLUGINS_DIR / "subtitles" / "example-subtitle-provider",
            PLUGINS_DIR / "storage" / "example-storage-adapter",
        ]
        for pdir in expected_plugins:
            self.assertTrue((pdir / "plugin.json").is_file(), f"Missing plugin.json in {pdir}")
            self.assertTrue((pdir / "README.md").is_file(), f"Missing README.md in {pdir}")
            self.assertTrue((pdir / "config").is_dir(), f"Missing config/ in {pdir}")

    def test_flutter_example_exists(self):
        flutter_dir = SDK_ROOT / "examples" / "flutter"
        self.assertTrue((flutter_dir / "pubspec.yaml").is_file())
        self.assertTrue((flutter_dir / "lib" / "flutter_playback_adapter.dart").is_file())
        self.assertTrue((flutter_dir / "lib" / "main.dart").is_file())


if __name__ == "__main__":
    unittest.main()

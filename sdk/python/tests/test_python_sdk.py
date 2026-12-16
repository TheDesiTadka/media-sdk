import pathlib
import sys
import unittest
from datetime import datetime, timedelta, timezone

PYTHON_SDK_ROOT = pathlib.Path(__file__).resolve().parents[1]
if str(PYTHON_SDK_ROOT) not in sys.path:
    sys.path.insert(0, str(PYTHON_SDK_ROOT))

from universal_media_sdk import (  # noqa: E402
    ClientPlaybackCapabilities,
    MediaItem,
    MediaSource,
    PlaybackRequest,
    SdkError,
    SdkErrorCode,
    UniversalMediaClient,
    is_domain_allowed,
    is_url_safe,
    sanitize_filename,
)


class TestPythonSdk(unittest.TestCase):
    def test_security_ssrf_and_filename_sanitization(self):
        self.assertFalse(is_url_safe("http://example.org/v.mp4"))
        self.assertFalse(is_url_safe("https://127.0.0.1/secret"))
        self.assertFalse(is_url_safe("https://[::1]/secret"))
        self.assertTrue(is_url_safe("https://cdn.example.org/v.mp4"))
        self.assertTrue(is_domain_allowed("https://cdn.example.org/v.mp4", ["example.org"]))
        self.assertNotIn("..", sanitize_filename("../../etc/passwd"))
        self.assertNotEqual("CON", sanitize_filename("CON"))

    def test_registry_loading_and_playback_negotiation(self):
        repo_root = PYTHON_SDK_ROOT.parents[1]
        client = UniversalMediaClient()
        loaded = client.load_registry(repo_root / "plugins" / "registry.json")
        self.assertGreaterEqual(len(loaded), 5)

        item = MediaItem.from_dict(
            {
                "id": "vid-001",
                "provider_id": "org.example.media.provider",
                "title": "Sample Video",
                "detail_url": "https://example.org/watch/vid-001",
            }
        )
        expired = MediaSource(
            url="https://cdn.example.org/expired.m3u8",
            type="hls",
            mime_type="application/vnd.apple.mpegurl",
            expires_at=datetime.now(timezone.utc) - timedelta(minutes=5),
        )
        valid = MediaSource(
            url="https://cdn.example.org/master.m3u8",
            type="hls",
            mime_type="application/vnd.apple.mpegurl",
        )
        res = client.negotiate_playback(item, [expired, valid], ClientPlaybackCapabilities())
        self.assertIsInstance(res, PlaybackRequest)
        assert isinstance(res, PlaybackRequest)
        self.assertEqual(res.selected_source.url, valid.url)

        err = client.negotiate_playback(item, [expired], ClientPlaybackCapabilities())
        self.assertIsInstance(err, SdkError)
        assert isinstance(err, SdkError)
        self.assertEqual(err.code, SdkErrorCode.UNSUPPORTED_CAPABILITY)


if __name__ == "__main__":
    unittest.main()

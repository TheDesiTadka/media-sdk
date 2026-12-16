from __future__ import annotations

import json
import pathlib
from typing import Any

from .models import (
    ClientPlaybackCapabilities,
    MediaItem,
    MediaSource,
    PlaybackRequest,
    SdkError,
    SdkErrorCode,
)
from .security import is_url_safe


class PlaybackNegotiator:
    def negotiate(
        self,
        item: MediaItem,
        sources: list[MediaSource],
        capabilities: ClientPlaybackCapabilities,
    ) -> PlaybackRequest | SdkError:
        for src in sources:
            if not is_url_safe(src.url):
                continue
            if capabilities.is_compatible(src):
                return PlaybackRequest(
                    media_item_id=item.id,
                    provider_id=item.provider_id,
                    selected_source=src,
                )
        return SdkError(
            code=SdkErrorCode.UNSUPPORTED_CAPABILITY,
            provider_id=item.provider_id,
            message="No compatible, non-expired, secure MediaSource found.",
        )


class UniversalMediaClient:
    def __init__(self) -> None:
        self.negotiator = PlaybackNegotiator()
        self.registered_manifests: dict[str, dict[str, Any]] = {}

    def load_registry(self, registry_path: str | pathlib.Path) -> list[str]:
        p = pathlib.Path(registry_path)
        data = json.loads(p.read_text(encoding="utf-8"))
        loaded: list[str] = []
        for entry in data.get("plugins", []):
            mpath = p.parent / entry["manifest_path"]
            if mpath.is_file():
                manifest = json.loads(mpath.read_text(encoding="utf-8"))
                self.registered_manifests[manifest["id"]] = manifest
                loaded.append(manifest["id"])
        return loaded

    def negotiate_playback(
        self,
        item: MediaItem,
        sources: list[MediaSource],
        capabilities: ClientPlaybackCapabilities | None = None,
    ) -> PlaybackRequest | SdkError:
        caps = capabilities or ClientPlaybackCapabilities()
        return self.negotiator.negotiate(item, sources, caps)

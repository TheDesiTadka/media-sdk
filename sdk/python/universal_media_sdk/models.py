from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime, timezone
from enum import Enum
from typing import Any


class SdkErrorCode(str, Enum):
    NETWORK_ERROR = "NETWORK_ERROR"
    CONFIGURATION_ERROR = "CONFIGURATION_ERROR"
    PROVIDER_UNAVAILABLE = "PROVIDER_UNAVAILABLE"
    PARSING_ERROR = "PARSING_ERROR"
    PLAYBACK_ERROR = "PLAYBACK_ERROR"
    DOWNLOAD_ERROR = "DOWNLOAD_ERROR"
    SECURITY_ERROR = "SECURITY_ERROR"
    RATE_LIMITED = "RATE_LIMITED"
    AUTH_REQUIRED = "AUTH_REQUIRED"
    NOT_FOUND = "NOT_FOUND"
    UNSUPPORTED_CAPABILITY = "UNSUPPORTED_CAPABILITY"
    VALIDATION_ERROR = "VALIDATION_ERROR"


@dataclass(frozen=True)
class SdkError:
    code: SdkErrorCode
    message: str
    provider_id: str | None = None
    retryable: bool = False
    http_status: int | None = None

    def to_dict(self) -> dict[str, Any]:
        out: dict[str, Any] = {
            "code": self.code.value,
            "message": self.message,
            "retryable": self.retryable,
        }
        if self.provider_id is not None:
            out["provider_id"] = self.provider_id
        if self.http_status is not None:
            out["http_status"] = self.http_status
        return out


@dataclass(frozen=True)
class MediaItem:
    id: str
    provider_id: str
    title: str
    detail_url: str
    content_type: str = "video"
    description: str = ""
    thumbnail_url: str = ""
    duration_seconds: int | None = None

    @classmethod
    def from_dict(cls, data: dict[str, Any]) -> "MediaItem":
        return cls(
            id=str(data["id"]),
            provider_id=str(data["provider_id"]),
            title=str(data["title"]),
            detail_url=str(data["detail_url"]),
            content_type=str(data.get("content_type", "video")),
            description=str(data.get("description", "")),
            thumbnail_url=str(data.get("thumbnail_url", "")),
            duration_seconds=data.get("duration_seconds"),
        )


@dataclass(frozen=True)
class MediaSource:
    url: str
    type: str
    mime_type: str
    id: str | None = None
    quality: str = "auto"
    can_play: bool = True
    can_download: bool = False
    expires_at: datetime | None = None

    def is_expired(self, now: datetime | None = None) -> bool:
        if self.expires_at is None:
            return False
        ref = now or datetime.now(timezone.utc)
        return self.expires_at <= ref


@dataclass(frozen=True)
class ClientPlaybackCapabilities:
    supported_types: tuple[str, ...] = ("hls", "mp4", "dash", "webm", "audio")

    def is_compatible(self, source: MediaSource) -> bool:
        return source.can_play and not source.is_expired() and source.type in self.supported_types


@dataclass(frozen=True)
class PlaybackRequest:
    media_item_id: str
    provider_id: str
    selected_source: MediaSource
    headers: dict[str, str] = field(default_factory=dict)

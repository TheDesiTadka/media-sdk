# Plugin Architecture (`media-sdk`)

## 1. Plugin Types
1. `provider` (`plugins/providers/<id>/`) — Catalog, categories, search, details, pagination, selectors.
2. `source_resolver` (`plugins/source-resolvers/<id>/`) — Resolves authorized `MediaSource` descriptors.
3. `metadata_provider` (`plugins/metadata/<id>/`) — Enriches `MediaItem` metadata.
4. `subtitle_provider` (`plugins/subtitles/<id>/`) — Discovers authorized `Subtitle` tracks.
5. `storage_adapter` (`plugins/storage/<id>/`) — Persists cache and download metadata.
6. `playback_adapter` (`plugins/playback/<id>/`) — Maps `PlaybackRequest` to a target player engine.

## 2. Capability-Based Permission Model
Plugins must declare minimal permissions from:
- `network:approved_domains`
- `storage:plugin_cache`
- `catalog:read`
- `metadata:read`
- `playback:request`
- `download:request`

## 3. Lifecycle
`unloaded -> registered -> initialized -> active -> (suspended | failed) -> disposed`
- `onRegister(context)` -> validates `plugin.json`, permissions, and `media-spec` compatibility.
- `onInitialize(config)` -> validates all `configuration_files` and domain allowlists.
- `onHealthCheck()` -> reports `ProviderHealth` status.
- `onDispose()` -> releases resources cleanly.

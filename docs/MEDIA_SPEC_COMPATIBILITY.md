# `media-spec` v1.0.0 Compatibility Mapping

Every `media-sdk` contract maps directly to a normative schema in [`media-spec` v1.0.0](https://github.com/TheDesiTadka/media-spec/tree/v1.0.0/schemas/v1.0.0):

| `media-sdk` Contract | `media-spec` v1.0.0 Schema | Alignment Notes |
| :--- | :--- | :--- |
| `MediaItem`, `Category`, `CatalogPage` | `metadata/media-item.schema.json`, `catalog/category.schema.json`, `catalog/catalog-page.schema.json` | 1:1 field & enum alignment (`video`, `live_stream`, `audio`, `podcast`, `category_ref`) |
| `SearchRequest`, `SearchResponse` | `catalog/search-request.schema.json`, `catalog/search-response.schema.json` | Progressive parallel search events (`provider_result`, `provider_error`, `progress`, `completed`) |
| `MediaSource`, `SubtitleDescriptor`, `DrmDeclaration` | `source/media-source.schema.json`, `source/subtitle.schema.json`, `source/audio-track.schema.json` | 6 formats (`hls`, `dash`, `progressive_mp4`, `webm`, `audio`, `embedded_web`) + DRM declaration |
| `PlaybackRequest`, `ClientPlaybackCapabilities` | `playback/playback-request.schema.json` | Capability negotiation without DRM bypass |
| `DownloadMetadata` | `download/download-metadata.schema.json` | 8 states + `sanitized_filename` |
| `ConfigurationManifest`, `ProviderManifest` | `provider/configuration-manifest.schema.json`, `provider/provider-manifest.schema.json` | Anti-rollback `config_version`, `expires_at`, `signature` |
| `ProviderHealth` | `provider/provider-health.schema.json` | 7 statuses (`enabled`, `disabled`, `degraded`, `unavailable`, `config_error`, `network_error`, `parser_error`) |
| `SdkError`, `SdkErrorCode` | `errors/error-object.schema.json` | Exact 12 error codes (`NETWORK_ERROR` .. `VALIDATION_ERROR`) |
| `PluginManifest` | Extends `plugin/plugin-descriptor.schema.json` | Adds SDK `entrypoint`, `configuration_files`, `dependencies`, `supported_platforms` |

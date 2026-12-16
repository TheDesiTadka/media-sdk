# Language-Independent Core Contracts (`core/`)

All SDK implementations (`sdk/dart/`, and reference contracts in `sdk/kotlin/`, `sdk/typescript/`, `sdk/python/`) implement these core contracts aligned with `media-spec` v1.0.0:

1. **Contracts & Error Model**: `SdkResult<T>` (`Success` / `Failure(ErrorObject)`), `CancellationToken`, `ClientCapabilities`.
2. **Manifest & Configuration**: `ConfigurationManifestLoader`, `Ed25519Verifier`, `VersionComparator` (anti-rollback), `ManifestExpiryGuard`.
3. **Plugin & Registry Lifecycle**: `PluginRegistry`, `PluginLoader`, `PluginPermissionGuard`, `PluginLifecycleState`.
4. **Provider & Catalog**: `MediaProvider`, `ProviderHealthMonitor`, `Category`, `CatalogPage`, `PaginationState`.
5. **Search & Metadata**: `SearchOrchestrator` (concurrent fan-out + progressive stream), `MetadataEnricher`.
6. **Source, Playback, Subtitles & Downloads**: `SourceResolver`, `PlaybackNegotiator` (`Media3`, `video_player`, `html5_mse`, `desktop_mpv`), `SubtitleTrack`, `DownloadManager`.
7. **Cache & Security**: `CacheStore` (TTL-aware), `UrlSecurityValidator` (HTTPS + IPv4/IPv6 SSRF + redirect re-validation), `FileNameSanitizer`.

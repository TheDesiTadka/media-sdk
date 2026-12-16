# SDK Integration Guide

1. Inject `CacheStore`, `SdkHttpClient`, `SignatureVerifier`, and `PlaybackAdapter` into `UniversalMediaClient`.
2. Load and validate `ConfigurationManifest` (enforcing signature, `config_version`, `expires_at`, and SSRF).
3. Register plugins in `PluginRegistry` using `LifecycleManager` and `DependencyGraph` (topological order, cycle-free).
4. Execute `ProviderEngine.searchParallel()` with `CancellationToken`, resolve sources via `SourceResolverEngine`, select subtitles via `SubtitleManager`, negotiate playback via `PlaybackNegotiator`, and enqueue authorized downloads via `DownloadManager`.

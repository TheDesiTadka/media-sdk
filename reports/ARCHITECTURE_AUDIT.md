# Architecture Audit — `media-sdk`

- **Layers:** Application UI -> Language SDK Facade (`UniversalMediaClient`) -> Core Engine (`PluginManager`, `ProviderEngine`, `SearchOrchestrator`, `SourceResolverEngine`, `PlaybackNegotiator`, `MetadataEnricher`, `SubtitleManager`, `DownloadManager`, `DomainFallbackManager`, `RetryPolicy`) -> Declarative Plugins (`plugins/`) -> Normative `media-spec` v1.0.0.
- **Pure-Dart Isolation:** `sdk/dart/lib/` has `0` `package:flutter/` imports (verified by Python unit tests).
- **Domain Exclusions:** `Series`, `Season`, `Episode` remain explicitly excluded.

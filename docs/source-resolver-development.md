# Source Resolver Development Guide

Implement `SourceResolver` (`sdk/dart/lib/src/contracts/source_resolver.dart`) scoped strictly to `supported_domains` in `resolver.json`. Return normalized `MediaSource` descriptors (`hls`, `dash`, `progressive_mp4`, `webm`, `audio`, `embedded_web`) with `headers_required`, `subtitles`, and optional `drm` declarations. Never implement DRM bypass or anti-bot circumvention.

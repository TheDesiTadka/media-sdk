# Universal Media SDK (`media-sdk`)

**Version:** `0.1.0` | **Spec Compatibility:** [`media-spec` v1.0.0](https://github.com/TheDesiTadka/media-spec)

`media-sdk` is a modular, cross-platform **Universal Media SDK & Plugin Ecosystem** built strictly on top of the **Universal Media Specification (`media-spec` v1.0.0)**.

## Architecture Highlights

- **Core Engine & Contracts (`core/`, `specification/`)**: Language-neutral interfaces for provider orchestration, source resolution, capability negotiation, progressive search, security guardrails, caching, and plugin lifecycle.
- **Declarative Modular Plugin System (`plugins/`)**: Every provider, source resolver, metadata provider, subtitle provider, and storage adapter lives in its own versioned, independently validated directory with `plugin.json`, `config/`, `fixtures/`, and `tests/`.
- **Working Dart Core SDK (`sdk/dart/`)**: Pure Dart package (`universal_media_sdk`) with zero Flutter UI dependencies, implementing manifest loading, SSRF/HTTPS security, plugin registry, progressive search, playback negotiation, downloads, and error handling.
- **Language-Neutral Interop (`sdk/kotlin/`, `sdk/typescript/`, `sdk/python/`)**: Reference contracts and TypeScript/Node.js conformance consumer (unimplemented full SDKs are explicitly marked as planned/reference-only).

## Quick Validation

```bash
python tools/validate_plugins.py
python tools/validate_registry.py
python tools/validate_configs.py
python -m unittest discover -s tests -v
node tests/interoperability/ts_conformance.ts
```

## Non-Goals & Security Boundary

`media-sdk` supports **only** lawful, authorized media integrations. It explicitly prohibits Cloudflare/anti-bot bypass, CAPTCHA solving, proxy-based access-control evasion, DRM circumvention, and arbitrary code execution in JSON configs.

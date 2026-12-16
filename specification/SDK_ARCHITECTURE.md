# SDK Architecture (`media-sdk`)

## 1. Layered Design

`media-sdk` strictly separates contracts, core orchestration, plugins, playback adapters, and UI:

```text
+------------------------------------------------------------------+
| Application UI (Flutter / Android / Web / Desktop / CLI)         |
+------------------------------------------------------------------+
| Language SDK Facade (sdk/dart/, reference sdk/{kotlin,ts,py}/)   |
+------------------------------------------------------------------+
| Core Engine (Manifest, Registry, ProviderEngine, SourceResolver, |
|              Search, PlaybackNegotiator, DownloadMgr, Security)  |
+------------------------------------------------------------------+
| Declarative Plugins (plugins/providers/, source-resolvers/, ...) |
+------------------------------------------------------------------+
| Normative Contracts (media-spec v1.0.0)                          |
+------------------------------------------------------------------+
```

## 2. Core Principles
- **Zero Core Modification for New Plugins**: Adding a provider or source resolver requires only registering a valid plugin directory and entry in `plugins/registry.json` (or registering at runtime via `PluginManager.register()`).
- **Dependency Injection**: HTTP clients, caches, clocks, and playback adapters are injected into the SDK client rather than relying on global singletons.
- **UI Decoupling**: `sdk/dart/` contains pure Dart only (`dart:async`, `dart:convert`, `dart:io` optional) with zero Flutter imports.

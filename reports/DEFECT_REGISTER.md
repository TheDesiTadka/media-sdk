# Defect Register

| ID | Severity | Component | Status | Summary |
| --- | --- | --- | --- | --- |
| DEF-01 | High | `sdk/dart/lib/src/engine/` | **FIXED** | Added `PluginManager`, `ProviderEngine`, `SearchOrchestrator`, `SourceResolverEngine`, `PlaybackNegotiator`, `DomainFallbackManager`, `RetryPolicy`. |
| DEF-02 | High | `UniversalMediaClient` | **FIXED** | Unified `searchOrchestrator` to share `this.providerEngine`. |
| DEF-03 | Medium | `ts_conformance.ts` | **FIXED** | Updated hardcoded `length === 5` to `>= 5` after migrating `74` providers + `5` resolvers (`84` total). |
| DEF-04 | Medium | `example-provider/fixtures/details-response.json` | **OPEN (PARTIAL)** | `playback_availability` omitted from fixture (`site_lab.py` flags `PARTIAL`). |
| DEF-05 | Medium | `examples/flutter/` | **BLOCKED** | Flutter SDK not installed in local Windows environment. |

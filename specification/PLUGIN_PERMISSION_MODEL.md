# Plugin Permission Model (`media-sdk`)

## 1. Capability-Based Permissions
Every plugin MUST declare the minimal subset of permissions required:

| Permission | Scope & Enforcement |
| :--- | :--- |
| `network:approved_domains` | HTTP requests permitted ONLY to domains explicitly listed in `allowed_domains` / `supported_domains` (HTTPS + SSRF verified). |
| `storage:plugin_cache` | Read/write access restricted to the plugin's sandboxed cache namespace. |
| `catalog:read` | Permitted to read/emit catalog pages and category lists. |
| `metadata:read` | Permitted to read/enrich `MediaItem` metadata. |
| `playback:request` | Permitted to emit `MediaSource` descriptors for playback negotiation. |
| `download:request` | Permitted to request authorized offline downloads (subject to `download_availability == "authorized"`). |

## 2. Fail-Closed Enforcement
`PluginPermissionGuard` rejects any plugin declaring unknown permissions and blocks any runtime operation whose required permission is absent from `manifest.permissions`.

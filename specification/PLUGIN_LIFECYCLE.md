# Plugin Lifecycle Specification (`media-sdk`)

## 1. Authoritative States
`unloaded` -> `registered` -> `initialized` -> `active` -> (`suspended` | `failed`) -> `disposed`

## 2. Legal & Illegal Transitions

| From State | Allowed Next States | Forbidden Transitions |
| :--- | :--- | :--- |
| `unloaded` | `registered`, `failed` | `initialized`, `active`, `suspended` |
| `registered` | `initialized`, `failed`, `disposed` | `active`, `suspended`, `unloaded` |
| `initialized` | `active`, `failed`, `disposed` | `unloaded`, `registered` |
| `active` | `suspended`, `failed`, `disposed` | `unloaded`, `registered` |
| `suspended` | `active`, `failed`, `disposed` | `unloaded`, `registered` |
| `failed` | `disposed` | `active`, `initialized`, `suspended` |
| `disposed` | *(terminal)* | Any transition out of `disposed` |

## 3. Phase Gates
- **Registration**: Validates plugin identity, `plugin-manifest.schema.json`, `sdk_compatibility`, `spec_compatibility`, `permissions`, `dependencies` (including cycle detection), and `integrity.sha256`.
- **Initialization**: Validates every file in `configuration_files` against its JSON Schema and checks domain allowlists.
- **Disposal**: Releases owned resources (HTTP clients, caches, streams) and transitions to terminal `disposed`.

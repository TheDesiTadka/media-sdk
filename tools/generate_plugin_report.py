#!/usr/bin/env python3
"""Generate a deterministic JSON/text summary report of all registered plugins."""

import json
from pathlib import Path


SDK_ROOT = Path(__file__).resolve().parent.parent
PLUGINS_ROOT = SDK_ROOT / "plugins"


def main() -> int:
    registry = json.loads((PLUGINS_ROOT / "registry.json").read_text(encoding="utf-8"))
    print(f"Registry Revision: {registry['revision']} | Plugins: {len(registry['plugins'])}")
    for entry in registry["plugins"]:
        mpath = PLUGINS_ROOT / entry["manifest_path"]
        manifest = json.loads(mpath.read_text(encoding="utf-8"))
        print(
            f" - {manifest['id']} ({manifest['type']} v{manifest['version']}, "
            f"status={manifest['status']}, perms={manifest['permissions']})"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

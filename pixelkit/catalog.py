"""Asset manifests. Every art script calls write_manifest() so the game and the
encyclopedia (py catalog.py -> docs/ENCYCLOPEDIA.md) always see the same data.

Entry fields (common): name, category, desc, file (res:// relative to game/),
plus any kind-specific fields (w, h, sway, glow, spawns, frames...)."""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAME = os.path.join(ROOT, "game")


def write_manifest(rel_path, entries):
    """rel_path relative to game/, e.g. 'assets/decor/decor.json'."""
    p = os.path.join(GAME, rel_path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w") as f:
        json.dump(entries, f, indent=1)

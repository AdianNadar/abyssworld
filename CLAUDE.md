# Abyssal

Terraria-style underwater game (Godot 4.6.3) with a Python pixel-art pipeline.

- `pixelkit/` — art library (palette ramps, canvas, shading, glow, tiles, decor, rigs).
- `art/<kind>/*.py` — asset scripts. `py draw.py art/<kind>/<script>.py` renders review sheets to `art/out/` and exports PNGs + JSON manifests into `game/assets/`.
- `game/` — Godot project (`scenes/`, `scripts/`, `shaders/`, `assets/`).
- `docs/ENCYCLOPEDIA.md` — generated catalogue of every asset and world system.

## Rules
- After adding or changing any asset, run its art script, then `py catalog.py` so the encyclopedia stays current. New world systems go in `SYSTEMS` in `catalog.py`.
- Every manifest entry needs a `desc`.
- Art scale: 8×8 px blocks, 320×180 viewport, player 32×32 frames. Terrain is blue/dark; reef life is vibrant and often glows.
- Python is `py` (not `python`). Godot console exe: `C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe`.
- After exporting new PNGs, run `godot --headless --import --path game` before running the game from the CLI.
- Smoke test: `godot --path game -- --shot=<prefix> [--biome=reef|kelp|rocky|arctic]` swims around and saves `<prefix>_0..4.png` (the last one is a zoomed-out overview).

## Game structure
- Main scene `game.tscn`: world (`main.tscn`) in a 320x180 SubViewport shown at 2x, HUD (`scripts/ui/`) at 640x360 above it. Autoload `Game` (`scripts/game_state.gd`) holds items, recipes, creatures, inventory, equipment, stats and life.
- Data comes from manifests: `assets/items/items.json` + `recipes.json` (art/items/items.py), `assets/creatures/creatures.json` (art/creatures/fish.py, which also holds combat stats and drop tables). `world.gd` `enum Mat` must match MATERIALS in `art/tiles/sunken_terrain.py`.
- Controls: WASD swim, Space/Shift dash, LMB use the selected item (mine toward cursor/place/thrust; clicking any inventory slot selects it), RMB dig walls or toggle doors, 1-0/wheel hotbar, I/Tab/E inventory+crafting+equipment, M map, R new world, F1/F2/F3/F4 load the Beginner Reef / Kelp Forest / Rocky Reef / Arctic Waters test worlds, K debug damage, Esc closes panels (quits when none are open).
- The smoke test also mines, spawns a spikefin and thrusts at it, and opens the inventory (shot 2) and map (shot 3).
- Biomes: `BIOMES` in world.gd (tint, ocean, rays, parallax, spawns); each biome has its own generator and is tested alone before meshing. Fauna (art/creatures/fauna.py → fauna.json) uses the `ai` field (and `temper` for crabs) for special behaviours in creature.gd; urchins use urchin.gd. Arctic creatures (art/creatures/arctic.py → arctic.json) use swimmer.gd (ai flock/stalker/charger/pod: nose-first swimming with a `climb` pitch limit, committed quick-flip turns via `behind`/`flip_cd`, unwedging; walrus `calves`), jellyfish.gd (Verlet tentacles) and sea_spider.gd (IK legs, `scale` for young); `spawn_creature` in world.gd picks the script.
- Cold: a biome's `cold` sets `Game.cold_exposure`; `Game.cold` slows the player (never damages) and shows only as a HUD debuff icon. Tuning in `COLD` in game_state.gd; the `warmth` stat is the hook for future warm gear.
- UI text uses `Game.font` (art/ui/font.py BMFont): sizes 8 or 16 only, so it stays pixel-crisp.

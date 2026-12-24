"""Build the Abyssal O-Fish-ial Wiki's data: wiki/data/wiki.js (+ wiki.json) and wiki/img/.

Everything the wiki shows comes from files, so it stays in step with the game:
  * game/assets/**/*.json   every manifest the art scripts write (items, recipes, creatures,
                            tiles, decor, characters, backgrounds, fx, ui icons)
  * game/data/spawns.txt    the spawn director's zone tables
  * game/scripts/game_state.gd   BUFFS (status effects), CREATURE_KG (weights), NOT_FISH
  * game/scripts/world.gd   BIOMES (titles)
  * catalog.py SYSTEMS      the hand-written world-system notes
  * wiki/content.json       hand-written guide text (home, controls, biomes, bosses, tips)

    py wiki/build.py        (catalog.py also runs it, so `py catalog.py` refreshes the wiki)

Open wiki/index.html in a browser (works straight from disk, no server needed).
"""
import glob
import json
import os
import re
import shutil
import sys
from datetime import date

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
GAME = os.path.join(ROOT, "game")
IMG = os.path.join(HERE, "img")
DATA = os.path.join(HERE, "data")
sys.path.insert(0, ROOT)

AUTO_GUTS_SKIP_AI = ["crawler", "drift", "urchin", "traverse"]   # game_state.gd _is_fish


def _read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def _const_block(src, name):
    """The text of `const NAME := { ... }` / `[ ... ]` in a GDScript file (brace-matched)."""
    i = src.index(f"const {name}")
    j = min(k for k in (src.find("{", i), src.find("[", i)) if k >= 0)
    depth, k = 0, j
    while True:
        ch = src[k]
        if ch in "{[":
            depth += 1
        elif ch in "}]":
            depth -= 1
            if depth == 0:
                return src[j:k + 1]
        k += 1


def game_tables():
    gs = _read(os.path.join(GAME, "scripts", "game_state.gd"))
    buffs = {}
    for m in re.finditer(r'"(\w+)":\s*\{"name":\s*"([^"]*)",\s*"good":\s*(true|false),\s*"desc":\s*"([^"]*)"(?:,\s*"dps":\s*([\d.]+))?',
                         _const_block(gs, "BUFFS")):
        buffs[m.group(1)] = {"id": m.group(1), "name": m.group(2), "good": m.group(3) == "true", "desc": m.group(4),
                             "dps": float(m.group(5)) if m.group(5) else None}
    kg = {m.group(1): float(m.group(2)) for m in re.finditer(r'"(\w+)":\s*([\d.]+)', _const_block(gs, "CREATURE_KG"))}
    not_fish = re.findall(r'"(\w+)"', _const_block(gs, "NOT_FISH"))
    wd = _read(os.path.join(GAME, "scripts", "world.gd"))
    biomes = {m.group(1): m.group(2) for m in re.finditer(r'"(\w+)":\s*\{"title":\s*"([^"]+)"', _const_block(wd, "BIOMES"))}
    return buffs, kg, not_fish, biomes


def spawn_tables():
    """game/data/spawns.txt -> {"settings": {k: v}, "zones": {zone: [rows]}}"""
    settings, zones, zone = {}, {}, None
    for raw in _read(os.path.join(GAME, "data", "spawns.txt")).splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        if line.startswith("[") and line.endswith("]"):
            zone = line[1:-1]
            if zone != "settings":
                zones[zone] = []
            continue
        parts = line.split()
        if zone == "settings" and len(parts) >= 2:
            settings[parts[0]] = parts[1]
        elif zone and len(parts) >= 6:
            zones[zone].append({"name": parts[0], "max": int(parts[1]), "habitat": parts[2], "chance": float(parts[3]),
                                "points": int(parts[4]), "class": parts[5],
                                "when": parts[6] if len(parts) >= 7 and parts[6] in ("day", "night") else "any",
                                "after": parts[7] if len(parts) >= 8 else ""})      # e.g. goliath: only once it is beaten
    return {"settings": settings, "zones": zones}


_copied = set()


def img(rel, frames=1):
    """Copy game/<rel> into wiki/img/<rel minus assets/> and describe it for the page."""
    if not rel:
        return None
    src = os.path.join(GAME, rel)
    if not os.path.exists(src):
        return None
    out_rel = rel[len("assets/"):] if rel.startswith("assets/") else rel
    dst = os.path.join(IMG, out_rel)
    if dst not in _copied:
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        if not os.path.exists(dst) or os.path.getmtime(dst) < os.path.getmtime(src) or os.path.getsize(dst) != os.path.getsize(src):
            shutil.copy2(src, dst)
        _copied.add(dst)
    w, h = Image.open(src).size
    frames = max(1, int(frames or 1))
    out = {"src": "img/" + out_rel, "w": w, "h": h, "frames": frames, "fw": w // frames}
    glow = src.replace(".png", "_glow.png")
    if os.path.exists(glow):
        out["glow"] = img(rel.replace(".png", "_glow.png"), frames)["src"]
    return out


def _gd_list(src, name):
    """A GDScript const list/dict of literals -> Python (strings, numbers, nested lists)."""
    txt = _const_block(src, name).replace("\n", " ").replace("\t", " ")
    return json.loads(txt)


def _pick2(entries):
    """entries [(id, weight)]: chance each id is among 2 different weighted draws."""
    out = {}
    tot = sum(w for _, w in entries)
    for i, (a, wa) in enumerate(entries):
        p = wa / tot
        for j, (b, wb) in enumerate(entries):
            if j != i:
                p += (wb / tot) * (wa / (tot - wb))
        out[a] = p
    return out


def loot_tables():
    """Chest loot straight from world.gd fill_loot's tables (the chest revamp), with the chance each
    chest holds an item, per biome and chest kind (surface / underground / gold)."""
    wd = _read(os.path.join(GAME, "scripts", "world.gd"))
    T = {k: _gd_list(wd, k) for k in ["SURFACE_LOOT", "UNDER_LOOT", "BIOME_ITEM", "GOLD_BIOME", "GOLD_EXCL", "POTION_LOOT",
                                      "AMMO_LOOT", "FILL_LOOT", "GROUND", "CHEST_OF"]}
    gold_k = float(re.search(r"const GOLD_CHEST_K := ([\d.]+)", wd).group(1))
    keep = re.search(r"const SURFACE_KEEP := Vector2i\((\d+), (\d+)\)", wd)
    per_chunk = f"{keep.group(1)}-{keep.group(2)}" if keep else "1-2"

    def row(i, p, lo=1, hi=1):
        return {"id": i, "pct": round(100 * p, 1), "lo": lo, "hi": hi}

    def one_of(table, share=1.0):
        tot = sum(w for _, w in table)
        return [row(i, share * w / tot) for i, w in table]

    def juice(b, p, lo, hi):
        sk = 0.3 if b == "dark" else 0.15
        return [row("fish_juice", p * (1 - sk), lo, hi), row("super_fish_juice", p * sk, lo, hi)]

    def potions(b, p, lo, hi):
        a = 0.5 if b == "arctic" else 0.0
        rows = one_of(T["POTION_LOOT"], p * (1 - a))
        for r in rows:
            r["lo"], r["hi"] = lo, hi
        if a:
            for r in rows:
                if r["id"] == "anti_icing_juice":
                    r["pct"] = round(r["pct"] + 100 * p * a, 1)
        return rows

    def merge(rows):
        out = {}
        for r in rows:
            if r["id"] in out:
                out[r["id"]]["pct"] = round(min(100.0, out[r["id"]]["pct"] + r["pct"]), 1)
            else:
                out[r["id"]] = dict(r)
        return list(out.values())

    def common(b):
        fill = [row(e[0], 1 / len(T["FILL_LOOT"]), e[1], e[2]) for e in T["FILL_LOOT"]]
        return [{"name": "Filler", "rule": "1 of these", "rows": fill},
                {"name": "Ground", "rule": "always", "rows": [row(T["GROUND"].get(b, "sand"), 1.0, 20, 40)]}]

    def surface(b):
        extra = juice(b, 0.5, 1, 2) + ([row("anti_icing_juice", 0.5, 1, 2)] if b == "arctic" else [])
        return [{"name": "Accessory", "rule": "1 of these", "rows": one_of(T["SURFACE_LOOT"])},
                {"name": "Supplies", "rule": "always", "rows": [row("glow_patch", 1.0, 4, 8), row("iron_bar", 1.0, 2, 5)]},
                {"name": "Extras", "rule": "each rolled", "rows": extra}] + common(b)

    def under(b, gold):
        bi = T["BIOME_ITEM"].get(b, [])
        gk = 2 if gold else 1
        tiers = []
        if gold:
            tiers.append({"name": "Gold prize", "rule": "1 of these", "rows": one_of(T["GOLD_EXCL"])})
            tiers.append({"name": "Accessory", "rule": "1 of these", "rows": one_of(T["UNDER_LOOT"])})
            if bi:
                tiers.append({"name": "Biome item", "rule": "1 of these", "rows": one_of(bi)})
            if b in T["GOLD_BIOME"]:
                tiers.append({"name": "Gold chest special", "rule": "always", "rows": one_of(T["GOLD_BIOME"][b])})
        else:
            rows = (one_of(bi, 0.3) if bi else []) + one_of(T["UNDER_LOOT"], 0.7 if bi else 1.0)
            tiers.append({"name": "Main prize", "rule": "1 of these", "rows": rows})
        light = "sticky_biog_ball" if b in ("wrecks", "dark") else "biog_ball"
        sup = [row(light, 1.0, 3 * gk, 6 * gk)]
        am = T["AMMO_LOOT"].get(b, T["AMMO_LOOT"]["other"])
        sup.append(row(am[0], 1.0, am[1] * gk, am[2] * gk))
        if gold:
            drinks = potions(b, 1.0, 1, 2) + juice(b, 1.0, 2, 4) + [row("super_fish_juice", 1.0, 1, 1)]
            drink_rule = "5 potions + juice"
        else:
            drinks = juice(b, 0.5, 1, 3) + potions(b, 0.5, 1, 3)
            drink_rule = "juice or a potion"
        if b == "dark":
            metal = [row("julium_bar", 1.0, 4, 6), row("gold_bar", 1.0, 4, 8), row("throwing_dynamite", 1.0, 3, 6)] if gold else \
                [row("julium_bar", 0.4, 2, 3), row("gold_bar", 0.5, 1, 3), row("throwing_dynamite", 1.0, 1, 3)]
        elif gold:
            metal = [row("gold_bar", 1.0, 4, 8), row("iron_bar", 1.0, 6, 12), row("throwing_dynamite", 1.0, 3, 6)]
        else:
            metal = [row("iron_bar", 1.0, 2, 6), row("throwing_dynamite", 0.5, 1, 3)]
        if b == "wrecks":
            metal += [row("ghost_pearl_fragment", 1.0), row("fish_soul", 1.0, 2, 4)]
        tiers += [{"name": "Supplies", "rule": "always", "rows": sup},
                  {"name": "Drinks", "rule": drink_rule, "rows": merge(drinks)},
                  {"name": "Bars & blasting", "rule": "each rolled", "rows": metal}]
        return tiers + common(b)

    out = {}
    for b in ["reef", "kelp", "rocky", "arctic", "wrecks", "dark"]:
        box = T["CHEST_OF"].get(b, "wood_chest")
        kinds = []
        if b not in ("wrecks", "dark"):
            kinds.append({"kind": "Surface chests", "chest": "wood_chest",
                          "where": f"{per_chunk} on the open seabed of the biome, at least 50 tiles apart.", "tiers": surface(b)})
        where = {"wrecks": "Inside sunken ships (on the seabed and in the caverns below) and the underground structures.",
                 "dark": "In the Dark Caverns' structures (crystal grottos, lantern halls)."}.get(
            b, "In the underground structures" + (" and loose in the tunnels" if b == "rocky" else "") + ".")
        kinds.append({"kind": "Underground chests", "chest": box, "where": where, "tiers": under(b, False)})
        kinds.append({"kind": "Gold chests", "chest": "gold_chest",
                      "where": f"{int(gold_k * 100)}% of underground chests" + (" (never in ships on the seabed)" if b == "wrecks" else "") + ".",
                      "tiers": under(b, True)})
        out[b] = kinds
    return out


def main():
    buffs, kg, not_fish, biome_titles = game_tables()
    spawns = spawn_tables()
    content = json.loads(_read(os.path.join(HERE, "content.json")))
    import catalog                                            # SYSTEMS (hand-written world notes)

    manifests = {}
    for p in glob.glob(os.path.join(GAME, "assets", "**", "*.json"), recursive=True):
        try:
            rows = json.loads(_read(p))
        except Exception:
            continue
        if isinstance(rows, list):
            manifests[os.path.relpath(p, GAME).replace("\\", "/")] = rows

    def cat(c):
        return [dict(e, _manifest=m) for m, rows in manifests.items() for e in rows
                if isinstance(e, dict) and e.get("category") == c]

    # ---------------------------------------------------------------- items + recipes
    items = {}
    for e in cat("item"):
        it = {k: v for k, v in e.items() if not k.startswith("_") and k not in ("category", "file", "icon", "name_id")}
        it["id"] = e["name"]
        it["name"] = e.get("display", e["name"])
        it["img"] = img(e.get("icon") or e.get("file"))
        if e.get("held"):
            it["held_img"] = img(e["held"])
        if e.get("sprite_open"):
            it["open_img"] = img(e["sprite_open"])
        it.update(recipes=[], used_in=[], dropped_by=[])
        items[it["id"]] = it
    recipes = []
    for r in cat("recipe"):
        rec = {"output": r["output"], "count": r["count"], "inputs": r["inputs"], "station": r.get("station", "")}
        recipes.append(rec)
        if rec["output"] in items:
            items[rec["output"]]["recipes"].append(len(recipes) - 1)
        for i, _n in rec["inputs"]:
            if i in items and len(recipes) - 1 not in items[i]["used_in"]:
                items[i]["used_in"].append(len(recipes) - 1)
    stations = sorted({r["station"] for r in recipes})

    # ---------------------------------------------------------------- creatures
    creatures = {}
    for e in cat("creature"):
        c = {k: v for k, v in e.items() if not k.startswith("_") and k not in ("category", "file")}
        c["id"] = e["name"]
        c["img"] = img(e["file"], e.get("frames", 1))
        if e.get("sheet"):
            c["sheet_imgs"] = [img(f"{e['sheet']}{col}.png", e.get("sheet_frames", 1)) for col in e.get("colours", [])]
            c["sheet_imgs"] = [s for s in c["sheet_imgs"] if s]
        c["kg"] = kg.get(e["name"], kg.get(e.get("group", ""), 1.0))
        fish = e["name"] not in not_fish and e.get("ai", "") not in AUTO_GUTS_SKIP_AI
        c["fish"] = fish
        drops = [list(d) for d in e.get("drops", [])]           # the same automatic extras the game adds
        for d in e.get("chance_drops", []):                     # big bosses: [id, chance, n] rolled on their own
            drops.append([d[0], float(d[1]), int(d[2]), int(d[2]), "bonus"])
        if fish and not e.get("only_drops"):
            drops.append(["fish_guts", 1.0, 1, 1])
        if c["img"] and c["img"].get("glow") and not e.get("only_drops"):
            drops.append(["biog", 1.0, 1, 2])
        c["drops_all"] = drops
        if e["name"].startswith("rock_crab"):
            c["bestiary"] = "rock_crab"
        elif e["name"].startswith("fish_"):
            c["bestiary"] = "reef_fish"
        else:
            c["bestiary"] = e.get("group") or e["name"]
        creatures[c["id"]] = c
        for d in drops:
            if d[0] in items:
                items[d[0]]["dropped_by"].append({"creature": c["id"], "chance": d[1], "min": d[2], "max": d[3],
                                                  "bonus": len(d) > 4})
        for d in e.get("drop_one", []):
            if d in items:
                items[d]["dropped_by"].append({"creature": c["id"], "chance": 1.0 / len(e["drop_one"]), "min": 1, "max": 1,
                                               "one_of": e["drop_one"]})
    groups = {}
    for c in creatures.values():
        if c.get("group"):
            groups.setdefault(c["group"], []).append(c["id"])
    for zone, rows in spawns["zones"].items():               # where each creature spawns
        for r in rows:
            members = groups.get(r["name"]) or ([r["name"]] if r["name"] in creatures else
                                                [k for k in creatures if k.startswith(r["name"] + "_")])
            for m in members:
                creatures[m].setdefault("spawns", []).append(dict(r, zone=zone))
    for c in creatures.values():                              # starter fish carry no biome tag
        if not c.get("biome"):
            c["biome"] = c["spawns"][0]["zone"].split(".")[0] if c.get("spawns") else "reef"

    # ---------------------------------------------------------------- world bits
    wd = _read(os.path.join(GAME, "scripts", "world.gd"))
    hard = json.loads(re.search(r"const HARDNESS := (\[[^\]]*\])", wd).group(1))
    tier = json.loads(re.search(r"const TIER := (\[[^\]]*\])", wd).group(1))
    hp_k = float(re.search(r"const HP_PER_HARD := ([\d.]+)", wd).group(1))
    mats = [m.lower() for m in re.findall(r"\w+", re.search(r"enum Mat \{([^}]*)\}", wd).group(1))]
    soft = [m.lower() for m in re.findall(r"Mat\.(\w+)", re.search(r"const SOFT := \[([^\]]*)\]", wd).group(1))]
    tiles = []
    for i, e in enumerate(cat("tile")):
        t = {k: v for k, v in e.items() if not k.startswith("_") and k not in ("category", "file")}
        t["img"] = img(e["file"])
        m = mats.index(e["name"]) if e["name"] in mats else i
        if m < len(hard):
            t["hp"] = int(hard[m] * hp_k)
            t["tier"] = int(tier[m])
            t["soft"] = e["name"] in soft
        tiles.append(t)
    decor = []
    for e in cat("decor"):
        d = {k: v for k, v in e.items() if not k.startswith("_") and k not in ("category", "file")}
        d["img"] = img(e["file"], e.get("frames", 1))
        decor.append(d)
    def simple(c):
        out = []
        for e in cat(c):
            d = {k: v for k, v in e.items() if not k.startswith("_") and k not in ("category", "file")}
            d["img"] = img(e["file"], e.get("frames", 1))
            d["manifest"] = e["_manifest"]
            out.append(d)
        return out
    characters, backgrounds, fx, ui = simple("character"), simple("background"), simple("fx"), simple("ui")
    for b in buffs.values():
        icon = next((u for u in ui if u["name"] in (f"buff_{b['id']}", f"debuff_{b['id']}", b["id"])), None)
        if icon:
            b["img"] = icon["img"]
            b["icon_desc"] = icon.get("desc", "")

    loot = loot_tables()
    for b, kinds in loot.items():                             # each item: the chests it can turn up in
        for k in kinds:
            for t in k["tiers"]:
                for row in t["rows"]:
                    if row["id"] in items:
                        items[row["id"]].setdefault("chests", []).append(
                            {"biome": b, "kind": k["kind"], "pct": row["pct"], "lo": row["lo"], "hi": row["hi"]})
    biomes = []
    for bid, title in biome_titles.items():
        bc = content.get("biomes", {}).get(bid, {})
        sysn = [s for s in catalog.SYSTEMS if s[0] in bc.get("systems", [])]
        biomes.append({"id": bid, "title": title, **bc,
                       "systems_text": [{"name": a, "where": b, "text": t} for a, b, t in sysn],
                       "creatures": sorted(c["id"] for c in creatures.values() if c.get("biome") == bid),
                       "loot": loot.get(bid, []),
                       "bg": [b["name"] for b in backgrounds if b["manifest"].split("/")[-1].startswith(bc.get("bg_prefix", "~"))]})
    biomes.sort(key=lambda b: content.get("biome_order", []).index(b["id"]) if b["id"] in content.get("biome_order", []) else 99)

    data = {
        "built": str(date.today()),
        "content": content,
        "items": items, "recipes": recipes, "stations": stations,
        "creatures": creatures, "biomes": biomes, "buffs": list(buffs.values()),
        "tiles": tiles, "decor": decor, "characters": characters, "backgrounds": backgrounds, "fx": fx, "ui": ui,
        "spawns": spawns,
        "systems": [{"name": a, "where": b, "text": t} for a, b, t in catalog.SYSTEMS],
    }
    os.makedirs(DATA, exist_ok=True)
    js = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    with open(os.path.join(DATA, "wiki.json"), "w", encoding="utf-8") as f:
        f.write(js)
    with open(os.path.join(DATA, "wiki.js"), "w", encoding="utf-8") as f:
        f.write("// Generated by wiki/build.py - do not edit (edit the game data or wiki/content.json, then rebuild).\n")
        f.write("window.WIKI = " + js + ";\n")
    print(f"wiki: {len(items)} items, {len(recipes)} recipes, {len(creatures)} creatures, {len(tiles)} tiles, "
          f"{len(decor)} decor, {len(buffs)} effects, {len(_copied)} images -> wiki/")


if __name__ == "__main__":
    main()

"""Arrival Reef decor pack -> game/assets/decor/*.png + decor.json manifest.

kind (where world.gd places it):
  coral      small/medium reef coral on coralstone & sand
  coral_big  multi-tile showpiece coral (rarer)
  whip       sea whips / tall swaying strands
  glow       bioluminescent accents (reef + caves)
  sand       small seabed details
  kelp       short kelp
  kelp_brown short brown kelp (a share of wild kelp, world.gd _kelp_variety)
  glow_kelp  rare glowing kelp (drops a Glowing Kelp Seed; grown from one in farm plots)
  cave       cave-floor glowing life
  brain      big brain-coral mounds (reef underground floors, now and then on the reef top)
Giant kelp is assembled in-engine from segments (assets/decor/kelp/).
"""
from pixelkit import Canvas, R, ramp
from pixelkit import decor as D
from pixelkit.catalog import write_manifest

HD_GRAIN = 0.035          # py draw.py --hd: material grain
EXPORT = {}
REVIEW = ["decor_lineup", "kelp_colours"]

C = {   # vibrant reef colours: these must pop against the blue-dark terrain
    "pink": ramp("c_pink", "#ff5c8a", dark=2, light=2),
    "orange": ramp("c_orange", "#ff9330", dark=2, light=2),
    "violet": ramp("c_violet", "#a35cf0", dark=2, light=2),
    "yellow": ramp("c_yellow", "#ffd23f", dark=2, light=2),
    "teal": ramp("c_teal", "#22d3c0", dark=2, light=2),
    "red": ramp("c_red", "#f0384c", dark=2, light=2),
    "lime": ramp("c_lime", "#a6e83a", dark=2, light=2),
    "blue": ramp("c_blue", "#3a8cff", dark=2, light=2),
}
GLOW = {"cyan": R.crystal, "magenta": R.magenta, "blue": R.shroom, "green": R.toxic}
kelp_r = ramp("kelp", "#6f9a32", dark=2, light=2)
kelp_leaf = ramp("kelp_leaf", "#93b83e", dark=2, light=2)
kelp_brown_r = ramp("kelp_brown", "#6a4a2a", dark=2, light=2)
kelp_amber = ramp("kelp_amber", "#c89040", dark=2, light=2)
glow_kelp_r = ramp("glow_kelp", "#3ae8b0", dark=2, light=2)


def _glowing(cv, k=0.75):
    """Mark every drawn pixel as glowing (world.gd lays the glow copy over the light map)."""
    for y in range(cv.h):
        for x in range(cv.w):
            c = cv.get(x, y)
            if c[3] > 0:
                cv.set(x, y, c, emit=k)
    return cv
grass_r = ramp("seagrass", "#2fa87a", dark=2, light=2)
grass2_r = ramp("seagrass2", "#62b84a", dark=2, light=2)
shell_r = ramp("shell", "#f2c6b0", dark=2, light=2)
star_r = ramp("starfish", "#ff6a32", dark=2, light=2)
cream = ramp("cream", "#e8d9b0", dark=2, light=1)
sponge = ramp("sponge", "#e0702a", dark=2, light=2)

SCALLOP = """
.abcba.
abcbcba
abcbcba
.abcba.
..aba..
"""
STAR = """
..b..
..b..
bbabb
.bab.
.b.b.
"""
SPIRAL = """
..ab.
.abcb
abcbb
.aaa.
"""

COWRIE = """
.aab.
abcba
abbca
.aaa.
"""


def shell_map(r):
    return {"a": r[1], "b": r[2], "c": r[3]}


def build():
    items = {}

    def add(name, cv, kind, desc, sway=0.0, front=False):
        items[name] = dict(cv=cv, kind=kind, desc=desc, sway=sway, front=front)

    # --- small/medium coral
    for i, (cn, big) in enumerate([("pink", 1.0), ("orange", 1.0), ("violet", 1.2),
                                   ("red", 0.8), ("yellow", 0.8), ("blue", 1.0)]):
        add(f"branch_{cn}", D.branch_coral(C[cn], 10 + i, big, glow=(cn == "blue")), "coral",
            f"Staghorn branching coral ({cn}). Common on reef tops.", 0.5)
    add("fan_violet", D.fan_coral(C["violet"], 1, 7), "coral", "Sea fan, violet lattice. Sways gently.", 0.8)
    add("fan_red", D.fan_coral(C["red"], 2, 6), "coral", "Sea fan, red.", 0.8)
    add("fan_orange", D.fan_coral(C["orange"], 3, 5), "coral", "Small sea fan, orange.", 0.8)
    add("brain_yellow", D.brain_coral(C["yellow"], 1, 9, 5), "coral", "Brain coral mound with meandering grooves.")
    add("brain_teal", D.brain_coral(C["teal"], 2, 7, 4), "coral", "Small teal brain coral.")
    add("tube_teal", D.tube_coral(C["teal"], 1, 3), "coral", "Tube coral cluster, teal.")
    add("tube_violet", D.tube_coral(C["violet"], 2, 4, glow_rmp=GLOW["magenta"]), "coral",
        "Tube coral with glowing magenta openings.")
    add("anemone_pink", D.anemone(C["pink"], 1, cream, glow=True), "coral",
        "Anemone with faintly glowing tentacle tips. Sways.", 1.0)
    add("barrel_sponge", D.barrel_sponge(sponge, 1), "coral", "Barrel sponge with dark open top.")
    add("bubble_coral", D.bubble_coral(C["lime"], 2, 7, glow=True), "coral",
        "Bubble coral: translucent glowing spheres.")
    # --- big brain coral mounds
    for i, (cn, w, h) in enumerate([("lime", 15, 8), ("pink", 18, 10), ("orange", 13, 7), ("teal", 16, 9),
                                    ("yellow", 12, 6)]):
        add(f"brain_big_{cn}", D.brain_coral(C[cn], 20 + i, w, h), "brain",
            f"Big brain coral mound ({cn}), its surface folded into maze-like grooves. Reef underground.")
    # --- big showpieces
    add("tree_pink", D.tree_coral(C["pink"], 3, 2.2, GLOW["magenta"]), "coral_big",
        "Large tree coral (pink) with glowing magenta tips. Reef landmark piece.", 0.6)
    add("tree_orange", D.tree_coral(C["orange"], 4, 1.8, GLOW["cyan"]), "coral_big",
        "Large tree coral (orange) with cyan bioluminescent tips.", 0.6)
    add("tree_violet", D.tree_coral(C["violet"], 5, 2.6, GLOW["blue"]), "coral_big",
        "Giant tree coral (violet), the tallest reef coral.", 0.5)
    add("table_teal", D.table_coral(C["teal"], 1, 3, 18), "coral_big", "Table coral: stacked teal plates.", 0.3)
    add("table_yellow", D.table_coral(C["yellow"], 2, 2, 14), "coral_big", "Table coral, yellow, two plates.", 0.3)
    add("pillar_red", D.pillar_coral(C["red"], 1, 5, GLOW["cyan"]), "coral_big",
        "Pillar coral: upright fingers, some tips glow.", 0.2)
    add("pillar_blue", D.pillar_coral(C["blue"], 2, 4, GLOW["green"]), "coral_big", "Pillar coral, blue.", 0.2)
    # --- bleached coral (The Wrecks): dull white copies of the reef coral, dead, no glow, drop nothing
    bl = ramp("c_bleached", "#c4c0b4", dark=3, light=1)
    bl2 = ramp("c_bleached2", "#b8b8b0", dark=3, light=1)
    for i, big in enumerate([1.0, 1.2, 0.8]):
        add(f"bleached_branch_{i}", D.branch_coral(bl if i % 2 == 0 else bl2, 10 + i, big), "bleached",
            "Bleached staghorn coral: dead white branches. The Wrecks seabed. Drops nothing.")
    add("bleached_fan", D.fan_coral(bl2, 1, 7), "bleached", "Bleached sea fan, a dull white lattice. Drops nothing.", 0.4)
    add("bleached_brain", D.brain_coral(bl, 1, 9, 5), "bleached", "Bleached brain coral mound. Drops nothing.")
    add("bleached_brain_s", D.brain_coral(bl2, 2, 7, 4), "bleached", "Small bleached brain coral. Drops nothing.")
    add("bleached_tube", D.tube_coral(bl, 1, 3), "bleached", "Bleached tube coral cluster. Drops nothing.")
    add("bleached_tree", D.tree_coral(bl, 3, 2.2, None, 0.0), "bleached_big",
        "Large bleached tree coral, white and lifeless. The Wrecks seabed. Drops nothing.")
    add("bleached_table", D.table_coral(bl2, 1, 3, 18), "bleached_big", "Bleached table coral: stacked white plates. Drops nothing.")
    add("bleached_pillar", D.pillar_coral(bl, 1, 5), "bleached_big", "Bleached pillar coral: pale upright fingers. Drops nothing.")
    # --- whips
    add("whip_red", D.sea_whip(C["red"], 1, 4, 24, GLOW["magenta"]), "whip", "Sea whips: tall thin strands, strong sway.", 2.2)
    add("whip_yellow", D.sea_whip(C["yellow"], 2, 5, 18), "whip", "Short yellow sea whips.", 1.8)
    # --- glow accents
    add("polyps_cyan", D.glow_polyps(GLOW["cyan"], 1, 6), "glow", "Bioluminescent polyp clump (cyan). Pulses.")
    add("polyps_magenta", D.glow_polyps(GLOW["magenta"], 2, 5), "glow", "Bioluminescent polyp clump (magenta).")
    add("polyps_green", D.glow_polyps(GLOW["green"], 3, 4), "glow", "Bioluminescent polyp clump (green).")
    # --- cave life
    add("tube_glow", D.tube_coral(C["teal"], 3, 3, glow_rmp=R.crystal), "cave", "Cave tube coral, cyan glow.")
    add("anemone_glow", D.anemone(C["violet"], 2, cream, glow=True), "cave", "Cave anemone, glowing tips.", 0.8)
    add("branch_glow", D.branch_coral(R.crystal, 7, 0.8, glow=True), "cave", "Crystal coral: pale cyan, glows.", 0.3)
    add("bubble_glow", D.bubble_coral(R.shroom, 4, 6, glow=True), "cave", "Glowing blue bubble coral (caves).")
    # --- kelp / grass / small
    for i, h in enumerate((22, 30, 18)):
        add(f"kelp_{i}", D.kelp(kelp_r, i, h, bladder=C["yellow"]), "kelp", f"Short kelp, {h}px.", 2.0)
    for i, h in enumerate((24, 32, 20)):            # world.gd _kelp_variety swaps ~30% of wild kelp to these
        add(f"kelp_brown_{i}", D.kelp(kelp_brown_r, 10 + i, h, bladder=kelp_amber), "kelp_brown",
            f"Short brown kelp, {h}px: a darker, deep-water variety. Breaks to kelp.", 2.0)
    for i, h in enumerate((22, 30, 26)):            # ... and ~3% to this rare glowing kelp
        add(f"glow_kelp_{i}", _glowing(D.kelp(glow_kelp_r, 20 + i, h, bladder=GLOW["cyan"])), "glow_kelp",
            f"Glowing kelp, {h}px: rare, lights up the dark. Breaks to kelp and always drops a Glowing Kelp Seed.", 2.0)
    for i in range(4):
        add(f"seagrass_{i}", D.seagrass(grass_r if i % 2 else grass2_r, i, 4 + i), "sand",
            "Sea grass tuft. Some drawn in front of the player.", 1.2, front=i % 2 == 0)
    add("shell_scallop", D.from_ascii(SCALLOP, shell_map(shell_r)), "sand", "Scallop shell.")
    add("starfish", D.from_ascii(STAR, {"a": star_r[3], "b": star_r[2]}), "sand", "Orange starfish.")
    add("shell_spiral", D.from_ascii(SPIRAL, shell_map(cream)), "sand", "Spiral shell.")
    add("rock_0", D.rock(R.stone, 1, 7, 4), "sand", "Small rock.")
    add("rock_1", D.rock(R.stone, 2, 5, 3), "sand", "Pebble.")

    # --- Rocky Reef floor debris + algae
    rock_cols = {"orange": ramp("rk_orange", "#d0783c", dark=2, light=2), "red": ramp("rk_red", "#a84832", dark=2, light=2),
                 "tan": ramp("rk_tan", "#c8a478", dark=2, light=2), "grey": ramp("rk_grey", "#7e7c82", dark=2, light=2),
                 "rust": ramp("rk_rust", "#8c4c2c", dark=2, light=2)}
    for i, (cn, rr) in enumerate(rock_cols.items()):
        add(f"stone_{cn}", D.rock(rr, 40 + i, 6 + i % 3, 3 + i % 2), "rocky_floor", f"Rocky Reef stone ({cn}).")
        add(f"chip_{cn}", D.rock(rr, 60 + i, 3, 2), "rocky_floor", f"Small stone fragment ({cn}).")
    pile = Canvas(13, 6)
    for k, (cn, x, y, w, h) in enumerate((("orange", 0, 2, 5, 3), ("grey", 4, 1, 5, 4), ("red", 8, 3, 4, 2), ("tan", 3, 4, 3, 1))):
        pile.paste(D.rock(rock_cols[cn], 80 + k, w, h), x, y - 1)
    add("pebble_pile", pile, "rocky_floor", "Mixed pebble pile: orange, grey, red and tan stones.")
    add("shell_scallop_r", D.from_ascii(SCALLOP, shell_map(ramp("shell_r2", "#e8a07a", dark=2, light=2))), "rocky_floor",
        "Peach scallop shell.")
    add("shell_spiral_r", D.from_ascii(SPIRAL, shell_map(ramp("shell_r3", "#d8c4a0", dark=2, light=2))), "rocky_floor",
        "Bleached spiral shell.")
    add("shell_cowrie", D.from_ascii(COWRIE, shell_map(ramp("cowrie", "#c88a5a", dark=2, light=2))), "rocky_floor",
        "Spotted cowrie shell.")
    algae_r = ramp("algae_muted", "#6a8a46", dark=2, light=2)
    algae2_r = ramp("algae_muted2", "#56783e", dark=2, light=2)
    for i in range(3):
        add(f"algae_tuft_{i}", D.seagrass(algae_r if i % 2 else algae2_r, 30 + i, 3 + i), "algae",
            "Muted green algae tuft growing on Rocky Reef stone.", 0.9)
    mat = Canvas(12, 3)
    for x in range(12):
        hgt = 1 + (x * 7 % 3 == 0) + (x % 5 == 2)
        for y in range(3 - hgt, 3):
            mat.set(x, y, algae_r[2 + (x + y) % 2])
    add("algae_mat", D._finish(mat, light=False, darken=2), "algae", "Low carpet of algae over a rock top.")

    # --- jagged pointed rock shards that crust sediment rock surfaces
    shard_cols = [ramp("sh_rust", "#a45a32", dark=3, light=2), ramp("sh_brown", "#7a4a2e", dark=3, light=2),
                  ramp("sh_tan", "#b88a5c", dark=3, light=2)]
    import random as _r
    for i in range(8):
        rnd = _r.Random(900 + i)
        n = rnd.choice((1, 2, 2, 3, 3, 4))
        w = 6 + n * 3
        hmax = rnd.randint(6, 13)
        cv = Canvas(w + 2, hmax + 2)
        base = hmax + 1
        xs = sorted(rnd.uniform(2, w - 1) for _ in range(n))
        for k, x in enumerate(xs):
            rr = shard_cols[rnd.randrange(3)]
            h = rnd.uniform(hmax * 0.45, hmax)
            lean = rnd.uniform(-2.5, 2.5)
            bw = rnd.uniform(1.6, 3.2)
            tip = (x + lean, base - h)
            cv.poly([(x - bw, base), tip, (x + bw, base)], rr[3])            # lit face
            cv.poly([(x + lean * 0.3, base), tip, (x + bw, base)], rr[1])    # shadow face
            cv.set(round(tip[0]), round(tip[1]), rr[4])                       # glinting point
        for x in range(1, w + 1):                                             # grit at the foot
            if cv.get(x, base)[3] or rnd.random() < 0.6:
                cv.set(x, base, shard_cols[rnd.randrange(3)][1 + (x % 2)])
        add(f"shards_{i}", D._finish(cv, light=False, darken=3), "shards",
            "Jagged pointed rock shards crusting sediment-rock surfaces (Rocky Reef).")

    manifest = []
    out = {}
    for name, it in items.items():
        cv = it["cv"]
        EXPORT[name] = f"game/assets/decor/{name}.png"
        out[name] = cv
        manifest.append({"name": name, "category": "decor", "kind": it["kind"], "desc": it["desc"],
                         "file": f"assets/decor/{name}.png", "w": int(cv.w), "h": int(cv.h),
                         "sway": it["sway"], "front": it["front"], "glow": bool((cv.emit > 0).any())})
    write_manifest("assets/decor/decor.json", manifest)

    # --- giant kelp parts in 4 colours (assembled + animated in game/scripts/giant_kelp.gd)
    KELP_COLS = {"light": ("#7cc444", "#a8de5c"), "medium": ("#4e9a30", "#78bc40"),
                 "dark": ("#2c6a2a", "#4c8c36"), "olive": ("#8c8e2c", "#b4b23e")}
    parts = {}
    for cname, (stalk, leaf) in KELP_COLS.items():
        sr = ramp(f"gk_{cname}", stalk, dark=2, light=2)
        lr = ramp(f"gk_{cname}_leaf", leaf, dark=2, light=2)
        for v in range(4):
            parts[f"{cname}_seg_{v}"] = D.kelp_segment(sr, lr, v, C["yellow"] if cname != "dark" else None)
        parts[f"{cname}_top"] = D.kelp_top(sr, lr)
        parts[f"{cname}_base"] = D.kelp_base(sr)
    for k, cv in parts.items():
        EXPORT[k] = f"game/assets/decor/kelp/{k}.png"
        out[k] = cv
    write_manifest("assets/decor/kelp/kelp.json", [{
        "name": f"giant_kelp_{c}", "category": "decor", "kind": "giant_kelp",
        "desc": f"Giant kelp ({c} green): 1-3 fronds of stacked segments on spring physics. Sways, "
                "bends away from the swimming player, shakes when hit and breaks apart after several hits, "
                "raining kelp.", "file": f"assets/decor/kelp/{c}_seg_2.png"} for c in KELP_COLS])
    lin = Canvas(4 * 4 * 13 + 8, 12)
    x = 2
    for cname in KELP_COLS:
        for v in range(4):
            lin.paste(parts[f"{cname}_seg_{v}"], x, 1)
            x += 13
    out["kelp_colours"] = lin
    bit = Canvas(3, 2)
    bit.set(0, 0, kelp_leaf[2]); bit.set(1, 0, kelp_leaf[3]); bit.set(1, 1, kelp_leaf[2]); bit.set(2, 1, kelp_r[2])
    out["kelp_bit"] = bit
    EXPORT["kelp_bit"] = "game/assets/fx/kelp_bit.png"

    # --- fx
    fx = {"bubble_s": D.bubble(1), "bubble_m": D.bubble(2)}
    for k, cv in fx.items():
        EXPORT[k] = f"game/assets/fx/{k}.png"
        out[k] = cv
    write_manifest("assets/fx/fx.json", [
        {"name": "bubble_s", "category": "fx", "desc": "Small bubble (vents, player trail).", "file": "assets/fx/bubble_s.png"},
        {"name": "bubble_m", "category": "fx", "desc": "Medium bubble (vents).", "file": "assets/fx/bubble_m.png"}])

    # review lineup
    cvs = list(items[n]["cv"] for n in items) + list(parts.values())
    W = sum(c.w + 3 for c in cvs) + 4
    Hh = max(c.h for c in cvs) + 4
    line = Canvas(W, Hh)
    line.rect(0, Hh - 3, W - 1, Hh - 1, (70, 80, 110))
    x = 2
    for c in cvs:
        line.paste(c, x, Hh - 3 - c.h)
        x += c.w + 3
    out["decor_lineup"] = line
    return out

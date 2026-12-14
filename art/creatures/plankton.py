"""Plankton and krill swarms -> game/assets/creatures/<name>.png + plankton.json.

Tiny drifting life in big swarms (game/scripts/plankton.gd, ai "swarm"): a cloud that drifts and
swirls near the surface, parts round you, bursts apart when you attack it and slowly gathers
again. Each mote is drawn pale so the game can tint it from the species' `colors`; `additive`
swarms glow. Frames: 0-1 a little pulse / kick.
  plankton_reef    big, colourful, glowing swarms over the Beginner Reef and Rocky Reef
  plankton_kelp    golden-green diatom chains in the Kelp Forest
  plankton_arctic  pale blue copepods under the Arctic ice
  plankton_wrecks  white, ghostly motes over The Wrecks
  krill            little pink shrimp swarming in the Arctic's open water
"""
from pixelkit import Canvas
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

EXPORT = {}
REVIEW = ["plankton_lineup"]
PALE = [(255, 255, 255), (220, 224, 230), (170, 176, 190)]
GUTS = [["fish_guts", 0.1, 1, 1]]


def copepod(f):
    """A teardrop body with two long antennae that kick back."""
    cv = Canvas(5, 4)
    cv.set(2, 1, PALE[0]); cv.set(3, 1, PALE[1]); cv.set(2, 2, PALE[1]); cv.set(1, 2, PALE[2])
    if f == 0:
        cv.set(4, 0, PALE[2]); cv.set(0, 0, PALE[2])
    else:
        cv.set(4, 1, PALE[2]); cv.set(0, 3, PALE[2])
    return cv


def mote(f):
    """A glowing round mote that pulses."""
    cv = Canvas(3, 3)
    cv.set(1, 1, PALE[0])
    if f == 1:
        for (x, y) in ((0, 1), (2, 1), (1, 0), (1, 2)):
            cv.set(x, y, PALE[2])
    return cv


def diatom(f):
    """A short chain of boxy diatom cells."""
    cv = Canvas(6, 3)
    for i, x in enumerate((0, 2, 4)):
        cv.set(x, 1 if (i + f) % 2 else 0, PALE[0 if i == 1 else 1])
        cv.set(x + 1, 1 if (i + f) % 2 else 0, PALE[2])
    return cv


def krill(f):
    """A tiny shrimp: curved body, a dark eye, legs flickering underneath."""
    cv = Canvas(8, 5)
    for x, y in ((1, 2), (2, 1), (3, 1), (4, 1), (5, 1), (6, 2)):
        cv.set(x, y, PALE[0])
    for x in range(2, 6):
        cv.set(x, 2, PALE[1])
    cv.set(0, 3 if f else 2, PALE[2])                       # tail flick
    cv.set(7, 1, PALE[2])                                   # antenna
    for x in (2, 4) if f == 0 else (3, 5):
        cv.set(x, 3, PALE[2])
    cv.set(6, 1, (40, 30, 40))                              # eye
    return cv


def sea_angel(f):
    """Sea angel: a tiny translucent body with a glowing orange gut and two wing lobes that
    flap (frame 0 up, frame 1 down)."""
    cv = Canvas(9, 8)
    for y in range(2, 7):                                   # the clear body
        cv.set(4, y, PALE[1])
    cv.set(4, 1, PALE[2])
    cv.set(3, 2, PALE[0]); cv.set(5, 2, PALE[0])
    cv.set(4, 4, (255, 140, 60), emit=0.6)                  # orange gut
    cv.set(4, 5, (240, 110, 50), emit=0.5)
    if f == 0:
        for x, y in ((3, 3), (2, 2), (1, 1), (5, 3), (6, 2), (7, 1), (2, 1), (6, 1)):
            cv.set(x, y, PALE[2])
    else:
        for x, y in ((3, 3), (2, 4), (1, 5), (5, 3), (6, 4), (7, 5), (2, 5), (6, 5)):
            cv.set(x, y, PALE[2])
    cv.set(4, 7, PALE[0])
    return cv


def S(desc, colors, count, span, speed, additive, band, extra=None):
    d = dict(ai="swarm", disposition="friendly", hp=1, drops=GUTS, only_drops=True, colors=colors,
             additive=additive, band=band, group="plankton",
             school={"count": count, "span": span, "speed": speed}, desc=desc)
    d.update(extra or {})
    return d


SPECIES = {
    "plankton_reef": (mote, 2, S("Reef plankton: big glittering swarms of tiny glowing motes in every colour, drifting "
                                 "and swirling near the surface. They part round you and burst apart when you strike.",
                                 ["#ff5ad2", "#5af0ff", "#ffe05a", "#7aff8a", "#b48cff", "#ff9a4a"], [45, 70],
                                 [170, 60], 10, True, "surface", {"biome": "reef"})),
    "plankton_kelp": (diatom, 2, S("Kelp plankton: drifting clouds of golden-green diatom chains catching the light "
                                   "between the kelp.", ["#d8f05a", "#f0c85a", "#9af0a0", "#c8e890"], [35, 55],
                                   [150, 60], 8, False, "surface", {"biome": "kelp"})),
    "plankton_arctic": (copepod, 2, S("Arctic plankton: pale blue copepods kicking along in loose clouds just under "
                                      "the ice.", ["#c8ecff", "#8ad8ff", "#e8f8ff", "#a0c8ff"], [35, 55], [150, 50],
                                      9, True, "under_ice", {"biome": "arctic"})),
    "plankton_wrecks": (mote, 2, S("Wreck plankton: white, ghostly motes drifting slowly over the wrecks.",
                                   ["#f4f8f4", "#dce8e4", "#c8e0dc"], [35, 55], [160, 60], 6, True, "surface",
                                   {"biome": "wrecks"})),
    "sea_angel": (sea_angel, 2, S("Sea angels: tiny see-through sea snails that flap little wing lobes, drifting in "
                                  "clusters of about 20 through the Arctic caves. Each one that bumps you bursts, stings "
                                  "for 2 damage and now and then (10%) leaves you Stung Cold: 50% slower for a second.",
                                  ["#d8f0ff", "#b8e0ff", "#e8f8ff"], [18, 22], [70, 44], 7, True, "under",
                                  {"biome": "arctic", "group": "sea_angel", "drops": [], "contact_damage": 2,
                                   "sting": "angel_sting", "sting_chance": 0.1, "sting_time": 1.0})),
    "krill": (krill, 2, S("Krill: little pink shrimp swarming through the Arctic's open water in flickering clouds "
                          "that scatter when you lunge.", ["#ff9a8a", "#ffb4a0", "#f08070"], [30, 50], [130, 60], 14,
                          False, "mid", {"biome": "arctic", "group": "krill"})),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        frames = [fn(i) for i in range(n)]
        w = max(fr.w for fr in frames)
        h = max(fr.h for fr in frames)
        cv = Canvas(w * n, h)
        for i, fr in enumerate(frames):
            cv.paste(fr, i * w, 0)
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour="swarm", **extra))
    write_manifest("assets/creatures/plankton.json", tag(entries))
    lin = Canvas(4 + sum(out[k].w + 4 for k in SPECIES), 10)
    x = 2
    for k in SPECIES:
        lin.paste(out[k], x, 2)
        x += out[k].w + 4
    out["plankton_lineup"] = lin
    return out

"""Tunnel critters -> game/assets/creatures/<name>.png + critters.json.

Sheets face right; frames side by side. Behaviour in game:
  sand_worm  sand worm  (sand_worm.gd)  lives buried in the tunnel floors of every underground,
                                        in nests of several; when you come close they burst up
                                        out of the sand, snap at you and sink back down. One hit
                                        kills one; they drop nothing.
"""
from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import finish, sheet

EXPORT = {}
REVIEW = ["critters_lineup"]


# ---------------------------------------------------------------- sand worm
WORM = ramp("sand_worm", "#d09a7a", dark=2, light=2)
WORM_RING = (122, 70, 60)
WORM_BODY = dict(body_col="#c08a6c", ring_col="#7a463c", belly_col="#e8c0a0")


def sand_worm_head(f):
    """Sand worm head (the body is drawn in game): a blunt, ringed, fleshy pink-tan head with
    no eyes; frame 1 = the mouth gapes open in a ring of tiny hooked teeth."""
    cv = Canvas(9, 7)
    cv.poly([(0, 1), (5, 0.5), (8, 2), (8, 4), (5, 5.5), (0, 5)], WORM[2])
    cv.line(0, 4, 6, 4, WORM[3])                                  # pale underside
    for x in (1, 4):                                               # body rings
        cv.line(x, 1, x, 5, WORM_RING)
    if f == 1:                                                     # mouth wide open
        cv.poly([(6, 1.5), (8.5, 0.5), (8.5, 5.5), (6, 4.5)], (70, 20, 28))
        for (x, y) in ((8, 1), (8, 5), (7, 2), (7, 4)):
            cv.set(x, y, (240, 230, 210))
    else:
        cv.set(8, 3, (90, 36, 36))
    return finish(cv)


SPECIES = {
    "sand_worm": (sand_worm_head, 2, dict(biome="reef", ai="sand_worm", disposition="hostile", hp=1, damage=5,
                  trigger=30, reach=16, rise_speed=150, sink_speed=40, up_time=1.1, attack_cooldown=2.2,
                  body_w=4, **WORM_BODY,
                  desc="Sand worm: pink, ringed worms that infest the tunnel floors of every underground in "
                       "nests of several, buried with only a little mound of sand showing. Come close and they "
                       "burst up out of the floor and snap at you (a small bite), then sink back down. One hit "
                       "kills one. They drop nothing. At night they also nest in the Rocky Reef seabed, and "
                       "there they swim right out of the stone after you, biting as they chase, before "
                       "slithering back home.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        frames = [fn(i) for i in range(n)]
        cv = sheet(frames)
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"], **extra))
    write_manifest("assets/creatures/critters.json", tag(entries))
    lin = Canvas(40, 12)
    x = 2
    for k in SPECIES:
        c = out[k]
        lin.paste(c, x, 12 - 1 - c.h)
        x += c.w + 4
    out["critters_lineup"] = lin
    return out

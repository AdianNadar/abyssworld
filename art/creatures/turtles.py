"""Sea turtles -> game/assets/creatures/<name>.png + turtles.json. Side view, facing right.

  sea_turtle          green sea turtle (id kept): a smooth olive-brown teardrop carapace of big
                      scutes, each with a sunburst of yellow-brown rays; a serrated rim of
                      marginal scutes; a pale plastron; a rounded head of dark, yellow-edged
                      scales and a big dark eye; long rowing front flippers with pale-edged scales
                      and one claw. Frames 0-5 swim, 6 in its shell (shell behaviour, as before).
  leatherback_turtle  the giant: no scutes - a ridged, leathery slate-black carapace speckled
                      white, tapering to a point behind, five keels running its length; very long
                      clawless front flippers; a spotted head with a pink crown spot and a notched
                      beak. Can't pull into a shell. Frames 0-5 swim.
  sea_turtle_baby / leatherback_baby
                      hatchlings: big heads and flippers for their size; the green baby is dark
                      brown with a pale rim, the leatherback baby black with white keel lines and
                      white-edged flippers. They swim tucked in beside an adult (creature.gd
                      `mother`, def `follow_off`); adults bring 1-2 (def `baby`, `baby_n`).
"""
import math
import random

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import finish, sheet
from art.creatures.sunfish import Sk

EXPORT = {}
REVIEW = ["turtles_lineup"]
SWIM = 6

GREEN = dict(shell="#54482a", scute="#6e5a32", ray="#9a7c46", skin="#6e7a4a", scale="#3e4628", plas="#e0d098",
             leather=False)
GREEN_BABY = dict(shell="#3a2e22", scute="#4a3a2a", ray="#6a5440", skin="#3a3630", scale="#26221e", plas="#d8d0c0",
                  leather=False, rim="#d8d4c8")
LEATHER = dict(shell="#3a4048", scute="#4a525c", ray="#e8ecf0", skin="#3e444c", scale="#22262c", plas="#d8dce0",
               leather=True)
LEATHER_BABY = dict(shell="#24282e", scute="#30363e", ray="#aab0b8", skin="#2a2e34", scale="#16181c",
                    plas="#e4e8ec", leather=True, rim="#e8ecf0")


def _blade(cv, root, ang, length, width, col, edge=None):
    """A flipper: wide at the root, a curved trailing edge, a narrow tip; ang from +x (y down)."""
    d = (math.cos(ang), math.sin(ang))
    back = (-d[1], d[0]) if d[0] <= 0 else (d[1], -d[0])          # the trailing side (away from the head)
    if back[0] > 0:
        back = (-back[0], -back[1])
    ra = (root[0] - back[0] * width * 0.3, root[1] - back[1] * width * 0.3)
    rb = (root[0] + back[0] * width * 0.7, root[1] + back[1] * width * 0.7)
    tip = (root[0] + d[0] * length, root[1] + d[1] * length)
    mid = (root[0] + d[0] * length * 0.5 + back[0] * width * 0.55, root[1] + d[1] * length * 0.5 + back[1] * width * 0.55)
    cv.poly([ra, tip, mid, rb], col)
    if edge is not None:
        cv.line(ra[0], ra[1], tip[0], tip[1], edge)
    return tip, mid


def turtle(f, S, k=1.0, baby=False, tuck=True):
    shell = ramp("t_shell" + S["shell"], S["shell"], dark=2, light=2)
    scute = ramp("t_scute" + S["scute"], S["scute"], dark=2, light=2)
    skin = ramp("t_skin" + S["skin"], S["skin"], dark=2, light=2)
    plas = ramp("t_plas" + S["plas"], S["plas"], dark=1, light=1)
    ray = S["ray"]
    ray = tuple(int(ray[i:i + 2], 16) for i in (1, 3, 5))
    scale_c = tuple(int(S["scale"][i:i + 2], 16) for i in (1, 3, 5))
    leather = S["leather"]
    L = 1.25 if leather else 1.0                         # leatherbacks: a longer shell
    hk = 1.35 if baby else 1.0                           # hatchlings: big heads...
    fk = (1.25 if baby else 1.0) * (1.45 if leather else 1.0)   # ...and big flippers (leatherbacks: huge)
    W = 66 * (1.3 if leather else 1.0)
    real = Canvas(round(W * k) + 2, round((44 if leather else 38) * k) + 2)
    cv = Sk(real, k)
    cx, cy = (36 if leather else 30), (22 if leather else 19)
    tucked = tuck and f == SWIM
    ph = (0 if tucked else f) / SWIM * math.tau
    stroke = math.sin(ph)
    sl, sh = 22 * L, (11 if leather else 10)
    fang = 2.0 + 0.75 * stroke                                       # the stroke: forward-down .. swept back
    # far flippers, behind the shell, darker
    if not tucked:
        _blade(cv, (cx + 9, cy + 2), fang - 0.35, 15 * fk, 5.5 * min(fk, 1.3), skin[1])
        cv.poly([(cx - sl * 0.72, cy + 4), (cx - sl - 1, cy + 8 + stroke * 2), (cx - sl * 0.6, cy + 7)], skin[1])
    # carapace
    if leather:                                          # a teardrop: rounded in front, a point behind
        top, bot = [], []
        for i in range(25):
            t = i / 24                                   # 0 rear point .. 1 front
            x = cx - sl - 6 + t * (sl * 2 + 4)
            hgt = sh * math.sin(min(1.0, t * 1.15) * math.pi * 0.62) ** 0.8 * (1.0 if t < 0.92 else 1 - (t - 0.92) * 4)
            top.append((x, cy - hgt))
            bot.append((x, cy + 2.5 * math.sin(t * math.pi)))
        cv.poly(top + bot[::-1], shell[2])
        for a, b in zip(bot[3:-4], bot[4:-3]):           # a thin pale belly edge
            cv.line(a[0], a[1] + 0.5, b[0], b[1] + 0.5, plas[0])
        for j, frac in enumerate((1.0, 0.55)):           # the keels: raised ridges along its length
            pts = [(x, cy - (cy - y) * frac) for (x, y) in top[2:-1]]
            for a, b in zip(pts, pts[1:]):
                cv.line(a[0], a[1] + j * 0.5, b[0], b[1] + j * 0.5, shell[3])
        rng = random.Random(7)
        for _ in range(int(22 * L)):                     # white speckles
            x, y = rng.uniform(cx - sl, cx + sl - 4), rng.uniform(cy - sh + 1, cy + 1)
            if cv.get(x, y)[3] and cv.get(x, y)[:3] in (tuple(shell[2]), tuple(shell[1])):
                cv.set(x, y, ray if rng.random() < 0.4 else shell[4])
    else:
        cv.ellipse(cx, cy, sl, sh, shell[2])
        cv.poly([(cx - sl + 2, cy + 1), (cx + sl - 2, cy + 1), (cx + sl - 4, cy + 4), (cx - sl + 4, cy + 4)], plas[1])
        cv.line(cx - sl + 2, cy + 1, cx + sl - 2, cy + 1, shell[1])
        # costal scutes (4) and vertebral scutes (3, along the crest): sunburst rays, dark seams
        rows = [((cy - 7.2), 3, 9.0, 2.0), ((cy - 2.6), 4, 10.5, 2.8)]
        for yy, n, w, hh in rows:
            for i in range(n):
                x = cx - (n - 1) * w / 2 + i * w
                cv.ellipse(x, yy, w / 2 - 0.6, hh, scute[2])
                if not baby:
                    cv.ellipse(x - 0.4, yy - 0.4, w / 2 - 2.4, max(0.7, hh - 1.4), scute[3])
                    for a in range(4):                   # the sunburst: a few faint rays
                        ang = a / 4 * math.tau + 0.8
                        cv.line(x + math.cos(ang) * 1.2, yy + math.sin(ang) * 0.6,
                                x + math.cos(ang) * (w / 2 - 1.2), yy + math.sin(ang) * (hh - 0.5), ray)
                else:
                    cv.ellipse(x - 0.5, yy - 0.5, w / 2 - 2.2, max(0.6, hh - 1.6), scute[3])
            for i in range(n + 1):                       # seams
                x = cx - n * w / 2 + i * w
                cv.line(x, yy - hh, x + (0.5 if i < n / 2 else -0.5), yy + hh, shell[0])
        for i in range(11):                              # marginal scutes: a serrated rim
            x = cx - sl + 2 + i * (sl * 2 - 4) / 10
            cv.set(x, cy + 2, shell[1])
        cv.poly([(cx - sl + 0.5, cy - 1), (cx - sl - 2, cy + 1), (cx - sl + 1, cy + 2)], shell[2])   # serrated tail end
        if baby:
            rim = tuple(int(S["rim"][i:i + 2], 16) for i in (1, 3, 5))
            for i in range(18):
                a = math.pi + i / 17 * math.pi
                cv.set(cx + math.cos(a) * (sl - 0.5), cy + math.sin(a) * (sh - 0.5), rim)
    # head + neck
    if not tucked:
        hdy = math.sin(ph * 0.5) * 0.8
        hx = cx + sl + 2 + (4 if leather else 3) * hk
        hr = (5.8 if leather else 5.4) * hk
        cv.ellipse(hx - hr * 0.9, cy + 2, 3.6 * hk, 3.4 * hk, skin[2])                   # neck
        cv.ellipse(hx, cy + 1 + hdy, hr, hr * 0.78, skin[2])                              # head
        bx = hx + hr * 0.85
        if leather:                                      # notched beak: two cusps
            cv.poly([(bx - 1, cy - 0.5 + hdy), (bx + 2, cy + 1 + hdy), (bx + 0.5, cy + 2 + hdy),
                     (bx + 1.8, cy + 3 + hdy), (bx - 1, cy + 3.6 + hdy)], skin[1])
        else:
            cv.poly([(bx - 1, cy - 0.5 + hdy), (bx + 1.8, cy + 1.6 + hdy), (bx - 1, cy + 3.4 + hdy)], skin[1])
        cv.line(bx - 3, cy + 2.4 + hdy, bx + 1, cy + 2.2 + hdy, skin[0])                 # mouth line
        if leather:                                      # spotted head, pink crown spot
            rng = random.Random(3)
            for _ in range(int(10 * hk)):
                cv.set(hx + rng.uniform(-hr * 0.8, hr * 0.6), cy + 1 + hdy + rng.uniform(-hr * 0.6, hr * 0.5), ray)
            cv.set(hx - 1, cy - hr * 0.62 + 1 + hdy, (236, 150, 170))
            cv.set(hx, cy - hr * 0.62 + 1 + hdy, (236, 150, 170))
        else:                                            # dark scales with pale edges
            for (dx, dy, rx, ry) in ((-2.2, -2.2, 1.8, 1.3), (0.8, -2.6, 1.6, 1.2), (-3.4, 0.6, 1.5, 1.4),
                                     (2.6, -0.6, 1.4, 1.1), (-0.8, 1.6, 1.5, 1.1)):
                cv.ellipse(hx + dx * hk, cy + 1 + dy * hk + hdy, rx * hk, ry * hk, scale_c)
        # near front flipper: long, rowing
        root = (cx + 12, cy + 4)
        tip, mid = _blade(cv, root, fang, 17 * fk, 6.5 * min(fk, 1.3), skin[2], skin[3])
        for t in (0.3, 0.5, 0.7):                                                         # scales / spots along it
            px, py = (root[0] + (tip[0] - root[0]) * t + mid[0]) / 2, (root[1] + (tip[1] - root[1]) * t + mid[1]) / 2
            cv.set(px, py, ray if leather else scale_c)
            if not leather:
                cv.set(px + 1, py, skin[3])
        if not leather and not baby:
            cv.set(root[0] + (tip[0] - root[0]) * 0.75, root[1] + (tip[1] - root[1]) * 0.75, (220, 210, 180))   # the claw
        if baby:                                                                          # pale trailing edge
            rim = tuple(int(S["rim"][i:i + 2], 16) for i in (1, 3, 5)) if "rim" in S else skin[4]
            cv.line(mid[0], mid[1], tip[0], tip[1], rim)
        # rear paddle
        cv.poly([(cx - sl * 0.68, cy + 5), (cx - sl - 2, cy + 9 - stroke * 2), (cx - sl * 0.86, cy + 11),
                 (cx - sl * 0.55, cy + 7)], skin[2])
    else:
        cv.ellipse(cx + sl - 2, cy + 2, 2.5, 2.2, skin[1])                                # just the tip of the head
        cv.set(cx + 10, cy + 6, skin[1]); cv.set(cx - 14, cy + 6, skin[1])
    real = finish(real, light=not baby)
    cv = Sk(real, k)
    if not tucked:
        hdy = math.sin(ph * 0.5) * 0.8
        hx = cx + sl + 2 + (4 if leather else 3) * hk
        ex, ey = hx + 1.4 * hk, cy - 0.4 + hdy
        cv.set(ex, ey, (16, 14, 14))                                                       # big dark eye
        cv.set(ex - 1 / k, ey, (16, 14, 14)) if k >= 1 else None
        cv.set(ex, ey - 1 / k, (190, 190, 170)) if k >= 1 else None                        # its lid catch-light
    return real


SPECIES = {
    "sea_turtle": ((lambda f: turtle(f, GREEN)), SWIM + 1, dict(
        biome="reef", ai="cruise", behaviour="cruise", disposition="friendly", hp=300, speed=11, shell=True,
        shell_frame=SWIM, shell_until=80, swim_frames=SWIM, fps=3, body=[20, 11], drops=[], only_drops=True,
        baby="sea_turtle_baby", baby_chance=0.4, baby_n=[1, 2],
        desc="Green sea turtle: a big turtle with a smooth olive-brown shell, every scute rayed like a little sun, "
             "rowing slowly and peacefully through the Beginner Reef and the Kelp Forest, sometimes with a baby or "
             "two tucked in beside it. Hit it and it pulls into its shell and sinks, and stays shut until you're 10 "
             "blocks away. Very tough. Drops nothing.")),
    "sea_turtle_baby": ((lambda f: turtle(f, GREEN_BABY, 0.45, baby=True)), SWIM + 1, dict(
        biome="reef", ai="cruise", behaviour="cruise", disposition="friendly", hp=40, speed=11, shell=True,
        shell_frame=SWIM, shell_until=80, swim_frames=SWIM, fps=4, body=[9, 5], drops=[], only_drops=True,
        follow_off=[16, 10],
        desc="Baby green sea turtle: a dark little hatchling with a pale rim to its shell and big flippers for its "
             "size, swimming tucked in beside a grown turtle. Hides in its shell when hit.")),
    "leatherback_turtle": ((lambda f: turtle(f, LEATHER, tuck=False)), SWIM, dict(
        biome="arctic", ai="cruise", behaviour="cruise", disposition="friendly", hp=420, speed=12, swim_frames=SWIM,
        fps=2.6, body=[27, 12], drops=[], only_drops=True, baby="leatherback_baby", baby_chance=0.35,
        baby_n=[1, 2],
        desc="Leatherback turtle: the giant of turtles. No scutes - a ridged, leathery slate-black shell speckled "
             "white, tapering to a point, with huge clawless front flippers and a pink spot on its crown. It keeps itself warm, so it is the only turtle that swims the Arctic Waters, following the lion's mane jellies it eats. A rare "
             "sight, now and then with a baby or two. It can't hide in a shell: hit it and it just swims off.")),
    "leatherback_baby": ((lambda f: turtle(f, LEATHER_BABY, 0.45, baby=True, tuck=False)), SWIM, dict(
        biome="arctic", ai="cruise", behaviour="cruise", disposition="friendly", hp=50, speed=12, swim_frames=SWIM,
        fps=3.4, body=[11, 5], drops=[], only_drops=True, follow_off=[20, 12],
        desc="Baby leatherback: a little black hatchling striped with white keels, its white-edged flippers already "
             "huge, swimming close beside a grown leatherback.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n, **extra))
    write_manifest("assets/creatures/turtles.json", tag(entries))
    items = list(out.values())
    lin = Canvas(sum(c.w // (SWIM + (1 if c is out["sea_turtle"] or c is out["sea_turtle_baby"] else 0)) + 4
                     for c in items) + 4, max(c.h for c in items) + 4)
    x = 2
    for name, c in out.items():
        n = SPECIES[name][1]
        fw = c.w // n
        f0 = Canvas(fw, c.h)
        f0.px = c.px[:, :fw * c.k].copy()
        lin.paste(f0, x, lin.h - 2 - c.h)
        x += fw + 4
    out["turtles_lineup"] = lin
    return out

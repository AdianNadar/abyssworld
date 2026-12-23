"""Tool icons, redrawn as one matching line (imported by items.py; overrides the old shared grids).

Every tool is laid out on the diagonal, head top-right and grip bottom-left (the held sprite hangs
from its bottom-left corner, interact.gd `_update_held`). Shapes are built from geometry (crescent
pick head, spade blade, mallet, claw axe, drill) into a part map, then each part is bevel-shaded
with its own ramp: lit top-left edges, shaded bottom-right edges, a highlight on the lit corner.
Each material then adds its own details:

  coral     branching pink coral head with pale polyps, driftwood handle, kelp-cord binding
  wooden    a carved driftwood mallet with grain bands and a cord wrap
  iron      forged grey steel, a rivet, a leather-wrapped grip
  gold      bright gold with a teal gem set in the head, dark ebony handle, gold ferrule
  julium    faceted pink crystal head with bright facet lines, darkstone handle, glowing binding
  titanium  riveted blue-steel plate with a cyan light strip, black composite handle
  crab_axe  King Crabnaut's claw as the axe blade, serrated edge, shell-plated handle
  excavator a titanium drill body with a spiralled gold bit and a cyan power light
"""
import math

from pixelkit import Canvas, ramp

S = 14

# ---- ramps (dark .. light; index 3 = base) -----------------------------------------------------
CORAL = ramp("tool2_coral", "#c2629e", dark=3, light=2)
POLYP = ramp("tool2_polyp", "#f6c8de", dark=1, light=1)
DRIFT = ramp("tool2_drift", "#9a8468", dark=3, light=2)
KELP = ramp("tool2_kelpcord", "#4e8a3a", dark=3, light=2)
WOOD = ramp("tool2_wood", "#8a5a3a", dark=3, light=2)
CORD = ramp("tool2_cord", "#c9a86a", dark=3, light=2)
IRON = ramp("tool2_iron", "#8c98a4", dark=3, light=2)
LEATHER = ramp("tool2_leather", "#6a4630", dark=3, light=2)
GOLD = ramp("tool2_gold", "#f2b632", dark=3, light=2)
EBONY = ramp("tool2_ebony", "#4a3442", dark=3, light=2)
GEM = ramp("tool2_gem", "#2ad0c0", dark=2, light=2)
JUL = ramp("tool2_julium", "#e06ac0", dark=3, light=2)
JULDARK = ramp("tool2_darkstone", "#4a4060", dark=3, light=2)
TI = ramp("tool2_titanium", "#5a86b8", dark=3, light=2)
TIGRIP = ramp("tool2_composite", "#2e3440", dark=3, light=2)
CYAN = ramp("tool2_cyan", "#5ce8ff", dark=2, light=2)
CRAB = ramp("tool2_crab", "#8a4e2c", dark=3, light=2)
CRABRED = ramp("tool2_crabred", "#c4483a", dark=3, light=2)

U = (1 / math.sqrt(2), -1 / math.sqrt(2))      # along the handle, toward the head (up-right)
V = (1 / math.sqrt(2), 1 / math.sqrt(2))       # across the handle


def _local(x, y, cx, cy):
    """Pixel (x, y) centre in handle space round (cx, cy): a along the handle, b across it."""
    dx, dy = x + 0.5 - cx, y + 0.5 - cy
    return dx * U[0] + dy * U[1], dx * V[0] + dy * V[1]


def _handle(parts, end, grip_to=2.6, bind=None):
    """A 2 px shaft along the anti-diagonal from the bottom-left corner up to `end` (a, from the
    corner); the last grip_to px are the grip, `bind` = (a0, a1) the binding band."""
    for y in range(S):
        for x in range(S):
            a, b = _local(x, y, 0.0, S)              # from the bottom-left corner
            if abs(b) <= 0.75 and 0.0 < a <= end:
                parts[(x, y)] = "grip" if a <= grip_to else ("bind" if bind and bind[0] <= a <= bind[1] else "handle")


def shade(parts, ramps, overrides=None):
    """Bevel-shade a part map into a Canvas. ramps: part -> ramp (6 shades, base 3)."""
    cv = Canvas(S, S)
    for (x, y), p in parts.items():
        rr = ramps[p]
        r = [rr[round(i * (len(rr) - 1) / 5)] for i in range(6)]   # any ramp length -> 6 steps
        same = lambda dx, dy: parts.get((x + dx, y + dy)) == p
        up, left, down, right = same(0, -1), same(-1, 0), same(0, 1), same(1, 0)
        lit = (not up) + (not left)
        dark = (not down) + (not right)
        if lit and not dark:
            c = r[5] if lit == 2 else r[4]
        elif dark and not lit:
            c = r[1] if dark == 2 else r[2]
        elif lit and dark:
            c = r[4] if lit > dark else (r[2] if dark > lit else r[3])
        else:
            c = r[3]
        cv.set(x, y, c)
    for (x, y), c in (overrides or {}).items():
        if (x, y) in parts:
            cv.set(x, y, c)
    return cv


# ---- shapes -------------------------------------------------------------------------------------
def pick_parts(bind=True):
    parts = {}
    _handle(parts, 12.6, bind=(9.6, 11.0) if bind else None)
    cx, cy = 3.4, 10.6                               # the crescent's centre sits down the handle
    for y in range(S):
        for x in range(S):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy)
            ang = math.atan2(dx * V[0] + dy * V[1], dx * U[0] + dy * U[1])   # 0 = straight up the handle
            k = abs(ang) / 0.95
            # thick in the middle (about 3 px), tapering to 1 px points that curl back toward the grip
            if k <= 1.0 and 7.4 + 2.2 * k * k < d < 10.6 - 0.6 * k:
                parts[(x, y)] = "head"
    return parts


def shovel_parts():
    parts = {}
    _handle(parts, 9.4, bind=(7.8, 9.4))
    for y in range(S):
        for x in range(S):
            a, b = _local(x, y, 0.0, S)
            a -= 9.2                                 # blade starts at the socket
            if 0.0 <= a <= 8.6:
                half = 3.1 if a < 4.4 else 3.1 * max(0.0, (8.6 - a) / 4.2)   # flat shoulders, pointed tip
                if a < 1.0:
                    half = 1.4 + 1.7 * a             # neck flares into the shoulders
                if abs(b) <= half:
                    parts[(x, y)] = "head"
    return parts


def hammer_parts(long=5.4, deep=2.6):
    parts = {}
    _handle(parts, 12.0, bind=(8.0, 9.2))
    hx, hy = 10.0, 4.0
    for y in range(S):
        for x in range(S):
            a, b = _local(x, y, hx, hy)
            if abs(a) <= deep and abs(b) <= long and not (abs(a) > deep - 0.8 and abs(b) > long - 0.8):
                parts[(x, y)] = "head"
    return parts


def axe_parts():
    parts = {}
    _handle(parts, 14.2, bind=(8.2, 9.2))
    top = 10.0                                       # where the blade sits on the shaft
    for y in range(S):
        for x in range(S):
            a, b = _local(x, y, 0.0, S)
            # the claw blade on the down-right side: flares out from the shaft to a rounded edge
            if 0.7 <= b <= 5.6:
                w = 1.2 + 0.7 * b
                if abs(a - top) <= w and math.hypot(a - top, b + 1.4) <= 7.0:
                    parts[(x, y)] = "head"
            # the pincer finger on the other side: a hooked spike
            if -3.6 <= b <= -0.7:
                t = (b + 3.6) / 2.9                  # 0 at the point .. 1 at the shaft
                if abs(a - (top + 0.6 - 0.9 * (1 - t))) <= 0.35 + 0.9 * t:
                    parts[(x, y)] = "finger"
    return parts


def drill_parts():
    parts = {}
    _handle(parts, 5.2, grip_to=3.4)
    for y in range(S):
        for x in range(S):
            a, b = _local(x, y, 0.0, S)
            if 4.6 <= a <= 10.4 and abs(b) <= 2.4 - (0.6 if a > 9.6 else 0.0):
                parts[(x, y)] = "body"
            elif 10.4 < a <= 17.6 and abs(b) <= 2.0 * (17.6 - a) / 7.2 + 0.3:
                parts[(x, y)] = "bit"
    return parts


# ---- per-material tools ---------------------------------------------------------------------------
def _dots(parts, part, every, phase=0):
    """Scatter detail spots on the interior of a part (deterministic)."""
    out = []
    for (x, y), p in sorted(parts.items()):
        if p != part:
            continue
        inner = all(parts.get((x + dx, y + dy)) == part for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if inner and (x * 7 + y * 13 + phase) % every == 0:
            out.append((x, y))
    return out


def _grip_wrap(parts, ramp_):
    """Wrap stripes across the grip."""
    return {(x, y): ramp_[1] for (x, y), p in parts.items() if p == "grip" and (x + (S - 1 - y)) % 3 == 0}


def coral_tool(kind):
    parts = {"pick": pick_parts, "shovel": shovel_parts, "hammer": hammer_parts}[kind]()
    ov = {xy: POLYP[2] for xy in _dots(parts, "head", 5, 1)}          # pale polyps on the coral
    ov.update({xy: CORAL[1] for xy in _dots(parts, "head", 7, 4)})   # pits
    return shade(parts, {"head": CORAL, "handle": DRIFT, "grip": DRIFT, "bind": KELP}, ov)


def wooden_hammer():
    parts = hammer_parts(long=5.2, deep=2.4)
    ov = {}
    for (x, y), p in parts.items():                                   # grain bands across the mallet
        if p == "head":
            a, b = _local(x, y, 10.0, 4.0)
            if abs(b) > 1.0 and int(b + 6) % 3 == 0:
                ov[(x, y)] = WOOD[2]
    ov.update(_grip_wrap(parts, CORD))
    return shade(parts, {"head": WOOD, "handle": WOOD, "grip": CORD, "bind": CORD}, ov)


def iron_tool(kind):
    parts = {"pick": pick_parts, "shovel": shovel_parts, "hammer": hammer_parts}[kind]()
    ov = _grip_wrap(parts, LEATHER)
    heads = [xy for xy, p in parts.items() if p == "head"]
    if heads and kind != "pick":
        cx = sorted(heads, key=lambda q: abs(_local(*q, 10.0, 4.0)[0]) + abs(_local(*q, 10.0, 4.0)[1]))[0]
        ov[cx] = IRON[5]                                              # a rivet
    return shade(parts, {"head": IRON, "handle": WOOD, "grip": LEATHER, "bind": LEATHER}, ov)


def gold_tool(kind):
    parts = {"pick": pick_parts, "shovel": shovel_parts, "hammer": hammer_parts}[kind]()
    ov = _grip_wrap(parts, EBONY)
    heads = [xy for xy, p in parts.items() if p == "head"]
    gx, gy = {"pick": (10.3, 3.4), "shovel": (10.2, 3.6), "hammer": (10.0, 4.0)}[kind]
    gem = sorted(heads, key=lambda q: (q[0] + 0.5 - gx) ** 2 + (q[1] + 0.5 - gy) ** 2)[:2]
    for i, q in enumerate(gem):
        ov[q] = GEM[4] if i == 0 else GEM[2]
    return shade(parts, {"head": GOLD, "handle": EBONY, "grip": EBONY, "bind": GOLD}, ov)


def julium_tool(kind):
    parts = {"pick": pick_parts, "shovel": shovel_parts, "hammer": hammer_parts}[kind]()
    ov = {}
    for (x, y), p in parts.items():                                   # bright facet lines across the crystal
        if p == "head" and (x - y) % 4 == 0:
            ov[(x, y)] = JUL[4]
    cv = shade(parts, {"head": JUL, "handle": JULDARK, "grip": JULDARK, "bind": JUL}, ov)
    for (x, y), p in parts.items():                                   # the crystal and binding glow
        if p in ("head", "bind"):
            cv.set(x, y, cv.get(x, y), emit=0.5)
    return cv


def titanium_tool(kind):
    parts = {"pick": pick_parts, "shovel": shovel_parts, "hammer": hammer_parts}[kind]()
    ov = _grip_wrap(parts, CYAN)
    for (x, y), p in parts.items():
        if p == "head":
            a, b = _local(x, y, 10.0, 4.0)
            if kind == "hammer" and abs(a) < 0.8:
                ov[(x, y)] = CYAN[3]                                  # the light strip along the mallet
            elif kind != "hammer" and (x * 7 + y * 13) % 9 == 0:
                ov[(x, y)] = TI[5]                                    # rivets
    for (x, y), p in parts.items():
        if p == "bind":
            ov[(x, y)] = CYAN[3]
    cv = shade(parts, {"head": TI, "handle": TIGRIP, "grip": TIGRIP, "bind": CYAN}, ov)
    for (x, y), p in parts.items():
        if ov.get((x, y)) in (CYAN[3],):
            cv.set(x, y, cv.get(x, y), emit=0.6)
    return cv


def crab_axe():
    parts = axe_parts()
    ov = {}
    for (x, y), p in parts.items():
        if p == "head":                                               # serrated teeth along the cutting edge
            a, b = _local(x, y, 0.0, S)
            if parts.get((x + 1, y + 1)) is None and (x + y) % 2 == 0:
                ov[(x, y)] = CRABRED[4]
    ov.update(_grip_wrap(parts, CRAB))
    return shade(parts, {"head": CRAB, "finger": CRABRED, "handle": CRAB, "grip": LEATHER, "bind": CRABRED}, ov)


def excavator():
    parts = drill_parts()
    ov = {}
    for (x, y), p in parts.items():
        a, b = _local(x, y, 0.0, S)
        if p == "bit" and int((a * 1.4 + b) % 3) == 0:
            ov[(x, y)] = GOLD[1]                                      # the spiral groove
        if p == "body" and 6.6 <= a <= 7.6 and abs(b) < 1.0:
            ov[(x, y)] = CYAN[4]                                      # power light
    cv = shade(parts, {"body": TI, "bit": GOLD, "handle": TIGRIP, "grip": TIGRIP}, ov)
    for xy, c in ov.items():
        if c == CYAN[4]:
            cv.set(*xy, c, emit=0.8)
    return cv


def art(outline):
    """Every tool icon, outlined like the rest (outline = items._outline)."""
    raw = {
        "coral_pickaxe": coral_tool("pick"), "coral_shovel": coral_tool("shovel"), "coral_hammer": coral_tool("hammer"),
        "wooden_hammer": wooden_hammer(),
        "iron_pickaxe": iron_tool("pick"), "iron_shovel": iron_tool("shovel"), "iron_hammer": iron_tool("hammer"),
        "gold_pickaxe": gold_tool("pick"), "gold_shovel": gold_tool("shovel"), "gold_hammer": gold_tool("hammer"),
        "julium_pickaxe": julium_tool("pick"), "julium_shovel": julium_tool("shovel"), "julium_hammer": julium_tool("hammer"),
        "titanium_pickaxe": titanium_tool("pick"), "titanium_shovel": titanium_tool("shovel"),
        "titanium_hammer": titanium_tool("hammer"),
        "crab_axe": crab_axe(), "excavator_drill": excavator(),
    }
    return {k: outline(cv, darken=3) for k, cv in raw.items()}

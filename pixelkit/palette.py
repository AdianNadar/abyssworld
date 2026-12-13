"""Colour ramps with hue shifting.

Pixel-art ramps don't just get darker/lighter: shadows drift toward blue/purple
and gain saturation, highlights drift toward yellow and lose saturation. That's
a big part of why Terraria-style art feels rich instead of muddy.
"""
import colorsys
import math


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgb2hex(c):
    return "#%02x%02x%02x" % tuple(int(v) for v in c[:3])


def col(c):
    """Normalise a colour spec (hex string / rgb / rgba tuple) to an RGBA tuple."""
    if c is None:
        return (0, 0, 0, 0)
    if isinstance(c, str):
        return hex2rgb(c) + (255,)
    c = tuple(int(v) for v in c)
    return c if len(c) == 4 else c + (255,)


def _rot(h, target, amt):
    d = (target - h + 0.5) % 1.0 - 0.5
    return (h + math.copysign(min(abs(d), amt), d)) % 1.0


def _clamp(v):
    return max(0.0, min(1.0, v))


def make_ramp(base, dark=2, light=2, hue_shift=0.025, dark_mult=0.72,
              light_mix=0.30, sat_dark=0.08, sat_light=0.09,
              shadow_hue=0.70, light_hue=0.14):
    """Build a ramp (dark -> light) around a base colour. Base sits at index `dark`."""
    r, g, b = (v / 255 for v in hex2rgb(base) if True) if isinstance(base, str) else (v / 255 for v in base[:3])
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    out = []
    for i in range(dark, 0, -1):
        hh = _rot(h, shadow_hue, hue_shift * i)
        ss = _clamp(s + sat_dark * i)
        vv = v * (dark_mult ** i)
        out.append(hh_to_rgb(hh, ss, vv))
    out.append(hh_to_rgb(h, s, v))
    for i in range(1, light + 1):
        hh = _rot(h, light_hue, hue_shift * i)
        ss = _clamp(s - sat_light * i)
        vv = v + (1 - v) * (1 - (1 - light_mix) ** i)
        out.append(hh_to_rgb(hh, ss, vv))
    return out


def hh_to_rgb(h, s, v):
    return tuple(int(round(x * 255)) for x in colorsys.hsv_to_rgb(h, s, v))


class Ramp(list):
    def __init__(self, name, colours):
        super().__init__(colours)
        self.name = name

    @property
    def darkest(self):
        return self[0]

    @property
    def lightest(self):
        return self[-1]


RAMPS = {}
_INDEX = {}  # rgb -> (ramp, idx)


def register(name, colours):
    ramp = Ramp(name, [tuple(c[:3]) for c in colours])
    RAMPS[name] = ramp
    for i, c in enumerate(ramp):
        _INDEX.setdefault(c, (ramp, i))
    return ramp


def ramp(name, base=None, **kw):
    """Get a registered ramp, or create+register one from a base colour."""
    if base is not None:
        return register(name, make_ramp(base, **kw))
    return RAMPS[name]


def step(c, k):
    """Move a colour k steps along its ramp (+ lighter / - darker).
    Colours not in a ramp get a procedural hue-shifted step."""
    c = col(c)
    if c[3] == 0:
        return c
    hit = _INDEX.get(c[:3])
    if hit:
        rp, i = hit
        return tuple(rp[max(0, min(len(rp) - 1, i + k))]) + (c[3],)
    if k == 0:
        return c
    rp = make_ramp(c[:3], dark=max(0, -k), light=max(0, k))
    return tuple(rp[0] if k < 0 else rp[-1]) + (c[3],)


def ramp_of(c):
    hit = _INDEX.get(col(c)[:3])
    return hit[0] if hit else None


def mix(a, b, t):
    a, b = col(a), col(b)
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(4))


# ---------------------------------------------------------------------------
# Default ramps: saturated, warm-lit, cool-shadowed. 5 or 6 tones each.
# ---------------------------------------------------------------------------
_DEFAULTS = {
    # terrain
    "dirt":     ("#8b5a3a", {}),
    "grass":    ("#4caf3a", {"hue_shift": 0.03}),
    "stone":    ("#7f8293", {"hue_shift": 0.02}),
    "sand":     ("#dcc27a", {}),
    "snow":     ("#cfdcef", {"light": 1, "dark": 3}),
    "mud":      ("#5e4a44", {}),
    "wood":     ("#a3713f", {}),
    "leaf":     ("#3e8f3c", {}),
    # metals
    "iron":     ("#9ea7b6", {"dark": 3, "light": 2, "hue_shift": 0.02}),
    "gold":     ("#e2b33a", {"dark": 3, "light": 2}),
    "copper":   ("#c7743b", {}),
    # creatures / misc
    "skin":     ("#e2a27c", {}),
    "red":      ("#d23c3c", {}),
    "violet":   ("#8e4fd8", {}),
    "water":    ("#3b78d6", {}),
    # emissive-friendly (bright cores)
    "flame":    ("#ff9b2b", {"dark": 2, "light": 3, "light_mix": 0.5}),
    "crystal":  ("#40d0e6", {"dark": 3, "light": 2}),
    "shroom":   ("#3a8cff", {"dark": 3, "light": 3, "light_mix": 0.45}),
    "abyss":    ("#2c3f8f", {"dark": 3, "light": 2}),
    "toxic":    ("#9cf03a", {"dark": 3, "light": 2}),
    "magenta":  ("#e042c8", {"dark": 3, "light": 2}),
}

for _n, (_b, _kw) in _DEFAULTS.items():
    ramp(_n, _b, **_kw)

OUTLINE = (24, 18, 36)        # near-black with a purple cast; never pure black
SHADOW_INK = (40, 30, 60)


class _R:
    def __getattr__(self, n):
        return RAMPS[n]


R = _R()

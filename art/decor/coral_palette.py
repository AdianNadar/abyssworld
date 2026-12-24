"""Shared coral colours (coral redo). 8-tone ramps (0 darkest .. 7 lightest), many neon.

PAL: name -> ramp. TYPE_COLS: per coral type, 7 variants as (label, body ramp name, accent ramp
name): the accent colours the rim / edge / tips (same name = one-tone). Pick colours that suit
the type: neon blues / purples / pinks for the showy corals, natural tones for the shelves.
"""
from pixelkit import ramp


def _r(name, hexc, **kw):
    kw.setdefault("dark", 4)
    kw.setdefault("light", 3)
    return ramp("cp_" + name, hexc, **kw)


PAL = {
    # neon
    "neon_pink": _r("neon_pink", "#ff3ca8"),
    "magenta": _r("magenta", "#e83cff"),
    "violet": _r("violet", "#9a4cff"),
    "electric": _r("electric", "#3a6cff"),
    "cyan": _r("cyan", "#2ce0ff"),
    "aqua": _r("aqua", "#2cf0c8"),
    "lime": _r("lime", "#a8ff3a"),
    "neon_green": _r("neon_green", "#3cff8a"),
    "neon_orange": _r("neon_orange", "#ff7a1c"),
    "neon_yellow": _r("neon_yellow", "#ffe83a"),
    # rich
    "purple": _r("purple", "#7a3ce0"),
    "indigo": _r("indigo", "#4a3cc8"),
    "blue": _r("blue", "#2a8cff"),
    "teal": _r("teal", "#1cb8a8"),
    "sea_green": _r("sea_green", "#3aa878"),
    "coral_red": _r("coral_red", "#ff4a5a"),
    "orange": _r("orange", "#ff8a3a"),
    "gold": _r("gold", "#f0b43a"),
    "rose": _r("rose", "#f06a9a"),
    # pale bodies (for coloured rims)
    "cream": _r("cream", "#f0e2c0"),
    "lilac": _r("lilac", "#d8c4f0"),
    "mint": _r("mint", "#c4f0dc"),
    "sky": _r("sky", "#c4dcf8"),
    "tan_b": _r("tan_b", "#d8b888"),
    "rust_b": _r("rust_b", "#b85030"),
}

TYPE_COLS = {
    "tube": [("sun orange", "neon_orange", "neon_yellow"), ("golden", "gold", "neon_yellow"),
             ("violet", "violet", "magenta"), ("electric blue", "electric", "cyan"),
             ("neon pink", "neon_pink", "rose"), ("aqua", "aqua", "cyan"), ("red", "coral_red", "neon_orange")],
    "table": [("cream / violet rim", "cream", "violet"), ("sky / electric rim", "sky", "electric"),
              ("lime", "lime", "neon_yellow"), ("purple", "purple", "magenta"), ("teal / aqua tips", "teal", "aqua"),
              ("pink", "rose", "neon_pink"), ("mint / blue tips", "mint", "cyan")],
    "scroll": [("neon yellow / lime lip", "neon_yellow", "lime"), ("lime", "lime", "neon_yellow"),
               ("gold", "gold", "neon_yellow"), ("teal / aqua lip", "teal", "aqua"), ("violet", "violet", "magenta"),
               ("electric blue", "electric", "cyan"), ("orange", "neon_orange", "neon_yellow")],
    "brain": [("classic tan / green grooves", "tan_b", "sea_green"), ("neon green / aqua grooves", "neon_green", "aqua"),
              ("neon pink / violet grooves", "neon_pink", "violet"), ("gold / rust grooves", "gold", "rust_b"),
              ("teal / electric grooves", "teal", "electric"), ("lilac / purple grooves", "lilac", "purple"),
              ("orange / magenta grooves", "neon_orange", "magenta")],
    "lettuce": [("aqua / blue edge", "aqua", "cyan"), ("electric blue", "electric", "cyan"),
                ("violet", "violet", "magenta"), ("neon pink", "neon_pink", "rose"),
                ("lime", "lime", "neon_yellow"), ("magenta", "magenta", "neon_pink"), ("sea green / cyan edge", "sea_green", "cyan")],
}


TYPE_COLS["shelf"] = [("tan", "tan", "tan"), ("peach", "peach", "peach"), ("ochre", "ochre", "ochre"),
                      ("rust", "rust", "rust"), ("neon green", "neon_green", "lime"), ("rose", "rose_n", "rose_n"),
                      ("cream", "cream_n", "cream_n")]
PAL.update({"tan": _r("tan", "#c8a070"), "peach": _r("peach", "#f0a07a"), "ochre": _r("ochre", "#d8a83c"),
            "rust": _r("rust", "#c4603a"), "rose_n": _r("rose_n", "#d87890"), "cream_n": _r("cream_n", "#e8d8b0")})

TYPE_COLS["boulder"] = [("brown / green polyps", "rust_b", "sea_green"), ("mustard / mint polyps", "ochre", "mint"),
                        ("teal / sky polyps", "teal", "sky"), ("purple / lilac polyps", "purple", "lilac"),
                        ("electric blue / cyan polyps", "electric", "cyan"), ("sea green / lime polyps", "sea_green", "lime"),
                        ("rose / cream polyps", "rose", "cream")]

TYPE_COLS["staghorn"] = [("tan / cream tips", "tan_b", "cream"), ("ochre / cream tips", "ochre", "cream"),
                         ("purple / lilac tips", "purple", "lilac"), ("neon blue / cyan tips", "electric", "cyan"),
                         ("lime / yellow tips", "lime", "neon_yellow"), ("rose / pink tips", "rose", "neon_pink"),
                         ("teal / mint tips", "teal", "mint")]

TYPE_COLS["cauliflower"] = [("pink / rose bumps", "rose", "neon_pink"), ("cream", "cream_n", "cream"),
                            ("brown / tan bumps", "rust_b", "tan_b"), ("sea green / mint bumps", "sea_green", "mint"),
                            ("violet / lilac bumps", "violet", "lilac"), ("neon orange / yellow bumps", "neon_orange", "neon_yellow"),
                            ("sky / cyan bumps", "sky", "cyan")]

TYPE_COLS["seafan"] = [("purple / lilac rim", "purple", "lilac"), ("red / orange rim", "coral_red", "neon_orange"),
                       ("gold / yellow rim", "gold", "neon_yellow"), ("violet / neon pink rim", "violet", "neon_pink"),
                       ("magenta / rose rim", "magenta", "rose"), ("indigo / sky rim", "indigo", "sky"),
                       ("orange / peach rim", "orange", "peach")]

TYPE_COLS["softtree"] = [("rose / magenta polyps", "rose", "magenta"), ("red / orange polyps", "coral_red", "neon_orange"),
                         ("cream / yellow polyps", "cream", "neon_yellow"), ("lilac / violet polyps", "lilac", "violet"),
                         ("mint / lime polyps", "mint", "lime"), ("sky / electric polyps", "sky", "electric"),
                         ("peach / red polyps", "peach", "coral_red")]

TYPE_COLS["seawhip"] = [("yellow / gold polyps", "neon_yellow", "gold"), ("orange / yellow polyps", "orange", "neon_yellow"),
                        ("purple / lilac polyps", "purple", "lilac"), ("cream / peach polyps", "cream", "peach"),
                        ("neon pink / rose polyps", "neon_pink", "rose"), ("teal / aqua polyps", "teal", "aqua"),
                        ("electric / sky polyps", "electric", "sky")]

TYPE_COLS["redwhip"] = [("red / orange polyps", "coral_red", "neon_orange"), ("neon orange / yellow polyps", "neon_orange", "neon_yellow"),
                        ("gold / cream polyps", "gold", "cream"), ("rust / peach polyps", "rust_b", "peach"),
                        ("magenta / rose polyps", "magenta", "rose"), ("white / red polyps", "cream_n", "coral_red"),
                        ("violet / lilac polyps", "violet", "lilac")]

TYPE_COLS["black"] = [("white / cream polyps", "cream_n", "cream"), ("yellow / gold polyps", "neon_yellow", "gold"),
                      ("orange / peach polyps", "orange", "peach"), ("sea green / lime polyps", "sea_green", "lime"),
                      ("red / rose polyps", "coral_red", "rose"), ("dark rust / ochre polyps", "rust_b", "ochre"),
                      ("aqua / cyan polyps", "aqua", "cyan")]

TYPE_COLS["fire"] = [("mustard / white tips", "ochre", "cream"), ("gold / white tips", "gold", "cream"),
                     ("tan / white tips", "tan", "cream"), ("orange-brown / cream tips", "rust", "cream_n"),
                     ("olive / white tips", "olive", "cream"), ("neon yellow / white tips", "neon_yellow", "cream"),
                     ("peach / white tips", "peach", "cream")]
PAL["olive"] = _r("olive", "#a8a040")

TYPE_COLS["toadstool"] = [("cream / yellow polyps", "cream_n", "neon_yellow"), ("tan / green polyps", "tan", "sea_green"),
                          ("pink / white polyps", "rose_n", "cream"), ("mint / neon green polyps", "mint", "neon_green"),
                          ("lilac / violet polyps", "lilac", "violet"), ("peach / gold polyps", "peach", "gold"),
                          ("sky / aqua polyps", "sky", "aqua")]

TYPE_COLS["xenia"] = [("cream / white", "cream_n", "cream"), ("sky / white", "sky", "cream"),
                      ("lilac / rose tips", "lilac", "rose"), ("tan / cream tips", "tan_b", "cream"),
                      ("rose / neon pink tips", "rose", "neon_pink"), ("mint / sea green tips", "mint", "sea_green"),
                      ("cyan / aqua tips", "cyan", "aqua")]

TYPE_COLS["flowerpot"] = [("green / lime flowers", "sea_green", "lime"), ("brown / mint flowers", "rust_b", "mint"),
                          ("purple / neon pink flowers", "purple", "neon_pink"), ("red / peach flowers", "coral_red", "peach"),
                          ("gold / cream flowers", "gold", "cream"), ("blue / sky flowers", "blue", "sky"),
                          ("neon green / yellow flowers", "neon_green", "neon_yellow")]

TYPE_COLS["galaxy"] = [("green / white stars", "sea_green", "cream"), ("brown / cream stars", "rust_b", "cream_n"),
                       ("purple / lilac stars", "purple", "lilac"), ("teal / mint stars", "teal", "mint"),
                       ("ochre / cream stars", "ochre", "cream"), ("rose / white stars", "rose", "cream"),
                       ("lime / white stars", "lime", "cream")]

TYPE_COLS["anemone"] = [("tan / violet tips", "tan_b", "violet"), ("rose / neon pink tips", "rose", "neon_pink"),
                        ("green / magenta tips", "sea_green", "magenta"), ("orange / yellow tips", "orange", "neon_yellow"),
                        ("red / rose tips", "coral_red", "rose"), ("cream / lilac tips", "cream_n", "lilac"),
                        ("aqua / neon pink tips", "aqua", "neon_pink")]

TYPE_COLS["mushroom"] = [("purple / neon green spots", "purple", "neon_green"), ("electric / cyan stripes", "electric", "cyan"),
                         ("red / orange stripes", "coral_red", "neon_orange"), ("teal / lime stripes", "teal", "lime"),
                         ("rose / magenta stripes", "rose", "magenta"), ("brown / mint spots", "rust_b", "mint"),
                         ("magenta / neon yellow spots", "magenta", "neon_yellow")]

## Each coral type has exactly ONE glowing variant: a neon colour whose bright parts (edges, rims,
## tips) glow, and it is the only one of that type that drops biog.
GLOW = {"brain": "neon green / aqua grooves", "tube": "neon pink", "table": "lime", "lettuce": "aqua / blue edge", "scroll": "neon yellow / lime lip",
        "shelf": "neon green", "boulder": "electric blue / cyan polyps",
        "staghorn": "neon blue / cyan tips", "cauliflower": "neon orange / yellow bumps",
        "seafan": "violet / neon pink rim", "softtree": "mint / lime polyps",
        "seawhip": "neon pink / rose polyps", "redwhip": "neon orange / yellow polyps",
        "black": "aqua / cyan polyps", "fire": "neon yellow / white tips",
        "toadstool": "mint / neon green polyps", "xenia": "cyan / aqua tips",
        "flowerpot": "neon green / yellow flowers", "galaxy": "lime / white stars",
        "anemone": "aqua / neon pink tips", "mushroom": "magenta / neon yellow spots"}


def variants(kind):
    """[(label, body ramp, accent ramp)] for a coral type; the glowing one is labelled."""
    out = []
    for lab, b, a in TYPE_COLS[kind]:
        out.append((lab + ("  [GLOWS, biog]" if GLOW.get(kind) == lab else ""), PAL[b], PAL[a]))
    return out


def glow_preview(im):
    """Review only: a soft additive halo round the brightest pixels of a sprite (a PIL RGBA image),
    the way the glowing variant looks in the dark."""
    from PIL import Image, ImageFilter, ImageChops
    im = im.convert("RGBA")
    px = im.load()
    bright = Image.new("RGBA", im.size, (0, 0, 0, 0))
    bp = bright.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and max(r, g, b) > 200:
                bp[x, y] = (r, g, b, 255)
    halo = bright.filter(ImageFilter.GaussianBlur(max(2, im.width // 40)))
    pad = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out = Image.alpha_composite(pad, halo)
    out = Image.alpha_composite(out, halo)
    return Image.alpha_composite(out, im)


def is_glow(label):
    return "[GLOWS" in label

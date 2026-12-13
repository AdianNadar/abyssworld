"""Render art for review, organised by asset kind.

  py draw.py art/decor/mushroom.py   -> art/out/decor/...
  py draw.py art/characters/player.py
  py draw.py --palette

build() returns a Canvas, a list of Canvas (animation), or a dict of either.
Animations write: <name>_sheet.png (game sprite sheet), <name>.gif, <name>_review.png.
"""
import importlib.util
import os
import sys

from PIL import Image, ImageDraw

from pixelkit import RAMPS, preview

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "art", "out")
sys.path.insert(0, ROOT)


def palette_sheet():
    sw, f = 36, preview._font(13)
    w = 120 + sw * max(len(r) for r in RAMPS.values())
    img = Image.new("RGB", (w, 10 + len(RAMPS) * (sw + 6)), (30, 28, 38))
    d = ImageDraw.Draw(img)
    for j, (n, r) in enumerate(RAMPS.items()):
        y = 6 + j * (sw + 6)
        d.text((8, y + 10), n, fill=(220, 220, 230), font=f)
        for i, c in enumerate(r):
            d.rectangle([110 + i * sw, y, 110 + (i + 1) * sw - 2, y + sw], fill=c)
    p = os.path.join(OUT, "palette.png")
    img.save(p)
    print(p)


def _export(img, rel):
    """Copy a 1x asset straight into the Godot project."""
    dst = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    img.save(dst)
    print("  exported ->", rel)


def run(path):
    path = os.path.abspath(path)
    kind = os.path.basename(os.path.dirname(path))
    out = os.path.join(OUT, kind)
    os.makedirs(out, exist_ok=True)
    spec = importlib.util.spec_from_file_location("sprite", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    res = mod.build()
    base = os.path.splitext(os.path.basename(path))[0]
    items = res if isinstance(res, dict) else {base: res}
    tile = getattr(mod, "TILE", False)
    export = getattr(mod, "EXPORT", {})
    only = getattr(mod, "REVIEW", None)
    for name, cv in items.items():
        p = os.path.join(out, f"{name}_review.png")
        if only is not None and name not in only:
            if name in export:
                _export(preview.strip_png(cv) if isinstance(cv, list) else cv.image(), export[name])
                if not isinstance(cv, list) and (cv.emit > 0).any():
                    _export(cv.glowmask(), export[name].replace(".png", "_glow.png"))
            continue
        if isinstance(cv, list):
            preview.strip_png(cv).save(os.path.join(out, f"{name}_sheet.png"))
            preview.save_gif(cv, os.path.join(out, f"{name}.gif"))
            preview.anim_review(cv, name).save(p)
            if name in export:
                _export(preview.strip_png(cv), export[name])
        else:
            cv.save(os.path.join(out, f"{name}.png"))
            if (cv.emit > 0).any():
                cv.glowmask().save(os.path.join(out, f"{name}_glow.png"))
            preview.review(cv, name, tile=tile and name not in export).save(p)
            if name in export:
                _export(cv.image(), export[name])
        print(p)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for a in sys.argv[1:]:
        palette_sheet() if a == "--palette" else run(a)

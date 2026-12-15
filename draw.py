"""Render art for review, organised by asset kind.

  py draw.py art/decor/mushroom.py   -> art/out/decor/...
  py draw.py art/characters/player.py
  py draw.py --palette

build() returns a Canvas, a list of Canvas (animation), or a dict of either.
Animations write: <name>_sheet.png (game sprite sheet), <name>.gif, <name>_review.png.
"""
import importlib.util
import zlib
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


HD = False          # --hd: render at 2x (pixelkit canvas K=2) into game/assets_hd/, manifests untouched
_COMPARE = []       # (name, old 1x image path, new HD PIL image) for the batch compare sheet


def _hd_rel(rel):
    return rel.replace("game/assets/", "game/assets_hd/", 1)


def _export(img, rel):
    """Copy a 1x asset straight into the Godot project."""
    if HD:
        _COMPARE.append((os.path.basename(rel), os.path.join(ROOT, rel), img))
        rel = _hd_rel(rel)
    dst = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    img.save(dst)
    print("  exported ->", rel)


def run(path):
    path = os.path.abspath(path)
    kind = os.path.basename(os.path.dirname(path))
    out = os.path.join(OUT, kind)
    os.makedirs(out, exist_ok=True)
    if HD:
        out = os.path.join(OUT, "hd", kind)
        os.makedirs(out, exist_ok=True)
    spec = importlib.util.spec_from_file_location("sprite", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    res = mod.build()
    if HD:                                            # previews work on the physical pixels
        res = {k: ([f.phys() for f in v] if isinstance(v, list) else v.phys()) for k, v in
               (res.items() if isinstance(res, dict) else [(os.path.splitext(os.path.basename(path))[0], res)])}
        g = getattr(mod, "HD_GRAIN", 0.0)          # optional material grain (never on glowing pixels)
        if g:
            from pixelkit import hd as _hdk
            for i, (k, v) in enumerate(res.items()):
                for j, f in enumerate(v if isinstance(v, list) else [v]):
                    _hdk.grain(f, g, seed=zlib.crc32(k.encode()) + j)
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


def compare_sheet(title):
    """Old (1x, shown 2x bigger) | new HD, side by side, for every asset exported this run."""
    panels = []
    for name, old_path, new in _COMPARE:
        if "_glow" in name:
            continue
        s = max(1, min(6, 360 // max(new.width, new.height, 1)))
        new_big = new.resize((new.width * s, new.height * s), Image.NEAREST)
        old_big = None
        if os.path.exists(old_path):
            o = Image.open(old_path).convert("RGBA")
            old_big = o.resize((o.width * s * 2, o.height * s * 2), Image.NEAREST)
        w = new_big.width + (old_big.width if old_big else 0) + 12
        h = max(new_big.height, old_big.height if old_big else 0) + 4
        im = Image.new("RGBA", (w, h), (24, 44, 70, 255))
        x = 2
        if old_big:
            im.alpha_composite(old_big, (x, 2))
            x += old_big.width + 8
        im.alpha_composite(new_big, (x, 2))
        panels.append((name + "  (old | HD)", im.convert("RGB")))
    if panels:
        p = os.path.join(OUT, "hd", title + "_compare.png")
        preview.sheet(panels, title + ": old 1x vs HD 2x").save(p)
        print(p)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    args = sys.argv[1:]
    if "--hd" in args:
        HD = True
        args.remove("--hd")
        import pixelkit.canvas
        import pixelkit.catalog
        pixelkit.canvas.set_k(2)
        pixelkit.catalog.write_manifest = lambda *a, **k: None    # HD never rewrites manifests
        os.makedirs(os.path.join(OUT, "hd"), exist_ok=True)
    for a in args:
        palette_sheet() if a == "--palette" else run(a)
    if HD:
        compare_sheet("_".join(os.path.splitext(os.path.basename(a))[0] for a in args if a.endswith(".py")))
    else:                       # scripts with AUTO_HD = True also render their HD set (game/assets_hd)
        auto = [a for a in args if a.endswith(".py") and "AUTO_HD = True" in open(a, encoding="utf-8").read()]
        if auto:
            import subprocess
            print("HD pass:", ", ".join(auto))
            subprocess.run([sys.executable, os.path.abspath(__file__), "--hd", *auto], check=True)

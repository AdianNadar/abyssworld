"""Compositing + review sheets so the artwork can be inspected visually."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont

from .glow import pixel_halo, soft_bloom

BGS = {
    "dark": (13, 11, 24),      # abyss / cave
    "night": (20, 28, 56),
    "sky": (120, 170, 235),    # daytime surface
    "cave": (46, 36, 40),      # dirt-wall background
    "grey": (90, 90, 96),
}


def _font(sz=14):
    for f in ("consola.ttf", "arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(f, sz)
        except OSError:
            pass
    return ImageFont.load_default()


def _bg(w, h, bg, scale):
    if bg == "checker":
        a = np.zeros((h, w, 3), np.float32)
        s = max(4, scale)
        yy, xx = np.mgrid[0:h, 0:w]
        chk = ((yy // s + xx // s) % 2).astype(bool)
        a[:] = 0.78
        a[chk] = 0.66
        return a
    c = BGS.get(bg, bg)
    return np.broadcast_to(np.array(c[:3], np.float32) / 255, (h, w, 3)).copy()


def compose(cv, scale=8, bg="checker", glow=None, grid=False, halo_radius=3,
            halo_strength=0.55, bloom_strength=0.9, ambient=1.0):
    """Render canvas to a PIL image. glow: None | 'pixel' | 'soft' | 'both'.
    ambient<1 darkens non-emissive pixels (simulates a dark cave so glow pops)."""
    pad = halo_radius + 1 if glow else 0
    c = cv.pad(pad) if pad else cv
    H, W = c.h * scale, c.w * scale
    base = _bg(W, H, bg, scale)

    rgb = c.px[:, :, :3].astype(np.float32) / 255
    a = c.px[:, :, 3:4].astype(np.float32) / 255
    if ambient < 1:
        lit = ambient + (1 - ambient) * np.clip(c.emit, 0, 1)[..., None]
        rgb = rgb * lit

    def up(x):
        return np.repeat(np.repeat(x, scale, 0), scale, 1)

    out = base
    if glow in ("pixel", "both"):
        out = out + up(pixel_halo(c, halo_radius, halo_strength)) * (1 - up(a) * 0.0)
    out = out * (1 - up(a)) + up(rgb) * up(a)
    if glow in ("pixel", "both"):
        # light spills slightly onto opaque neighbours too
        out = out + up(pixel_halo(c, halo_radius, halo_strength * 0.35)) * up(a)
    if glow in ("soft", "both"):
        out = out + soft_bloom(c, scale, halo_radius + 1, bloom_strength)
    img = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGB")

    if grid and scale >= 6:
        d = ImageDraw.Draw(img)
        gc = (0, 0, 0)
        for x in range(0, W + 1, scale):
            d.line([(x, 0), (x, H)], fill=gc + (0,), width=1)
        for y in range(0, H + 1, scale):
            d.line([(0, y), (W, y)], fill=gc + (0,), width=1)
        img = Image.blend(Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)), img, 0.25)
        # coordinate ticks every 4px so pixels can be addressed precisely
        d = ImageDraw.Draw(img)
        f = _font(max(9, scale // 2 + 4))
        for x in range(0, c.w, 4):
            d.text((x * scale + 2, 1), str(x - pad), fill=(255, 40, 40), font=f)
        for y in range(4, c.h, 4):
            d.text((1, y * scale + 1), str(y - pad), fill=(255, 40, 40), font=f)
    return img


def tiled(cv, n=3, scale=4, bg="sky"):
    big = cv.__class__(cv.w * n, cv.h * n)
    for j in range(n):
        for i in range(n):
            big.paste(cv, i * cv.w, j * cv.h)
    return compose(big, scale=scale, bg=bg)


def sheet(panels, title=None, pad=16, bg=(30, 28, 38)):
    """panels: list of (label, PIL image). Lays out left-to-right, wrapping at ~1800px."""
    f = _font(15)
    rows, row, wsum = [], [], 0
    for p in panels:
        if row and wsum + p[1].width + pad > 1800:
            rows.append(row)
            row, wsum = [], 0
        row.append(p)
        wsum += p[1].width + pad
    if row:
        rows.append(row)
    top = 34 if title else 0
    W = max(sum(p[1].width + pad for p in r) + pad for r in rows)
    H = top + sum(max(p[1].height for p in r) + pad + 22 for r in rows) + pad
    out = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(out)
    if title:
        d.text((pad, 8), title, fill=(235, 235, 245), font=_font(20))
    y = top + pad
    for r in rows:
        x = pad
        for label, im in r:
            d.text((x, y), label, fill=(200, 200, 215), font=f)
            out.paste(im, (x, y + 20))
            x += im.width + pad
        y += max(p[1].height for p in r) + pad + 22
    return out


def review(cv, name, scale=None, tile=False, glow=None, ambient=0.55):
    """Standard review sheet: zoom+grid, lit scene(s), true sizes, optional tiling."""
    if scale is None:
        scale = max(4, min(16, 480 // max(cv.w, cv.h)))
    has_glow = glow if glow is not None else bool((cv.emit > 0).any())
    panels = [("zoom + grid", compose(cv, scale, "checker", grid=True))]
    if has_glow:
        panels.append(("cave, pixel halo", compose(cv, scale, "dark", glow="pixel", ambient=ambient)))
        panels.append(("cave, halo+bloom", compose(cv, scale, "dark", glow="both", ambient=ambient)))
    else:
        panels.append(("day", compose(cv, scale, "sky")))
        panels.append(("cave wall", compose(cv, scale, "cave")))
    for s in (1, 2, 3):
        panels.append((f"{s}x", compose(cv, s, "dark" if has_glow else "sky",
                                        glow="both" if has_glow else None,
                                        ambient=ambient if has_glow else 1.0)))
    if tile:
        panels.append(("3x3 tiling @4x", tiled(cv, 3, 4)))
    return sheet(panels, f"{name}  ({cv.w}x{cv.h}px, {len(cv.colours())} colours)")


def onion(frames, scale=8):
    """All frames overlaid at low opacity: shows the motion path / jitter."""
    import numpy as np
    w, h = frames[0].w, frames[0].h
    acc = _bg(w * scale, h * scale, "checker", scale)
    for i, f in enumerate(frames):
        im = np.asarray(f.image(scale), np.float32) / 255
        a = im[:, :, 3:4] * 0.35
        hue = np.array([1.0 - i / len(frames), 0.3, i / len(frames)], np.float32)
        acc = acc * (1 - a) + (im[:, :, :3] * 0.5 + hue * 0.5) * a
    return Image.fromarray((np.clip(acc, 0, 1) * 255).astype(np.uint8), "RGB")


def anim_review(frames, name, scale=6, bg="sky"):
    panels = [(f"f{i}", compose(f, scale, "checker", grid=(i == 0))) for i, f in enumerate(frames)]
    panels.append(("onion skin", onion(frames, scale)))
    strip2 = Image.new("RGB", (frames[0].w * 2 * len(frames), frames[0].h * 2))
    for i, f in enumerate(frames):
        strip2.paste(compose(f, 2, bg), (i * frames[0].w * 2, 0))
    panels.append(("2x strip", strip2))
    return sheet(panels, f"{name}  ({len(frames)} frames, {frames[0].w}x{frames[0].h})")


def save_gif(frames, path, scale=4, bg="sky", ms=90):
    ims = [compose(f, scale, bg) for f in frames]
    ims[0].save(path, save_all=True, append_images=ims[1:], duration=ms, loop=0)


def strip_png(frames):
    s = Image.new("RGBA", (frames[0].w * len(frames), frames[0].h))
    for i, f in enumerate(frames):
        s.paste(f.image(), (i * f.w, 0))
    return s

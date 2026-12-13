"""Glow effects.

pixel_halo: a stepped, low-res halo drawn at sprite resolution (pixel-art friendly;
            looks like baked light in the sprite).
soft_bloom: smooth additive bloom at display resolution (what an engine's
            light/bloom pass would add on top in-game).
Both are driven by the canvas's emissive channel.
"""
import numpy as np
from PIL import Image, ImageFilter


def _emit_rgb(cv, tint=None, boost=1.0):
    rgb = cv.px[:, :, :3].astype(np.float32) / 255.0
    if tint is not None:
        rgb = np.broadcast_to(np.array(tint[:3], np.float32) / 255.0, rgb.shape).copy()
    e = np.clip(cv.emit * (cv.px[:, :, 3] > 0), 0, 1)[..., None]
    return rgb * e * boost, e[..., 0]


def pixel_halo(cv, radius=3, strength=0.55, bands=3, tint=None):
    """Return float RGB (h,w,3) additive light at sprite resolution, quantised into
    `bands` discrete steps so it reads as pixel art."""
    src, e = _emit_rgb(cv, tint)
    h, w = e.shape
    acc = np.zeros((h, w, 3), np.float32)
    best = np.zeros((h, w), np.float32)
    r = radius
    pad = np.pad(src, ((r, r), (r, r), (0, 0)))
    epad = np.pad(e, ((r, r), (r, r)))
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d = (dx * dx + dy * dy) ** 0.5
            if d > r + 0.3:
                continue
            fall = max(0.0, 1.0 - d / (r + 1))
            sl_e = epad[r + dy:r + dy + h, r + dx:r + dx + w] * fall
            sl_c = pad[r + dy:r + dy + h, r + dx:r + dx + w]
            upd = sl_e > best
            best = np.where(upd, sl_e, best)
            # colour weighted by the brightest contributing emitter
            cnorm = sl_c / np.maximum(epad[r + dy:r + dy + h, r + dx:r + dx + w, None], 1e-6)
            acc = np.where(upd[..., None], cnorm, acc)
    q = np.ceil(best * bands) / bands          # stepped falloff
    q[best <= 0] = 0
    return acc * (q * strength)[..., None]


def soft_bloom(cv, scale, radius=4.0, strength=0.9, tint=None):
    """Return float RGB at display resolution (h*scale, w*scale, 3)."""
    src, _ = _emit_rgb(cv, tint)
    im = Image.fromarray((np.clip(src, 0, 1) * 255).astype(np.uint8), "RGB")
    im = im.resize((cv.w * scale, cv.h * scale), Image.NEAREST)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(radius * scale * 0.5)), np.float32) / 255
    b = np.asarray(im.filter(ImageFilter.GaussianBlur(radius * scale * 1.4)), np.float32) / 255
    return (a * 0.6 + b * 0.8) * strength

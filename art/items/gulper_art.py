"""Gulper Gun (imported by items.py): the gun icon and its shot, a navy-blue gulper eel.

The shot is drawn navy with a glowing cyan tail tip, so it never reads as a real (black) gulper
eel. `gulper_shot.png`: 16 angle frames for gun_shot.gd (turtle_guns.shot_sheet).
"""
import math

from pixelkit import ramp

from material_art import draw
import turtle_guns as _tg

NAVY = ramp("gulper_navy", "#3a5cd0", dark=2, light=2)
MAW = (18, 10, 30, 255)
GLOW = ramp("gulper_glow", "#5ff0ff", dark=1, light=2)
JUL = ramp("gulper_julium", "#f0a8e0", dark=2, light=2)


def _eel(lx, ly):
    """Facing +x: a huge gaping jaw at the front, a thin whip tail behind with a glowing tip."""
    if 0.0 <= lx <= 9.0:                                     # the head: jaws open into a wedge
        t = lx / 9.0
        outer = 1.6 + 3.6 * t
        if abs(ly) <= outer:
            inner = max(0.0, (t - 0.25) * 4.2)                # the gape widens toward the front
            if abs(ly) < inner:
                if abs(abs(ly) - inner) < 0.8 and int(lx * 2) % 2 == 0:
                    return ((235, 240, 255, 255), 0.3)        # teeth
                return (MAW, 0.0)
            if 1.0 < lx < 2.6 and -2.2 < ly < -0.8:
                return (GLOW[3], 0.9)                         # eye
            return (NAVY[3] if ly < 0 else NAVY[1], 0.15)
    if -11.0 <= lx < 0.0:                                     # the tail, tapering, with a slight wave
        w = 1.5 * (1.0 + lx / 11.0) + 0.45
        mid = 0.9 * math.sin(lx * 0.6)
        if abs(ly - mid) <= w:
            if lx < -9.0:
                return (GLOW[2], 1.0)                         # the glowing tail tip
            return (NAVY[2] if ly < mid else NAVY[0], 0.1)
    return None


def shots():
    return {"gulper_shot": _tg.shot_sheet(_eel, 26)}


def icons():
    # a navy julium-trimmed gun whose muzzle is a gaping gulper jaw (points right)
    return {"gulper_gun": draw([
        "..........nnnN.",
        ".........nNmmmN",
        "..nnnnnnnNmm...",
        ".nNNNNNNNNm....",
        ".nNjjjjNNNm....",
        ".nnnnnnnnNmm...",
        "...nnN...nNmmmN",
        "...nNn....nnnN.",
        "...nnn.........",
    ], {"n": (NAVY, 0), "N": (NAVY, 2), "j": (JUL, 1, 0.8)}, {"m": (MAW,)})}


def art(outline):
    return {k: outline(cv, darken=3) for k, cv in icons().items()}

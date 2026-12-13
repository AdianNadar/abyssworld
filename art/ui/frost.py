"""Cold-status art (Arctic Waters temperature mechanic).

  chilled_icon : 20x20 HUD debuff icon (UI pixels, 1:1): a framed tile with a six-armed
                 snowflake. The HUD shows it under the hotbar while you are chilled, with the
                 current stage and speed penalty beside it. Cold has no on-screen frost.
  ice_bit      : tiny drifting ice fragment (Arctic water particles, falling ice chips).
"""
import math
import random

import numpy as np

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest

EXPORT = {"chilled_icon": "game/assets/ui/chilled_icon.png", "ice_bit": "game/assets/fx/ice_bit.png"}
REVIEW = ["chilled_icon"]
W, H = 320, 180


FLAKE = [
    "......#......",
    "....o.#.o....",
    "..#..###..#..",
    "...#..#..#...",
    ".o..#.#.#..o.",
    "..#..###..#..",
    "#############",
    "..#..###..#..",
    ".o..#.#.#..o.",
    "...#..#..#...",
    "..#..###..#..",
    "....o.#.o....",
    "......#......",
]


def chilled_icon():
    """Debuff tile: deep-blue frosted panel with a bevelled rim and a crisp snowflake."""
    fr = ramp("chill_frame", "#3a6a9a", dark=2, light=2)
    cv = Canvas(20, 20)
    cv.rect(0, 0, 19, 19, fr[0])
    cv.rect(1, 1, 18, 18, fr[1])
    for y in range(2, 18):
        for x in range(2, 18):
            cv.set(x, y, fr[2])
    cv.line(1, 1, 18, 1, fr[3]); cv.line(1, 1, 1, 18, fr[3])
    cv.line(2, 18, 18, 18, fr[0]); cv.line(18, 2, 18, 18, fr[0])
    for y, row in enumerate(FLAKE):
        for x, ch in enumerate(row):
            if ch == "#":
                cv.set(x + 3, y + 3, (236, 248, 255))
            elif ch == "o":
                cv.set(x + 3, y + 3, (150, 206, 246))
    cv.set(9, 9, (255, 255, 255))
    return cv


def ice_bit():
    i = ramp("icebit", "#c8e4f6", dark=1, light=1)
    cv = Canvas(3, 3)
    cv.set(1, 0, i[1]); cv.set(0, 1, i[1]); cv.set(1, 1, i[2]); cv.set(2, 1, i[0]); cv.set(1, 2, i[0])
    return cv


def build():
    write_manifest("assets/ui/cold_ui.json", [
        {"name": "chilled_icon", "category": "ui", "file": "assets/ui/chilled_icon.png",
         "desc": "Chilled debuff icon: shown under the hotbar while you are cold (Arctic Waters), with the stage (Chilly / Cold / Freezing) and the current speed penalty."},
        {"name": "ice_bit", "category": "fx", "file": "assets/fx/ice_bit.png",
         "desc": "Tiny ice fragment: drifts through Arctic water and falls in slow showers from iceberg undersides."}])
    return {"chilled_icon": chilled_icon(), "ice_bit": ice_bit()}

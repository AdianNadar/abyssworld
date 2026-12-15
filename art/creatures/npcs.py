"""NPCs -> game/assets/creatures/npcs/<name>.png + npcs.json (creature class `npc`).

Sheets face right; frames side by side, 24 x 18 (a 16 x 16 body - 2 x 2 blocks - plus room
for the outline and the trident poking out).
  merfolk_boy        the Cursed Merfolk Boy (merfolk_boy.gd): the first NPC you meet. Lives by
                     the Tide Beacon (spawn), follows you a little, fights with a tiny trident,
                     respawns at the beacon 5 s after he dies.
  merfolk_boy_harry  the same boy half a tile (4 px) shorter: used when his name is Harry.
Frames: 0-1 idle (treading water, tail sway), 2-3 swim (horizontal, tail kick),
        4 jab wind-up, 5 jab (trident thrust out), 6 hurt.
"""
from pixelkit import Canvas, ramp, R
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import finish

EXPORT = {}
REVIEW = ["npcs_lineup"]

HAIR = ramp("boy_hair", "#e8c060", dark=2, light=2)      # blonde
EYE = (54, 120, 236)                                       # blue eyes
WHITE = (236, 240, 248)
SKIN = R.skin
TAIL = ramp("boy_tail", "#3a9ad0", dark=2, light=2)
FIN = ramp("boy_fin", "#8ad8f0", dark=2, light=2)
SHAFT = ramp("boy_shaft", "#a8784a", dark=2, light=1)
PRONG = ramp("boy_prong", "#d8dce8", dark=2, light=1)
BELT = ramp("boy_belt", "#f0e6d0", dark=2, light=1)

FW, FH = 24, 18
NAMES = ["Finn", "Harry", "Mikey", "Grif", "Puff", "Karp", "Pebb"]


def _head(cv, cx, top, flip_hair=0):
    """A 7 x 6 side-view head facing right, top-left at (cx - 3, top)."""
    x0 = cx - 3
    cv.rect(x0 + 1, top + 1, x0 + 5, top + 5, SKIN[2])
    cv.set(x0 + 6, top + 3, SKIN[2])                          # nose
    cv.set(x0 + 2, top + 5, SKIN[1])                          # jaw shade
    cv.set(x0 + 5, top + 5, SKIN[1])
    cv.rect(x0 + 1, top, x0 + 5, top, HAIR[2])                # blonde mop
    cv.rect(x0, top + 1, x0 + 5, top + 1, HAIR[3])
    cv.set(x0 + 6, top + 1, HAIR[2])                          # fringe over the brow
    cv.rect(x0, top + 2, x0 + 1, top + 4, HAIR[2])            # back of the head
    cv.set(x0 - 1 + flip_hair, top + 3, HAIR[1])              # a strand drifting behind
    cv.set(x0 + 2, top, HAIR[4])
    cv.set(x0 + 3, top + 1, HAIR[4])
    cv.set(x0 + 1, top + 4, FIN[3])                           # little ear fin, tucked in the hair
    cv.set(x0 + 4, top + 3, EYE)                              # blue eye
    cv.set(x0 + 4, top + 2, SKIN[3])


def _trident_up(cv, x, top, bottom):
    cv.line(x, top + 2, x, bottom, SHAFT[2])
    for (dx, dy) in ((-1, 0), (-1, 1), (0, -1), (0, 0), (1, 0), (1, 1)):
        cv.set(x + dx, top + 1 + dy, PRONG[2] if dy < 1 else PRONG[1])
    cv.set(x, top, PRONG[3])


def _trident_side(cv, x0, x1, y):
    cv.line(x0, y, x1 - 2, y, SHAFT[2])
    cv.line(x1 - 2, y - 1, x1 - 2, y + 1, PRONG[1])
    for dy in (-1, 0, 1):
        cv.line(x1 - 1, y + dy, x1 if dy == 0 else x1 - 1, y + dy, PRONG[2])
    cv.set(x1, y, PRONG[3])


def upright(f, short=0, pose="idle"):
    """Treading water upright. f = sway phase; short = px taken off the tail (Harry)."""
    cv = Canvas(FW, FH - short)
    cx = 11
    sway = (0, 1)[f % 2] if pose == "idle" else 0
    _head(cv, cx, 1, flip_hair=sway)
    cv.rect(cx - 2, 7, cx + 1, 9, SKIN[2])                    # torso
    cv.set(cx - 2, 9, SKIN[1])
    cv.set(cx + 1, 8, SKIN[3])                                # chest light
    cv.line(cx - 3, 8, cx - 3, 10, SKIN[1])                   # back arm
    cv.rect(cx - 2, 10, cx + 1, 10, BELT[2])                  # pearl belt
    cv.set(cx, 10, BELT[3])
    tail_end = 14 - short
    for i, y in enumerate(range(11, tail_end + 1)):           # tail, swaying near the end
        off = sway if y > 12 - short // 2 else 0
        w = 4 if i < 2 else (3 if y < tail_end else 2)
        x0 = cx - 2 + off + (1 if i >= 2 else 0)
        cv.rect(x0, y, x0 + w - 1, y, TAIL[2])
        cv.set(x0, y, TAIL[1])
        if (y + i) % 2 == 0:
            cv.set(x0 + 1, y, TAIL[3])                        # scale glints
    fy = tail_end + 1                                         # the fluke
    fx = cx - 1 + sway
    cv.line(fx - 2, fy, fx + 2, fy, FIN[2])                   # a fan, not feet
    cv.set(fx, fy, FIN[1])
    cv.line(fx - 3, fy + 1, fx - 2, fy + 1, FIN[3])
    cv.line(fx + 2, fy + 1, fx + 3, fy + 1, FIN[3])
    if pose == "idle":
        cv.line(cx + 1, 8, cx + 4, 9, SKIN[2])                # front arm holding the trident
        _trident_up(cv, cx + 5, 2 + sway, 14 - short)
    elif pose == "wind":
        cv.line(cx + 1, 8, cx + 1, 10, SKIN[2])               # arm drawn back
        _trident_side(cv, cx - 6, cx + 6, 9)
    elif pose == "jab":
        cv.line(cx + 1, 8, cx + 5, 8, SKIN[2])                # arm thrust out
        _trident_side(cv, cx + 2, FW - 2, 8)
    elif pose == "hurt":
        cv.line(cx + 1, 7, cx + 3, 6, SKIN[2])                # flinching, arm up
        _trident_up(cv, cx + 5, 1, 12 - short)
        cv.set(cx + 2, 4, (220, 60, 70))                      # a wince
    return finish(cv)


def swim(f, short=0):
    """Swimming level, head right; f = kick phase (tail up / down)."""
    cv = Canvas(FW, FH - short)
    hy = 4 - (short // 2 if short else 0)
    _head(cv, 17, hy)
    by = hy + 4                                               # body row
    cv.rect(10, by, 15, by + 2, SKIN[2])                      # torso, level
    cv.line(10, by + 2, 15, by + 2, SKIN[1])
    cv.rect(9, by, 9, by + 2, BELT[2])
    kick = (-1, 1)[f % 2]
    tail_len = 6 - short // 2
    for i in range(tail_len):                                 # tail behind, kicking at the end
        x = 8 - i
        y = by + (kick if i >= tail_len - 2 else 0) + (1 if i >= 2 else 0)
        cv.line(x, y, x, y + (1 if i < tail_len - 1 else 0), TAIL[2])
        if i % 2 == 0:
            cv.set(x, y, TAIL[3])
    tx = 8 - tail_len
    ty = by + 1 + kick
    cv.line(tx, ty - 2, tx, ty + 2, FIN[2])                   # fluke, edge-on
    cv.set(tx - 1, ty - 2, FIN[3])
    cv.set(tx - 1, ty + 2, FIN[3])
    _trident_side(cv, 11, FW - 2, by + 3)                     # trident held along the body
    return finish(cv)


def frames(short=0):
    return [upright(0, short), upright(1, short), swim(0, short), swim(1, short),
            upright(0, short, "wind"), upright(0, short, "jab"), upright(0, short, "hurt")]


def _sheet(frs):
    w, h = frs[0].w, max(f.h for f in frs)
    cv = Canvas(w * len(frs), h)
    for i, f in enumerate(frs):
        cv.paste(f, i * w, h - f.h)                           # frames share the bottom line
    return cv


def build():
    out = {}
    normal = _sheet(frames())
    harry = _sheet(frames(4))
    out["merfolk_boy"] = normal
    out["merfolk_boy_harry"] = harry
    EXPORT["merfolk_boy"] = "game/assets/creatures/npcs/merfolk_boy.png"
    EXPORT["merfolk_boy_harry"] = "game/assets/creatures/npcs/merfolk_boy_harry.png"
    entries = [dict(
        name="merfolk_boy", category="creature", file="assets/creatures/npcs/merfolk_boy.png", frames=7,
        frame_size=[normal.w // 7, normal.h], short_file="assets/creatures/npcs/merfolk_boy_harry.png",
        behaviour="npc", ai="npc", npc=True, cls="npc", title="Cursed Merfolk Boy", biome="reef",
        disposition="friendly", hp=20, damage=4, reach=14, attack_cooldown=0.9, speed=46,
        notice=80, fight=40, leash=144, respawn=5.0, aggro_bonus=1.5, names=NAMES,
        drops=[["mermaid_scale", 1.0, 1, 1]], only_drops=True,
        lines=[
            "I love exploring rock pools, take me some day",
            "The ocean is so vast wow, tell me more stories",
            "Don't hurt the turtles they're cute",
            "I feel like I've done this before, like a million times",
            "I'm bored do something :P",
            "I hear pirates in the distance.. maybe they have buried treasure.",
            "I think your armour is too big for me",
            "If you give me a weapon maybe I'll not die as much.",
            "If you had shark fins I bet you could swim faster.",
            "I think I remember breathing air, felt weird",
            "There's alot of pearl types, so go collect em all for me.",
            "If you'd protect me I think I'd like you more hehe",
            "I don't know how I got here but looks like I'm here to stay",
        ],
        desc="Cursed Merfolk Boy: the first NPC you meet. A blonde, blue-eyed merfolk boy (2 x 2 blocks) who "
             "lives by the Tide Beacon. His name is one of Finn, Harry, Mikey, Grif, Puff, Karp or Pebb, picked "
             "once per world (Harry is half a tile shorter). Within 10 blocks he swims over to you and follows a "
             "little, but never strays far from spawn. Right-click him (or click right on him, even with a weapon "
             "in hand) to talk; he shares tips and odd thoughts. He jabs anything that comes within 5 blocks with "
             "his tiny trident and flees from danger. Creatures notice him from 50% further than they notice you. "
             "20 life; when he dies (red message) his flesh and bones pull back together at the beacon 5 s later. "
             "Kill him yourself and he drops a Mermaid Scale.")]
    write_manifest("assets/creatures/npcs.json", tag(entries))
    lin = Canvas(normal.w + 4, normal.h * 2 + 6)
    lin.paste(normal, 2, 2)
    lin.paste(harry, 2, normal.h + 4 + (normal.h - harry.h))
    out["npcs_lineup"] = lin
    return out

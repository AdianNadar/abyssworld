"""Title screen + menu art.

  logo        : the ABYSSAL wordmark (chunky bevelled letters, sunlit cyan at the top sinking
                to deep blue, dark outline, a glowing anglerfish lure dangling over the Y).
                Drawn 3x on the 640x360 menu.
  logo_glow   : its additive halo (pulses on the loading screen and title).
  settings_icon: 24x24 HUD button (top bar, beside the Fishapedia): a brass gear.
"""
from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest

EXPORT = {"logo": "game/assets/ui/logo.png",
          "logo_glow": "game/assets/ui/logo_glow.png",
          "settings_icon": "game/assets/ui/settings_icon.png"}
REVIEW = list(EXPORT)

LETTERS = {
    "A": """
....xx....
...xxxx...
...xxxx...
..xxx.xx..
..xx..xx..
.xxx..xxx.
.xx....xx.
.xxxxxxxx.
xxxxxxxxxx
xxx....xxx
xx......xx
xx......xx
xx......xx
""",
    "B": """
xxxxxxx..
xxxxxxxx.
xx....xxx
xx.....xx
xx....xxx
xxxxxxxx.
xxxxxxxx.
xx....xxx
xx.....xx
xx.....xx
xx....xxx
xxxxxxxx.
xxxxxxx..
""",
    "Y": """
xx......xx
xxx....xxx
.xx....xx.
.xxx..xxx.
..xx..xx..
..xxxxxx..
...xxxx...
....xx....
....xx....
....xx....
....xx....
...xxxx...
...xxxx...
""",
    "S": """
..xxxxxx.
.xxxxxxxx
xxx....xx
xx.......
xxx......
.xxxxxx..
..xxxxxx.
......xxx
.......xx
.......xx
xx....xxx
xxxxxxxx.
.xxxxxx..
""",
    "L": """
xx.......
xx.......
xx.......
xx.......
xx.......
xx.......
xx.......
xx.......
xx.......
xx.......
xx.......
xxxxxxxxx
xxxxxxxxx
""",
}
WORD = "ABYSSAL"
EDGE = (6, 10, 22, 255)
TOP = 9            # rows above the letters (room for the lure)


def _mask():
    rows = {k: [r for r in v.strip("\n").split("\n")] for k, v in LETTERS.items()}
    w = sum(len(rows[c][0]) for c in WORD) + 2 * (len(WORD) - 1)
    m = set()
    x = 0
    for c in WORD:
        for y, r in enumerate(rows[c]):
            for i, ch in enumerate(r):
                if ch == "x":
                    m.add((x + i, y))
        x += len(rows[c][0]) + 2
    return m, w, 13, rows


def logo():
    m, w, h, rows = _mask()
    body = ramp("logo_body", "#2aa8cc", dark=3, light=3)          # 7 tones, dark -> light
    cv = Canvas(w + 4, h + TOP + 4)
    ox, oy = 2, TOP + 2
    for (x, y) in m:                                               # outline
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if (x + dx, y + dy) not in m:
                    cv.set(ox + x + dx, oy + y + dy, EDGE)
    for (x, y) in m:
        t = y / (h - 1)
        i = int(round((1 - t) * 4.6)) + 1                          # light top -> deep bottom
        if (x, y - 1) not in m:
            i += 2                                                 # bevel: sunlit top edges
        elif (x, y + 1) not in m:
            i -= 1
        if (x - 1, y) not in m and i < 6:
            i += 1                                                 # left rims catch light
        if (x + y * 3) % 11 == 0 and 2 < y < h - 2:
            i += 1                                                 # a little shimmer
        cv.set(ox + x, oy + y, body[max(0, min(6, i))])
    # the lure: a thin stalk curling up out of the Y's left arm, a glowing bulb on the end
    ycol = sum(len(rows[c][0]) + 2 for c in WORD[:2]) + ox
    stalk = (98, 84, 120, 255)
    pts = [(ycol + 1, oy - 1), (ycol + 1, oy - 2), (ycol + 2, oy - 3), (ycol + 2, oy - 4), (ycol + 3, oy - 5),
           (ycol + 4, oy - 6), (ycol + 5, oy - 6), (ycol + 6, oy - 5)]
    for p in pts:
        cv.set(p[0], p[1], stalk)
    bx, by = ycol + 6, oy - 3
    bulb = ramp("logo_lure", "#7af0d8", dark=1, light=2)
    cv.ellipse(bx, by, 1, 1, bulb[1])
    cv.set(bx, by, bulb[3])
    cv.set(bx - 1, by - 1, bulb[2])
    return cv


def logo_glow():
    base = logo()
    w, h = base.w, base.h
    cv = Canvas(w, h)
    lit = {(x, y) for y in range(h) for x in range(w) if base.get(x, y)[3] > 0 and base.get(x, y)[:3] != EDGE[:3]}
    m, _, _, rows = _mask()
    ycol = sum(len(rows[c][0]) + 2 for c in WORD[:2]) + 2
    bulb = (ycol + 6, TOP + 2 - 3)
    for y in range(h):
        for x in range(w):
            d = min((abs(x - px) + abs(y - py) for (px, py) in lit if abs(x - px) <= 3 and abs(y - py) <= 3), default=9)
            a = {0: 0, 1: 120, 2: 70, 3: 30}.get(d, 0)
            bd = abs(x - bulb[0]) + abs(y - bulb[1])
            if bd <= 4:
                a = max(a, (0, 255, 200, 140, 70)[bd])
                cv.set(x, y, (140, 255, 220, a))
            elif a:
                cv.set(x, y, (70, 190, 255, a))
    return cv


GEAR = """
.........aa.........
.....aa..ab..aa.....
.....abaabbaabb.....
.....abbbbbbbbb.....
..aa.abbbbbbbbb.aa..
..abbbbbbccbbbbbbb..
...abbbcc..ccbbbb...
...abbc......cbbb...
.aabbc........cbbbb.
.abbbc........cbbbb.
.abbbc........cbbbc.
.ccbbc........cbbcc.
...cbbc......cbbc...
...cbbbcc..ccbbbc...
..cbbbbbbccbbbbbbc..
..cc.cbbbbbbbbc.cc..
.....cbbbbbbbbc.....
.....cbccbbccbc.....
.....cc..cc..cc.....
....................
"""


def settings_icon():
    """24x24 button: dark rim tile with a brass gear (like the Fishapedia book button)."""
    rim = ramp("set_rim", "#3a6c9a", dark=2, light=2)
    ins = ramp("buff_in", "#1c3456", dark=2, light=1)
    brass = ramp("gear_brass", "#d0a040", dark=2, light=2)
    cv = Canvas(24, 24)
    cv.rect(0, 0, 23, 23, rim[0])
    cv.rect(1, 1, 22, 22, rim[2])
    for y in range(2, 22):
        for x in range(2, 22):
            cv.set(x, y, ins[1] if (x + y) % 7 else ins[2])
    cv.line(1, 1, 22, 1, rim[4]); cv.line(1, 1, 1, 22, rim[3])
    cv.line(2, 22, 22, 22, rim[1]); cv.line(22, 2, 22, 22, rim[1])
    cv.draw_ascii([r for r in GEAR.strip("\n").split("\n")], {"a": brass[4], "b": brass[2], "c": brass[0]}, 2, 2)
    return cv


def build():
    write_manifest("assets/ui/menu.json", [
        {"name": "logo", "category": "ui", "file": "assets/ui/logo.png",
         "desc": "ABYSSAL wordmark for the loading and title screens: chunky bevelled letters, sunlit cyan sinking to deep blue, dark outline, an anglerfish lure glowing over the Y. Drawn 3x."},
        {"name": "logo_glow", "category": "ui", "file": "assets/ui/logo_glow.png",
         "desc": "Additive halo for the logo (pulses behind it; the lure bulb glows brightest)."},
        {"name": "settings_icon", "category": "ui", "file": "assets/ui/settings_icon.png",
         "desc": "24x24 HUD button beside the Fishapedia: a brass gear. Click it to pause and open the settings menu (Resume / Save & Leave)."},
    ])
    return {"logo": logo(), "logo_glow": logo_glow(), "settings_icon": settings_icon()}

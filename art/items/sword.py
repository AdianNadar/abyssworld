"""Abyssal blade: dark steel-blue blade with a glowing cyan edge, built from lines."""
from pixelkit import Canvas, R, shade


def build():
    cv = Canvas(30, 30)
    n = 17
    for i in range(n):                     # blade runs up-right from (9,20)
        x, y = 9 + i, 20 - i
        tip = i >= n - 2
        cv.set(x, y, R.abyss[4] if not tip else R.crystal[4], 0.0 if not tip else 1.0)
        cv.set(x, y - 1, R.crystal[4], 1.0)            # lit/glowing edge (upper-left)
        if not tip:
            cv.set(x + 1, y, R.abyss[3])                # body
            if i < n - 3:
                cv.set(x + 1, y + 1, R.abyss[2])        # shadow edge (lower-right)
    # fuller (groove) down the middle, faintly glowing
    for i in range(2, n - 4, 1):
        if i % 3:
            cv.set(9 + i, 20 - i, R.crystal[2], 0.6)
    # crossguard along the perpendicular (1,1) direction
    for j in range(-3, 4):
        cv.set(8 + j, 21 + j - 1, R.violet[3 if j < 0 else 2])
        cv.set(8 + j + 1, 21 + j - 1, R.violet[1])
    cv.set(5, 17, R.violet[4]); cv.set(11, 23, R.violet[2])
    # grip (wrapped)
    for i in range(1, 5):
        x, y = 8 - i, 21 + i
        cv.set(x, y, R.mud[3] if i % 2 else R.mud[2])
        cv.set(x + 1, y, R.mud[1])
    # pommel gem
    cv.rect(2, 26, 3, 27, R.magenta[3], emit=1.0)
    cv.set(2, 26, R.magenta[5], 1.0)
    cv.set(3, 27, R.magenta[1], 0.6)
    return shade.outline(cv, darken=3)

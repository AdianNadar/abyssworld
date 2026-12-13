"""Character rig: hand-drawn head/torso parts + procedural limbs driven by a pose.

Efficiency model:
  * parts (head, torso) are drawn ONCE as ASCII with role letters
  * a Look maps roles -> ramps, so NPCs are palette/part swaps
  * animations are pose tables (or gait functions) -> any number of frames
Z-order (facing right): back arm, back leg, torso, front leg, head, front arm.
Each layer is shaded + outlined separately so overlapping limbs stay readable.
"""
import math

from .canvas import Canvas
from . import shade
from .palette import step, ramp

FRAME_W, FRAME_H = 24, 42

# role letter -> (look slot, ramp index offset from base). Base index resolved per ramp.
ROLES = {
    "h": ("hair", -1), "H": ("hair", 0), "J": ("hair", 1),
    "s": ("skin", -1), "S": ("skin", 0), "T": ("skin", 1),
    "w": ("eye_white", 0), "p": ("eye", 0),
    "a": ("shirt", -2), "b": ("shirt", -1), "c": ("shirt", 0), "d": ("shirt", 1),
    "k": ("belt", 0), "K": ("belt", 1),
    "q": ("pants", -1), "Q": ("pants", 0), "R": ("pants", 1),
}


class Look:
    """slot -> Ramp (base tone = middle of ramp unless base= given)."""

    def __init__(self, **slots):
        self.slots = slots

    def c(self, slot, off=0):
        r = self.slots[slot]
        if isinstance(r, tuple):            # a flat colour
            return r
        base = len(r) // 2
        return r[max(0, min(len(r) - 1, base + off))]

    def key(self):
        return {ch: self.c(slot, off) for ch, (slot, off) in ROLES.items() if slot in self.slots}


def capsule(cv, a, b, r, colour):
    (x0, y0), (x1, y1) = a, b
    for y in range(int(min(y0, y1) - r - 1), int(max(y0, y1) + r + 2)):
        for x in range(int(min(x0, x1) - r - 1), int(max(x0, x1) + r + 2)):
            vx, vy = x1 - x0, y1 - y0
            L = vx * vx + vy * vy
            t = 0 if L == 0 else max(0, min(1, ((x - x0) * vx + (y - y0) * vy) / L))
            d = math.hypot(x - (x0 + vx * t), y - (y0 + vy * t))
            if d <= r:
                cv.set(x, y, colour)


def ik(root, target, l1, l2, bend):
    """Two-bone IK. bend=+1 joint points forward (+x, knees), -1 backward (elbows)."""
    dx, dy = target[0] - root[0], target[1] - root[1]
    d = max(1e-3, min(math.hypot(dx, dy), l1 + l2 - 1e-3))
    a = math.atan2(dy, dx)
    k = math.acos(max(-1, min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))))
    ang = a - bend * k
    return (root[0] + l1 * math.cos(ang), root[1] + l1 * math.sin(ang))


class Pose:
    def __init__(self, bob=0, feet=((0, 0), (0, 0)), hands=((0, 0), (0, 0))):
        self.bob = bob          # body y offset (+ = down)
        self.feet = feet        # (back, front) foot offsets from rest (dx, lift)
        self.hands = hands      # (back, front) hand offsets from rest (dx, dy)


class Rig:
    def __init__(self, look, head, torso, head_at=(7, 3), torso_at=(8, 15),
                 hip=(12, 26), shoulder=(12, 17), thigh=6.0, shin=6.5,
                 upper=4.5, fore=4.5, leg_r=1.05, arm_r=1.0):
        self.look = look
        self.head, self.torso = head, torso
        self.head_at, self.torso_at = head_at, torso_at
        self.hip, self.shoulder = hip, shoulder
        self.thigh, self.shin, self.upper, self.fore = thigh, shin, upper, fore
        self.leg_r, self.arm_r = leg_r, arm_r

    # ------------------------------------------------------------------
    def _layer(self):
        return Canvas(FRAME_W, FRAME_H)

    def _finish(self, cv, darken=0):
        shade.light(cv, (-1, -1), hi=1, lo=1)
        if darken:
            cv.px[cv.opaque] = [step(tuple(p), -darken) for p in cv.px[cv.opaque]]
        return shade.outline(cv, darken=3)

    def _leg(self, back, pose):
        L = self.look
        i = 0 if back else 1
        fdx, lift = pose.feet[i]
        hx = self.hip[0] + (-0.5 if back else 0.5)
        hy = self.hip[1] + pose.bob
        foot = (hx + fdx, FRAME_H - 4 - lift)
        knee = ik((hx, hy), foot, self.thigh, self.shin, +1)
        cv = self._layer()
        capsule(cv, (hx, hy), knee, self.leg_r, L.c("pants"))
        capsule(cv, knee, foot, self.leg_r * 0.95, L.c("pants"))
        fx, fy = round(foot[0]), round(foot[1])
        cv.rect(fx - 1, fy + 1, fx + 2, fy + 2, L.c("shoes"))       # shoe, toe forward
        cv.set(fx + 2, fy + 1, L.c("shoes", 1))
        return self._finish(cv, darken=1 if back else 0)

    def _arm(self, back, pose):
        L = self.look
        i = 0 if back else 1
        hdx, hdy = pose.hands[i]
        sx = self.shoulder[0] + (-1.5 if back else 0.5) + 0.5
        sy = self.shoulder[1] + pose.bob + 0.5
        hand = (sx + hdx, sy + self.upper + self.fore - 1 + hdy)
        elbow = ik((sx, sy), hand, self.upper, self.fore, -1)
        cv = self._layer()
        # front sleeve one step lighter than the torso so the arm separates from it
        capsule(cv, (sx, sy), elbow, self.arm_r + 0.15, L.c("shirt", 0 if back else 1))
        capsule(cv, elbow, hand, self.arm_r, L.c("skin"))
        hx, hy = round(hand[0]), round(hand[1])
        cv.rect(hx - 1, hy, hx, hy + 1, L.c("skin", 1))                  # 2x2 hand
        return self._finish(cv, darken=1 if back else 0)

    def _part(self, ascii_art, at, bob):
        cv = self._layer()
        cv.draw_ascii(ascii_art, self.look.key(), at[0], at[1] + bob)
        return shade.outline(cv, darken=3)

    def frame(self, pose):
        out = self._layer()
        for layer in (self._arm(True, pose), self._leg(True, pose),
                      self._part(self.torso, self.torso_at, pose.bob),
                      self._leg(False, pose),
                      self._part(self.head, self.head_at, pose.bob),
                      self._arm(False, pose)):
            out.paste(layer, 0, 0)
        return out


# ---------------------------------------------------------------------------
# Animations as pose generators
# ---------------------------------------------------------------------------
def walk_cycle(n=8, stride=4.0, lift=2.4, arm_swing=4.0):
    poses = []
    for i in range(n):
        t = 2 * math.pi * i / n
        # front foot leads at t=0 (contact), back foot leads at t=pi
        f_dx, b_dx = stride * math.cos(t), -stride * math.cos(t)
        # the swinging foot is the one moving forward: d/dt cos = -sin
        f_lift, b_lift = max(0.0, -math.sin(t)) * lift, max(0.0, math.sin(t)) * lift
        bob = 1 if abs(math.cos(t)) > 0.7 else 0  # lower at contact poses
        poses.append(Pose(bob=bob,
                          feet=((round(b_dx), round(b_lift)), (round(f_dx), round(f_lift))),
                          hands=((round(arm_swing * math.cos(t)), 0),
                                 (round(-arm_swing * math.cos(t)), 0))))
    return poses


def idle():
    return Pose(bob=0, feet=((-1, 0), (1, 0)), hands=((-1, 0), (1, 0)))

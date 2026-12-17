"""Merfolk rig: the whole body is one flexible spine (neck -> tail tip).

Shading is computed per pixel from the spine (pseudo-3D cylinder lighting from the
top-left), so any pose — upright, horizontal, curled — is lit consistently with
no hand repainting. Animation = a travelling wave down the tail + fin flap.

Layers (back->front): back arm, hair, body+tail+fin, head, front arm.
"""
import math

from .canvas import Canvas
from . import shade
from .rig import capsule, ik

FW = FH = 32
LIGHT = (-0.55, -0.83)


def _n(x, y):
    l = math.hypot(x, y) or 1.0
    return x / l, y / l


class MerLook:
    def __init__(self, skin, hair, tail, fin, top, belt, eye=(30, 40, 90), eye_white=(240, 240, 248)):
        self.skin, self.hair, self.tail, self.fin = skin, hair, tail, fin
        self.top, self.belt, self.eye, self.eye_white = top, belt, eye, eye_white


class MerPose:
    def __init__(self, neck, axis, phase, amp, hands, hair_dir, head_anchor=(3, 6),
                 flap=0.35, hair_amp=1.0):
        self.neck, self.axis, self.phase, self.amp = neck, axis, phase, amp
        self.hands, self.hair_dir, self.head_anchor = hands, hair_dir, head_anchor
        self.flap, self.hair_amp = flap, hair_amp


class Mermaid:
    L = 16.0          # spine length neck -> tail tip
    TAIL_START = 6.0  # where the wave starts (hips)

    def __init__(self, look, head_art):
        self.look = look
        self.head_art = head_art

    # --------------------------------------------------------------- spine
    def radius(self, s):
        if s < 1.0:
            return 0.7
        if s < 2.5:
            return 0.7 + (s - 1.0) / 1.5 * 1.2     # shoulders 1.9
        if s < 5.0:
            return 1.9 - (s - 2.5) / 2.5 * 0.5     # waist 1.4
        if s < 7.0:
            return 1.4 + (s - 5.0) / 2.0 * 0.35    # hips 1.75
        t = (s - 7.0) / (self.L - 7.0)
        return 1.75 * (1 - t) + 0.55 * t

    def spine(self, p):
        ux, uy = _n(*p.axis)
        vx, vy = -uy, ux
        pts, s = [], 0.0
        k = 2 * math.pi / 14.0
        while s <= self.L + 1e-6:
            a = 0.0 if s < self.TAIL_START else p.amp * ((s - self.TAIL_START) / (self.L - self.TAIL_START)) ** 1.4
            w = a * math.sin(2 * math.pi * p.phase - s * k)
            pts.append((s, p.neck[0] + ux * s + vx * w, p.neck[1] + uy * s + vy * w))
            s += 0.25
        return pts

    def region(self, s, lateral):
        lk = self.look
        if s < 2.2:
            return lk.skin
        if s < 3.8:
            return lk.top
        if s < 5.6:
            return lk.skin
        if s < 6.4:
            return lk.belt
        return lk.tail

    # --------------------------------------------------------------- layers
    def _body(self, p):
        cv = Canvas(FW, FH)
        pts = self.spine(p)
        lx, ly = LIGHT
        for y in range(FH):
            for x in range(FW):
                best = None
                for (s, px, py) in pts:
                    r = self.radius(s)
                    d = math.hypot(x - px, y - py)
                    if d <= r + 0.2:
                        q = d / (r + 0.2)
                        if best is None or q < best[0]:
                            best = (q, s, (x - px), (y - py))
                if best is None:
                    continue
                q, s, nx, ny = best
                nx, ny = _n(nx, ny) if (nx or ny) else (0.0, 0.0)
                ndl = -(nx * lx + ny * ly) * min(1.0, q * 1.4)
                rmp = self.region(s, 0)
                b = len(rmp) // 2
                off = 1 if ndl > 0.35 else (-1 if ndl < -0.3 else 0)
                if rmp is self.look.tail and off == 0 and int(s * 1.2) % 3 == 0:
                    off = -1                              # scale bands
                cv.set(x, y, rmp[max(0, min(len(rmp) - 1, b + off))])
        # tail fluke
        (s1, x1, y1), (s0, x0, y0) = pts[-1], pts[-5]
        tx, ty = _n(x1 - x0, y1 - y0)
        f = self.look.fin
        fb = len(f) // 2
        flap = p.flap * math.sin(2 * math.pi * p.phase - 1.2)
        for sgn, col in ((1, f[fb + 1]), (-1, f[fb])):
            a = sgn * (0.95 + sgn * flap)
            ex, ey = tx * math.cos(a) - ty * math.sin(a), tx * math.sin(a) + ty * math.cos(a)
            cv.poly([(x1 - tx * 0.5, y1 - ty * 0.5), (x1 + ex * 5.5, y1 + ey * 5.5),
                     (x1 + tx * 2.2, y1 + ty * 2.2)], col)
            cv.set(round(x1 + ex * 4.5), round(y1 + ey * 4.5), f[-1])
        return shade.outline(cv, darken=3)

    def _head_origin(self, p):
        ax, ay = p.head_anchor
        return round(p.neck[0] - ax), round(p.neck[1] - ay)

    def _head(self, p):
        cv = Canvas(FW, FH)
        lk = self.look
        hb, sb, fb = len(lk.hair) // 2, len(lk.skin) // 2, len(lk.fin) // 2
        key = {"h": lk.hair[hb - 1], "H": lk.hair[hb], "J": lk.hair[hb + 1],
               "s": lk.skin[sb - 1], "S": lk.skin[sb], "T": lk.skin[sb + 1],
               "w": lk.eye_white, "p": lk.eye, "f": lk.fin[fb + 1], "F": lk.fin[fb]}
        ox, oy = self._head_origin(p)
        cv.draw_ascii(self.head_art, key, ox, oy)
        return shade.outline(cv, darken=3)

    def _hair(self, p):
        cv = Canvas(FW, FH)
        ox, oy = self._head_origin(p)
        dx, dy = _n(*p.hair_dir)
        px_, py_ = -dy, dx
        hr = self.look.hair
        hb = len(hr) // 2
        for i, (rx, ry, L) in enumerate(((1, 1, 9), (0, 3, 8), (1, 4, 6))):
            prev = None
            for j in range(int(L) + 1):
                t = j / L
                w = p.hair_amp * t * math.sin(2 * math.pi * p.phase - j * 0.7 + i)
                x = ox + rx + dx * j + px_ * w
                y = oy + ry + dy * j + py_ * w
                if prev:
                    capsule(cv, prev, (x, y), 1.0 - 0.45 * t, hr[hb if i != 1 else hb - 1])
                prev = (x, y)
        shade.light(cv, (-1, -1), hi=1, lo=1)
        return shade.outline(cv, darken=3)

    def _arm(self, p, back):
        cv = Canvas(FW, FH)
        ux, uy = _n(*p.axis)
        sx, sy = p.neck[0] + ux * 1.6 + (-0.5 if back else 0.5), p.neck[1] + uy * 1.6
        hx, hy = p.hands[0 if back else 1]
        hand = (sx + hx, sy + hy)
        elbow = ik((sx, sy), hand, 3.2, 3.2, -1)
        sk = self.look.skin
        b = len(sk) // 2 - (1 if back else 0)
        capsule(cv, (sx, sy), elbow, 0.6, sk[b])
        capsule(cv, elbow, hand, 0.55, sk[b])
        cv.set(round(hand[0]), round(hand[1]), sk[b + 1])
        return shade.outline(cv, darken=3)

    def frame(self, p):
        out = Canvas(FW, FH)
        for layer in (self._arm(p, True), self._hair(p), self._body(p), self._head(p), self._arm(p, False)):
            out.paste(layer, 0, 0)
        return out


# ------------------------------------------------------------------ animations
def idle_cycle(n=8):
    """Upright, treading water: slow tail wave, sculling hands, drifting hair."""
    out = []
    for i in range(n):
        t = i / n
        th = 2 * math.pi * t
        bob = round(math.sin(th) * 0.6)
        out.append(MerPose(neck=(15.5, 8 + bob), axis=(-0.12, 1.0), phase=t, amp=1.6,
                           hands=((-2.5 + 1.5 * math.cos(th + math.pi), 5 + math.sin(th + math.pi)),
                                  (3 + 1.5 * math.cos(th), 5 + math.sin(th))),
                           hair_dir=(-0.5, 1.0), head_anchor=(3, 6), flap=0.3, hair_amp=0.8))
    return out


def swim_cycle(n=8):
    """Horizontal, facing right: strong tail kick, breaststroke arms, streaming hair."""
    out = []
    for i in range(n):
        t = i / n
        th = 2 * math.pi * t
        reach = math.cos(th)
        hand = (1.5 + 4.5 * reach, 2.0 + 1.5 * max(0.0, -math.sin(th)))
        out.append(MerPose(neck=(21, 15), axis=(-1.0, 0.06), phase=t, amp=2.4,
                           hands=((hand[0] - 1, hand[1] - 0.5), hand),
                           hair_dir=(-1.0, -0.15), head_anchor=(2, 5), flap=0.45, hair_amp=1.2))
    return out


def ride_cycle(n=6):
    """Riding a dolphin, facing right: leaning forward over its back, tail laid back along it,
    hands gripping the dorsal fin, hair streaming. A gentle bob and tail ripple."""
    out = []
    for i in range(n):
        t = i / n
        th = 2 * math.pi * t
        bob = 0.5 * math.sin(th)
        out.append(MerPose(neck=(19, 9 + bob), axis=(-0.86, 0.5), phase=t, amp=0.9,
                           hands=((4.0, 4.5 + 0.4 * math.sin(th)), (5.0, 5.0 + 0.4 * math.sin(th))),
                           hair_dir=(-1.0, -0.25), head_anchor=(2, 6), flap=0.25, hair_amp=1.3))
    return out


def sit_cycle(n=4):
    """Sitting on a throne, facing right: leaning back, the tail laid forward and down over the
    seat's edge, hands resting in the lap; a slow breath and a lazy fluke sway."""
    out = []
    for i in range(n):
        t = i / n
        th = 2 * math.pi * t
        out.append(MerPose(neck=(13.5, 8 + round(0.4 * math.sin(th))), axis=(0.55, 1.0), phase=t, amp=0.5,
                           hands=((3.5, 6.5), (5.0, 6.5 + 0.3 * math.sin(th))), hair_dir=(-0.6, 1.0),
                           head_anchor=(3, 6), flap=0.2, hair_amp=0.5))
    return out


def cast_cycle():
    """Throwing Octo's Arm: 0 wind-up (hand drawn back), 1 throw (arm flung forward),
    2 hold (arm out, braced, holding on)."""
    out = []
    for hand, lean in (((-3.5, 1.0), -0.2), ((7.0, -0.5), 0.35), ((6.5, 0.5), 0.25)):
        out.append(MerPose(neck=(16, 8), axis=(-0.18 - lean * 0.3, 1.0), phase=0.25, amp=1.4,
                           hands=((-2.0, 5.0), hand), hair_dir=(-0.8, 0.8), head_anchor=(3, 6),
                           flap=0.3, hair_amp=0.8))
    return out


def drink_cycle(n=4):
    """Drinking: the front hand lifts the bottle to the lips, tips it, lowers it."""
    out = []
    for i, hand in enumerate(((3.5, 3.0), (2.5, -0.5), (2.0, -1.5), (3.0, 2.0))[:n]):
        out.append(MerPose(neck=(15.5, 8), axis=(-0.12, 1.0), phase=i / n, amp=1.2,
                           hands=((-2.5, 5.0), hand), hair_dir=(-0.5, 1.0), head_anchor=(3, 6),
                           flap=0.3, hair_amp=0.6))
    return out

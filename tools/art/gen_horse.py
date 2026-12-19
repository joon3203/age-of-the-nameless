"""v0.25 the horse, redrawn at native resolution (no scaling) with real gaits.

Sheet env/horse_<coat>.png, 56x40 cells, hooves on the bottom row (y=38), the saddle centred at x=26:
  row 0 side (facing right): stand, graze, walk0-3, gallop0-3
  row 1 front (coming at you): stand, walk0-3
  row 2 back (going away):     stand, walk0-3
env/horse_<coat>_fg.png has the same layout and holds only what hides the rider's legs: the horse below the saddle line
(and, seen from the front, the head and neck). The game draws the horse, then the rider sitting in the saddle, then
this overlay. The rider's bob for each frame is BOB below (mirrored in Horse.gd).

Run:  python3 tools/art/gen_horse.py      (gen_aurelium.build() calls build())
"""
from pix import *
import math

CW, CH = 56, 40
GROUND = 38
SEAT = 20                       # rows at and below this hide the rider (side/back)
BOB = {"walk": [0, 1, 0, 1], "gallop": [1, 0, -1, 0], "fwalk": [0, 1, 0, 1]}
HOOF = hexc('#1c1612')
LEATHER = ramp('#2a1810', '#4a2a18', '#6a4024', '#8a5a34')
CLOTH = ramp('#3a1414', '#5e2020', '#86302a', '#a8483a')
BRASS = hexc('#c8a050')

def thick(c, x0, y0, x1, y1, w, col):
    """A line w pixels wide (horizontal spread), for legs and necks."""
    for k in range(w):
        c.line(x0 + k - w // 2, y0, x1 + k - w // 2, y1, col)

def ik_leg(c, hip, foot, l1, l2, knee_fwd, cu, cl):
    """Two-bone leg from hip to hoof. knee_fwd: +1 the joint points forward (forelegs), -1 backward (hocks)."""
    hx, hy = hip; fx, fy = foot
    dx, dy = fx - hx, fy - hy; d = max(0.01, math.hypot(dx, dy))
    d2 = min(d, l1 + l2 - 0.01)
    a = (l1 * l1 - l2 * l2 + d2 * d2) / (2 * d2)
    h = math.sqrt(max(0.0, l1 * l1 - a * a))
    mx, my = hx + dx * a / d, hy + dy * a / d
    px, py = -dy / d, dx / d             # perpendicular (points left of the hip->foot direction)
    if px * knee_fwd < 0: px, py = -px, -py
    kx, ky = mx + px * h, my + py * h
    thick(c, hx, hy, round(kx), round(ky), 3, cu)
    thick(c, round(kx), round(ky), fx, fy - 1, 2, cl)
    c.rect(fx - 1, fy - 1, 3, 2, HOOF)

def stride(p, s, lift, stance=0.6):
    """Hoof offset (dx, lift) for gait phase p: on the ground it slides back, in the air it swings forward."""
    p %= 1.0
    if p < stance:
        u = p / stance; return (s - 2 * s * u, 0)
    u = (p - stance) / (1 - stance)
    return (-s + 2 * s * u, round(math.sin(u * math.pi) * lift))

# ---------------------------------------------------------------- side view
def side(c, body, mane, mode, f):
    b = 0; legs = None; tail = 0
    if mode in ("stand", "graze"):
        legs = {"nh": (-1, 0), "fh": (1, 0), "nf": (0, 0), "ff": (1, 0)}
    elif mode == "walk":
        b = BOB["walk"][f]; p = f / 4.0; tail = (0, 1, 0, -1)[f]
        legs = {k: stride(p + o, 3.5, 4) for k, o in (("nh", 0), ("nf", .25), ("fh", .5), ("ff", .75))}
    else:
        b = BOB["gallop"][f]; p = f / 4.0; tail = 3
        legs = {k: stride(p + o, 6, 6, .42) for k, o in (("nh", 0), ("fh", .12), ("nf", .5), ("ff", .62))}
    hips = {"nh": (17, 23 + b), "fh": (20, 23 + b), "nf": (36, 24 + b), "ff": (38, 24 + b)}
    def leg(k, dark):
        dx, lift = legs[k]
        hx, hy = hips[k]
        fore = k[1] == "f"
        cu = body[1] if dark else body[2]; cl = body[0] if dark else body[1]
        ik_leg(c, (hx, hy), (hx + int(round(dx)), GROUND - lift), 7, 8, 1 if fore else -1, cu, cl)
    # far legs first, darker
    leg("fh", True); leg("ff", True)
    # tail (behind the rump)
    if mode == "gallop":
        thick(c, 12, 15 + b, 4, 17 + b, 2, mane); c.line(6, 17 + b, 2, 19 + b, mane)
    else:
        c.line(12, 15 + b, 9 + tail, 22 + b, mane); c.line(11, 15 + b, 8 + tail, 23 + b, mane); c.line(9 + tail, 22 + b, 9 + tail, 29 + b, mane)
        c.line(10 + tail, 22 + b, 10 + tail, 28 + b, mane)
    # body: rump, barrel, chest
    c.disc(17, 18 + b, 6, body[2], ry=6)
    c.disc(27, 19 + b, 12, body[2], ry=6)
    c.disc(36, 18 + b, 5.5, body[2], ry=6.5)
    for x in range(12, 43):                  # belly shade and back highlight
        col = [y for y in range(8, 30) if c.get(x, y) == body[2]]
        if col:
            c.set(x, col[0], body[3])
            for y in col[-3:]: c.set(x, y, body[1])
    c.disc(16, 16 + b, 2.5, body[3], ry=1.5)   # light on the croup
    # neck and head
    if mode == "graze":
        for i in range(9):
            t = i / 8.0; x = 38 + t * 9; y = 16 + b + t * 12; w = 5 - int(t * 2)
            c.rect(int(x) - 1, int(y) - w // 2, 3, w, body[2])
        c.disc(48, 30, 2.6, body[2], ry=3.2); c.disc(50, 34, 2.2, body[3], ry=2.2)
        c.set(51, 36, HOOF); c.set(47, 29, HOOF)
        c.set(46, 26, body[2]); c.set(45, 25, body[1])          # ears
        c.line(38, 12 + b, 46, 26, mane); c.line(39, 12 + b, 47, 26, mane)
    else:
        lift = 1 if mode == "gallop" else 0
        for i in range(10):
            t = i / 9.0; x = 39 + t * 7; y = 16 + b - t * (9 + lift); w = 6 - int(t * 3)
            c.rect(int(x) - w // 2 + 1, int(y) - 1, w, 3, body[2])
        hy = 6 + b - lift
        c.disc(48, hy, 3, body[2], ry=2.4); c.disc(52, hy + 3, 2.4, body[3], ry=2)
        c.line(46, hy + 1, 50, hy + 3, body[2])
        c.set(54, hy + 3, HOOF); c.set(48, hy - 1, HOOF)                      # nostril, eye
        c.set(46, hy - 3, body[2]); c.set(46, hy - 4, body[1]); c.set(47, hy - 3, body[1])   # ear
        for i in range(10):                                                   # mane down the crest
            t = i / 9.0; c.set(round(39 + t * 6), round(12 + b - t * 8 - lift), mane); c.set(round(38 + t * 6), round(12 + b - t * 8 - lift), mane)
        c.set(48, hy - 2, mane); c.set(49, hy - 2, mane)                      # forelock
        c.line(46, hy, 51, hy + 3, LEATHER[1])                                 # bridle
        c.line(50, hy + 3, 33, 14 + b, LEATHER[0])                             # rein to the rider's hands
    # saddle: cloth, seat, pommel and cantle, girth
    c.rect(20, 15 + b, 13, 6, CLOTH[2]); c.hline(20, 20 + b, 13, CLOTH[1]); c.hline(20, 15 + b, 13, CLOTH[3])
    c.rect(22, 13 + b, 9, 3, LEATHER[2]); c.hline(22, 13 + b, 9, LEATHER[3])
    c.rect(30, 11 + b, 2, 3, LEATHER[1]); c.rect(21, 11 + b, 2, 3, LEATHER[1])
    c.vline(29, 21 + b, 4, LEATHER[0]); c.set(29, 23 + b, BRASS)
    # near legs over the body
    leg("nh", False); leg("nf", False)

# ---------------------------------------------------------------- front view
def front(c, body, mane, f):
    """Coming at you: the back and saddle beyond, the rider sits there; neck and head reach down toward the camera,
    the forelegs either side of the head."""
    b = BOB["fwalk"][f] if f >= 0 else 0
    up = {0: (0, 0), 1: (3, 0), 2: (0, 0), 3: (0, 3)}[f] if f >= 0 else (0, 0)
    for x, l in ((22, up[1]), (33, up[0])):                   # hind legs, far and short
        c.rect(x, 22 + b, 2, 12 - l, body[0]); c.rect(x, 33 - l, 2, 1, HOOF)
    c.disc(28, 15 + b, 10, body[1], ry=5)                     # back and barrel beyond
    c.rect(17, 12 + b, 22, 7, CLOTH[2]); c.hline(17, 18 + b, 22, CLOTH[1]); c.hline(17, 12 + b, 22, CLOTH[3])
    c.rect(22, 10 + b, 12, 4, LEATHER[2]); c.hline(22, 10 + b, 12, LEATHER[3])
    c.disc(28, 23 + b, 8, body[2], ry=6)                      # chest and shoulders
    for x, l in ((21, up[0]), (33, up[1])):                   # forelegs beside the head
        y1 = GROUND - l; top = 25 + b
        c.rect(x, top, 3, y1 - top, body[2]); c.vline(x + 2, top + 3, y1 - top - 3, body[1])
        c.rect(x, y1 - 1, 3, 2, HOOF)
    hc = C(CW, CH)
    hc.rect(25, 15 + b, 7, 8, body[2]); hc.vline(25, 15 + b, 8, body[3])              # neck reaching down
    hc.rect(24, 21 + b, 9, 5, body[2]); hc.hline(24, 21 + b, 9, body[3])               # forehead
    hc.rect(25, 26 + b, 7, 4, body[2]); hc.rect(25, 29 + b, 7, 3, body[3])             # face, muzzle
    hc.set(24, 23 + b, HOOF); hc.set(32, 23 + b, HOOF)                                 # eyes
    hc.set(27, 31 + b, HOOF); hc.set(29, 31 + b, HOOF)                                 # nostrils
    hc.rect(23, 18 + b, 2, 3, body[2]); hc.rect(32, 18 + b, 2, 3, body[2]); hc.set(23, 18 + b, body[1]); hc.set(33, 18 + b, body[1])   # ears
    hc.rect(27, 20 + b, 3, 4, mane)                                                    # forelock
    hc.hline(24, 28 + b, 9, LEATHER[1]); hc.vline(24, 22 + b, 6, LEATHER[1]); hc.vline(32, 22 + b, 6, LEATHER[1])
    hc.line(24, 28 + b, 21, 18 + b, LEATHER[0]); hc.line(32, 28 + b, 35, 18 + b, LEATHER[0])   # reins up to the hands
    c.blit(hc, 0, 0)
    return hc

# ---------------------------------------------------------------- back view
def back(c, body, mane, f):
    b = BOB["fwalk"][f] if f >= 0 else 0
    up = {0: (0, 0), 1: (3, 0), 2: (0, 0), 3: (0, 3)}[f] if f >= 0 else (0, 0)
    sway = (0, 1, 0, -1)[f] if f >= 0 else 0
    # head and neck beyond (the rider covers most of them)
    c.rect(26, 6 + b, 5, 9, body[2]); c.rect(27, 4 + b, 3, 8, mane)
    c.vline(24, 3 + b, 3, body[2]); c.vline(32, 3 + b, 3, body[2]); c.rect(25, 5 + b, 7, 3, body[2])
    for x, l in ((25, up[0]), (31, up[1])):                   # forelegs, far
        c.vline(x, 24 + b, 12 - l, body[1]); c.vline(x + 1, 24 + b, 12 - l, body[0]); c.rect(x, 35 - l, 2, 1, HOOF)
    c.rect(19, 13 + b, 18, 6, CLOTH[2]); c.hline(19, 18 + b, 18, CLOTH[1]); c.hline(19, 13 + b, 18, CLOTH[3])
    c.rect(22, 11 + b, 12, 3, LEATHER[2])
    c.disc(28, 23 + b, 9, body[2], ry=7)                      # the rump
    c.disc(25, 19 + b, 2.5, body[3], ry=2); c.disc(31, 19 + b, 2.5, body[3], ry=2)
    c.vline(28, 15 + b, 4, body[1])
    for x, l in ((23, up[1]), (31, up[0])):                   # hind legs, near
        y1 = GROUND - l
        c.rect(x, 27 + b, 3, max(1, y1 - 27 - b), body[2]); c.vline(x + 2, 31 + b, max(1, y1 - 31 - b), body[1])
        c.rect(x, y1 - 1, 3, 2, HOOF)
    c.rect(27, 16 + b, 3, 6, mane); c.line(28, 21 + b, 28 + sway, 32 + b, mane); c.line(27, 21 + b, 27 + sway, 31 + b, mane); c.line(29, 21 + b, 29 + sway, 31 + b, mane)

def _overlay(full, seat, head=None):
    o = C(CW, CH)
    for y in range(CH):
        for x in range(CW):
            px = full.get(x, y)
            if px is None: continue
            inhead = head is not None and any(head.get(x + dx, y + dy) is not None for dx in (-1, 0, 1) for dy in (-1, 0, 1))
            if y >= seat or inhead: o.set(x, y, px)
    return o

def make(name, body, mane):
    sheet = C(CW * 10, CH * 3); fg = C(CW * 10, CH * 3)
    cells = [("stand", 0), ("graze", 0)] + [("walk", i) for i in range(4)] + [("gallop", i) for i in range(4)]
    for i, (m, f) in enumerate(cells):
        c = C(CW, CH); side(c, body, mane, m, f); c.outline()
        sheet.blit(c, i * CW, 0); fg.blit(_overlay(c, SEAT + (BOB.get(m, [0] * 4)[f] if m in BOB else 0)), i * CW, 0)
    for i, f in enumerate([-1, 0, 1, 2, 3]):
        c = C(CW, CH); hc = front(c, body, mane, f); c.outline()
        sheet.blit(c, i * CW, CH); fg.blit(_overlay(c, SEAT - 1, hc), i * CW, CH)
        c = C(CW, CH); back(c, body, mane, f); c.outline()
        sheet.blit(c, i * CW, CH * 2); fg.blit(_overlay(c, SEAT + 1), i * CW, CH * 2)
    sheet.save(out('env/horse_%s.png' % name)); fg.save(out('env/horse_%s_fg.png' % name))

def build(meta=None):
    def rm(*h): return [hexc(x) for x in h]
    make('bay', rm('#3a2010', '#6a3a1e', '#985a32', '#b87a4a'), hexc('#1e1410'))
    make('black', rm('#121014', '#24202a', '#3a3440', '#545060'), hexc('#08080a'))
    make('grey', rm('#5a5a60', '#8a8a90', '#b8b8bc', '#dcdcde'), hexc('#f0f0f0'))
    make('palomino', rm('#6a4818', '#a8782e', '#d8a850', '#ecc878'), hexc('#f6ecd0'))

if __name__ == '__main__':
    build(); print('horses: 4 coats')

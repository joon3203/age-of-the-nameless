"""Dialogue portraits, v1 — a hand-styled pixel bust for everyone you can talk to.
72x84 layers stacked at runtime by scripts/ui/Portrait.gd (same idea as the walking sprites: swap a layer, change the look):

  hairB_<style>_<color>      hair behind the head
  face_<skin>_<sex>          head, neck, chest, nose (no eyes / mouth)
  outfit_<id>[_w]_<sex>      shoulders and collar
  eyes_<shape>_<color>       open eyes   /   lids_<shape>   closed eyes (blink)
  brow_<sex>_<color>         eyebrows in the hair colour
  mouth_<sex>_<mood>         neutral / smile / sad,   blush   cheeks
  hairF_<style>_<color>      fringe, side locks, beards, braids
  ears_<skin>                elf / goblin ears, over the hair
  outfitF_<id>               helmets
  hat_<id>                   hats
  bg_<kind>                  backdrop

Run:  python3 tools/art/gen_portraits.py [preview]
"""
from pix import *
import math, sys
import gen_style as gs
from gen_people import P, OUTFITS, winterize

W, H = 72, 84
CX = 36
OUTDIR = 'ptx/'

# ---------------------------------------------------------------- palettes
#            line       deep       shade      base       light
SKIN = {
 'human':  ramp('#8a4a44', '#c47f6c', '#e6ab90', '#f7d3b8', '#ffeede'),
 'human2': ramp('#4e2a22', '#84503a', '#aa7250', '#cb9468', '#e6b88a'),
 'elf':    ramp('#7a566a', '#b8929a', '#dcbcb8', '#f5e3d8', '#fffaf4'),
 'dwarf':  ramp('#7a3a34', '#b86c58', '#dc9a7c', '#f0c0a0', '#fde0c8'),
 'goblin': ramp('#2c4426', '#567838', '#7c9c4c', '#a0bc68', '#c4da8c'),
}
LIP = {'human': '#c8606a', 'human2': '#9a4444', 'elf': '#d07088', 'dwarf': '#b85850', 'goblin': '#4e6a34'}
#            line       dark       mid        light      shine
HAIRC = {
 'brown':  ramp('#2a1812', '#4c2e20', '#72482e', '#9a6a42', '#cc9e6c'),
 'black':  ramp('#0c0a12', '#1c1a2a', '#302e48', '#4c4c6c', '#8890b4'),
 'blond':  ramp('#6e4a1c', '#a8762a', '#d8a844', '#f2d06c', '#fff2b4'),
 'red':    ramp('#48120e', '#7c2416', '#b44222', '#de6c38', '#fab070'),
 'gray':   ramp('#303038', '#52525c', '#787882', '#a2a2aa', '#d2d2d6'),
 'white':  ramp('#6a6a80', '#9c9cb2', '#c6c6d6', '#e6e6f0', '#ffffff'),
 'silver': ramp('#3a425c', '#647092', '#94a4c4', '#c2d0e6', '#f2f8ff'),
 'purple': ramp('#221036', '#422268', '#683a9a', '#9460c8', '#caa4f0'),
}
HOODC = {'purple': ramp('#1a1030', '#30204e', '#4a3470', '#644a8e', '#8468ac'),
         'black':  ramp('#0e0c14', '#1c1a24', '#2c2a36', '#40404e', '#5a5a6a'),
         'brown':  ramp('#22140e', '#3c261a', '#5a3c28', '#785438', '#98704c'),
         'green':  ramp('#101e12', '#1e3420', '#30502e', '#466c3e', '#628a52')}
#           dark       mid        light
IRIS = {
 'blue':   ramp('#1e3a78', '#3c78c4', '#96d6f6'),
 'green':  ramp('#1a5236', '#389a5c', '#a0e690'),
 'brown':  ramp('#48220e', '#8a4a20', '#dc9c54'),
 'amber':  ramp('#683808', '#c08018', '#fbd866'),
 'violet': ramp('#3a1c6a', '#7848b8', '#cca6f4'),
 'gray':   ramp('#2c3848', '#5c6e86', '#b4c8d8'),
 'rose':   ramp('#6a1a34', '#c04468', '#f8a8b4'),
}
LASH = hexc('#1c1018'); LASH2 = hexc('#4a2c30')
EYEW = hexc('#fbf6f2'); EYEW2 = hexc('#cfc4cc')

def sat(rmp, s=1.12, v=1.06):
    o = []
    for (r, g, b, a) in rmp:
        h, l, s_ = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        r2, g2, b2 = colorsys.hls_to_rgb(h, min(.95, l * v), min(1, s_ * s))
        o.append((int(r2 * 255), int(g2 * 255), int(b2 * 255), a))
    return o

def cloth(name):
    """6-step sprite ramp -> portrait cloth ramp [line, dark, shade, base, light, shine]."""
    r = P.get(name) or P['ash']
    r = sat(r)
    return [darken(r[0], .8), r[1], r[2], r[3], r[4], r[5]]

def hsh(*a):
    h = 2166136261
    for v in a:
        h = ((h ^ (int(v) & 0xffffffff)) * 16777619) & 0xffffffff
    h ^= h >> 13; h = (h * 0x5bd1e995) & 0xffffffff; h ^= h >> 15
    return h

# ---------------------------------------------------------------- part painter
class Part:
    """A set of pixels with tone indices; finished with an outline in the ramp's own darkest colour."""
    def __init__(s): s.px = {}
    def put(s, x, y, t): s.px[(int(x), int(y))] = t
    def fill(s, test, tone, x0=0, y0=0, x1=W, y1=H):
        for y in range(max(0, y0), min(H, y1)):
            for x in range(max(0, x0), min(W, x1)):
                if test(x, y):
                    s.px[(x, y)] = tone(x, y) if callable(tone) else tone
    def has(s, x, y): return (x, y) in s.px
    def cut(s, test):
        for k in [k for k in s.px if test(*k)]: del s.px[k]
    def flush(s, c, rmp, outline=True, lo=1, block=None):
        hi = len(rmp) - 1
        for (x, y), t in s.px.items():
            edge = False
            if outline:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    n = (x + dx, y + dy)
                    if n not in s.px and 0 <= n[1] < H and 0 <= n[0] < W and not (block and block(*n)):
                        edge = True; break
            c.set(x, y, rmp[0] if edge else rmp[max(lo, min(hi, t))])

# ---------------------------------------------------------------- head geometry
SK_CY, SK_RX, SK_RY = 33.0, 15.0, 15.5
JAW_Y = 38.0
def chin_y(sex): return 53 if sex == 'f' else 54
def face_hw(y, sex):
    """Half-width of the face on row y (-1 = outside)."""
    ch = chin_y(sex)
    if y < SK_CY - SK_RY or y > ch: return -1
    if y <= SK_CY:
        v = (y - SK_CY) / SK_RY
        return SK_RX * math.sqrt(max(0.0, 1 - v * v))
    if y <= JAW_Y: return SK_RX - (y - SK_CY) * .08
    t = (y - JAW_Y) / (ch - JAW_Y)
    top = SK_RX - (JAW_Y - SK_CY) * .08
    cw, p = (3.2, 1.75) if sex == 'f' else (5.6, 2.5)
    return cw + (top - cw) * (1 - t ** p)
def in_face(x, y, sex, pad=0.0):
    hw = face_hw(y, sex)
    return hw >= 0 and abs(x + .5 - CX) <= hw + pad
NECK = {'f': 5.2, 'm': 7.2}
SHO = {'f': 23.5, 'm': 29.0}
def sho_y(dx, sex):
    """Top of the shoulders at horizontal offset dx."""
    sw = SHO[sex]; a = abs(dx)
    if a > sw: return 999
    k = a / sw
    return 58.5 + (k ** 1.6) * 8.5 + (3.5 if k > .93 else 0) * (k - .93) / .07

# ---------------------------------------------------------------- face
def draw_face(skin, sex):
    c = C(W, H); rm = SKIN[skin]
    nk = NECK[sex] + (1.2 if skin == 'dwarf' else 0)
    # chest / shoulders (mostly covered by clothes)
    ch = Part()
    def chest(x, y):
        dx = x + .5 - CX
        return abs(dx) <= SHO[sex] - 3 and y >= sho_y(dx * 1.15, sex) + 2
    def chest_t(x, y):
        dx = x + .5 - CX
        if y < 60 and abs(dx) <= nk: return 2
        if dx > nk + 5: return 2
        return 3
    ch.fill(chest, chest_t, y0=56)
    ch.flush(c, rm)
    for sx in (-1, 1):                       # collarbones
        for i in range(5): c.set(CX + sx * (4 + i) - (1 if sx < 0 else 0), 63 - (i // 2), rm[2])
    # neck
    nkp = Part()
    def neck_t(x, y):
        dx = x + .5 - CX
        if y <= chin_y(sex) + 3: return 1
        if y <= chin_y(sex) + 5 and dx > -nk + 2: return 2
        if dx > nk - 2.2: return 2
        return 3
    nkp.fill(lambda x, y: abs(x + .5 - CX) <= nk and 46 <= y <= 63, neck_t)
    nkp.flush(c, rm, block=lambda x, y: y > 58 or y < 50)
    # ears
    if skin not in ('elf', 'goblin'):
        for sx in (-1, 1):
            e = Part()
            ex = CX + sx * 15.2
            e.fill(lambda x, y: ((x + .5 - ex) / 2.4) ** 2 + ((y + .5 - 40.5) / 3.6) ** 2 <= 1, lambda x, y: 2 if (sx > 0 or y > 41) else 3)
            e.flush(c, rm)
            c.set(int(ex + (0 if sx > 0 else -1)), 40, rm[1]); c.set(int(ex + (0 if sx > 0 else -1)), 41, rm[1])
    # head
    hd = Part()
    cy = chin_y(sex)
    def tone(x, y):
        hw = face_hw(y, sex); dx = x + .5 - CX; u = dx / max(hw, .1)
        t = 3
        if u > .70 and y > 27: t = 2                              # far cheek turns from the light
        if y >= JAW_Y + 6 and u > .30 + (cy - y) * .03: t = 2      # under the cheekbone
        if y >= cy - 1 and abs(dx) < 4: t = 3
        if u < -.25 and u > -.78 and 27 <= y <= 31: t = 4          # brow light
        if sex == 'm' and y >= cy - 4 and abs(u) > .55: t = 2
        return t
    hd.fill(lambda x, y: in_face(x, y, sex), tone, y0=16, y1=cy + 1)
    hd.flush(c, rm)
    # soften the chin outline, light the near cheek
    for (x, y) in [(CX - 9, 44), (CX - 8, 44), (CX - 9, 45), (CX - 10, 43)]: c.set(x, y, rm[4])
    # eye sockets: a touch of shade above where the lids sit
    ey = EYE_Y[sex]
    for sx in (-1, 1):
        for i in range(7):
            x = CX + sx * (5 + i) - (1 if sx < 0 else 0)
            c.set(x, ey - 1, rm[2])
    # nose
    ny = 46 if sex == 'f' else 46
    if skin == 'dwarf':
        n = Part(); n.fill(lambda x, y: ((x + .5 - CX) / 3.6) ** 2 + ((y + .5 - 45) / 3.2) ** 2 <= 1, lambda x, y: 4 if (x < CX and y < 45) else 3)
        n.flush(c, rm, outline=False)
        for x in range(CX - 3, CX + 3): c.set(x, 48, rm[1])
        c.set(CX + 3, 46, rm[2]); c.set(CX + 3, 45, rm[2]); c.set(CX - 4, 46, rm[2])
    elif sex == 'f':
        c.set(CX, ny, rm[2]); c.set(CX + 1, ny, rm[1]); c.set(CX - 1, ny - 1, rm[4]); c.set(CX - 1, ny - 2, rm[4])
    else:
        for y in range(ny - 5, ny): c.set(CX + 1, y, rm[2])
        c.set(CX - 1, ny, rm[1]); c.set(CX, ny, rm[1]); c.set(CX + 1, ny, rm[1]); c.set(CX + 2, ny - 1, rm[2])
        for y in range(ny - 4, ny - 1): c.set(CX - 1, y, rm[4])
    if skin == 'goblin':
        c.set(CX - 1, ny, rm[0]); c.set(CX + 1, ny, rm[0])
    return c

def draw_ears(skin):
    c = C(W, H); rm = SKIN[skin]
    for sx in (-1, 1):
        e = Part()
        if skin == 'elf':
            # long leaf ear sweeping up and out
            for i in range(11):
                k = i / 10.0
                ex = CX + sx * (14.0 + i * .95); ey = 42.0 - i * 1.25 - k * k * 1.5
                r = 2.6 * (1 - k) + .7
                e.fill(lambda x, y: (x + .5 - ex) ** 2 + ((y + .5 - ey) / 1.15) ** 2 <= r * r, lambda x, y: 3 if (y + .5 < ey + .3) else 2,
                       int(ex - 4), int(ey - 5), int(ex + 5), int(ey + 5))
        else:
            for i in range(9):
                k = i / 8.0
                ex = CX + sx * (14.5 + i * 1.5); ey = 40.0 - i * .5
                r = 3.6 * (1 - k) + .8
                e.fill(lambda x, y: (x + .5 - ex) ** 2 + ((y + .5 - ey) / 1.2) ** 2 <= r * r, lambda x, y: 3 if (y + .5 < ey) else 2,
                       int(ex - 5), int(ey - 6), int(ex + 6), int(ey + 6))
        e.cut(lambda x, y: abs(x + .5 - CX) < 13.2)
        e.flush(c, rm, block=lambda x, y: abs(x + .5 - CX) < 13.2)
        # inner fold
        for i in range(2, 7 if skin == 'elf' else 6):
            c.set(int(CX + sx * (14.5 + i * (.95 if skin == 'elf' else 1.4))) - (1 if sx < 0 else 0), int(42 - i * (1.2 if skin == 'elf' else .45)), rm[1])
    return c

# ---------------------------------------------------------------- eyes
EYE_Y = {'f': 37, 'm': 38}        # top row of the eye template
EYES = {   # drawn for the viewer's-left eye (outer corner on the left); the other is mirrored
 'f_soft': ["..LLLLL..",
            ".LLLLLLL.",
            "LLwHIIhwl",
            "L.WHPPIW.",
            "..WiPPiW.",
            "..wjjjjw.",
            "...ssss.."],
 'f_sharp': ["L..LLLL..",
             "LLLLLLLL.",
             ".LwHIIhwl",
             "..WHPPIW.",
             "..WiPPiW.",
             "...jjjjw.",
             "...sss..."],
 'f_gentle': [".........",
              "..LLLLLL.",
              ".LLLLLLLl",
              "LLwHIIhW.",
              "L.WiPPiW.",
              "..wjjjjw.",
              "...ssss.."],
 'm_soft': [".........",
            ".LLLLLLL.",
            "LLwHIIhwl",
            "..WIPPIW.",
            "..wjPPjw.",
            "...ssss..",
            "........."],
 'm_sharp': [".........",
             "LLLLLLL..",
             ".LwHIIhLl",
             "..WIPPIW.",
             "...jjjj..",
             "....ss...",
             "........."],
}
LIDS = {
 'f': [".........",
       ".........",
       ".........",
       "L........",
       "LL.....Ll",
       ".LLLLLLL.",
       "..l.l.l.."],
 'm': [".........",
       ".........",
       ".........",
       "L.......l",
       ".LLLLLLL.",
       ".........",
       "........."],
}
EYE_X = 4      # gap from the centre line to the inner corner

def _stamp_eye(c, tpl, sex, iris, mirror, shade):
    y0 = EYE_Y[sex]
    for j, row in enumerate(tpl):
        for i, ch in enumerate(row):
            if ch == '.': continue
            x = (CX - EYE_X - 9 + i) if not mirror else (CX + EYE_X + 8 - i)
            if ch == 'H': col = hexc('#ffffff') if not mirror else iris[0]
            elif ch == 'h': col = iris[0] if not mirror else hexc('#ffffff')
            else:
                col = {'L': LASH, 'l': LASH2, 'W': EYEW, 'w': EYEW2, 'I': iris[0], 'i': iris[1], 'j': iris[2], 'P': hexc('#0e0a14'),
                       's': shade}[ch]
            c.set(x, y0 + j, col)

def draw_eyes(shape, color):
    c = C(W, H); sex = shape[0]
    sh = (150, 80, 80, 110)
    for m in (False, True): _stamp_eye(c, EYES[shape], sex, IRIS[color], m, sh)
    return c

def draw_lids(sex):
    c = C(W, H)
    for m in (False, True): _stamp_eye(c, LIDS[sex], sex, IRIS['brown'], m, (150, 80, 80, 110))
    return c

def draw_brow(sex, color, mood='calm'):
    c = C(W, H); rm = HAIRC[color]
    col = rm[1] if color not in ('white', 'silver', 'blond', 'gray') else rm[0]
    y0 = EYE_Y[sex] - (4 if sex == 'f' else 3) - (0 if sex == 'f' else 0)
    for sx in (-1, 1):
        for i in range(8):
            x = CX + sx * (4 + i) - (1 if sx < 0 else 0)
            if sex == 'f':
                y = y0 + (1 if i < 2 else 0) + (1 if i > 6 else 0)
                c.set(x, y, col)
            else:
                y = y0 + (0 if i < 6 else 1)
                c.set(x, y, col)
                if 1 <= i < 5: c.set(x, y - 1, col)
    return c

def draw_mouth(sex, mood, skin='human'):
    c = C(W, H)
    line = (110, 40, 48, 255) if skin != 'goblin' else (40, 60, 30, 255)
    lip = hexc(LIP[skin]); lip = (lip[0], lip[1], lip[2], 200 if sex == 'f' else 90)
    y = 50
    w = 3 if sex == 'f' else 4
    if mood == 'smile':
        for x in range(CX - w + 1, CX + w - 1): c.set(x, y, line)
        c.set(CX - w, y - 1, line); c.set(CX + w - 1, y - 1, line)
        for x in range(CX - w + 2, CX + w - 2): c.set(x, y + 1, lip)
    elif mood == 'sad':
        for x in range(CX - w + 1, CX + w - 1): c.set(x, y, line)
        c.set(CX - w, y + 1, line); c.set(CX + w - 1, y + 1, line)
    else:
        for x in range(CX - w + 1, CX + w - 1): c.set(x, y, line)
        if sex == 'f':
            c.set(CX - w, y, (line[0], line[1], line[2], 130)); c.set(CX + w - 1, y, (line[0], line[1], line[2], 130))
        for x in range(CX - w + 2, CX + w - 2): c.set(x, y + 1, lip)
    if sex == 'm':
        for x in range(CX - 2, CX + 2): c.set(x, y + 3, (120, 60, 50, 70))
    return c

def draw_blush(strong):
    c = C(W, H)
    a = 115 if strong else 70
    for sx in (-1, 1):
        cx = CX + sx * 9.5
        for y in range(43, 48):
            for x in range(int(cx - 4), int(cx + 5)):
                d = ((x + .5 - cx) / 3.8) ** 2 + ((y + .5 - 45.5) / 2.2) ** 2
                if d <= 1 and (strong or (x + y) % 2 == 0): c.set(x, y, (240, 110, 120, int(a * (1 - d * .6))))
        if strong:
            for i in range(3): c.set(int(cx - 2 + i * 2), 45 - (i % 2), (250, 150, 150, 220));
    return c

# ---------------------------------------------------------------- hair
def cap(x, y, pad=0.0):
    return ((x + .5 - CX) / (17.0 + pad)) ** 2 + ((y + .5 - 32) / (16.5 + pad)) ** 2 <= 1
def zig(x, period, amp, seed=0):
    k = (x + seed) % period
    return amp * abs(k - period / 2) / (period / 2)

def hair_tone(x, y, mask, part=(CX - 4, 17), ring=True, flow='auto', seed=0):
    dx = x + .5 - CX
    t = 2
    if flow == 'down' or (flow == 'auto' and y > 34):
        k = (x + 1.6 * math.sin(y / 8.0 + seed)) / 2.6
    else:
        a = math.atan2(y + .5 - part[1], x + .5 - part[0])
        k = a * 15 / math.pi
    sid = math.floor(k); fr = k - sid; h = hsh(sid, seed)
    if fr < .36 and h % 3 == 0: t -= 1
    elif fr > .55 and h % 4 == 1: t += 1
    if ring and abs(dx) < 15.5:
        yb = 22.5 + (dx / 15.0) ** 2 * 6.5
        d = y + .5 - yb
        if -1.6 - (h % 2) <= d <= 1.4 + (h % 3) * .5:
            t = max(t, 3)
            if abs(d) <= 1.0 and h % 3 != 0 and abs(dx) < 12: t = 4
    if dx > 11.5: t -= 1
    if (x, y + 1) not in mask or (x, y + 2) not in mask: t = min(t, 1)
    if y < 20 and (x, y - 2) not in mask and dx < 4: t = max(t, 3)
    return max(1, min(4, t))

def paint_hair(c, mask, rmp, **kw):
    p = Part()
    for (x, y) in mask: p.px[(x, y)] = hair_tone(x, y, mask, **kw)
    p.flush(c, rmp)

def mask_of(test, x0=0, y0=0, x1=W, y1=H):
    return {(x, y) for y in range(max(0, y0), min(H, y1)) for x in range(max(0, x0), min(W, x1)) if test(x, y)}

def chain(points, r0, r1):
    """Braid / tail: discs along a polyline."""
    m = set()
    dense = []
    for i in range(len(points) - 1):
        (ax, ay), (bx, by) = points[i], points[i + 1]
        for k in range(4): dense.append((ax + (bx - ax) * k / 4.0, ay + (by - ay) * k / 4.0))
    dense.append(points[-1]); points = dense
    n = len(points)
    for i, (px, py) in enumerate(points):
        r = r0 + (r1 - r0) * i / max(1, n - 1)
        m |= mask_of(lambda x, y: (x + .5 - px) ** 2 + (y + .5 - py) ** 2 <= r * r, int(px - r - 1), int(py - r - 1), int(px + r + 2), int(py + r + 2))
    return m

def braid(c, x0, y0, x1, y1, n, w, rmp, tie=None):
    """A plaited rope from (x0,y0) to (x1,y1) made of n alternating knots."""
    for i in range(n):
        k = (i + .5) / n
        cx = x0 + (x1 - x0) * k + (1 if i % 2 else -1) * .8; cy = y0 + (y1 - y0) * k
        rr = w * (1 - .35 * k); ry = abs(y1 - y0) / n * .75
        p = Part()
        p.fill(lambda x, y: ((x + .5 - cx) / rr) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1,
               lambda x, y: 3 if (y + .5 < cy - ry * .2 and x + .5 < cx + rr * .3) else (2 if y + .5 < cy + ry * .4 else 1),
               int(cx - rr - 1), int(cy - ry - 1), int(cx + rr + 2), int(cy + ry + 2))
        p.flush(c, rmp)
    if tie:
        c.rect(int(x1 - 2), int(y1 - 1), 4, 2, tie)
        p = Part(); p.fill(lambda x, y: abs(x + .5 - x1) <= 1.9 - (y - y1 - 1) * .35 and y1 + 1 <= y <= y1 + 4, lambda x, y: 3 if x + .5 < x1 else 2); p.flush(c, rmp)

def fringe_shadow(c, mask, sex_any=True):
    """Soft shadow the fringe casts on the forehead."""
    for (x, y) in list(mask):
        for d in (1, 2):
            n = (x, y + d)
            if n in mask: break
            if in_face(n[0], n[1], 'm') and n[1] < 37 and c.get(*n) is None:
                c.set(n[0], n[1], (150, 70, 70, 95 if d == 1 else 45))

def side_lock(sx, y0, y1, x_in, x_out, taper=6, curl=0.0):
    """Hair hanging beside the face on one side (sx = -1 left / 1 right)."""
    def t(x, y):
        dx = (x + .5 - CX) * sx
        if not (y0 <= y <= y1): return False
        k = max(0.0, (y - (y1 - taper)) / taper)
        inner = x_in + k * (x_out - x_in) * .55 - curl * k
        outer = x_out - k * 1.5 - curl * k * 1.6
        if y < 40: outer = min(outer, 17.0 * math.sqrt(max(0, 1 - ((y + .5 - 32) / 16.5) ** 2)) + .6)
        return inner <= dx <= outer
    return mask_of(t)

def beard_mask(length=57, full=True):
    def t(x, y):
        dx = abs(x + .5 - CX)
        hw = face_hw(min(y, 54), 'm')
        if y > 54: hw = max(0, 9.5 - (y - 54) * (9.5 / max(1.0, (length - 54)))) if length <= 60 else max(0, 10.5 - (y - 54) * .5)
        if y < 40 or y > length: return False
        if dx > hw + 1.2: return False
        if y < 46: return dx > hw - 2.6                      # sideburn running into the jaw
        if 47 <= y <= 48: return dx <= 7 or dx > hw - 4.5    # moustache
        if 49 <= y <= 51: return dx > 2.6 + (0 if y == 50 else -1.2)   # mouth gap
        return True
    return mask_of(t)

def top_short(jag=1.0, line=27.0, burn=37):
    """Short cut with a fringe swept across from a side parting, ending in loose tips."""
    def t(x, y):
        if not cap(x, y): return False
        dx = x + .5 - CX; ad = abs(dx)
        px = -7.0
        sweep = (dx - px) * .42 if dx > px else (px - dx) * .9
        fr = 24.0 + sweep + zig(x, 4, 2.6, 1) * (1.0 if dx > px else .4)
        fr = min(fr, 33.0)
        if ad >= 12.0: return y <= burn - max(0.0, (ad - 12.0)) * .2 and y <= 30 + (ad - 12.0) * 3.0 + 4
        return y <= fr
    return mask_of(t)

def draw_hair(style, color):
    """Returns (back, front) layers."""
    B = C(W, H); F = C(W, H)
    hood = style == 'hood'
    rm = HOODC[color] if hood else HAIRC.get(color, HAIRC['brown'])
    back = set(); front = set(); kw = {}
    if style in ('short', 'beard'):
        back = mask_of(lambda x, y: cap(x, y) and y <= 43)
        front = top_short()
        kw = dict(part=(CX - 7, 17))
    elif style == 'spiky':
        def spk(x, y):
            a = math.atan2(y + .5 - 30, x + .5 - CX)
            r = math.hypot((x + .5 - CX) / 17.0, (y + .5 - 30) / 16.5)
            if y > 30: return cap(x, y) and y <= 42
            return r <= 1.0 + zig(a * 7, 2.0, .22)
        back = mask_of(spk)
        front = mask_of(lambda x, y: spk(x, y) and y <= 25.5 + zig(x, 6, 5.0, 1) + max(0, abs(x + .5 - CX) - 10) * 1.3 and y <= 37)
        kw = dict(part=(CX, 26))
    elif style == 'long':
        back = mask_of(lambda x, y: (cap(x, y) and y <= 34) or (y > 30 and abs(x + .5 - CX) <= 18.5 + 1.4 * math.sin(y / 7.0) + (y - 30) * .03))
        front = mask_of(lambda x, y: cap(x, y) and y <= 23.0 + abs(x + .5 - (CX - 2)) * .95 and y <= 40)
        front |= side_lock(-1, 30, 76, 12.6, 19.0, 10) | side_lock(1, 30, 72, 12.8, 19.0, 10)
        kw = dict(part=(CX - 2, 17))
    elif style == 'bob':
        def bk(x, y):
            dx = abs(x + .5 - CX)
            if y <= 34: return cap(x, y)
            return y <= 53 and dx <= 18.8 - max(0, y - 47) ** 1.6 * .28
        back = mask_of(bk)
        front = mask_of(lambda x, y: cap(x, y) and y <= 33.5 - zig(x, 4, 1.6, 1) and abs(x + .5 - CX) < 14)
        front |= side_lock(-1, 28, 52, 12.2, 18.8, 7, curl=2.2) | side_lock(1, 28, 52, 12.2, 18.8, 7, curl=2.2)
    elif style == 'bun':
        back = mask_of(lambda x, y: (cap(x, y) and y <= 44) or ((x + .5 - (CX + 2)) ** 2 + (y + .5 - 11.5) ** 2 <= 8.2 ** 2))
        def fr(x, y):
            if not cap(x, y): return False
            px = CX + 5
            e = 23.5 + (px - x) * .62 if x < px else 23.5 + (x - px) * 1.15
            return y <= min(e, 36)
        front = mask_of(fr)
        front |= side_lock(-1, 30, 47, 13.2, 16.6, 8) | side_lock(1, 30, 45, 13.4, 16.4, 8)
        kw = dict(part=(CX + 5, 17))
    elif style == 'ponytail':
        tail = chain([(CX + 15, 17), (CX + 19, 20), (CX + 22, 25), (CX + 23.5, 31), (CX + 24, 38), (CX + 23, 45), (CX + 21.5, 52), (CX + 20, 58), (CX + 19, 63)], 5.5, 1.8)
        back = mask_of(lambda x, y: cap(x, y) and y <= 43) | tail
        def fr(x, y):
            if not cap(x, y): return False
            px = CX - 5
            e = 23.5 + (x - px) * .62 if x > px else 23.5 + (px - x) * 1.15
            return y <= min(e, 36)
        front = mask_of(fr)
        front |= side_lock(-1, 30, 45, 13.4, 16.4, 8) | side_lock(1, 30, 48, 13.2, 16.6, 8)
        kw = dict(part=(CX - 5, 17))
    elif style == 'braid':
        back = mask_of(lambda x, y: cap(x, y) and y <= 46)
        front = mask_of(lambda x, y: cap(x, y) and y <= 32.5 - zig(x, 7, 2.6, 3) + max(0, abs(x + .5 - CX) - 9) * .5 and abs(x + .5 - CX) < 14)
        front |= side_lock(-1, 28, 47, 12.6, 17.6, 6) | side_lock(1, 28, 50, 12.8, 17.4, 9)
    elif style == 'curly':
        pts = []
        for i in range(26):
            a = math.pi * (1.02 + i / 25.0 * .96)
            pts.append((CX + math.cos(a) * 15.5, 30 + math.sin(a) * 14.5))
        for sx in (-1, 1):
            for j in range(6): pts.append((CX + sx * (16.5 - (j % 2) * 1.5), 33 + j * 4.2))
        for i in range(9): pts.append((CX - 10 + i * 2.6, 20.5 + (i % 2) * 1.5))
        bk = set()
        for (px, py) in pts: bk |= mask_of(lambda x, y: (x + .5 - px) ** 2 + (y + .5 - py) ** 2 <= 5.2 ** 2, int(px - 7), int(py - 7), int(px + 8), int(py + 8))
        bk |= mask_of(lambda x, y: cap(x, y) and y <= 50)
        back = bk
        fpts = [(CX - 13 + i * 3.3, 25.5 + (i % 2) * 2.2 + abs(i - 4) * .7) for i in range(9)]
        fpts += [(CX + sx * (15.5 - (j % 2)), 32 + j * 4.4) for sx in (-1, 1) for j in range(5)]
        ft = mask_of(lambda x, y: cap(x, y) and y <= 24)
        for (px, py) in fpts: ft |= mask_of(lambda x, y: (x + .5 - px) ** 2 + (y + .5 - py) ** 2 <= 3.9 ** 2, int(px - 6), int(py - 6), int(px + 7), int(py + 7))
        front = ft
        kw = dict(curl=pts + fpts)
    elif style in ('topknot',):
        back = mask_of(lambda x, y: (cap(x, y) and y <= 41) or ((x + .5 - CX) ** 2 + (y + .5 - 11) ** 2 <= 5.6 ** 2) or (abs(x + .5 - CX) <= 2.5 and 12 <= y <= 18))
        front = mask_of(lambda x, y: cap(x, y) and y <= 22.5 + (abs(x + .5 - CX) / 13.0) ** 2 * 4.5 + max(0, abs(x + .5 - CX) - 12.5) * 3.0 and y <= 35)
        kw = dict(part=(CX, 12))
    elif style in ('viking', 'long_beard'):
        back = mask_of(lambda x, y: (cap(x, y) and y <= 34) or (30 < y <= 70 and abs(x + .5 - CX) <= 18.2 - max(0, y - 60) * .5))
        front = mask_of(lambda x, y: cap(x, y) and y <= 22.5 + (abs(x + .5 - CX) / 13.0) ** 2 * 5.0 + max(0, abs(x + .5 - CX) - 12.5) * 3.0 and y <= 36)
        kw = dict(part=(CX, 14))
    elif style == 'mohawk':
        back = mask_of(lambda x, y: abs(x + .5 - CX) <= 5.0 - max(0, 14 - y) * .35 and 8 + zig(x, 3, 2.5) <= y <= 24)
        front = mask_of(lambda x, y: abs(x + .5 - CX) <= 4.6 and 14 <= y <= 25.5 - zig(x, 3, 1.5))
        kw = dict(flow='down', ring=False)
    elif style == 'bald_beard':
        front = mask_of(lambda x, y: cap(x, y) and abs(x + .5 - CX) >= 13.6 and 30 <= y <= 39)
    elif style == 'hat':
        back = mask_of(lambda x, y: cap(x, y) and 28 <= y <= 46)
        rmh = HAIRC['gray']
        paint_hair(B, back, rmh, ring=False, flow='down')
        f2 = side_lock(-1, 28, 46, 13.2, 17.2, 7) | side_lock(1, 28, 46, 13.2, 17.2, 7)
        paint_hair(F, f2, rmh, ring=False, flow='down')
        rh = HOODC['purple']
        hat = Part()
        def cone(x, y):
            if y > 22 or y < 0: return False
            k = (22 - y) / 22.0
            cxh = CX + k * k * 9
            return abs(x + .5 - cxh) <= 13.5 * (1 - k) ** .85 + .8
        hat.fill(cone, lambda x, y: 4 if x + .5 < CX - 3 + (22 - y) * .2 else (3 if x + .5 < CX + 5 + (22 - y) * .3 else 2))
        hat.flush(F, rh)
        br = Part()
        br.fill(lambda x, y: ((x + .5 - CX) / 25.0) ** 2 + ((y + .5 - 24) / 4.6) ** 2 <= 1 and not (((x + .5 - CX) / 15.0) ** 2 + ((y + .5 - 20.5) / 3.0) ** 2 <= 1 and y < 22),
                lambda x, y: 3 if y < 24 else 2)
        br.flush(F, rh)
        for x in range(CX - 12, CX + 13): F.set(x, 20 + int(((x - CX) / 13.0) ** 2 * 1.5), hexc('#c8a040')); F.set(x, 21 + int(((x - CX) / 13.0) ** 2 * 1.5), hexc('#8a6420'))
        F.rect(CX - 2, 19, 4, 4, hexc('#f0d070')); F.rect(CX - 1, 20, 2, 2, hexc('#8a6420'))
        return B, F
    elif hood:
        def hb(x, y):
            dx = abs(x + .5 - CX)
            if y <= 36: return (dx / 21.5) ** 2 + ((y + .5 - 34) / 21.5) ** 2 <= 1
            return y <= 72 and dx <= 21.5 + (y - 36) * .12
        back = mask_of(hb)
        p = Part(); p.fill(lambda x, y: (x, y) in back, lambda x, y: 1 if abs(x + .5 - CX) < 16 else (2 if x > CX else 3)); p.flush(B, rm)
        def hf(x, y):
            dx = abs(x + .5 - CX)
            if not hb(x, y) or y > 60: return False
            inner = ((dx / 15.0) ** 2 + ((y + .5 - 37) / 15.5) ** 2 <= 1) if y <= 37 else dx <= 15.0 - (y - 37) * .22
            return not inner
        p = Part()
        def ht(x, y):
            dx = x + .5 - CX
            r = math.hypot(dx / 21.5, (y + .5 - 34) / 21.5) if y <= 36 else abs(dx) / 21.5
            t = 3
            if r < .80: t = 2
            if r > .93 and dx < 4: t = 4
            if dx > 13: t -= 1
            if y > 44 and hsh(x // 3, 5) % 3 == 0: t -= 1
            return t
        p.fill(hf, ht); p.flush(F, rm)
        # the face sits in the hood's shadow
        for y in range(18, 30):
            for x in range(CX - 15, CX + 15):
                if F.get(x, y) is None and in_face(x, y, 'm') and y < 27 + (0 if abs(x - CX) < 9 else -2): F.set(x, y, (40, 20, 40, 120 if y < 25 else 60))
        return B, F
    if back: paint_hair(B, back, rm, **{k: v for k, v in kw.items() if k != 'curl'})
    if front:
        fk = {k: v for k, v in kw.items() if k != 'curl'}
        paint_hair(F, front, rm, **fk)
        if style not in ('bald_beard',): fringe_shadow(F, front)
    if 'curl' in kw:                         # ringlets: each curl is a small lit ball
        for layer, m in ((B, back), (F, front)):
            for (px, py) in kw['curl']:
                for dy in range(-5, 6):
                    for dxx in range(-5, 6):
                        x = int(px + dxx); y = int(py + dy)
                        if (x, y) not in m: continue
                        d = math.hypot(x + .5 - px, y + .5 - py)
                        if d < 1.8 and dxx <= 0 and dy <= 0 and layer.get(x, y) not in (rm[0],): layer.set(x, y, rm[4] if d < 1.0 else rm[3])
                        elif 3.3 < d < 4.2 and dy > 1 and layer.get(x, y) not in (rm[0],): layer.set(x, y, rm[1])
    # extras
    if style == 'bun':
        for x in range(CX - 4, CX + 9): B.set(x, 18 + int(abs(x - CX - 2) * .12), hexc('#b03848'));
        for i in range(4): B.set(CX - 2 + i * 2, 8 + (i % 2) * 2, rm[4])
    if style == 'ponytail':
        B.rect(CX + 14, 15, 3, 5, hexc('#b03848')); B.rect(CX + 14, 15, 3, 1, hexc('#e06070'))
    if style == 'braid':
        braid(F, CX - 14.5, 46, CX - 15.5, 76, 7, 4.0, rm, tie=hexc('#b03848'))
    if style == 'topknot':
        B.rect(CX - 3, 15, 6, 2, hexc('#8a2a2c'))
    if style == 'viking':
        for sx in (-1, 1): braid(F, CX + sx * 15.5, 36, CX + sx * 16.5, 64, 7, 2.3, rm, tie=hexc('#c8a040'))
    if style in ('beard', 'bald_beard', 'long_beard'):
        bm = beard_mask(72 if style == 'long_beard' else 58)
        paint_hair(F, bm, rm, ring=False, flow='down', seed=7)
        if style == 'long_beard':
            F.rect(CX - 3, 66, 6, 2, hexc('#c8a040')); F.rect(CX - 3, 66, 6, 1, hexc('#f0d070'))
    if style == 'mohawk':
        for y in range(20, 40):
            for x in range(CX - 16, CX + 16):
                if in_face(x, y, 'm') and y < 26 - 0 and abs(x - CX) > 4 and F.get(x, y) is None: F.set(x, y, (rm[1][0], rm[1][1], rm[1][2], 70))
    return B, F

# ---------------------------------------------------------------- clothes
def draw_outfit(name, sex, winter=False):
    o = OUTFITS[name]
    if winter: o = winterize(o)
    c = C(W, H)
    top = cloth(o.get('top', 'ash'))
    nk = NECK[sex]
    sw = SHO[sex]
    robe = o.get('robe'); dress = o.get('dress'); coat = o.get('coat')
    def body(x, y):
        dx = x + .5 - CX
        return y >= sho_y(dx, sex)
    def opening(x, y):
        dx = abs(x + .5 - CX)
        if dress:
            return (dx / (10.5 if sex == 'f' else 9.0)) ** 2 + ((y + .5 - 56) / 9.5) ** 2 <= 1
        if robe or coat:
            return dx <= (69 - y) * .62 and y < 69
        if o.get('torn'):
            return (dx / (nk + 3.5)) ** 2 + ((y + .5 - 57) / (7 + zig(x, 4, 2.5))) ** 2 <= 1
        return (dx / (nk + 2.2)) ** 2 + ((y + .5 - 57) / 5.5) ** 2 <= 1
    def tone(x, y):
        dx = x + .5 - CX; t = 3
        sy = sho_y(dx, sex)
        if y - sy < 2.2 and dx < 6: t = 4
        if dx > sw * .45: t = 2
        if y > 78: t -= 1
        # folds running from the collar to the arms
        for sx in (-1, 1):
            d = (dx * sx - 7) - (y - 63) * .55
            if abs(d) < .6 and y > 64 and dx * sx > 6: t -= 1
        if abs(dx) > sw - 6 and y > sy + 5 and int(abs(dx)) == int(sw - 6): t -= 1     # arm seam
        return max(1, min(5, t))
    # inner layer shown through a robe / coat opening
    if robe or coat:
        inner = cloth('linen' if robe else o.get('top', 'linen'))
        p = Part()
        p.fill(lambda x, y: body(x, y) and opening(x, y) and y >= 63 + abs(x + .5 - CX) * .3, lambda x, y: 3 if x < CX + 2 else 2, y0=56)
        p.flush(c, inner)
    mainr = cloth(coat) if coat else top
    p = Part()
    p.fill(lambda x, y: body(x, y) and not opening(x, y), tone, y0=56)
    if o.get('mail'):
        mr = cloth('mail')
        for (x, y), t in list(p.px.items()):
            p.px[(x, y)] = max(1, min(5, t + (1 if (x + (y // 2)) % 2 == 0 and y % 2 == 0 else (-1 if y % 2 == 1 and (x + y // 2) % 2 == 1 else 0))))
        p.flush(c, mr)
    else:
        p.flush(c, mainr)
    edge = [k for k in p.px if opening(k[0], k[1] - 1) or opening(k[0] - 1, k[1]) or opening(k[0] + 1, k[1])]
    # collar edge
    trimc = None
    for key in ('trim', 'laces', 'sash'):
        if o.get(key): trimc = cloth(o[key]); break
    if trimc and (robe or dress or coat or o.get('trim')):
        for (x, y) in edge: c.set(x, y, trimc[4])
        for (x, y) in edge:
            for dx_ in (-1, 1):
                n = (x + dx_, y)
                if n in p.px and n not in edge and (robe or coat): c.set(n[0], n[1], trimc[3])
    else:
        for (x, y) in edge: c.set(x, y, mainr[4] if not o.get('mail') else cloth('mail')[4])
    if coat:                                    # lapels
        for (x, y) in edge:
            for k in (1, 2, 3):
                n = (x + (k if x > CX else -k), y)
                if n in p.px and c.get(*n) not in (mainr[0],): c.set(n[0], n[1], mainr[4] if k < 3 else mainr[1])
    if dress:                                   # laced bodice
        lc = cloth(o.get('laces', 'linen'))
        for y in range(67, H):
            c.set(CX - 1, y, top[1]); c.set(CX, y, top[1])
            if y % 3 == 0:
                c.set(CX - 2, y, lc[5]); c.set(CX + 1, y, lc[5])
            elif y % 3 == 1:
                c.set(CX - 1, y, lc[4]); c.set(CX, y, lc[4])
    if o.get('surcoat'):
        sr = cloth(o['surcoat'])
        q = Part(); q.fill(lambda x, y: (x, y) in p.px and abs(x + .5 - CX) <= 11.5 and (x, y) not in edge, lambda x, y: 3 if x < CX + 4 else 2); q.flush(c, sr, block=lambda x, y: y > 80)
        br = cloth('brass')
        for (x, y) in ((0, 74), (0, 75), (0, 76), (0, 77), (-1, 75), (1, 75), (-2, 75), (2, 75)): c.set(CX + x - (1 if x <= 0 else 0) + (1 if x == 0 else 0), y, br[5])
    if o.get('apron'):
        ar = cloth(o['apron'])
        q = Part(); q.fill(lambda x, y: (x, y) in p.px and abs(x + .5 - CX) <= 9.5 and y >= 69, lambda x, y: 4 if y == 70 else (3 if x < CX + 3 else 2)); q.flush(c, ar, block=lambda x, y: y > 80)
        for sx in (-1, 1):
            for i in range(14):
                x = int(CX + sx * (9 - i * .22)) - (1 if sx < 0 else 0); y = 69 - i
                if (x, y) in p.px: c.set(x, y, ar[3]); c.set(x + sx, y, ar[1])
    if o.get('stole'):
        sr = cloth(o['stole'])
        for sx in (-1, 1):
            q = Part(); q.fill(lambda x, y: (x, y) in p.px and 6 <= (x + .5 - CX) * sx - (69 - min(y, 69)) * .45 <= 10.5, lambda x, y: 3 if sx < 0 else 2); q.flush(c, sr, block=lambda x, y: y > 80)
            if o.get('runes'):
                for y in (72, 76, 80): c.set(int(CX + sx * 8), y, cloth('brass')[5]); c.set(int(CX + sx * 8) + 1, y + 1, cloth('brass')[5])
    if o.get('straps'):
        lr = cloth(o['straps'])
        for y in range(57, H):
            x0 = CX - 17 + (y - 57) * 1.2
            for k in range(3):
                x = int(x0 + k)
                if (x, y) in p.px and (x, y) not in edge: c.set(x, y, lr[4] if k == 0 else (lr[3] if k == 1 else lr[1]))
        c.rect(CX - 4, 68, 3, 3, cloth('brass')[5]); c.set(CX - 3, 69, cloth('brass')[2])
    if o.get('studs'):
        for (x, y) in edge[::4]:
            n = (x + (2 if x > CX else -2), y + 1)
            if n in p.px: c.set(n[0], n[1], cloth('steel')[5])
    if o.get('puffs'):
        tr = cloth(o.get('trim', 'linen'))
        for sx in (-1, 1):
            cx = CX + sx * (sw - 6.5); cy0 = sho_y(sw - 6.5, sex) + 5
            q = Part()
            q.fill(lambda x, y: ((x + .5 - cx) / 7.5) ** 2 + ((y + .5 - cy0) / 7.0) ** 2 <= 1, lambda x, y: (4 if y < cy0 - 2 else 3) if sx < 0 else (3 if y < cy0 - 2 else 2))
            q.flush(c, top)
            for (x, y) in q.px:
                if (x - int(cx)) % 4 == 0 and c.get(x, y) != top[0]: c.set(x, y, tr[4])
    if o.get('pauldron'):
        pr = cloth(o['pauldron'])
        for sx in (-1, 1):
            cx = CX + sx * (sw - 6.0); cy0 = sho_y(sw - 6.0, sex) + 3.5
            q = Part()
            def pt(x, y):
                u = (x + .5 - cx) / 8.5; v = (y + .5 - cy0) / 6.5
                l = -u * .6 - v * .7
                return 5 if l > .55 else (4 if l > .2 else (3 if l > -.2 else 2))
            q.fill(lambda x, y: ((x + .5 - cx) / 8.5) ** 2 + ((y + .5 - cy0) / 6.5) ** 2 <= 1, pt)
            q.flush(c, pr)
            for x in range(int(cx - 6), int(cx + 7)): c.set(x, int(cy0 + 4), pr[1])
    if o.get('shawl') or o.get('mantle'):
        sr = cloth(o.get('shawl') or o.get('mantle')); depth = 8 if o.get('shawl') else 12
        q = Part()
        def sh(x, y):
            dx = abs(x + .5 - CX)
            if (x, y) not in p.px: return False
            return y <= sho_y(dx, sex) + depth - max(0, 9 - dx) * (.9 if o.get('shawl') else .2) and (dx > nk + 1.5 or y > 63)
        q.fill(sh, lambda x, y: (4 if y - sho_y(x + .5 - CX, sex) < 2 else 3) - (1 if x > CX + 8 else 0) - (1 if hsh(x // 2, 3) % 4 == 0 and y % 2 else 0))
        q.flush(c, sr)
    if o.get('cloak') and not o.get('mantle'):
        cr = cloth(o['cloak'])
        q = Part()
        q.fill(lambda x, y: (x, y) in p.px and abs(x + .5 - CX) >= sw - 10.5 + max(0, 70 - y) * .0 - (y - 62) * .18, lambda x, y: (3 if x < CX else 2) - (1 if hsh(x // 2, 9) % 3 == 0 else 0))
        q.flush(c, cr)
        br = cloth('brass')
        c.rect(CX - int(nk) - 7, 62, 3, 3, br[5]); c.set(CX - int(nk) - 6, 63, br[2])
        c.rect(CX + int(nk) + 4, 62, 3, 3, br[4]); c.set(CX + int(nk) + 5, 63, br[2])
        for x in range(CX - int(nk) - 4, CX + int(nk) + 4): c.set(x, 64 + (1 if abs(x - CX) < 3 else 0), br[3])
    if o.get('hoodcollar') or o.get('mask'):
        hr = cloth(o.get('hoodcollar') or o.get('top'))
        q = Part()
        def hc(x, y):
            dx = abs(x + .5 - CX)
            a = (dx / (nk + 1.6)) ** 2 + ((y + .5 - 56) / 4.0) ** 2
            b = (dx / (nk + 8.0)) ** 2 + ((y + .5 - 59) / 7.5) ** 2
            return a > 1 and b <= 1 and y >= 54
        q.fill(hc, lambda x, y: (4 if y < 58 else 3) - (1 if x > CX + 5 else 0) - (1 if y > 63 else 0))
        q.flush(c, hr)
    if o.get('fur'):
        fr = cloth(o['fur'])
        q = Part()
        def fc(x, y):
            dx = abs(x + .5 - CX)
            a = (dx / (nk + 1.2)) ** 2 + ((y + .5 - 55.5) / 4.0) ** 2
            b = (dx / (nk + 10.5 + zig(y, 3, 1.2))) ** 2 + ((y + .5 - 59) / (8.5 + zig(x, 3, 1.6))) ** 2
            return a > 1 and b <= 1 and y >= 53
        q.fill(fc, lambda x, y: 3 + (1 if hsh(x, y, 2) % 3 == 0 else 0) + (1 if y < 58 and x < CX + 3 else 0) - (1 if hsh(x, y, 5) % 4 == 0 else 0) - (1 if x > CX + 7 else 0))
        q.flush(c, fr)
    if o.get('wraps'):
        for y in range(70, H, 3):
            for x in range(CX - 8, CX + 8):
                if (x, y) in p.px and hsh(x // 3, y) % 3: c.set(x, y, top[1])
    if o.get('soot'):
        for i in range(14):
            x = CX - 18 + hsh(i, 1) % 36; y = 66 + hsh(i, 2) % 16
            if (x, y) in p.px: c.set(x, y, (20, 16, 20, 110))
    return c

def draw_outfit_front(name):
    """Things an outfit puts on the head (helmets)."""
    o = OUTFITS[name]
    if not o.get('helm'): return None
    c = C(W, H); st = cloth(o['helm']); pad = cloth('navy')
    q = Part()
    q.fill(lambda x, y: cap(x, y, .6) and abs(x + .5 - CX) >= 11.5 + max(0, y - 38) * .5 and 27 <= y <= 47, lambda x, y: 2 if x < CX else 1)
    q.flush(c, pad)
    q = Part()
    def dome(x, y):
        return ((x + .5 - CX) / 17.8) ** 2 + ((y + .5 - 28) / 16.5) ** 2 <= 1 and y <= 28
    def dt(x, y):
        u = (x + .5 - CX) / 17.8; v = (y + .5 - 28) / 16.5
        l = -u * .65 - v * .55
        return 5 if l > .78 else (4 if l > .45 else (3 if l > .05 else 2))
    q.fill(dome, dt); q.flush(c, st)
    for y in range(12, 28): c.set(CX, y, st[5] if y < 20 else st[4]); c.set(CX + 1, y, st[1])
    q = Part()
    q.fill(lambda x, y: ((x + .5 - CX) / 20.5) ** 2 + ((y + .5 - 28.5) / 3.4) ** 2 <= 1, lambda x, y: 4 if y < 28 else (3 if x < CX + 6 else 2))
    q.flush(c, st)
    for x in range(CX - 15, CX + 16, 5): c.set(x, 28, st[5])
    q = Part(); q.fill(lambda x, y: abs(x + .5 - CX) <= 1.6 and 30 <= y <= 44, lambda x, y: 4 if x < CX else 2); q.flush(c, st)
    for y in range(31, 35):
        for x in range(CX - 14, CX + 14):
            if c.get(x, y) is None and in_face(x, y, 'm'): c.set(x, y, (40, 24, 40, 100 if y < 33 else 50))
    return c

# ---------------------------------------------------------------- hats
def band_y(dx): return 24.5 + (dx / 15.0) ** 2 * 3.5
def draw_hat(name):
    c = C(W, H)
    def dome(rx, ry, cy, ymax, rmp, pad=0, tone=None):
        q = Part()
        def t(x, y):
            u = (x + .5 - CX) / rx; v = (y + .5 - cy) / ry
            l = -u * .6 - v * .6
            return 5 if l > .8 else (4 if l > .45 else (3 if l > 0 else 2))
        q.fill(lambda x, y: ((x + .5 - CX) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1 and y <= ymax, tone or t)
        q.flush(c, rmp); return q
    def brim(rx, ry, cy, rmp):
        q = Part(); q.fill(lambda x, y: ((x + .5 - CX) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1, lambda x, y: 4 if y < cy - .5 else (3 if x < CX + rx * .3 else 2))
        q.flush(c, rmp); return q
    if name == 'fur_hat':
        fr = cloth('fur')
        dome(18.5, 12, 24, 26, fr, tone=lambda x, y: 3 + (1 if hsh(x, y, 1) % 3 == 0 else 0) - (1 if hsh(x, y, 4) % 4 == 0 else 0) + (1 if y < 18 and x < CX else 0) - (1 if x > CX + 9 else 0))
        dome(14, 6, 15, 15, cloth('leather'))
    elif name == 'feather_cap':
        g = cloth('forest')
        dome(18.5, 11, 25, 25, g)
        brim(19.5, 2.6, 25.5, g)
        for i in range(18):
            x = CX + 9 + i * .75; y = 22 - i * 1.15
            w = 2.6 * math.sin(math.pi * min(1, (i + 2) / 19.0))
            for k in range(int(-w), int(w) + 1): c.set(int(x + k), int(y + k * .6), hexc('#e8e4dc') if k < 0 else hexc('#c8404a'))
            c.set(int(x), int(y), hexc('#7a2028'))
    elif name in ('silver_circlet', 'headband'):
        r = cloth('steel') if name == 'silver_circlet' else cloth('crimson')
        for x in range(CX - 15, CX + 15):
            y = int(band_y(x + .5 - CX))
            c.set(x, y, r[5] if x < CX + 4 else r[4]); c.set(x, y + 1, r[3] if name == 'headband' else r[2])
            if name == 'headband': c.set(x, y - 1, r[4]) if False else None
        if name == 'silver_circlet':
            c.rect(CX - 1, 23, 3, 4, hexc('#58c8e8')); c.set(CX, 24, hexc('#e8ffff')); c.set(CX - 1, 26, hexc('#2a78a8')); c.set(CX + 1, 26, hexc('#2a78a8'))
        else:
            for i in range(9): c.set(CX + 16 + i // 2, 30 + i, r[4]); c.set(CX + 17 + i // 3, 30 + i, r[2])
    elif name == 'gold_crown':
        g = ramp('#5a3a10', '#8a5c18', '#b88424', '#e0b040', '#f8dc70', '#fff4b8')
        q = Part()
        q.fill(lambda x, y: abs(x + .5 - CX) <= 14.5 and band_y(x + .5 - CX) - 9 + zig(x + 3, 6, 5.0) <= y <= band_y(x + .5 - CX) + 1,
               lambda x, y: 5 if x < CX - 6 else (4 if x < CX + 5 else 3))
        q.flush(c, g)
        for dx_, col in ((-9, '#e04858'), (0, '#58c8e8'), (9, '#58d878')):
            c.rect(CX + dx_ - 1, int(band_y(dx_)) - 2, 2, 2, hexc(col)); c.set(CX + dx_ - 1, int(band_y(dx_)) - 2, hexc('#ffffff'))
    elif name == 'horned_helm':
        st = cloth('steel'); bn = ramp('#4a4034', '#6e6250', '#948870', '#b8ae94', '#dcd4bc', '#f4f0e0')
        for sx in (-1, 1):
            q = Part()
            for i in range(14):
                k = i / 13.0
                hx = CX + sx * (15.5 + 7 * math.sin(k * 1.9)); hy = 22 - i * 1.5
                r = 3.4 * (1 - k) + .8
                q.fill(lambda x, y: (x + .5 - hx) ** 2 + (y + .5 - hy) ** 2 <= r * r, lambda x, y: 4 if (x + .5 - hx) * 1 < 0 else 3, int(hx - 5), int(hy - 5), int(hx + 6), int(hy + 6))
            q.flush(c, bn)
        dome(17.8, 16.5, 28, 27, st)
        brim(18.5, 2.4, 27.5, st)
        q = Part(); q.fill(lambda x, y: abs(x + .5 - CX) <= 1.6 and 28 <= y <= 42, lambda x, y: 4 if x < CX else 2); q.flush(c, st)
    elif name in ('straw_hat', 'wide_hat'):
        r = sat(R['thatch'], 1.0, 1.0) if name == 'straw_hat' else cloth('leather')
        dome(13.5, 12, 22, 22, r)
        b = brim(27.5 if name == 'straw_hat' else 26.5, 5.2, 23.5, r)
        if name == 'straw_hat':
            for (x, y) in b.px:
                if (x + y * 2) % 4 == 0 and c.get(x, y) != r[0]: c.set(x, y, r[2])
            for x in range(CX - 13, CX + 13): c.set(x, 19 + int(((x - CX) / 13.0) ** 2 * 2), hexc('#a03848'))
        else:
            for x in range(CX - 13, CX + 13): c.set(x, 19 + int(((x - CX) / 13.0) ** 2 * 2), cloth('brass')[4]); c.set(x, 20 + int(((x - CX) / 13.0) ** 2 * 2), cloth('brass')[2])
    elif name == 'scholar_cap':
        r = cloth('char')
        dome(17.5, 9, 24, 24, r)
        q = Part()
        q.fill(lambda x, y: abs(x + .5 - CX) + abs(y + .5 - 15) * 3.2 <= 22, lambda x, y: 4 if y < 15 else 3); q.flush(c, r)
        for i in range(10): c.set(CX + 12 + i // 3, 15 + i, hexc('#e0b040'))
        c.rect(CX + 14, 25, 2, 4, hexc('#f8dc70'))
    elif name == 'beret':
        r = cloth('wine')
        q = Part()
        q.fill(lambda x, y: ((x + .5 - (CX - 3)) / 19.5) ** 2 + ((y + .5 - 18 - (x - CX) * .12) / 8.5) ** 2 <= 1,
               lambda x, y: 5 if (x < CX - 6 and y < 16) else (4 if x < CX else (3 if x < CX + 9 else 2)))
        q.flush(c, r)
        c.rect(CX - 3, 8, 2, 3, r[1])
    elif name == 'flower_crown':
        for x in range(CX - 16, CX + 16):
            y = int(band_y(x + .5 - CX)) - 1
            c.set(x, y, hexc('#3c7a3a')); c.set(x, y + 1, hexc('#285a2c'))
            if x % 3 == 0: c.set(x, y - 1, hexc('#68a850'))
        cols = [('#f8a8c0', '#d86088'), ('#fff4e0', '#e8c060'), ('#f8d860', '#d89030'), ('#c8a0f0', '#8858c0')]
        for i, dx_ in enumerate((-14, -9, -4, 1, 6, 11, 15)):
            a, b = cols[i % 4]; y = int(band_y(dx_)) - 1
            for (ox, oy) in ((0, -1), (-1, 0), (1, 0), (0, 1)): c.set(CX + dx_ + ox, y + oy, hexc(a))
            c.set(CX + dx_, y, hexc(b))
    elif name == 'bandana':
        r = cloth('crimson')
        q = dome(17.6, 17.0, 32, 26, r)
        for (x, y) in q.px:
            if (x % 5 == 0 and y % 4 == 0) and c.get(x, y) != r[0]: c.set(x, y, hexc('#f0e4d0'))
        for x in range(CX - 15, CX + 15): c.set(x, 26 + (1 if abs(x - CX) > 10 else 0), r[1])
        k = Part(); k.fill(lambda x, y: (x + .5 - (CX + 17)) ** 2 + (y + .5 - 28) ** 2 <= 6, 3); k.flush(c, r)
        for i in range(8): c.set(CX + 18 + i // 3, 30 + i, r[4]); c.set(CX + 20 - i // 4, 30 + i, r[2])
    elif name == 'hood_fur':
        fr = cloth('fur')
        q = Part()
        def hf(x, y):
            dx = abs(x + .5 - CX)
            if y > 58: return False
            outer = ((dx / (22.0 + zig(y, 3, 1.2))) ** 2 + ((y + .5 - 34) / (22.0 + zig(x, 3, 1.4))) ** 2 <= 1) if y <= 36 else dx <= 22.0 + zig(y, 3, 1.2)
            inner = ((dx / 15.5) ** 2 + ((y + .5 - 37) / 16.5) ** 2 <= 1) if y <= 37 else dx <= 15.5 - (y - 37) * .2
            return outer and not inner
        q.fill(hf, lambda x, y: 3 + (1 if hsh(x, y, 1) % 3 == 0 else 0) - (1 if hsh(x, y, 6) % 4 == 0 else 0) + (1 if x < CX - 6 and y < 30 else 0) - (1 if x > CX + 12 else 0))
        q.flush(c, fr)
    return c

# ---------------------------------------------------------------- backdrops
def draw_bg(kind):
    c = C(W, H)
    pal = {'day':   ('#2a2444', '#4a3a66', '#8a5a72', '#d89a70'),
           'love':  ('#3a1e44', '#6a3464', '#b85a80', '#f0a0a0'),
           'cold':  ('#141c30', '#22344e', '#3a5a78', '#7aa0b8'),
           'home':  ('#2a1a1c', '#4a2a22', '#7a4a2a', '#c8884a')}[kind]
    cols = [hexc(p) for p in pal]
    n = Noise(5, 16)
    for y in range(H):
        for x in range(W):
            t = y / (H - 1)
            t = t * .62 + .2 * (1 - math.hypot((x - W / 2) / (W / 2), (y - H * .5) / (H * .6)))
            t += (n.fbm(x / 9.0, y / 9.0) - .5) * .16
            f = max(0.0, min(.999, t)) * 3
            k = int(f); fr = f - k
            if fr > .5 + (((x + y) % 2) * .22 - .11) + ((x * 3 + y * 5) % 4 == 0) * .0: k += 1
            c.set(x, y, cols[min(3, k)])
    r = random.Random(3 if kind != 'love' else 9)
    for i in range(10):
        x = r.randrange(3, W - 3); y = r.randrange(3, 40)
        if kind == 'love':
            col = (255, 190, 200, 200)
            for (ox, oy) in ((-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1), (0, 2)): c.set(x + ox, y + oy, col)
        else:
            c.set(x, y, (255, 240, 210, 130))
    return c

# ---------------------------------------------------------------- build
HAIR_STYLES = ['short', 'long', 'bob', 'bun', 'spiky', 'beard', 'bald_beard', 'braid', 'ponytail', 'curly', 'topknot', 'long_beard', 'viking', 'mohawk']
HATS = gs.HATS

def compose(look, mood='neutral', blink=False, bg='day'):
    """Reference compositor (mirrors Portrait.gd) for previews."""
    c = draw_bg(bg)
    sex = look.get('sex', 'f'); skin = look.get('body', 'human')
    style = look.get('hair', 'short'); col = look.get('hair_color', 'brown')
    helm = OUTFITS.get(look.get('outfit', 'rags'), {}).get('helm')
    hb = hf = None
    if style not in ('', 'none') and not helm:
        hb, hf = draw_hair(style, col)
        c.blit(hb, 0, 0)
    c.blit(draw_face(skin, sex), 0, 0)
    c.blit(draw_outfit(look.get('outfit', 'rags'), sex), 0, 0)
    c.blit(draw_blush(mood == 'love') if (sex == 'f' or mood == 'love') else C(1, 1), 0, 0)
    shape = look.get('eyes', sex + '_soft')
    c.blit(draw_lids(sex) if blink else draw_eyes(shape, look.get('eye_color', 'brown')), 0, 0)
    bc = col if (style != 'hood' and col in HAIRC) else 'brown'
    c.blit(draw_brow(sex, bc), 0, 0)
    c.blit(draw_mouth(sex, 'smile' if mood in ('smile', 'love') else mood, skin), 0, 0)
    if hf: c.blit(hf, 0, 0)
    if skin in ('elf', 'goblin'): c.blit(draw_ears(skin), 0, 0)
    of = draw_outfit_front(look.get('outfit', 'rags'))
    if of: c.blit(of, 0, 0)
    if look.get('hat') and not helm: c.blit(draw_hat(look['hat']), 0, 0)
    return c

def preview(path, looks, scale=4, cols=6):
    rows = (len(looks) + cols - 1) // cols
    S = C(cols * (W + 2) * scale, rows * (H + 2) * scale)
    for i, lk in enumerate(looks):
        p = compose(lk, lk.get('mood', 'neutral'), lk.get('blink', False), lk.get('bg', 'day'))
        ox = (i % cols) * (W + 2) * scale; oy = (i // cols) * (H + 2) * scale
        for y in range(H):
            for x in range(W):
                col = p.p[y * W + x]
                if col: S.rect(ox + x * scale, oy + y * scale, scale, scale, col)
    S.save(path)

def main():
    for skin in SKIN:
        for sex in 'fm': draw_face(skin, sex).save(out(OUTDIR + 'face_%s_%s.png' % (skin, sex)))
    for skin in ('elf', 'goblin'): draw_ears(skin).save(out(OUTDIR + 'ears_%s.png' % skin))
    for shape in EYES:
        for col in IRIS: draw_eyes(shape, col).save(out(OUTDIR + 'eyes_%s_%s.png' % (shape, col)))
    for sex in 'fm':
        draw_lids(sex).save(out(OUTDIR + 'lids_%s.png' % sex))
        for col in HAIRC: draw_brow(sex, col).save(out(OUTDIR + 'brow_%s_%s.png' % (sex, col)))
        for mood in ('neutral', 'smile', 'sad'):
            for skin in ('human', 'goblin'): draw_mouth(sex, mood, skin).save(out(OUTDIR + 'mouth_%s_%s%s.png' % (sex, mood, '' if skin == 'human' else '_goblin')))
    draw_blush(False).save(out(OUTDIR + 'blush.png')); draw_blush(True).save(out(OUTDIR + 'blush_love.png'))
    for st in HAIR_STYLES:
        for col in HAIRC:
            b, f = draw_hair(st, col)
            b.save(out(OUTDIR + 'hairB_%s_%s.png' % (st, col))); f.save(out(OUTDIR + 'hairF_%s_%s.png' % (st, col)))
    for col in HOODC:
        b, f = draw_hair('hood', col)
        b.save(out(OUTDIR + 'hairB_hood_%s.png' % col)); f.save(out(OUTDIR + 'hairF_hood_%s.png' % col))
    b, f = draw_hair('hat', 'purple')
    b.save(out(OUTDIR + 'hairB_hat_purple.png')); f.save(out(OUTDIR + 'hairF_hat_purple.png'))
    for o in OUTFITS:
        for sex in 'fm':
            draw_outfit(o, sex).save(out(OUTDIR + 'outfit_%s_%s.png' % (o, sex)))
            draw_outfit(o, sex, True).save(out(OUTDIR + 'outfit_%s_w_%s.png' % (o, sex)))
        of = draw_outfit_front(o)
        if of: of.save(out(OUTDIR + 'outfitF_%s.png' % o))
    for h in HATS: draw_hat(h).save(out(OUTDIR + 'hat_%s.png' % h))
    for k in ('day', 'love', 'cold', 'home'): draw_bg(k).save(out(OUTDIR + 'bg_%s.png' % k))

if __name__ == '__main__':
    if len(sys.argv) > 2 and sys.argv[1] == 'preview':
        import json
        looks = json.loads(open(sys.argv[3]).read()) if len(sys.argv) > 3 else []
        preview(sys.argv[2], looks)
    else:
        main()

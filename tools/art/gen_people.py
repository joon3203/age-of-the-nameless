"""Layered humanoid sheets, v3 — dark-medieval look, realistic proportions, jointed limbs.
Frame 32x48, feet on y=44. Sheet: 16 cols x 3 rows. rows: 0 down(front), 1 up(back), 2 side(facing right).
cols: 0-1 idle, 2-9 walk (8-frame cycle), 10-12 attack, 13 hurt, 14 dead, 15 sit.
Every layer (body / outfit / hair) is drawn from the same skeleton so they always line up.
Limbs are capsules between joints (hip-knee-ankle, shoulder-elbow-hand); the walk is a real gait:
the swing leg bends at the knee, the body is lowest at heel strike and highest at passing, arms counter-swing.
"""
from pix import *
import math
FW, FH = 32, 48
COLS = 16
FEET = 44

# ---------------------------------------------------------------- palette (muted, low-saturation)
P = {
 'ash':    ramp('#141316', '#1f1d21', '#2e2b30', '#45403f', '#605951', '#7d7466'),
 'umber':  ramp('#140e0c', '#1e1512', '#30211a', '#473023', '#62432e', '#7d5a3c'),
 'moss':   ramp('#0e120e', '#141a14', '#212b1f', '#33402b', '#4a5538', '#646c48'),
 'wine':   ramp('#120a0d', '#1c0f14', '#32161e', '#4c1f27', '#6a2c30', '#8a4038'),
 'slate':  ramp('#0c1016', '#121820', '#1d2632', '#2c3947', '#41505e', '#5c6a74'),
 'bone':   ramp('#24211d', '#3a352e', '#5a5246', '#7d7462', '#a09680', '#c2b89e'),
 'soot':   ramp('#08080a', '#0e0d10', '#18161b', '#242128', '#332f36', '#46414a'),
 'leather':ramp('#110b09', '#1a110e', '#2c1c15', '#43291c', '#5e3a24', '#7b4f30'),
 'hide':   ramp('#15100c', '#241a13', '#3a2a1d', '#55402b', '#715a3c', '#8c7450'),
 'steel':  ramp('#101216', '#1c1f26', '#2f343d', '#4b525c', '#727a83', '#a4abb0'),
 'mail':   ramp('#121418', '#23262c', '#3a3e46', '#585e66', '#80868c', '#a8adb0'),
 'brass':  ramp('#1c1208', '#2e1f0c', '#4a3214', '#6e4c1e', '#957030', '#bf9a4c'),
 'fur':    ramp('#16120f', '#1f1a16', '#3a3028', '#594a3c', '#7a6650', '#9a8468'),
 'royal':  ramp('#0c0a12', '#14101e', '#221a34', '#33264c', '#4a3866', '#634e80'),
 'teal':   ramp('#081010', '#0d1818', '#152626', '#1f3836', '#2c4c48', '#3f625a'),
 'navy':   ramp('#080b12', '#0e1420', '#16203a', '#22304f', '#334566', '#4a5f7e'),
 'blood':  ramp('#100608', '#1e0a0e', '#360f16', '#52161e', '#701f24', '#8e2e2c'),
 'linen':  ramp('#2a2620', '#45403a', '#666052', '#8a826e', '#ada48a', '#cbc3a6'),
 'rope':   ramp('#1e1810', '#30271a', '#4a3c26', '#665436', '#82704a', '#9c8a60'),
}
def _lift(rmp, gain=1.38, sat=1.18):
    """Clothes were painted near-black for the old grade; lift them so cloth reads as cloth in daylight."""
    import colorsys
    o = []
    for (r, g, b, al) in rmp:
        h, l, s_ = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        l = min(.92, l * gain + .02); s_ = min(1.0, s_ * sat)
        r2, g2, b2 = colorsys.hls_to_rgb(h, l, s_)
        o.append((int(r2 * 255), int(g2 * 255), int(b2 * 255), al))
    return o
for _k in list(P): P[_k] = _lift(P[_k])
SKINS = {
 'skin1': ramp('#3a1e1e', '#70403a', '#b47860', '#e8b494', '#f8d4b6', '#ffe8d4'),
 'skin2': ramp('#24120e', '#4a2a20', '#7c4e36', '#b07a52', '#cc9a6c', '#e2b688'),
 'skin3': ramp('#3a2c36', '#6e5a64', '#b09a9c', '#e6d0c6', '#f6e6dc', '#fff6f0'),
 'gob':   ramp('#0c120a', '#1a2414', '#2c3c20', '#435630', '#5e7240', '#7a8c52'),
 'ghoul': ramp('#0e0f0e', '#1f2420', '#38403a', '#566056', '#7a8476', '#9aa290'),
 'drown': ramp('#0a0f14', '#18242c', '#2a3c46', '#3e5662', '#58747c', '#7c9496'),
 'bone':  ramp('#161410', '#2c2820', '#4a4436', '#6e6650', '#948a6e', '#b8ae8e'),
}
UNDEAD_EYES = {'ghoul': hexc('#c8d040'), 'drown': hexc('#80e0d0'), 'bone': hexc('#e04030')}
HAIR = {
 'brown':  ramp('#1c100c', '#2a1812', '#4c2e20', '#72482e', '#9a6a42', '#cc9e6c'),
 'black':  ramp('#08060c', '#0e0c14', '#1c1a2a', '#302e48', '#4c4c6c', '#8088a8'),
 'blond':  ramp('#3e2a10', '#6e4a1c', '#a8762a', '#d8a844', '#f2d06c', '#fff2b4'),
 'red':    ramp('#2a0a08', '#48120e', '#7c2416', '#b44222', '#de6c38', '#fab070'),
 'gray':   ramp('#1e1e24', '#303038', '#52525c', '#787882', '#a2a2aa', '#d2d2d6'),
 'white':  ramp('#44445a', '#6a6a80', '#9c9cb2', '#c6c6d6', '#e6e6f0', '#ffffff'),
 'silver': ramp('#242a3e', '#3a425c', '#647092', '#94a4c4', '#c2d0e6', '#f2f8ff'),
 'purple': ramp('#140a22', '#221036', '#422268', '#683a9a', '#9460c8', '#caa4f0'),
 'leaf_a': ramp('#0a100c', '#121c14', '#1c2c1e', '#28402a', '#38563a', '#4c6c4a'),
}
EYE = hexc('#2a1622')

BODIES = {   # name: (geometry, skin ramp)
 'human': ('human', 'skin1'), 'human2': ('human', 'skin2'), 'elf': ('elf', 'skin3'),
 'dwarf': ('dwarf', 'skin1'), 'goblin': ('goblin', 'gob'),
 'ghoul': ('human', 'ghoul'), 'drowned': ('human', 'drown'), 'wight': ('human', 'bone')}
SUFFIX = {'human': '', 'human2': '_human2', 'elf': '_elf', 'dwarf': '_dwarf', 'goblin': '_goblin', 'ghoul': '_ghoul', 'drowned': '_drowned', 'wight': '_wight'}

#  head centre y / half-width / half-height, shoulder y / half-width, hip half-width,
#  thigh, shin, upper arm, forearm, torso length (shoulder->hip)
GEOM = {
 'human':  dict(hcy=12.5, hrx=4.4, hry=4.9, shw=4.9, hhw=3.0, th=7.0, sh=6.6, ua=5.4, fa=5.0, tl=9.4, neck=0.9),
 'elf':    dict(hcy=10.5, hrx=4.1, hry=4.8, shw=4.4, hhw=2.6, th=7.8, sh=7.0, ua=5.8, fa=5.4, tl=9.8, neck=1.2),
 'dwarf':  dict(hcy=19.0, hrx=4.6, hry=4.8, shw=6.6, hhw=4.4, th=5.0, sh=5.0, ua=5.0, fa=4.5, tl=9.4, neck=0.3),
 'goblin': dict(hcy=22.0, hrx=4.0, hry=3.8, shw=4.2, hhw=3.0, th=5.0, sh=4.5, ua=5.0, fa=4.5, tl=8.0, neck=0.5),
}

# ---------------------------------------------------------------- pose
def pose(col):
    """Pose parameters for a sheet column."""
    p = dict(kind='norm', ph=None, atk=None, breath=0, lean=0)
    if col == 1: p['breath'] = 1
    if 2 <= col <= 9: p['ph'] = (col - 2) / 8.0 * 2 * math.pi
    if 10 <= col <= 12: p['atk'] = col - 10
    if col == 13: p.update(kind='hurt', lean=-1)
    if col == 14: p['kind'] = 'dead'
    if col == 15: p['kind'] = 'sit'
    return p

def leg_side(g, ph):
    """Side-view leg: returns (knee, ankle) offsets from the hip, and toe lift. ph: leg phase."""
    a = 0.46 * math.sin(ph)                                  # thigh angle, + = forward
    swing = max(0.0, math.cos(ph))                           # forward swing -> bent knee
    b = 0.95 * swing ** 1.3 + 0.18 * max(0.0, -math.sin(ph)) * (1 - swing)   # push-off bend
    kx, ky = g['th'] * math.sin(a), g['th'] * math.cos(a)
    s = a - b
    ax, ay = kx + g['sh'] * math.sin(s), ky + g['sh'] * math.cos(s)
    heel = max(0.0, -math.sin(ph)) * 0.6 * (1 - swing)       # heel rises at push-off
    return (kx, ky), (ax, ay), heel

def skel(geo, d, col):
    """All joint positions (frame pixels) for this body/direction/pose."""
    g = GEOM[geo]; p = pose(col); cx = 16.0
    s = dict(p=p, d=d, g=g, geo=geo)
    legs = []
    stance = [0.0, math.pi]                                  # leg phases: near leg, far leg
    if p['ph'] is not None: stance = [p['ph'], p['ph'] + math.pi]
    if p['atk'] is not None: stance = [math.pi / 2 * 0.9, -math.pi / 2 * 0.8]   # lunge
    # hip height is set so the lowest foot is on the ground (gives the gait its rise and fall)
    lows = []
    side_legs = []
    for ph in stance:
        if p['ph'] is None and p['atk'] is None:
            k, a, heel = (0.0, g['th']), (0.0, g['th'] + g['sh']), 0.0
        else:
            k, a, heel = leg_side(g, ph)
        side_legs.append((k, a, heel, ph))
        lows.append(a[1])
    hip_y = FEET - 1 - max(lows)
    if p['kind'] == 'sit': hip_y = FEET - 1 - g['sh'] - 1
    s['hip'] = (cx + (p['lean'] if d == 2 else 0), hip_y)
    sh_y = hip_y - g['tl'] + p['breath'] * 0.0
    s['bob'] = p['breath']
    s['sh_y'] = sh_y + p['breath']
    s['hc'] = (cx + (p['lean'] if d == 2 else 0) + (1 if (d == 2 and p['atk'] is not None and p['atk'] > 0) else 0),
               sh_y - g['neck'] - g['hry'] + 0.5 + p['breath'])
    lean = p['lean']
    if d == 2:
        for i, (k, a, heel, ph) in enumerate(side_legs):
            hx, hy = s['hip']
            if p['kind'] == 'sit':
                k, a = (g['th'] * 0.95, 1.0), (g['th'] * 0.95 + 0.5, 1.0 + g['sh'])
            legs.append(dict(near=i == 0, hip=(hx, hy), knee=(hx + k[0], hy + k[1]), ank=(hx + a[0], hy + a[1]), heel=heel, ph=ph))
    else:
        for i, (k, a, heel, ph) in enumerate(side_legs):
            side_ = -1 if i == 0 else 1
            hx = s['hip'][0] + side_ * (g['hhw'] - 1.0); hy = s['hip'][1]
            if p['kind'] == 'sit':
                legs.append(dict(near=True, hip=(hx, hy), knee=(hx, hy + 2), ank=(hx, hy + 2 + g['sh']), heel=0, ph=0)); continue
            # front view: forward leg reads lower on screen, swing leg lifts
            depth = math.sin(ph) if (p['ph'] is not None or p['atk'] is not None) else 0.0
            lift = 3.4 * max(0.0, math.cos(ph)) ** 0.8 if p['ph'] is not None else 0.0
            ay = FEET - 1 - lift + 1.3 * depth
            if d == 1: ay = FEET - 1 - lift - 1.3 * depth
            ky = hy + (ay - hy) * 0.45 - lift * 0.45
            kx = hx + side_ * 0.35 * lift
            ax_ = hx + side_ * (0.2 - 0.25 * lift)
            legs.append(dict(near=True, hip=(hx, hy), knee=(kx, ky), ank=(ax_, ay), heel=0, ph=ph))
    s['legs'] = legs
    # arms
    arms = []
    shy = s['sh_y'] + 1
    if d == 2:
        bx = s['hip'][0] + lean
        for i, ph in enumerate(stance):
            near = i == 0
            # arm counter-swings with the leg on the same side
            if p['ph'] is not None: sa = -0.55 * math.sin(ph); eb = 0.25 + 0.45 * max(0.0, -math.sin(ph))
            else: sa, eb = 0.05, 0.15
            if p['atk'] is not None and near: sa, eb = [(-2.5, 0.6), (1.45, 0.05), (0.8, 0.35)][p['atk']]
            if p['atk'] is not None and not near: sa, eb = (-0.3, 0.8)
            if p['kind'] == 'sit': sa, eb = (0.5, 0.9)
            sx = bx + (0.5 if near else -0.5)
            ex, ey = sx + g['ua'] * math.sin(sa), shy + g['ua'] * math.cos(sa)
            hx, hy = ex + g['fa'] * math.sin(sa + eb), ey + g['fa'] * math.cos(sa + eb)
            arms.append(dict(near=near, sh=(sx, shy), el=(ex, ey), hand=(hx, hy)))
    else:
        for i, ph in enumerate(stance):
            side_ = -1 if i == 0 else 1
            sx = s['hip'][0] + side_ * (g['shw'] - 0.5)
            # front view: the forward-swinging hand rises a little and comes in
            sw = math.sin(ph + math.pi) if p['ph'] is not None else 0.0
            if d == 1: sw = -sw
            ex = sx + side_ * 0.7; ey = shy + g['ua'] - 0.8 * max(0.0, sw) + 0.4 * max(0.0, -sw)
            hx = sx + side_ * 0.5 - side_ * 1.3 * max(0.0, sw); hy = ey + g['fa'] - 2.6 * max(0.0, sw) + 0.6 * max(0.0, -sw)
            if p['atk'] is not None and side_ == 1:
                hy_off = [-(g['ua'] + 3), g['fa'] - 1, 1][p['atk']]
                ex, ey = sx + 1, shy + (g['ua'] * 0.4 if p['atk'] == 0 else g['ua'] * 0.8)
                hx, hy = sx + (0 if p['atk'] == 0 else -2), shy + hy_off if p['atk'] == 0 else ey + g['fa'] * 0.7
                if p['atk'] == 0: ey = shy - 2
            if p['kind'] == 'sit': hy -= 2; hx -= side_ * 1.5
            arms.append(dict(near=True, sh=(sx, shy), el=(ex, ey), hand=(hx, hy)))
    s['arms'] = arms
    return s

# ---------------------------------------------------------------- raster primitives
LIGHT = (-0.62, -0.78)

def capsule(c, a, b, r, rmp, base=3, flat=False):
    """Filled capsule a->b of radius r, lit from the upper left."""
    (x0, y0), (x1, y1) = a, b
    dx, dy = x1 - x0, y1 - y0; L2 = dx * dx + dy * dy or 1e-6
    for j in range(int(min(y0, y1) - r - 1), int(max(y0, y1) + r + 2)):
        for i in range(int(min(x0, x1) - r - 1), int(max(x0, x1) + r + 2)):
            px, py = i + .5, j + .5
            t = max(0.0, min(1.0, ((px - x0) * dx + (py - y0) * dy) / L2))
            qx, qy = x0 + dx * t, y0 + dy * t
            ox, oy = px - qx, py - qy
            dd = math.hypot(ox, oy)
            if dd > r + .05: continue
            k = base
            if not flat and r >= 1.0:
                l = (ox * LIGHT[0] + oy * LIGHT[1]) / max(r, .01)
                if l > .35: k = base + 1
                elif l < -.45: k = base - 1
            c.set(i, j, rmp[max(0, min(len(rmp) - 1, k))])

def poly(c, pts, rmp, base=3, shade=True):
    """Scanline polygon fill with left-lit / right-shadow columns and darker bottom row."""
    ys = [p[1] for p in pts]
    y0, y1 = int(math.floor(min(ys))), int(math.ceil(max(ys)))
    n = len(pts)
    for j in range(y0, y1 + 1):
        yy = j + .5; xs = []
        for i in range(n):
            ax, ay = pts[i]; bx, by = pts[(i + 1) % n]
            if (ay <= yy < by) or (by <= yy < ay):
                xs.append(ax + (yy - ay) * (bx - ax) / (by - ay))
        xs.sort()
        for k in range(0, len(xs) - 1, 2):
            xa, xb = int(round(xs[k])), int(round(xs[k + 1]))
            for i in range(xa, xb):
                kk = base
                if shade:
                    if i == xa: kk = base + 1
                    elif i >= xb - 1 and xb - xa > 2: kk = base - 1
                    if j >= y1 - 1: kk = min(kk, base - 1)
                c.set(i, j, rmp[max(0, min(len(rmp) - 1, kk))])

def ellipse(c, cx, cy, rx, ry, rmp, base=3, chin=0.0):
    for j in range(int(cy - ry - 1), int(cy + ry + 2)):
        for i in range(int(cx - rx - 1), int(cx + rx + 2)):
            u = (i + .5 - cx) / rx; v = (j + .5 - cy) / ry
            if v > 0: u *= 1 + chin * v          # narrower jaw
            dd = u * u + v * v
            if dd > 1: continue
            l = u * LIGHT[0] + v * LIGHT[1]
            k = base + (1 if l > .35 else 0) - (1 if l < -.42 else 0)
            if dd > .75 and l < 0: k -= 1
            c.set(i, j, rmp[max(0, min(len(rmp) - 1, k))])

def selout(c, strength=.42, line=hexc('#0a080c')):
    """Selective outline: each edge pixel's outer neighbour gets a darkened tone of that pixel."""
    w, h = c.w, c.h; src = c.p[:]
    for y in range(h):
        for x in range(w):
            if src[y * w + x] is not None: continue
            best = None
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h:
                    q = src[yy * w + xx]
                    if q is not None and q[3] > 200:
                        best = q; break
            if best:
                c.p[y * w + x] = (int(best[0] * strength * .5 + line[0] * .5), int(best[1] * strength * .5 + line[1] * .5), int(best[2] * strength * .5 + line[2] * .5), 255)

def tint_hurt(f):
    for i, q in enumerate(f.p):
        if q: f.p[i] = (min(255, int(q[0] * 1.25) + 40), min(255, int(q[1] * 1.05) + 12), min(255, int(q[2] * 1.05) + 12), q[3])

def foot(c, s, leg, rmp, base=3, big=False):
    """Boot / foot at the ankle. Side view points forward (+x), front/back is a small block."""
    ax, ay = leg['ank']
    if s['d'] == 2:
        tl = 3.2 if not big else 3.8
        heel = leg.get('heel', 0)
        capsule(c, (ax - .6, ay - .2), (ax + tl, ay + .3 - heel * 1.5), 1.1, rmp, base)
    else:
        w = 1.4 if not big else 1.7
        capsule(c, (ax - w + .4, ay - .2), (ax + w - .4, ay - .2), 1.15, rmp, base)

# ---------------------------------------------------------------- body (skin) layer
def head(c, s, skin, hurt=False, eye=None):
    EYE = eye or globals()['EYE']
    g = s['g']; cx, cy = s['hc']; d = s['d']
    ellipse(c, cx, cy, g['hrx'], g['hry'], skin, 3, chin=.28)
    # neck
    capsule(c, (s['hip'][0] + (0.3 if d == 2 else 0), s['sh_y'] - g['neck'] - .5), (s['hip'][0], s['sh_y'] + .5), 1.4 if s['geo'] != 'dwarf' else 1.9, skin, 2)
    ey = int(cy + .2)
    if s['geo'] in ('elf', 'goblin'):
        L = 4 if s['geo'] == 'elf' else 3
        for i in range(L):
            if d in (0, 1):
                c.set(int(cx - g['hrx'] - i), ey - 1 - i // 2, skin[3]); c.set(int(cx + g['hrx'] - 1 + i + .5), ey - 1 - i // 2, skin[2])
            else:
                c.set(int(cx - 1 - i), ey - 1 - i // 2, skin[3])
    ey = int(cy + .9)
    blush = (int(skin[4][0] * .55 + 240 * .45), int(skin[4][1] * .7 + 110 * .3), int(skin[4][2] * .7 + 110 * .3), 255)
    soft = s['geo'] not in ('goblin', 'troll') and skin[4][0] > skin[4][2]         # living, warm skin
    if d == 0:
        lx = int(cx - g['hrx'] + 1.4); rx_ = int(cx + g['hrx'] - 1.9)
        if hurt:
            c.hline(lx, ey, 2, EYE); c.hline(rx_ - 1, ey, 2, EYE)
        else:
            for x in (lx, rx_):
                c.set(x, ey - 1, EYE); c.set(x, ey, EYE)
            c.set(lx + 1, ey - 1, skin[5]); c.set(rx_ - 1, ey - 1, skin[5])           # eye whites toward the nose
        if soft:
            c.set(lx, ey + 1, blush); c.set(rx_, ey + 1, blush)
        c.hline(int(cx - 1), ey + 2, 2, skin[2])                                   # mouth
    elif d == 2:
        ex = int(cx + g['hrx'] - 2.4)
        c.set(ex, ey - 1, EYE if not hurt else skin[1]); c.set(ex, ey, EYE if not hurt else skin[1])
        c.set(int(cx + g['hrx']), ey, skin[3])                                     # nose
        if soft: c.set(ex - 1, ey + 1, blush)
        c.set(int(cx + g['hrx'] - 1.4), ey + 2, skin[2])
        c.set(int(cx - 1), ey, skin[2])                                            # ear

def torso_pts(s, top_w=None, bot_w=None, drop=0.0, rise=0.0):
    g = s['g']; hx, hy = s['hip']; sy = s['sh_y']
    tw = g['shw'] if top_w is None else top_w
    bw = g['hhw'] + .6 if bot_w is None else bot_w
    if s['d'] == 2:
        tw = max(2.6, tw * .62); bw = max(2.2, bw * .78)
        lean = 0.6 if s['p']['atk'] else 0
        return [(hx - tw + lean, sy - rise), (hx + tw + .4 + lean, sy - rise), (hx + bw + .3, hy + drop), (hx - bw, hy + drop)]
    return [(hx - tw, sy - rise), (hx + tw, sy - rise), (hx + bw, hy + drop), (hx - bw, hy + drop)]

def limb_r(s, kind):
    base = {'human': 1.45, 'elf': 1.25, 'dwarf': 1.8, 'goblin': 1.35, 'troll': 2.1}[s['geo']]
    return base if kind == 'leg' else base * .82

def draw_body_frame(geo, skin, d, col, eye=None):
    f = C(FW, FH); s = skel(geo, d, col); p = s['p']
    if p['kind'] == 'dead': return lying(skin, None, None)
    order = sorted(range(2), key=lambda i: s['legs'][i]['near'])
    for i in order:
        if s['d'] == 2 and s['legs'][i]['near']: continue
        _leg(f, s, s['legs'][i], skin, skin, 2 if (d == 2 and not s['legs'][i]['near']) else 3)
    for a in s['arms']:
        if d == 2 and not a['near']: _arm(f, s, a, skin, 2)
    poly(f, torso_pts(s), skin, 3)
    for l in s['legs']:
        if d == 2 and l['near']: _leg(f, s, l, skin, skin, 3)
    for a in s['arms']:
        if d != 2 or a['near']: _arm(f, s, a, skin, 3)
    head(f, s, skin, hurt=p['kind'] == 'hurt', eye=eye)
    selout(f)
    if p['kind'] == 'hurt': tint_hurt(f)
    return f

def _leg(f, s, l, rmp, boot, base, r=None, boots=True, big=False):
    r = r or limb_r(s, 'leg')
    capsule(f, l['hip'], l['knee'], r, rmp, base)
    capsule(f, l['knee'], l['ank'], r * .92, rmp, base)
    if boots: foot(f, s, l, boot, base, big)

def _arm(f, s, a, rmp, base, r=None, hand=None):
    r = r or limb_r(s, 'arm')
    capsule(f, a['sh'], a['el'], r, rmp, base)
    capsule(f, a['el'], a['hand'], r * .9, rmp, base)
    if hand is not None:
        capsule(f, a['hand'], a['hand'], r * .95, hand, 3)

def lying(skin, cloth, hair, cloak=None):
    """Fallen pose: on the side, head to the right."""
    f = C(FW, FH); y = 40
    if cloak: poly(f, [(3, y - 3), (22, y - 4), (24, y + 2), (2, y + 2)], cloak, 2)
    if cloth:
        poly(f, [(7, y - 3), (20, y - 3), (20, y + 2), (7, y + 2)], cloth, 3)
        capsule(f, (2, y), (7, y), 1.4, cloth, 2)
    if skin:
        ellipse(f, 24, y - 1, 3.4, 3.4, skin, 3)
        f.set(25, y - 2, EYE)
        if not cloth: capsule(f, (2, y), (20, y), 2.0, skin, 3)
    if hair:
        ellipse(f, 25.5, y - 2.5, 3.2, 2.6, hair, 3)
    selout(f)
    return f

# ---------------------------------------------------------------- outfits
# top/pants/boot are palette names. Flags add pieces. Everything is muted and worn.
OUTFITS = {
 'rags':        dict(top='umber', pants='hide', boot='rope', wraps=True, torn=True, sleeve='short', rope_belt=True, cloak='ash', cloak_len=.55),
 'tunic_green': dict(top='moss', pants='hide', boot='leather', belt='leather', pouch=True, tail=4, hoodcollar='moss'),
 'tunic_blue':  dict(top='slate', pants='ash', boot='leather', belt='leather', pouch=True, tail=4, hoodcollar='slate'),
 'tunic_red':   dict(top='wine', pants='umber', boot='leather', belt='leather', pouch=True, tail=4, hoodcollar='wine'),
 'tunic_gray':  dict(top='ash', pants='umber', boot='leather', belt='leather', tail=3, cloak='umber', cloak_len=.7),
 'leather':     dict(top='leather', pants='hide', boot='soot', belt='soot', studs=True, bracers='soot', straps='soot', tail=3, scabbard='leather', pauldron='leather'),
 'hunter':      dict(top='soot', pants='leather', boot='soot', belt='leather', coat='soot', coat_len=9, straps='leather', bracers='leather', back_sword=True, studs=True, pauldron='hide'),
 'chain':       dict(top='mail', pants='ash', boot='steel', belt='leather', mail=True, surcoat='blood', tail=6, scabbard='leather', coif=True),
 'guard':       dict(top='mail', pants='navy', boot='soot', belt='leather', mail=True, surcoat='navy', tail=6, helm='steel', pauldron='steel', scabbard='leather', cloak='navy', cloak_len=.75),
 'robe_mage':   dict(top='royal', robe=True, boot='soot', sash='brass', trim='brass', wide_sleeves=True, cloak='soot', cloak_len=.9),
 'robe_student':dict(top='slate', robe=True, boot='leather', sash='leather', trim='linen', hoodcollar='slate'),
 'robe_master': dict(top='teal', robe=True, boot='leather', sash='brass', trim='brass', wide_sleeves=True, mantle='soot'),
 'robe_priest': dict(top='bone', robe=True, boot='leather', sash='blood', stole='blood', runes=True, wide_sleeves=True),
 'apron':       dict(top='linen', pants='umber', boot='leather', apron='leather', sleeve='rolled', belt='rope'),
 'smith':       dict(top='ash', pants='soot', boot='soot', apron='hide', sleeve='short', bracers='leather', soot=True),
 'noble':       dict(top='royal', pants='soot', boot='soot', belt='brass', trim='brass', tail=4, cloak='blood', cloak_len=.85, fur='fur', puffs=True),
 'dress_red':   dict(top='wine', dress=True, boot='leather', laces='linen', belt='leather', shawl='umber'),
 'dress_green': dict(top='moss', dress=True, boot='leather', laces='linen', belt='rope'),
 'dress_blue':  dict(top='navy', dress=True, boot='leather', laces='linen', belt='leather', shawl='ash'),
 'outlaw':      dict(top='soot', pants='soot', boot='soot', belt='leather', straps='leather', mask=True, cloak='soot', cloak_len=.8, scabbard='soot', bracers='leather', studs=True),
}

def winterize(o):
    """Winter variant: a heavy fur-trimmed cloak and fur collar over whatever is worn."""
    w = dict(o)
    if not w.get('cloak'): w['cloak'] = 'hide' if w.get('top') not in ('royal', 'wine', 'blood') else 'umber'
    w['cloak_len'] = max(w.get('cloak_len', .8), .85)
    w['fur'] = 'fur'
    w.pop('shawl', None)
    if w.get('sleeve') in ('short', 'rolled'): w['sleeve'] = None
    return w

def _cloak(f, s, o, behind=True):
    """Cloak: behind the body in front/side views, over it in the back view. Sways with the gait."""
    if not o.get('cloak'): return
    ca = P[o['cloak']]; g = s['g']; hx, hy = s['hip']; sy = s['sh_y']
    length = (FEET - sy) * o.get('cloak_len', .8)
    ph = s['p']['ph'] or 0.0
    sway = math.sin(ph * 2) * .7 if s['p']['ph'] is not None else 0.0
    if s['d'] == 2:
        back = -1.2 - (1.6 if s['p']['ph'] is not None else 0.4) + sway * .5
        pts = [(hx - 1.5, sy - .5), (hx + 1.0, sy - .5), (hx - 1 + back * .3, sy + length * .55), (hx + back, sy + length), (hx - 3 + back * 1.6, sy + length - 1)]
        poly(f, pts, ca, 2)
    elif s['d'] == 0:
        w = g['shw'] + 1.4
        poly(f, [(hx - w + .5, sy - .3), (hx + w - .5, sy - .3), (hx + w + 1 + sway, sy + length), (hx - w - 1 + sway, sy + length)], ca, 1, shade=False)
        # draped edges over the shoulders
    else:
        w = g['shw'] + 1.2
        poly(f, [(hx - w + .5, sy - .8), (hx + w - .5, sy - .8), (hx + w + 1.2 + sway, sy + length), (hx - w - 1.2 + sway, sy + length)], ca, 3)
        for k in (-2.5, 0, 2.5):
            f.vline(int(hx + k + sway * .5), int(sy + 3), int(length - 4), ca[2])      # folds
        f.hline(int(hx - w - 1 + sway), int(sy + length - 1), int(2 * w + 2), ca[1])

def _scabbard(f, s, o):
    if not o.get('scabbard') or s['d'] == 1: return
    sc = P[o['scabbard']]; hx, hy = s['hip']
    if s['d'] == 0:
        capsule(f, (hx - 3.2, hy - 1), (hx - 6.0, hy + 7), .8, sc, 2)
        f.set(int(hx - 3), int(hy - 2), P['brass'][4]); f.set(int(hx - 2), int(hy - 2), P['steel'][4])
    else:
        capsule(f, (hx - 1, hy - 1), (hx - 7.5, hy + 5), .8, sc, 2)
        f.set(int(hx), int(hy - 2), P['steel'][4]); f.set(int(hx + 1), int(hy - 2), P['brass'][4])

def _back_sword(f, s, front):
    """Sword over the back: the hilt pokes above the shoulder (front/side), the sheath shows fully from behind."""
    hx = s['hip'][0]; sy = s['sh_y']; lt = P['leather']; st = P['steel']; br = P['brass']
    if s['d'] == 1 and not front:
        capsule(f, (hx - 4, sy - 3), (hx + 4, sy + 10), .9, lt, 3)
        capsule(f, (hx - 5.5, sy - 5.5), (hx - 4, sy - 3), .7, br, 3)
        f.set(int(hx - 6), int(sy - 6), st[4])
    elif s['d'] == 0 and not front:
        capsule(f, (hx + 4.2, sy - 4.5), (hx + 5.4, sy - 6.5), .7, br, 3)
        f.set(int(hx + 5), int(sy - 3.5), st[3])
    elif s['d'] == 2 and not front:
        capsule(f, (hx - 2.5, sy - 5.5), (hx - 1.2, sy - 2.5), .7, br, 3)
        capsule(f, (hx - 1.0, sy - 2.0), (hx - 4.5, sy + 9), .8, lt, 2)

def draw_outfit_frame(name, geo, skin, d, col, winter=False):
    o = OUTFITS[name] if not winter else winterize(OUTFITS[name]); f = C(FW, FH); s = skel(geo, d, col); p = s['p']; g = s['g']
    top = P[o['top']]; boot = P[o['boot']]
    pants = P[o['pants']] if o.get('pants') else None
    if p['kind'] == 'dead': return lying(None, top, None, P[o['cloak']] if o.get('cloak') else None)
    hx, hy = s['hip']; sy = s['sh_y']
    lr = limb_r(s, 'leg') + .35; ar = limb_r(s, 'arm') + .3
    robe = o.get('robe') or o.get('dress')
    if d != 1: _cloak(f, s, o)
    if o.get('back_sword') and d != 1: _back_sword(f, s, False)
    # far limbs (side view)
    for l in s['legs']:
        if d == 2 and not l['near']:
            _leg(f, s, l, pants or top, boot, 2, r=lr, big=True) if not robe else foot(f, s, l, boot, 2, True)
            if o.get('wraps'): capsule(f, l['knee'], l['ank'], lr - .1, P['rope'], 2)
    for a in s['arms']:
        if d == 2 and not a['near']: _sleeve(f, s, a, o, top, ar, 2, skin)
    # legs (front/back), boots
    for l in s['legs']:
        if d == 2 and not l['near']: continue
        if d != 2 or l['near']:
            if not robe:
                _leg(f, s, l, pants or top, boot, 3, r=lr, big=True)
                # boot shaft
                kx, ky = l['knee']; ax, ay = l['ank']
                if not o.get('wraps'):
                    capsule(f, (kx + (ax - kx) * .45, ky + (ay - ky) * .45), (ax, ay), lr + .05, boot, 3)
                    f.set(int(kx + (ax - kx) * .45 - .5), int(ky + (ay - ky) * .45), boot[4])
                else:
                    for t in (.35, .55, .75): f.set(int(kx + (ax - kx) * t), int(ky + (ay - ky) * t), P['rope'][4])
                    capsule(f, (kx + (ax - kx) * .3, ky + (ay - ky) * .3), (ax, ay), lr - .1, P['rope'], 3)
                foot(f, s, l, boot, 3, True)
            else:
                foot(f, s, l, boot, 3, True)
    # robe / dress body down to the shins
    if robe:
        hem = FEET - (2 if o.get('dress') else 1.5)
        ph = p['ph'] or 0.0
        sw = math.sin(ph) * 1.2 if p['ph'] is not None else 0.0
        if d == 2:
            poly(f, [(hx - 2.6, hy - 2), (hx + 2.4, hy - 2), (hx + 4.4 + sw, hem), (hx - 4.4 + sw * .4, hem)], top, 3)
            f.hline(int(hx - 4 + sw * .4), int(hem) - 1, 8, top[1])
        else:
            wv = 1 if (p['ph'] is not None and math.sin(ph) > 0) else 0
            poly(f, [(hx - g['hhw'] - .5, hy - 2), (hx + g['hhw'] + .5, hy - 2), (hx + g['hhw'] + 3 + wv, hem), (hx - g['hhw'] - 3 - (1 - wv), hem)], top, 3)
            for k in (-2, 1):
                f.vline(int(hx + k), int(hy + 1), int(hem - hy - 2), top[2])        # folds
            if o.get('trim'):
                f.hline(int(hx - g['hhw'] - 3), int(hem) - 1, int(2 * g['hhw'] + 7), P[o['trim']][3])
                if d == 0 and o.get('robe'): f.vline(int(hx), int(sy + 1), int(hem - sy - 1), P[o['trim']][3])
    # torso garment
    tail = o.get('tail', 0)
    if o.get('coat'):
        cl = P[o['coat']]
        L = o.get('coat_len', 8)
        ph = p['ph'] or 0.0; sw = math.sin(ph * 2) * .8 if p['ph'] is not None else 0.0
        if d == 2: poly(f, [(hx - 3, sy), (hx + 2.6, sy), (hx + 3.6, hy + L), (hx - 4.2 - 1.2 * (p['ph'] is not None), hy + L - 1)], cl, 3)
        else:
            poly(f, [(hx - g['shw'], sy), (hx + g['shw'], sy), (hx + g['hhw'] + 2.5 + sw, hy + L), (hx - g['hhw'] - 2.5 + sw, hy + L)], cl, 3)
            if d == 0: f.vline(int(hx), int(hy - 2), int(L + 2), cl[1])                    # coat split
    poly(f, torso_pts(s, drop=tail), top, 3)
    if o.get('mail'):
        for j in range(int(sy + 1), int(hy + tail)):
            for i in range(int(hx - g['shw']), int(hx + g['shw'] + 1)):
                q = f.get(i, j)
                if q and (i + j) % 2 == 0 and (i * 3 + j) % 5 != 0: f.set(i, j, top[4] if i < hx else top[3])
    if o.get('surcoat') and d != 1:
        sc = P[o['surcoat']]
        if d == 0:
            poly(f, [(hx - 2.6, sy + .5), (hx + 2.6, sy + .5), (hx + 3, hy + tail), (hx - 3, hy + tail)], sc, 3)
            f.set(int(hx - .5), int(sy + 4), P['brass'][4]); f.set(int(hx + .5), int(sy + 4), P['brass'][3]); f.hline(int(hx - 1), int(sy + 5), 2, P['brass'][2])
        else:
            poly(f, [(hx - 1.2, sy + .5), (hx + 1.8, sy + .5), (hx + 2.2, hy + tail), (hx - 1.6, hy + tail)], sc, 3)
    elif o.get('surcoat') and d == 1:
        sc = P[o['surcoat']]; poly(f, [(hx - 3, sy + .5), (hx + 3, sy + .5), (hx + 3.4, hy + tail), (hx - 3.4, hy + tail)], sc, 3)
    if o.get('laces') and d == 0:
        lc = P[o['laces']]
        for j in range(int(sy + 2), int(hy - 1), 2): f.set(int(hx - 1), j, lc[4]); f.set(int(hx), j + 1, lc[4])
    if o.get('apron') and d != 1:
        ap = P[o['apron']]
        if d == 0: poly(f, [(hx - 3, sy + 2), (hx + 3, sy + 2), (hx + 3.5, hy + 7), (hx - 3.5, hy + 7)], ap, 3)
        else: poly(f, [(hx + .5, sy + 2), (hx + 2.6, sy + 2), (hx + 3.4, hy + 7), (hx + .5, hy + 7)], ap, 3)
    if o.get('stole') and d == 0:
        st = P[o['stole']]
        f.vline(int(hx - 2), int(sy), int(hy - sy + 8), st[3]); f.vline(int(hx + 1), int(sy), int(hy - sy + 8), st[2])
        if o.get('runes'):
            for j in range(int(sy + 3), int(hy + 6), 3): f.set(int(hx - 2), j, P['brass'][4]); f.set(int(hx + 1), j + 1, P['brass'][3])
    if o.get('straps') and d != 1:
        sp = P[o['straps']]
        if d == 0:
            f.line(int(hx - g['shw'] + 1), int(sy), int(hx + g['hhw']), int(hy - 1), sp[2])
            f.line(int(hx - g['shw'] + 2), int(sy), int(hx + g['hhw'] + 1), int(hy - 1), sp[1])
            f.set(int(hx - 1), int(sy + (hy - sy) * .5), P['steel'][4])
        else:
            f.vline(int(hx), int(sy), int(hy - sy), sp[1])
    elif o.get('straps') and d == 1:
        sp = P[o['straps']]; f.line(int(hx + g['shw'] - 1), int(sy), int(hx - g['hhw']), int(hy - 1), sp[1])
    if o.get('studs'):
        for j in range(int(sy + 2), int(hy), 3):
            for i in range(int(hx - g['shw'] + 2), int(hx + g['shw'] - 1), 3):
                if f.get(i, j): f.set(i, j, top[min(len(top) - 1, 5)])
    if o.get('belt') or o.get('rope_belt') or o.get('sash'):
        bl = P[o.get('belt') or o.get('sash') or 'rope'] if not o.get('rope_belt') else P['rope']
        by = hy - 2
        pts = torso_pts(s)
        xl = min(pts[2][0], pts[3][0]); xr = max(pts[2][0], pts[3][0])
        f.hline(int(xl), int(by), int(xr - xl + .5), bl[3]); f.hline(int(xl), int(by + 1), int(xr - xl + .5), bl[2])
        if d == 0 and not o.get('rope_belt') and not o.get('sash'): f.set(int(hx - .5), int(by), P['brass'][4]); f.set(int(hx - .5), int(by + 1), P['brass'][3])
        if o.get('pouch') and d != 1:
            px = hx + (2.5 if d == 0 else -1.5)
            f.rect(int(px), int(by + 1), 2, 3, P['leather'][3]); f.hline(int(px), int(by + 1), 2, P['leather'][4])
        if o.get('sash') and d == 0:
            f.vline(int(hx + 1.5), int(by + 1), 5, bl[3]); f.vline(int(hx + 2.5), int(by + 1), 4, bl[2])
    if o.get('torn'):
        for i in range(int(hx - g['hhw'] - 1), int(hx + g['hhw'] + 2), 2): f.clear_px(i, int(hy + tail - 1))
        f.set(int(hx - 2), int(sy + 4), top[1]); f.set(int(hx + 2), int(sy + 7), top[1]); f.set(int(hx), int(sy + 6), top[0])
    if o.get('soot') and d == 0:
        for (i, j) in ((-2, 3), (1, 5), (-1, 7), (2, 2)): f.set(int(hx + i), int(sy + j), top[1])
    _scabbard(f, s, o)
    # near sleeves, then hands
    for a in s['arms']:
        if d == 2 and not a['near']: continue
        _sleeve(f, s, a, o, top, ar, 3, skin)
    # shoulders
    if o.get('pauldron') and d != 2:
        pd = P[o['pauldron']]
        for sd in (-1, 1):
            ellipse(f, hx + sd * (g['shw'] - .2), sy + 1, 2.2, 1.7, pd, 3)
    elif o.get('pauldron'):
        ellipse(f, hx + .3, sy + 1.2, 2.0, 1.8, P[o['pauldron']], 3)
    if o.get('puffs') and d != 2:
        for sd in (-1, 1): ellipse(f, hx + sd * (g['shw'] - .3), sy + 1, 1.9, 1.6, top, 4)
    if o.get('mantle'):
        mt = P[o['mantle']]
        if d == 2: poly(f, [(hx - 3.2, sy - .8), (hx + 2.8, sy - .8), (hx + 3.4, sy + 4), (hx - 3.8, sy + 4.5)], mt, 3)
        else: poly(f, [(hx - g['shw'] - 1, sy - .8), (hx + g['shw'] + 1, sy - .8), (hx + g['shw'] + 1.6, sy + 4), (hx - g['shw'] - 1.6, sy + 4)], mt, 3)
        if d == 0: f.set(int(hx - .5), int(sy + 1), P['brass'][4])
    if o.get('fur'):
        fr = P[o['fur']]
        w = g['shw'] + .8 if d != 2 else 3
        for i in range(int(hx - w), int(hx + w + 1)):
            f.set(i, int(sy - .5), fr[4 if i % 2 else 3]); f.set(i, int(sy + .5), fr[3 if i % 2 else 2])
    if o.get('shawl') and d != 2:
        sh = P[o['shawl']]
        poly(f, [(hx - g['shw'] - .6, sy - .5), (hx + g['shw'] + .6, sy - .5), (hx + 1, sy + 5), (hx - 1, sy + 5)], sh, 3)
    if o.get('hoodcollar'):
        hc = P[o['hoodcollar']]
        if d == 0:
            capsule(f, (hx - 3, sy - .2), (hx + 3, sy - .2), 1.2, hc, 2)
        elif d == 1:
            poly(f, [(hx - 3.5, sy - 1.5), (hx + 3.5, sy - 1.5), (hx + 2, sy + 4), (hx - 2, sy + 4)], hc, 2)
        else:
            capsule(f, (hx - 2.2, sy - 1), (hx - 1.0, sy + 1.5), 1.6, hc, 2)
    if o.get('coif'):
        cx, cy = s['hc']
        cf = P['mail']
        if d == 0:
            poly(f, [(cx - g['hrx'] - 1, cy - 1), (cx + g['hrx'] + 1, cy - 1), (cx + g['shw'] - 1, sy + 1.5), (cx - g['shw'] + 1, sy + 1.5)], cf, 3)
        else:
            poly(f, [(cx - g['hrx'] - 1, cy - g['hry']), (cx + g['hrx'] + .5, cy - g['hry']), (cx + g['shw'] - 1, sy + 1.5), (cx - g['shw'] + 1, sy + 1.5)], cf, 3)
    if d == 1:
        _cloak(f, s, o, behind=False)
        if o.get('back_sword'): _back_sword(f, s, False)
    if o.get('helm'):
        _helm(f, s, P[o['helm']])
    if o.get('mask') and d != 1:
        cx, cy = s['hc']; bk = P['soot']
        if d == 0: poly(f, [(cx - g['hrx'], cy + 1), (cx + g['hrx'], cy + 1), (cx + g['hrx'] - .8, cy + g['hry'] + .5), (cx - g['hrx'] + .8, cy + g['hry'] + .5)], bk, 3)
        else: poly(f, [(cx - .5, cy + 1), (cx + g['hrx'] + .8, cy + 1), (cx + g['hrx'], cy + g['hry'] + .5), (cx - .5, cy + g['hry'])], bk, 3)
    selout(f)
    if p['kind'] == 'hurt': tint_hurt(f)
    return f

def _sleeve(f, s, a, o, top, ar, base, skin):
    sl = o.get('sleeve')
    if o.get('wide_sleeves'):
        capsule(f, a['sh'], a['el'], ar + .2, top, base)
        capsule(f, a['el'], (a['el'][0] + (a['hand'][0] - a['el'][0]) * .8, a['el'][1] + (a['hand'][1] - a['el'][1]) * .8), ar + .9, top, base)
    elif sl == 'short':
        capsule(f, a['sh'], (a['sh'][0] + (a['el'][0] - a['sh'][0]) * .7, a['sh'][1] + (a['el'][1] - a['sh'][1]) * .7), ar, top, base)
        capsule(f, a['el'], a['hand'], ar - .45, skin, base)
    elif sl == 'rolled':
        capsule(f, a['sh'], a['el'], ar, top, base)
        capsule(f, a['el'], a['el'], ar + .2, top, base + 1)
        capsule(f, a['el'], a['hand'], ar - .45, skin, base)
    else:
        capsule(f, a['sh'], a['el'], ar, top, base)
        capsule(f, a['el'], a['hand'], ar - .1, top, base)
    if o.get('bracers') and sl != 'short':
        br = P[o['bracers']]
        ex, ey = a['el']; hx, hy = a['hand']
        capsule(f, (ex + (hx - ex) * .35, ey + (hy - ey) * .35), (ex + (hx - ex) * .85, ey + (hy - ey) * .85), ar + .05, br, base)
    elif o.get('bracers'):
        br = P[o['bracers']]; ex, ey = a['el']; hx, hy = a['hand']
        capsule(f, (ex + (hx - ex) * .5, ey + (hy - ey) * .5), (ex + (hx - ex) * .85, ey + (hy - ey) * .85), ar - .2, br, base)
    # hand (gloved for armoured/leather outfits)
    gl = P['leather'] if o.get('bracers') or o.get('mail') else skin
    capsule(f, a['hand'], a['hand'], limb_r(s, 'arm') * .95, gl, base)

def _helm(f, s, hm):
    """Nasal helm with a brow band."""
    g = s['g']; cx, cy = s['hc']; d = s['d']
    rx, ry = g['hrx'] + .45, g['hry'] + .35
    for j in range(int(cy - ry - 1), int(cy - .5)):
        for i in range(int(cx - rx - 1), int(cx + rx + 2)):
            u = (i + .5 - cx) / rx; v = (j + .5 - cy) / ry
            if u * u + v * v > 1: continue
            l = u * LIGHT[0] + v * LIGHT[1]
            f.set(i, j, hm[4] if l > .4 else (hm[3] if l > -.3 else hm[2]))
    f.hline(int(cx - rx), int(cy - 1), int(2 * rx + 1), hm[2])
    f.set(int(cx - rx * .5), int(cy - ry + 1), hm[5])
    if d == 0: f.vline(int(cx - .5), int(cy - 1), 3, hm[3])
    elif d == 2: f.vline(int(cx + rx - 1.5), int(cy - 1), 3, hm[3])
    else:
        for j in range(int(cy), int(cy + g['hry'] - .5)): f.hline(int(cx - rx + .5), j, int(2 * rx), hm[2])

# ---------------------------------------------------------------- hair
def _skull(f, s, r, rx_pad=.8, ry_pad=.7, face_cut=True, depth=0.0, base=3):
    """Hair mass over the skull with a face window, quantised with strand texture."""
    g = s['g']; cx, cy = s['hc']; d = s['d']
    rx, ry = g['hrx'] + rx_pad, g['hry'] + ry_pad
    brow = int(cy + .9) - 2.1          # the fringe (and its outline) stops above the eyes
    for j in range(int(cy - ry - 1), int(cy + ry + 2)):
        for i in range(int(cx - rx - 1), int(cx + rx + 2)):
            u = (i + .5 - cx) / rx; v = (j + .5 - cy) / ry
            if u * u + v * v > 1: continue
            if face_cut:
                if d == 0 and j + .5 > brow and abs(i + .5 - cx) < g['hrx'] - .4: continue
                if d == 2 and j + .5 > brow and i + .5 > cx - .8: continue
                if d != 1 and j + .5 > cy + depth: continue
            l = u * LIGHT[0] + v * LIGHT[1]
            k = base + (1 if l > .35 else 0) - (1 if l < -.3 else 0)
            if (i * 3 + j) % 7 == 0 and v > -.2: k -= 1           # a few strands
            if -.62 < v < -.38 and abs(u) < .7 and (i + j) % 4 != 0: k += 1   # sheen across the crown
            f.set(i, j, r[max(0, min(len(r) - 1, k))])

def draw_hair_frame(style, rmp, geo, d, col):
    f = C(FW, FH); s = skel(geo, d, col); p = s['p']; g = s['g']
    r = rmp
    if p['kind'] == 'dead':
        return lying(None, None, r if style not in ('hood', 'wizard_hat') else r)
    cx, cy = s['hc']
    if style in ('short', 'spiky', 'beard'):
        _skull(f, s, r, .6, .6, depth=-1.0)
        if d == 0:
            pass
    if style == 'spiky':      # wild, swept-back mane
        for i in range(-3, 4):
            h = 2 + (i % 2)
            x = int(cx + i - (1 if d == 2 else 0))
            f.vline(x, int(cy - g['hry'] - h + .5), h, r[4 if i < 0 else 3])
        if d == 2: capsule(f, (cx - 3, cy - 1), (cx - 4.5, cy + 3), 1.2, r, 2)
    if style == 'long':
        _skull(f, s, r, .7, .7, depth=-1.0)
        if d == 0:
            for sd in (-1, 1):
                capsule(f, (cx + sd * (g['hrx'] + .2), cy - 1), (cx + sd * (g['hrx'] + .6), cy + g['hry'] + 4), 1.1, r, 3 if sd < 0 else 2)
        elif d == 1:
            poly(f, [(cx - g['hrx'] - .6, cy - 1), (cx + g['hrx'] + .6, cy - 1), (cx + g['hrx'] - .5, cy + g['hry'] + 6), (cx - g['hrx'] + .5, cy + g['hry'] + 6)], r, 3)
            f.vline(int(cx), int(cy + 1), int(g['hry'] + 4), r[1])
        else:
            poly(f, [(cx - g['hrx'] - .6, cy - 1.5), (cx - .3, cy - 1.5), (cx - .8, cy + g['hry'] + 5), (cx - g['hrx'] - .4, cy + g['hry'] + 4)], r, 3)
    if style == 'bob':
        _skull(f, s, r, .8, .7, depth=1.5)
        if d == 1: poly(f, [(cx - g['hrx'] - .8, cy - 1), (cx + g['hrx'] + .8, cy - 1), (cx + g['hrx'] + .5, cy + 3), (cx - g['hrx'] - .5, cy + 3)], r, 3)
    if style == 'bun':
        _skull(f, s, r, .5, .5, depth=-1.0)
        if d == 2: ellipse(f, cx - g['hrx'] - .3, cy - 1.5, 1.8, 1.7, r, 3)
        else: ellipse(f, cx, cy - g['hry'] - .6, 1.9, 1.6, r, 3)
    if style in ('beard', 'bald_beard'):
        if style == 'bald_beard' and d != 1:
            f.hline(int(cx - g['hrx'] + .5), int(cy - .5), 2, r[2]); f.hline(int(cx + g['hrx'] - 2), int(cy - .5), 2, r[2])
        if d == 0:
            poly(f, [(cx - g['hrx'] + .4, cy + 2.6), (cx + g['hrx'] - .4, cy + 2.6), (cx + 1.2, cy + g['hry'] + 2.5), (cx - 1.2, cy + g['hry'] + 2.5)], r, 3)
            f.hline(int(cx - 1), int(cy + 3.6), 2, r[1])                            # mouth line
        elif d == 2:
            poly(f, [(cx - .8, cy + 2.4), (cx + g['hrx'] + .2, cy + 2.8), (cx + g['hrx'] - 1, cy + g['hry'] + 2), (cx - .5, cy + g['hry'] + .5)], r, 3)
        if style == 'bald_beard' and d == 1:
            f.hline(int(cx - g['hrx'] + .5), int(cy), int(2 * g['hrx']), r[2])
    if style == 'hood':
        hr = r
        rx, ry = g['hrx'] + 1.6, g['hry'] + 1.4
        for j in range(int(cy - ry - 1.5), int(cy + ry + 1)):
            for i in range(int(cx - rx - 1), int(cx + rx + 2)):
                u = (i + .5 - cx) / rx; v = (j + .5 - cy + .4) / ry
                if v < 0: u *= 1 + (-v) * .25
                if u * u + v * v > 1: continue
                if d == 0 and j + .5 > cy - 3.2 and abs(i + .5 - cx) < g['hrx'] - .2: continue
                if d == 2 and j + .5 > cy - 3.2 and i + .5 > cx + .3: continue
                l = u * LIGHT[0] + v * LIGHT[1]
                f.set(i, j, hr[4] if l > .45 else (hr[3] if l > -.25 else hr[2]))
        # point of the hood and the shadow inside it
        if d == 1: capsule(f, (cx, cy + ry - 1), (cx, cy + ry + 3), 1.4, hr, 2)
        if d == 0:
            for i in range(int(cx - g['hrx'] + .5), int(cx + g['hrx'] - .3)):
                f.set(i, int(cy - 3), (10, 8, 14, 150))
        if d == 2:
            f.vline(int(cx + .5), int(cy - 3), 2, (10, 8, 14, 150))
        # drape on the shoulders
        sy = s['sh_y']
        poly(f, [(cx - rx, cy + 1), (cx + rx, cy + 1), (cx + g['shw'] + .6, sy + 2), (cx - g['shw'] - .6, sy + 2)], hr, 3)
    if style == 'wizard_hat':
        hr = r; rx = g['hrx'] + 3.4
        capsule(f, (cx - rx, cy - g['hry'] + 1.5), (cx + rx, cy - g['hry'] + 1.5), .9, hr, 2)       # wide brim
        for j in range(9):
            w = max(.6, g['hrx'] + .4 - j * .45)
            off = (j / 8.0) ** 2 * (3 if d != 1 else -3)
            capsule(f, (cx - w + off, cy - g['hry'] + .5 - j), (cx + w + off, cy - g['hry'] + .5 - j), .5, hr, 3 if j < 5 else 4)
        f.hline(int(cx - g['hrx']), int(cy - g['hry'] + .5), int(2 * g['hrx'] + 1), P['brass'][3])
    selout(f)
    if p['kind'] == 'hurt': tint_hurt(f)
    return f

# ---------------------------------------------------------------- sheets
def sheet(fn):
    S = C(FW * COLS, FH * 3)
    for d in range(3):
        for col in range(COLS):
            S.blit(fn(d, col), col * FW, d * FH)
    return S

def main(only=None):
    os.makedirs(out('chars'), exist_ok=True)
    for name, (geo, skin) in BODIES.items():
        if only and only != 'body': break
        sheet(lambda d, c: draw_body_frame(geo, SKINS[skin], d, c, UNDEAD_EYES.get(skin))).save(out('chars/body_%s.png' % name))
    if only in (None, 'outfit'):
        for o in OUTFITS:
            for name, (geo, skin) in BODIES.items():
                if name == 'goblin' and o not in ('rags', 'outlaw', 'leather'): continue
                if name in ('ghoul', 'drowned', 'wight') and o not in ('rags', 'chain'): continue
                sheet(lambda d, c: draw_outfit_frame(o, geo, SKINS[skin], d, c)).save(out('chars/outfit_%s%s.png' % (o, SUFFIX[name])))
                if name not in ('ghoul', 'drowned', 'wight', 'goblin'):
                    sheet(lambda d, c: draw_outfit_frame(o, geo, SKINS[skin], d, c, True)).save(out('chars/outfit_%s_w%s.png' % (o, SUFFIX[name])))
    if only in (None, 'hair'):
        geos = {'human': '', 'elf': '_elf', 'dwarf': '_dwarf', 'goblin': '_goblin'}
        styles = ['short', 'long', 'bob', 'bun', 'spiky', 'beard', 'bald_beard']
        colors = ['brown', 'black', 'blond', 'red', 'gray', 'white', 'silver', 'purple']
        for st in styles:
            for nm in colors:
                for geo, sfx in geos.items():
                    if geo == 'goblin' and st not in ('short', 'spiky'): continue
                    sheet(lambda d, c: draw_hair_frame(st, HAIR[nm], geo, d, c)).save(out('chars/hair_%s_%s%s.png' % (st, nm, sfx)))
        hood = {'purple': P['royal'], 'black': P['soot'], 'brown': P['umber'], 'green': P['moss']}
        for nm, rp in hood.items():
            for geo, sfx in geos.items():
                sheet(lambda d, c: draw_hair_frame('hood', rp, geo, d, c)).save(out('chars/hair_hood_%s%s.png' % (nm, sfx)))
        for geo, sfx in geos.items():
            sheet(lambda d, c: draw_hair_frame('wizard_hat', P['royal'], geo, d, c)).save(out('chars/hair_hat_purple%s.png' % sfx))

if __name__ == '__main__':
    import sys
    main(sys.argv[1] if len(sys.argv) > 1 else None)

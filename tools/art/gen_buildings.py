"""Buildings v2: two-storey facades sized for 48px characters.
Each building is composed from parts (stone plinth, timber-framed floors, roofs with overhang, dormers,
chimneys, windows with sills/shutters/flower boxes, doors with steps, signs, ivy). Writes bld/*.png + META.
"""
from pix import *
import random, math

AO = (24, 14, 34, 120)

# ---------------------------------------------------------------- surfaces
def plaster(c, x, y, w, h, rm, seed=3):
    n = Noise(seed, 16)
    for j in range(h):
        for i in range(w):
            f = n.fbm((x + i) / 4, (y + j) / 4, 3)
            k = 3 if f > .52 else (2 if f > .30 else 2)
            if f > .62: k = 4 if len(rm) > 4 else 3
            c.set(x + i, y + j, rm[k])
    # weathering at the bottom
    for i in range(w):
        for j in range(3):
            if (i * 7 + j * 3) % 5 < 2: c.set(x + i, y + h - 1 - j, rm[1])

def stones(c, x, y, w, h, rm, sh=6, seed=1):
    """Irregular ashlar: rows of varying-width stones, each lit top-left."""
    rnd = random.Random(seed)
    j = 0
    while j < h:
        rh = min(sh + rnd.randint(-1, 1), h - j)
        i = -rnd.randint(0, 6)
        while i < w:
            sw = rnd.randint(7, 13)
            tone = rnd.choice((2, 2, 3, 3, 1))
            for jj in range(rh):
                for ii in range(sw):
                    xx = i + ii
                    if xx < 0 or xx >= w: continue
                    k = tone
                    if jj == 0 or ii == 0: k = min(len(rm) - 1, tone + 1)
                    if jj == rh - 1 or ii == sw - 1: k = 0
                    c.set(x + xx, y + j + jj, rm[k])
            i += sw
        j += rh

def planks(c, x, y, w, h, rm, pw=5, vertical=True):
    for i in range(w):
        col = i // pw; k = 2 + (col % 3 == 1) - (col % 4 == 3)
        for j in range(h):
            q = k
            if i % pw == 0: q = 0
            elif i % pw == 1: q = min(len(rm) - 1, k + 1)
            if (j + col * 7) % 23 == 0: q = max(0, q - 1)    # knots / plank ends
            c.set(x + i, y + j, rm[q])

def beam_h(c, x, y, w, bm, t=3):
    c.rect(x, y, w, t, bm[2]); c.hline(x, y, w, bm[3]); c.hline(x, y + t - 1, w, bm[1])

def beam_v(c, x, y, h, bm, t=3):
    c.rect(x, y, t, h, bm[2]); c.vline(x, y, h, bm[3]); c.vline(x + t - 1, y, h, bm[1])

def brace(c, x0, y0, x1, y1, bm):
    c.line(x0, y0, x1, y1, bm[2]); c.line(x0 + 1, y0, x1 + 1, y1, bm[1])

def timber_floor(c, x, y, w, h, wall, bm, bay=26, pattern='x', seed=1):
    plaster(c, x, y, w, h, wall, seed)
    beam_h(c, x, y, w, bm); beam_h(c, x, y + h - 3, w, bm)
    xs = list(range(x, x + w - 3, bay)) + [x + w - 3]
    for vx in xs: beam_v(c, vx, y, h, bm)
    for a, b in zip(xs, xs[1:]):
        if b - a < 14: continue
        if pattern == 'x':
            brace(c, a + 3, y + 3, b - 1, y + h - 4, bm); brace(c, b - 2, y + 3, a + 2, y + h - 4, bm)
        elif pattern == 'k':
            m = (a + b) // 2
            brace(c, a + 3, y + h // 2, m, y + 3, bm); brace(c, a + 3, y + h // 2, m, y + h - 4, bm)

# ---------------------------------------------------------------- roofs
def roof(c, x, y, w, h, rm, slant=6, kind='shingle', moss=0, seed=1):
    """Front slope seen from the south, lit from above; overhang casts a shadow line."""
    n = Noise(seed + 5, 16); rnd = random.Random(seed)
    for j in range(h):
        t = j / max(1, h - 1)
        ins = int(slant * (1 - t))
        for i in range(ins, w - ins):
            if kind == 'thatch':
                f = n.fbm((x + i) / 2.5, (y + j) / 6, 2)
                k = 4 if t < .15 else (3 if t < .55 else 2)
                if f > .58: k = min(len(rm) - 1, k + 1)
                if f < .32: k = max(1, k - 1)
                if (i * 3 + j) % 7 == 0: k = max(1, k - 1)
            else:
                rowh = 5; row = j // rowh; off = (i + (row % 2) * 4) % 8
                k = 3 if t < .2 else (3 if t < .5 else 2)
                if j % rowh == rowh - 1: k = max(0, k - 2)
                elif j % rowh == rowh - 2: k = max(0, k - 1)
                elif j % rowh == 0 and 1 <= off <= 5: k = min(len(rm) - 1, k + 1)
                if off == 7 and j % rowh < rowh - 1: k = max(0, k - 1)
                if (row * 13 + (i + (row % 2) * 4) // 8) % 11 == 0 and j % rowh < rowh - 1: k = max(1, k - 1)   # odd tile
            c.set(x + i, y + j, rm[k])
            if moss and n.fbm((x + i) / 5, (y + j) / 5, 2) > 1 - moss * .5 and t > .3:
                c.set(x + i, y + j, R['leaf_a'][2 + ((i + j) % 3 == 0)])
        c.set(x + ins, y + j, rm[min(len(rm) - 1, 4)]); c.set(x + w - 1 - ins, y + j, rm[1])
    # ridge cap + eave
    c.hline(x + slant - 1, y - 2, w - 2 * slant + 2, rm[1]); c.hline(x + slant - 1, y - 1, w - 2 * slant + 2, rm[min(len(rm) - 1, 4)])
    c.hline(x - 1, y + h, w + 2, rm[0]); c.hline(x - 1, y + h + 1, w + 2, AO)
    c.hline(x, y + h + 2, w, (24, 14, 34, 70))

def dormer(c, cx, base, w, h, rm, wall, bm, lit=None):
    """Gabled dormer sitting on a roof, with a small window."""
    top = base - h
    for j in range(h):
        half = int((j + 1) / h * w / 2)
        c.hline(cx - half, top + j, half * 2, wall[3])
    beam_v(c, cx - 1, top + 3, h - 3, bm, 2); c.hline(cx - w // 2, base - 1, w, bm[1])
    window(c, cx - 4, base - 12, 8, 9, frame=bm)
    if lit is not None: lit.append([cx, base - 8])
    for j in range(h + 3):
        half = int((j + 1) / (h + 3) * (w / 2 + 4))
        for t in range(3):
            c.set(cx - half - t, top + j - 2, rm[min(len(rm) - 1, 4 - t)]); c.set(cx + half - 1 + t, top + j - 2, rm[max(0, 2 - t)])

def chimney(c, x, y, h, rm=None, w=10):
    rm = rm or R['cobble']
    stones(c, x, y, w, h, rm, sh=4, seed=x)
    c.rect(x - 1, y - 3, w + 2, 3, rm[4]); c.hline(x - 1, y - 1, w + 2, rm[1]); c.rect(x + 2, y - 4, w - 4, 1, R['black'][1])
    c.vline(x + w - 1, y, h, rm[0])

# ---------------------------------------------------------------- openings
GLASS = [hexc('#12181e'), hexc('#1e2a32'), hexc('#3a4e56'), hexc('#6e8486')]

def window(c, x, y, w=12, h=16, frame=None, arch=False, shutter=None, box=False, curtain=None, sill=True):
    frame = frame or R['wood']
    c.rect(x - 2, y - 2, w + 4, h + 4, frame[1]); c.rect(x - 1, y - 1, w + 2, h + 2, frame[2])
    c.hline(x - 2, y - 2, w + 4, frame[3])
    for j in range(h):
        for i in range(w):
            k = 0 if j < 2 else 1
            if (i + j) % 9 < 2 and i + j < h: k = 3
            elif (i + j) % 9 < 4 and i + j < h + 4: k = 2
            c.set(x + i, y + j, GLASS[k])
    if curtain:
        cr = R[curtain]
        for j in range(h):
            c.set(x, y + j, cr[3]); c.set(x + w - 1, y + j, cr[2])
            if j < h // 2: c.set(x + 1, y + j, cr[2]); c.set(x + w - 2, y + j, cr[1])
    c.vline(x + w // 2, y, h, frame[3]); c.hline(x, y + h // 2, w, frame[3])
    if arch:
        r = w / 2
        for j in range(int(r) + 1):
            for i in range(w):
                if ((i + .5 - r) / r) ** 2 + ((r - j) / r) ** 2 > 1: c.set(x + i, y + j, frame[2])
    if sill:
        c.rect(x - 3, y + h + 1, w + 6, 2, frame[3]); c.hline(x - 3, y + h + 2, w + 6, frame[0]); c.hline(x - 2, y + h + 3, w + 4, AO)
    if shutter:
        sh = R[shutter]
        for sx in (x - 7, x + w + 2):
            planks(c, sx, y - 1, 5, h + 2, sh, pw=5)
            c.hline(sx, y + 2, 5, sh[3]); c.hline(sx, y + h - 3, 5, sh[3]); c.vline(sx + 4 if sx < x else sx, y - 1, h + 2, sh[0])
    if box:
        c.rect(x - 3, y + h + 3, w + 6, 4, R['wood'][2]); c.hline(x - 3, y + h + 3, w + 6, R['wood'][3]); c.hline(x - 3, y + h + 6, w + 6, R['wood'][0])
        rnd = random.Random(x * 31 + y)
        for i in range(-2, w + 3):
            c.set(x + i, y + h + 2, R['leaf_a'][3 + (i % 2)])
            if rnd.random() < .45:
                col = rnd.choice((R['pink'][4], R['red'][4], R['gold'][4], R['white'][4], R['purple'][4]))
                c.set(x + i, y + h + 1, col)

def door(c, x, y, w=22, h=34, rm=None, frame=None, arch=True, double=False):
    rm = rm or R['wood']; frame = frame or R['stone']
    c.rect(x - 3, y - 3, w + 6, h + 3, frame[2]); c.vline(x - 3, y - 3, h + 3, frame[4] if len(frame) > 4 else frame[3]); c.vline(x + w + 2, y - 3, h + 3, frame[0])
    c.rect(x, y, w, h, rm[2])
    planks(c, x, y, w, h, rm, pw=4)
    if double: c.vline(x + w // 2, y, h, rm[0])
    for hy in (y + 5, y + h - 8):
        c.hline(x, hy, w, R['iron'][1]); c.hline(x, hy + 1, w // 3, R['iron'][2]); c.hline(x + w - w // 3, hy + 1, w // 3, R['iron'][2])
    if arch:
        r = (w + 6) / 2
        for j in range(int(r)):
            for i in range(w + 6):
                if ((i + .5 - r) / r) ** 2 + ((r - j) / r) ** 2 > 1: c.set(x - 3 + i, y - 3 + j, None)
        for i in range(w + 6):
            for j in range(int(r)):
                if ((i + .5 - r) / r) ** 2 + ((r - j) / r) ** 2 <= 1:
                    # stone voussoir ring
                    if ((i + .5 - r) / (r - 3)) ** 2 + ((r - j) / (r - 3)) ** 2 > 1:
                        c.set(x - 3 + i, y - 3 + j, frame[3] if (i // 3) % 2 else frame[2])
                    break
    c.set(x + w - 4, y + h // 2, R['gold'][4]); c.set(x + w - 4, y + h // 2 + 1, R['gold'][2])
    # step
    c.rect(x - 5, y + h, w + 10, 3, R['cobble'][3]); c.hline(x - 5, y + h, w + 10, R['cobble'][4]); c.hline(x - 5, y + h + 2, w + 10, R['cobble'][1])

def lantern(c, x, y, L=None):
    c.hline(x - 4, y, 5, R['iron'][1]); c.vline(x, y, 3, R['iron'][1])
    c.rect(x - 2, y + 3, 5, 6, R['iron'][1]); c.rect(x - 1, y + 4, 3, 4, R['gold'][4]); c.set(x, y + 5, R['white'][4])
    if L is not None: L.append([x, y + 6])

def hanging_sign(c, x, y, kind, w=20, h=16):
    c.hline(x - 4, y - 4, w + 4, R['iron'][2]); c.set(x - 4, y - 3, R['iron'][1])
    c.vline(x + 2, y - 4, 4, R['iron'][1]); c.vline(x + w - 3, y - 4, 4, R['iron'][1])
    c.rect(x, y, w, h, R['wood'][1]); c.rect(x + 1, y + 1, w - 2, h - 2, R['wood'][3]); c.hline(x + 1, y + 1, w - 2, R['wood'][4])
    mx, my = x + w // 2, y + h // 2
    if kind == 'bed':
        c.rect(mx - 5, my - 1, 10, 4, R['white'][3]); c.rect(mx - 5, my - 2, 3, 3, R['red'][3]); c.vline(mx - 6, my - 4, 8, R['wood'][0])
    elif kind == 'mug':
        c.rect(mx - 3, my - 3, 6, 7, R['gold'][3]); c.hline(mx - 3, my - 4, 6, R['white'][4]); c.vline(mx + 3, my - 1, 3, R['gold'][2])
    elif kind == 'potion':
        c.rect(mx - 1, my - 5, 2, 3, R['white'][3]); lit_disc(c, mx - .5, my + 1, 3.5, R['red'])
    elif kind == 'sword':
        c.line(mx - 5, my + 5, mx + 5, my - 5, R['iron'][4]); c.line(mx - 4, my + 1, mx, my + 5, R['gold'][3])
    elif kind == 'book':
        c.rect(mx - 6, my - 4, 6, 8, R['white'][3]); c.rect(mx, my - 4, 6, 8, R['white'][4]); c.vline(mx, my - 4, 8, R['red'][2])
    elif kind == 'star':
        for d in range(-5, 6): c.set(mx + d, my, R['magic'][4]); c.set(mx, my + d, R['magic'][4])
        for d in (-2, 2): c.set(mx + d, my + d, R['magic'][3]); c.set(mx + d, my - d, R['magic'][3])
    elif kind == 'antler':
        c.line(mx, my + 4, mx - 5, my - 3, R['white'][3]); c.line(mx, my + 4, mx + 5, my - 3, R['white'][3]); c.set(mx - 3, my - 4, R['white'][3]); c.set(mx + 3, my - 4, R['white'][3])
    elif kind == 'coin':
        lit_disc(c, mx - .5, my, 4.5, R['gold'])
    elif kind == 'scale':
        c.vline(mx, my - 5, 9, R['gold'][3]); c.hline(mx - 5, my - 3, 11, R['gold'][3]); c.rect(mx - 6, my, 4, 2, R['gold'][2]); c.rect(mx + 3, my, 4, 2, R['gold'][2])

def lit_disc(c, cx, cy, r, rm):
    c.shaded_disc(cx, cy, r, rm, lo=1, hi=min(4, len(rm) - 1))

def ivy(c, x, y, h, seed=1):
    rnd = random.Random(seed)
    for j in range(h):
        for i in range(-3, 4):
            if rnd.random() < .5 - abs(i) * .1 - j / h * .2:
                c.set(x + i, y + h - j, R['leaf_a'][2 + rnd.randint(0, 2)])

def drop_shadow(c, x, y, w):
    for j in range(4):
        c.hline(x + j, y + j, w, (20, 12, 30, 90 - j * 20))

# ---------------------------------------------------------------- composer
def facade(name, w, floors, roof_h, roof_col, wall='plaster', beam='dwood', base='cobble', door_at=.5, door_kw=None,
           windows=None, roof_kind='shingle', dormers=(), chimneys=(), sign=None, extras=None, moss=0, seed=1, bay=26, pattern='x',
           base_h=40, pad_top=10):
    """floors: list of ('stone'|'timber'|'plank'|'plaster', height) from the ground up."""
    H = pad_top + roof_h + sum(h for _, h in floors) + 6
    c = C(w + 16, H); x = 8; L = []
    ry = pad_top; wy = ry + roof_h
    smoke = []
    for cxp, ch in chimneys:
        chimney(c, x + cxp, ry - 6, ch + 8); smoke.append([x + cxp + 5, ry - 10])
    # floors are drawn top-down
    fy = wy; spans = []
    for kind, fh in reversed(floors):
        spans.append((kind, fy, fh)); fy += fh
    ground_y = fy
    wr = R[wall] if isinstance(wall, str) else wall; bm = R[beam]
    for idx, (kind, y0, fh) in enumerate(spans):
        if kind == 'timber': timber_floor(c, x, y0, w, fh, wr, bm, bay=bay, pattern=pattern, seed=seed + idx)
        elif kind == 'plaster': plaster(c, x, y0, w, fh, wr, seed + idx); beam_h(c, x, y0, w, bm)
        elif kind == 'stone': stones(c, x, y0, w, fh, R[base], seed=seed + idx)
        elif kind == 'plank': planks(c, x, y0, w, fh, R['wood']); beam_h(c, x, y0, w, bm)
        elif kind == 'brick': stones(c, x, y0, w, fh, R['red'], sh=4, seed=seed + idx)
        # jetty: upper floors overhang slightly -> shadow line on the floor below
        if idx < len(spans) - 1: c.hline(x, y0 + fh, w, AO)
    # corner posts / quoins
    for kind, y0, fh in spans:
        if kind in ('stone', 'brick'):
            for qy in range(y0, y0 + fh, 6):
                c.rect(x, qy, 4, 3, R[base][3]); c.rect(x + w - 4, qy + 3, 4, 3, R[base][2])
    roof(c, x - 6, ry, w + 12, roof_h, R[roof_col], slant=max(4, roof_h // 6), kind=roof_kind, moss=moss, seed=seed)
    for dx_rel, dw in dormers:
        dormer(c, x + int(w * dx_rel), ry + roof_h - 4, dw, 18, R[roof_col], wr, bm, L)
    # windows: list of (floor_index_from_ground, x_rel, kwargs)
    for fi, xr, kw in (windows or []):
        kind, y0, fh = spans[len(spans) - 1 - fi]
        ww = kw.get('w', 12); wh = kw.get('h', 16)
        wx = x + int(w * xr) - ww // 2; wyy = y0 + (fh - wh) // 2 - (2 if fi == 0 else 0)
        kw2 = {k: v for k, v in kw.items() if k not in ('w', 'h', 'nolight')}
        window(c, wx, wyy, ww, wh, **kw2)
        if not kw.get('nolight'): L.append([wx + ww // 2, wyy + wh // 2])
    dk = dict(w=22, h=34); dk.update(door_kw or {})
    dw, dh = dk.pop('w'), dk.pop('h')
    dx = x + int(w * door_at) - dw // 2
    door(c, dx, ground_y - dh - 3, dw, dh, **dk)
    if sign: hanging_sign(c, dx + dw + 6, ground_y - dh - 2, sign)
    if extras: extras(c, x, ry, wy, ground_y, w, dx, dw, L)
    drop_shadow(c, x - 2, ground_y - 1, w + 4)
    c.outline()
    c.save(out('bld/%s.png' % name))
    META['buildings'][name] = {'w': c.w, 'h': c.h, 'door_x': dx + dw // 2, 'base_h': base_h, 'lights': L, 'smoke': smoke}
    return c

META = None   # injected by gen_world

# ---------------------------------------------------------------- the town's buildings
W1 = lambda xr, **k: (1, xr, k)
W0 = lambda xr, **k: (0, xr, k)

def all_buildings(meta):
    global META
    META = meta
    # houses: 8 row-house variants + the player's / buyable house
    hv = [
        ('house1', 104, 'red', 'plaster', 'dwood', 'x', 'pink'),
        ('house2', 96, 'teal', 'plaster', 'wood', 'k', 'blue'),
        ('house3', 112, 'thatch', 'plaster', 'dwood', 'x', None),
        ('house4', 92, 'stone', 'plaster', 'dwood', 'k', 'green'),
        ('house5', 108, 'red', 'thatch', 'wood', 'x', 'red'),
        ('house6', 100, 'blue', 'plaster', 'dwood', 'x', 'thatch'),
        ('house7', 96, 'green', 'thatch', 'dwood', 'k', 'pink'),
        ('house8', 116, 'orange', 'plaster', 'dwood', 'x', 'blue'),
    ]
    for i, (nm, w, rc, wall, bm, pat, sh) in enumerate(hv):
        kind = 'thatch' if rc == 'thatch' else 'shingle'
        rcol = 'thatch' if rc == 'thatch' else rc
        facade(nm, w, [('stone', 38), ('timber', 36)], 46 + (i % 3) * 4, rcol, wall=wall, beam=bm, pattern=pat, roof_kind=kind,
               door_at=.3 + (i % 3) * .2,
               windows=[W1(.22, shutter=sh, box=i % 2 == 0), W1(.75, shutter=sh, box=i % 2 == 1), W0(.75 if i % 3 != 2 else .25, w=14, h=14, box=True)],
               dormers=[(.5, 22)] if i % 2 == 0 else [], chimneys=[(int(w * .72), 20)], moss=.3 if i % 3 == 1 else 0, seed=11 + i, bay=24 + i % 3 * 4)
    facade('house_player', 100, [('stone', 38), ('timber', 34)], 44, 'thatch', wall='plaster', beam='wood', roof_kind='thatch', door_at=.5,
           windows=[W1(.25, shutter='green', box=True), W1(.75, shutter='green', box=True), W0(.2, w=12, h=14), W0(.8, w=12, h=14)],
           chimneys=[(72, 18)], seed=40)
    facade('farmhouse', 120, [('plank', 36), ('timber', 30)], 48, 'thatch', wall='plaster', beam='wood', roof_kind='thatch', door_at=.35,
           windows=[W1(.3), W1(.72), W0(.72, w=14, h=14, shutter='red')], chimneys=[(90, 16)], moss=.5, seed=41)

    def inn_x(c, x, ry, wy, gy, w, dx, dw, L):
        lantern(c, dx - 8, gy - 44, L); lantern(c, dx + dw + 8, gy - 44, L)
        # balcony on the upper floor
        by = wy + 70
        c.rect(x + 14, by, w - 28, 3, R['wood'][2]); c.hline(x + 14, by, w - 28, R['wood'][4])
        for i in range(x + 15, x + w - 14, 4): c.vline(i, by - 8, 8, R['wood'][3])
        c.hline(x + 14, by - 9, w - 28, R['wood'][3])
    facade('inn', 176, [('stone', 42), ('timber', 38), ('timber', 34)], 54, 'red', beam='dwood', door_at=.5,
           door_kw=dict(w=28, h=36, rm=R['red'], double=True),
           windows=[W2 for W2 in [(2, .14, {}), (2, .38, {}), (2, .62, {}), (2, .86, {}),
                                  (1, .14, dict(box=True)), (1, .3, dict(box=True)), (1, .7, dict(box=True)), (1, .86, dict(box=True)),
                                  (0, .15, dict(w=16, h=16)), (0, .85, dict(w=16, h=16))]],
           dormers=[(.3, 22), (.7, 22)], chimneys=[(24, 22), (140, 22)], sign='mug', extras=inn_x, seed=50)

    def shop_x(c, x, ry, wy, gy, w, dx, dw, L):
        ay = gy - 48
        for i in range(w - 4):
            col = R['red'][3] if (i // 8) % 2 == 0 else R['white'][4]
            for j in range(9):
                if j == 8 and i % 8 in (0, 7): continue
                c.set(x + 2 + i, ay + j, col if j < 7 else darken(col, .75))
        for i in range(w - 4): c.set(x + 2 + i, ay + 9, AO)
        for gx in (x + 12, x + w - 34):    # goods in the display windows
            c.rect(gx + 3, gy - 22, 4, 4, R['gold'][3]); c.rect(gx + 9, gy - 23, 3, 5, R['red'][3]); c.rect(gx + 14, gy - 22, 4, 4, R['blue'][3])
    facade('shop', 128, [('stone', 42), ('timber', 36)], 46, 'teal', door_at=.5,
           windows=[W1(.22, box=True), W1(.78, box=True), W0(.2, w=24, h=16, nolight=False), W0(.8, w=24, h=16)],
           chimneys=[(100, 18)], sign='potion', extras=shop_x, seed=51)

    def smith_x(c, x, ry, wy, gy, w, dx, dw, L):
        fx = x + 8; fw = 48
        c.rect(fx, gy - 34, fw, 34, R['black'][0]); beam_h(c, fx - 3, gy - 37, fw + 6, R['dwood']); beam_v(c, fx - 3, gy - 37, 37, R['dwood']); beam_v(c, fx + fw, gy - 37, 37, R['dwood'])
        stones(c, fx + 12, gy - 18, 22, 18, R['stone'], sh=4, seed=9)
        c.rect(fx + 16, gy - 14, 14, 8, R['fire'][1]); c.rect(fx + 18, gy - 12, 10, 5, R['fire'][3]); c.rect(fx + 21, gy - 11, 4, 3, R['fire'][4])
        L.append([fx + 23, gy - 10])
        c.rect(fx + 38, gy - 10, 8, 4, R['iron'][2]); c.rect(fx + 40, gy - 6, 4, 6, R['iron'][1])   # anvil
    facade('smithy', 136, [('stone', 44), ('plank', 30)], 42, 'stone', base='stone', door_at=.78, chimneys=[(20, 34)],
           windows=[W1(.25), W1(.7)], sign='sword', extras=smith_x, seed=52)

    def guild_x(c, x, ry, wy, gy, w, dx, dw, L):
        gx = x + w // 2; gy2 = ry + 30
        c.line(gx, gy2 + 4, gx - 10, gy2 - 6, R['white'][3]); c.line(gx, gy2 + 4, gx + 10, gy2 - 6, R['white'][3])
        c.line(gx - 6, gy2 - 1, gx - 9, gy2, R['white'][2]); c.line(gx + 6, gy2 - 1, gx + 9, gy2, R['white'][2]); c.rect(gx - 2, gy2 + 3, 4, 6, R['wood'][4])
        for bx in (x + 10, x + w - 22):
            c.hline(bx - 1, wy + 40, 14, R['wood'][3])
            for j in range(22):
                ins = max(0, j - 16)
                c.hline(bx + ins, wy + 41 + j, 12 - 2 * ins, R['green'][2] if j % 6 else R['green'][3])
            c.rect(bx + 5, wy + 47, 3, 6, R['gold'][3])
        lantern(c, dx - 8, gy - 44, L); lantern(c, dx + dw + 8, gy - 44, L)
    facade('guild', 152, [('stone', 42), ('plank', 40)], 50, 'green', beam='dwood', door_at=.5, door_kw=dict(w=26, h=36, rm=R['dwood'], double=True),
           windows=[W1(.2, w=14), W1(.8, w=14), W0(.25, w=14, h=14), W0(.75, w=14, h=14)], chimneys=[(30, 20)], sign='antler', extras=guild_x, seed=53)

    def lib_x(c, x, ry, wy, gy, w, dx, dw, L):
        for bx in (x + 6, x + w - 10): ivy(c, bx, gy - 60, 58, seed=bx)
    facade('library', 132, [('stone', 46), ('stone', 40)], 44, 'stone', base='cobble', door_at=.5, door_kw=dict(w=24, h=36),
           windows=[W1(.22, w=14, h=22, arch=True, frame=R['stone']), W1(.5, w=14, h=22, arch=True, frame=R['stone']), W1(.78, w=14, h=22, arch=True, frame=R['stone']),
                    W0(.2, w=14, h=20, arch=True, frame=R['stone']), W0(.8, w=14, h=20, arch=True, frame=R['stone'])], sign='book', extras=lib_x, seed=54)

    def hall_x(c, x, ry, wy, gy, w, dx, dw, L):
        tx = x + w // 2 - 18
        stones(c, tx, ry - 34, 36, 40, R['cobble'], seed=77)
        for i in range(0, 36, 8): c.rect(tx + i, ry - 40, 5, 6, R['cobble'][3])
        window(c, tx + 12, ry - 26, 12, 16, arch=True, frame=R['stone']); L.append([tx + 18, ry - 18])
        for bx in (dx - 20, dx + dw + 8):
            c.hline(bx - 1, wy + 44, 14, R['wood'][3])
            for j in range(30):
                ins = max(0, j - 24)
                c.hline(bx + ins, wy + 45 + j, 12 - 2 * ins, R['red'][2] if j % 7 else R['red'][3])
            c.rect(bx + 5, wy + 52, 3, 6, R['gold'][3])
    facade('townhall', 200, [('stone', 48), ('stone', 42)], 48, 'red', door_at=.5, door_kw=dict(w=28, h=38, rm=R['red'], double=True),
           windows=[(1, xr, dict(w=14, h=22, arch=True, frame=R['stone'])) for xr in (.1, .26, .74, .9)] +
                   [(0, xr, dict(w=14, h=20, arch=True, frame=R['stone'])) for xr in (.12, .3, .7, .88)],
           extras=hall_x, sign='scale', pad_top=48, seed=55)

    facade('jail', 112, [('stone', 44)], 34, 'stone', base='stone', door_at=.5, door_kw=dict(w=22, h=34, rm=R['iron'], arch=False),
           windows=[W0(.18, w=10, h=10, nolight=True), W0(.82, w=10, h=10, nolight=True)],
           extras=lambda c, x, ry, wy, gy, w, dx, dw, L: [c.vline(x + int(w * xr) - 5 + i, gy - 30, 12, R['iron'][3]) for xr in (.18, .82) for i in range(0, 10, 3)], seed=56)

    def uni_x(c, x, ry, wy, gy, w, dx, dw, L):
        tx = x + w // 2 - 22; tw = 44
        stones(c, tx, 6, tw, ry + 10, R['plaster'], seed=88); c.vline(tx, 6, ry + 10, R['plaster'][4]); c.vline(tx + tw - 1, 6, ry + 10, R['plaster'][0])
        roof(c, tx - 4, -10 + 16, tw + 8, 14, R['blue'], slant=14)
        lit_disc(c, tx + tw / 2, 26, 9, R['white']); c.disc(tx + tw / 2, 26, 10, R['gold'][2]); lit_disc(c, tx + tw / 2, 26, 8.5, R['white'])
        c.vline(int(tx + tw / 2), 20, 6, R['black'][0]); c.hline(int(tx + tw / 2), 26, 5, R['black'][0])
        window(c, tx + 15, 42, 14, 18, arch=True, frame=R['stone']); L.append([tx + 22, 50])
        # portico columns
        px = dx - 34; pw = dw + 68
        for i in range(5):
            cx = px + 4 + i * (pw - 12) // 4
            c.rect(cx, gy - 52, 8, 50, R['white'][3]); c.vline(cx, gy - 52, 50, R['white'][4]); c.vline(cx + 7, gy - 52, 50, R['white'][1])
            c.rect(cx - 1, gy - 54, 10, 3, R['white'][4]); c.rect(cx - 1, gy - 4, 10, 3, R['white'][2])
        for j in range(12):
            half = int((j + 1) / 12 * (pw / 2 + 4))
            c.hline(px + pw // 2 - half, gy - 68 + j, half * 2, R['white'][3 if j < 10 else 1])
        lit_disc(c, px + pw / 2, gy - 61, 3, R['gold'])
    facade('university', 256, [('stone', 54), ('stone', 44)], 50, 'blue', base='plaster', door_at=.5, door_kw=dict(w=28, h=40, rm=R['blue'], frame=R['white'], double=True),
           windows=[(1, xr, dict(w=14, h=24, arch=True, frame=R['stone'])) for xr in (.08, .2, .8, .92)] +
                   [(0, xr, dict(w=14, h=22, arch=True, frame=R['stone'])) for xr in (.08, .2, .8, .92)],
           extras=uni_x, pad_top=70, seed=57)

    def mage_x(c, x, ry, wy, gy, w, dx, dw, L):
        tx = x + w - 56; tw = 52; ty = 34
        for i in range(tw):
            u = (i + .5) / tw * 2 - 1; l = (1 - u * u) ** .5 * .8 - u * .35
            k = max(0, min(4, int(l * 5)))
            for j in range(ty, gy):
                row = j // 5; off = (i + row * 5) % 10
                q = k
                if j % 5 == 4 or off == 9: q = max(0, k - 1)
                c.set(tx + i, j, R['stone'][q])
        ch = ty + 4
        for j in range(ch):
            half = int((j + 1) / ch * (tw / 2 + 7))
            for i in range(-half, half + 1):
                u = i / max(1, half); l = (1 - u * u) ** .5 * .8 - u * .35
                k = max(0, min(5, int(l * 5)))
                if j % 4 == 3: k = max(0, k - 1)
                c.set(tx + tw // 2 + i, j, R['purple'][k])
        c.hline(tx - 7, ch, tw + 14, R['purple'][0]); c.vline(tx + tw // 2, 0, 4, R['gold'][4])
        for wy2 in (50, 84):
            cx = tx + tw // 2 - 4
            c.rect(cx - 2, wy2 - 2, 12, 20, R['stone'][0]); c.rect(cx, wy2, 8, 16, R['magic'][3]); c.vline(cx + 4, wy2, 16, R['magic'][1]); c.hline(cx, wy2 + 8, 8, R['magic'][1])
            L.append([cx + 4, wy2 + 8, 'magic'])
    facade('mage_school', 196, [('stone', 46), ('stone', 38)], 44, 'purple', base='purple', door_at=.32, door_kw=dict(w=24, h=36, rm=R['purple']),
           windows=[(1, xr, dict(w=14, h=20, arch=True, frame=R['stone'], curtain='purple')) for xr in (.1, .32, .54)] + [W0(.1, w=14, h=18, arch=True, frame=R['stone'])],
           sign='star', extras=mage_x, pad_top=40, seed=58)

    temple_v2()
    city_buildings()
    city_props()

def temple_v2():
    """Stave-church inspired tiered timber temple (fictional Worldtree faith)."""
    W = 132; c = C(W + 36, 200); cx = c.w // 2; L = []
    base = c.h - 6; wh = 46
    planks(c, cx - W // 2, base - wh, W, wh, R['dwood'], pw=4)
    stones(c, cx - W // 2, base - 10, W, 10, R['stone'], sh=5, seed=3)
    tiers = [(W + 16, 34, base - wh - 30), (W - 36, 30, base - wh - 30 - 40), (W - 72, 28, base - wh - 30 - 76)]
    planks(c, cx - (W - 50) // 2, base - wh - 62, W - 50, 34, R['dwood'], pw=4)
    planks(c, cx - (W - 86) // 2, base - wh - 98, W - 86, 36, R['dwood'], pw=4)
    for tw, th, ty in tiers: roof(c, cx - tw // 2, ty, tw, th, R['dwood'], slant=8, seed=ty)
    for tw, th, ty in tiers:
        for s in (-1, 1):
            ex = cx + s * (tw // 2 - 8)
            c.line(ex, ty, ex + s * 8, ty - 8, R['wood'][3]); c.line(ex + s * 8, ty - 8, ex + s * 5, ty - 11, R['wood'][4]); c.set(ex + s * 6, ty - 10, R['fire'][3])
    tp = tiers[-1]
    c.line(cx, tp[2] - 8, cx, tp[2], R['wood'][4]); lit_disc(c, cx, tp[2] - 12, 4, R['gold']); c.disc(cx, tp[2] - 12, 2, R['dwood'][1])
    door(c, cx - 13, base - 40, 26, 36, rm=R['wood'], frame=R['wood'], double=True)
    for i in range(cx - W // 2 + 4, cx + W // 2 - 4, 6):
        c.vline(i, base - wh + 4, 5, R['gold'][2]); c.set(i + 1, base - wh + 5, R['gold'][3])
    for wx in (cx - 46, cx + 34):
        c.rect(wx - 2, base - 32, 14, 18, R['wood'][1]); c.rect(wx, base - 30, 10, 14, R['fire'][2]); c.vline(wx + 5, base - 30, 14, R['wood'][0]); L.append([wx + 5, base - 23])
    drop_shadow(c, cx - W // 2 - 2, base, W + 4)
    c.outline(); c.save(out('bld/temple.png'))
    META['buildings']['temple'] = {'w': c.w, 'h': c.h, 'door_x': cx, 'base_h': 44, 'lights': L}


# ---------------------------------------------------------------- the walled city (v3): dark townhouses, slums, keep, walls
def city_buildings():
    # tall, narrow, jettied townhouses with dark slate or old tile roofs
    th = [('townhouse_a', 72, 'black', 'plaster', 'dwood', 'x'), ('townhouse_b', 80, 'stone', 'plaster', 'dwood', 'k'),
          ('townhouse_c', 68, 'dwood', 'plaster', 'black', 'x'), ('townhouse_d', 84, 'red', 'plaster', 'dwood', 'k'),
          ('townhouse_e', 76, 'black', 'thatch', 'dwood', 'k'), ('townhouse_f', 70, 'stone', 'plaster', 'wood', 'x')]
    for i, (nm, w, rc, wall, bm, pat) in enumerate(th):
        facade(nm, w, [('stone', 36), ('timber', 32), ('timber', 30)], 40 + (i % 2) * 6, rc, wall=wall, beam=bm, pattern=pat,
               door_at=.3 if i % 2 else .7, door_kw=dict(w=18, h=30),
               windows=[(2, .3, dict(w=10, h=12)), (2, .72, dict(w=10, h=12, nolight=i % 3 == 0)), (1, .5, dict(w=12, h=14, shutter='dwood' if i % 2 else None)),
                        (0, .72 if i % 2 else .28, dict(w=12, h=12, nolight=True))],
               chimneys=[(int(w * .2), 22)] if i % 2 else [(int(w * .75), 18)], moss=.35 if i % 3 == 1 else .1, seed=200 + i, bay=22)
    # slum shacks: one floor of rotting planks, sagging mossy thatch
    for i, (nm, w) in enumerate((('shack_a', 60), ('shack_b', 70), ('shack_c', 54))):
        facade(nm, w, [('plank', 30)], 30, 'thatch', wall='plaster', beam='dwood', roof_kind='thatch', door_at=.35 + i * .15,
               door_kw=dict(w=16, h=26, arch=False), windows=[W0(.78 - i * .2, w=8, h=8, nolight=i == 1)], moss=.7, seed=220 + i, pad_top=6)
    facade('warehouse', 148, [('stone', 40), ('plank', 34)], 40, 'dwood', base='stone', door_at=.5,
           door_kw=dict(w=34, h=36, rm=R['dwood'], double=True, arch=False), windows=[W1(.18, w=10, h=10, nolight=True), W1(.82, w=10, h=10, nolight=True)],
           chimneys=[], moss=.25, seed=230)

    def manor_x(c, x, ry, wy, gy, w, dx, dw, L):
        for bx in (x + 14, x + w - 28):
            banner(c, bx, wy + 8, 12, 30, R['red'], R['gold'][3])
        lantern(c, dx - 8, gy - 44, L); lantern(c, dx + dw + 8, gy - 44, L)
        for bx in (x + 2, x + w - 8): ivy(c, bx, gy - 70, 66, seed=bx + 5)
    facade('manor', 184, [('stone', 46), ('stone', 40)], 52, 'black', base='stone', door_at=.5, door_kw=dict(w=26, h=38, rm=R['dwood'], double=True),
           windows=[(1, xr, dict(w=12, h=20, arch=True, frame=R['stone'])) for xr in (.12, .3, .7, .88)] + [(0, xr, dict(w=12, h=18, arch=True, frame=R['stone'])) for xr in (.15, .85)],
           dormers=[(.3, 20), (.7, 20)], chimneys=[(30, 24), (150, 24)], extras=manor_x, seed=240)
    facade('barracks', 168, [('stone', 44), ('stone', 30)], 36, 'stone', base='stone', door_at=.5, door_kw=dict(w=26, h=34, rm=R['iron'], arch=False),
           windows=[(1, xr, dict(w=6, h=14, nolight=xr != .5)) for xr in (.15, .32, .5, .68, .85)] + [W0(.2, w=6, h=12, nolight=True), W0(.8, w=6, h=12, nolight=True)],
           extras=lambda c, x, ry, wy, gy, w, dx, dw, L: [banner(c, bx, wy + 4, 12, 26, R['blue'], R['gold'][3]) for bx in (x + 30, x + w - 42)], seed=250)
    facade('tavern_crow', 120, [('stone', 38), ('timber', 34)], 44, 'black', wall='plaster', beam='dwood', door_at=.4, door_kw=dict(w=22, h=32, rm=R['dwood']),
           windows=[W1(.25, w=12, h=12), W1(.75, w=12, h=12), W0(.8, w=16, h=14, box=False)], chimneys=[(96, 20)], sign='mug', moss=.4, seed=260)
    keep()

def keep():
    """The castle keep: square stone tower block with corner turrets, crenellations, banners and a portcullis."""
    Wd = 220; Hh = 236
    c = C(Wd + 16, Hh); x = 8; L = []
    base = Hh - 6
    body_top = 70
    stones(c, x + 30, body_top, Wd - 60, base - body_top, R['stone'], sh=7, seed=301)
    for tx in (x, x + Wd - 44):          # turrets
        stones(c, tx, 40, 44, base - 40, R['stone'], sh=7, seed=tx)
        c.vline(tx, 40, base - 40, R['stone'][4]); c.vline(tx + 43, 40, base - 40, R['stone'][0])
        for i in range(0, 44, 8): c.rect(tx + i, 32, 6, 8, R['stone'][3]); c.hline(tx + i, 32, 6, R['stone'][4])
        c.hline(tx, 40, 44, R['stone'][1])
        for wy2 in (70, 120, 170):
            c.rect(tx + 19, wy2, 6, 14, R['black'][0]); c.vline(tx + 19, wy2, 14, R['stone'][1])
        L.append([tx + 22, 126])
    for i in range(x + 30, x + Wd - 30, 10):
        c.rect(i, body_top - 10, 7, 10, R['stone'][3]); c.hline(i, body_top - 10, 7, R['stone'][4])
    c.hline(x + 30, body_top, Wd - 60, R['stone'][1])
    for xr in (.32, .5, .68):
        wx = x + int(Wd * xr) - 6
        window(c, wx, 96, 12, 22, arch=True, frame=R['stone']); L.append([wx + 6, 107])
        if xr != .5: window(c, wx, 140, 12, 18, arch=True, frame=R['stone'])
    for bx in (x + 62, x + Wd - 76):
        banner(c, bx, 120, 14, 40, R['blue'], R['gold'][3])
    gx = x + Wd // 2 - 20
    c.rect(gx - 4, base - 58, 48, 58, R['stone'][1])
    for j in range(50):
        half = 20 if j > 14 else int((1 - ((14 - j) / 14) ** 2) ** .5 * 20)
        c.hline(gx + 20 - half, base - 50 + j, half * 2, R['black'][0])
    for i in range(gx + 2, gx + 40, 5): c.vline(i, base - 44, 40, R['iron'][2])
    for j in range(base - 40, base - 4, 6): c.hline(gx + 1, j, 38, R['iron'][1])
    lantern(c, gx - 10, base - 52, L); lantern(c, gx + 50, base - 52, L)
    c.line(x + Wd // 2, 0, x + Wd // 2, body_top - 10, R['wood'][3])
    banner(c, x + Wd // 2 + 1, 2, 22, 14, R['red'], R['gold'][3])
    drop_shadow(c, x - 2, base, Wd + 4)
    c.outline(); c.save(out('bld/keep.png'))
    META['buildings']['keep'] = {'w': c.w, 'h': c.h, 'door_x': x + Wd // 2, 'base_h': 60, 'lights': L, 'smoke': []}

def _crenel(c, x, y, w, rm):
    for i in range(x, x + w, 8):
        c.rect(i, y, 5, 6, rm[3]); c.hline(i, y, 5, rm[4]); c.vline(i + 4, y + 1, 5, rm[1])

def city_props():
    def save(name, c, r, extra=None):
        c.outline(); c.save(out('env/%s.png' % name)); META['props'][name] = {'w': c.w, 'h': c.h, 'r': r}
        if extra: META['props'][name].update(extra)
    # city wall, horizontal run (tiles every 32px): walkway top + face
    c = C(32, 52); stones(c, 0, 14, 32, 38, R['stone'], sh=6, seed=401); c.rect(0, 6, 32, 9, R['stone'][2]); c.hline(0, 6, 32, R['stone'][3]); _crenel(c, 1, 0, 32, R['stone'])
    c.hline(0, 14, 32, R['stone'][0]); save('wall_h', c, 0, {'solid': [32, 22]})
    # vertical run seen from above: narrow top with crenels on both edges
    c = C(20, 32); c.rect(2, 0, 16, 32, R['stone'][2]); c.vline(2, 0, 32, R['stone'][4]); c.vline(17, 0, 32, R['stone'][0])
    for j in range(0, 32, 8): c.rect(0, j, 3, 5, R['stone'][3]); c.rect(17, j + 3, 3, 5, R['stone'][1])
    for j in range(3, 32, 6): c.hline(5, j, 10, R['stone'][1])
    save('wall_v', c, 0, {'solid': [20, 32]})
    # round tower
    c = C(48, 84)
    for i in range(44):
        u = (i + .5) / 44 * 2 - 1; l = (1 - u * u) ** .5 * .8 - u * .4; k = max(0, min(4, int(l * 5)))
        for j in range(16, 84):
            q = k - (1 if (j % 6 == 5 or (i + (j // 6) * 5) % 9 == 8) else 0)
            c.set(2 + i, j, R['stone'][max(0, q)])
    c.disc(24, 16, 23, R['stone'][2], ry=8); c.disc(24, 15, 19, R['stone'][1], ry=6)
    for k in range(8):
        t = k / 8 * 6.28; c.rect(22 + math.cos(t) * 20, 10 + math.sin(t) * 6, 5, 6, R['stone'][3])
    c.rect(22, 40, 4, 12, R['black'][0]); c.rect(22, 62, 4, 10, R['black'][0])
    save('tower', c, 0, {'solid': [44, 28], 'light': [24, 46]})
    # gatehouse with an open arch the road runs through
    c = C(112, 104); stones(c, 0, 22, 112, 82, R['stone'], sh=7, seed=411)
    _crenel(c, 0, 12, 112, R['stone']); c.rect(0, 18, 112, 5, R['stone'][2])
    for j in range(66):
        half = 22 if j > 18 else int((1 - ((18 - j) / 18) ** 2) ** .5 * 22)
        c.hline(56 - half, 38 + j, half * 2, R['black'][0] if j < 60 else R['cobble'][1])
    for i in range(36, 78, 5): c.vline(i, 40, 10, R['iron'][2])
    for bx in (14, 86): banner(c, bx, 34, 12, 30, R['blue'], R['gold'][3])
    c.rect(18, 2, 8, 10, R['stone'][3]); c.rect(86, 2, 8, 10, R['stone'][3])
    save('gatehouse', c, 0, {'solid_sides': [34, 30], 'light': [56, 42]})
    # gallows
    c = C(44, 56); c.rect(4, 4, 4, 52, R['wood'][2]); c.vline(4, 4, 52, R['wood'][3]); c.rect(4, 4, 34, 4, R['wood'][2]); c.hline(4, 4, 34, R['wood'][4])
    c.line(8, 14, 16, 8, R['wood'][2]); c.vline(32, 8, 14, R['rope'][3] if 'rope' in R else R['thatch'][2]); c.disc(32, 23, 2.5, R['thatch'][2]); c.rect(0, 50, 44, 6, R['wood'][1])
    save('gallows', c, 4)
    for nm, h in (('grave1', 16), ('grave2', 20)):
        c = C(14, h); c.rect(2, 4, 10, h - 4, R['stone'][2]); c.disc(7, 5, 5, R['stone'][3], ry=4); c.vline(2, 5, h - 6, R['stone'][4]); c.vline(11, 5, h - 6, R['stone'][1])
        c.vline(7, 6, h - 10, R['stone'][1]); c.hline(5, 9, 5, R['stone'][1])
        save(nm, c, 3)
    # handcart
    c = C(40, 28); c.rect(4, 6, 30, 12, R['wood'][2]); c.hline(4, 6, 30, R['wood'][4]); c.hline(4, 17, 30, R['wood'][0])
    c.disc(10, 21, 6, R['wood'][1]); c.disc(10, 21, 4, R['wood'][3]); c.disc(10, 21, 1.5, R['iron'][2]); c.line(34, 10, 40, 6, R['wood'][3])
    for i, cc in enumerate(('thatch', 'wood', 'green')): c.disc(12 + i * 8, 6, 3.5, R[cc][3])
    save('cart', c, 9)
    # brazier: iron bowl on a tripod with embers
    c = C(16, 26); c.line(3, 25, 7, 12, R['iron'][1]); c.line(13, 25, 9, 12, R['iron'][1]); c.vline(8, 12, 13, R['iron'][2])
    c.disc(8, 11, 6, R['iron'][2], ry=3); c.disc(8, 9, 5, R['fire'][2], ry=2); c.rect(6, 4, 4, 5, R['fire'][3]); c.set(8, 2, R['fire'][4])
    save('brazier', c, 3, {'light': [8, 6]})
    # gibbet cage (hangs from a post)
    c = C(24, 52); c.rect(2, 0, 4, 52, R['wood'][2]); c.hline(2, 2, 18, R['wood'][3]); c.vline(17, 3, 6, R['iron'][2])
    for i in range(12, 23, 3): c.vline(i, 9, 18, R['iron'][2])
    c.hline(12, 9, 11, R['iron'][3]); c.hline(12, 27, 11, R['iron'][1]); c.disc(17, 20, 2.5, R['white'][1])
    save('gibbet', c, 3)
    # pillory in the square
    c = C(30, 30); c.rect(13, 8, 4, 22, R['wood'][2]); c.rect(2, 8, 26, 6, R['wood'][3]); c.hline(2, 8, 26, R['wood'][4])
    for hx in (7, 15, 23): c.disc(hx, 11, 1.5, R['black'][0])
    save('pillory', c, 4)
    # dead tree for moors and the gallows hill
    c = C(36, 52); c.rect(16, 18, 5, 34, R['dwood'][2]); c.vline(16, 18, 34, R['dwood'][3])
    for (a, b, d, e) in ((18, 24, 4, 8), (19, 20, 32, 6), (18, 30, 6, 18), (19, 27, 30, 16), (18, 14, 12, 2), (19, 12, 26, 1)):
        c.line(a, b, d, e, R['dwood'][2]); c.line(a + 1, b, d + 1, e, R['dwood'][1])
    save('tree_dead', c, 4)
    c = C(12, 40); c.rect(5, 4, 2, 36, R['wood'][2]); banner(c, 6, 4, 6, 18, R['blue'], R['gold'][3]); save('banner_pole', c, 2)

def banner(*a, **k):
    import gen_world
    return gen_world.banner(*a, **k)

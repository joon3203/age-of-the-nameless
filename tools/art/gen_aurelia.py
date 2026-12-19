"""Aurelia — the old empire's heartland. Honey-coloured limestone, slate roofs, columns and pediments, red banners
with a gold sun; poplars, windmills and broken aqueducts over wheat. Adds its sprites to assets/gen and its sizes to
world_meta.json.

Run:  python3 tools/art/gen_aurelia.py          (gen_world.main() also calls build(meta))
"""
from pix import *
import json, math, random
import gen_buildings as gb
import gen_vespera as gv

R['au_wall'] = ramp('#7a6238', '#a8884e', '#cfae6c', '#e6cc8e', '#f4e2b0')
R['au_stone'] = ramp('#5a4a30', '#7c6842', '#a08a5a', '#c0aa76', '#dcc898', '#f0e2ba')
R['au_slate'] = ramp('#1c222c', '#2c3644', '#404e60', '#586a80', '#7a8ea4', '#a4b6c8')
R['au_poplar'] = ramp('#1a3018', '#264a22', '#386a2c', '#508c38', '#72ac48', '#9ccc64')
DARK = hexc('#1e2028')
W1 = lambda xr, **k: (1, xr, k)
W2 = lambda xr, **k: (2, xr, k)

def _banner(c, bx, by, h=26):
    rm = R['red']
    c.rect(bx, by, 8, h, rm[3]); c.vline(bx, by, h, rm[4]); c.vline(bx + 7, by, h, rm[2]); c.hline(bx, by, 8, R['gold'][4])
    c.disc(bx + 4, by + h // 2, 2.2, R['gold'][4])
    for i in range(8): c.set(bx + i, by + h + (1 if i in (0, 7) else (2 if i in (1, 6) else 3)) - 1, rm[3])

def _portico(sun=True, cols=(-3, -1, 1, 3), span=11, banners=True):
    def fn(c, x, ry, wy, gy, w, dx, dw, L):
        # columns under a pediment; the gold sun of the empire in the gable
        st = R['au_stone']; mx = dx + dw // 2
        half = abs(cols[0]) * span + 9
        for i in cols:
            px = mx + i * span
            c.rect(px - 2, gy - 50, 5, 48, st[4]); c.vline(px - 2, gy - 50, 48, st[5]); c.vline(px + 2, gy - 50, 48, st[2])
            c.rect(px - 3, gy - 52, 7, 3, st[5]); c.rect(px - 3, gy - 4, 7, 3, st[3])
        c.rect(mx - half, gy - 58, half * 2 + 1, 6, st[4]); c.hline(mx - half, gy - 58, half * 2 + 1, st[5]); c.hline(mx - half, gy - 53, half * 2 + 1, st[2])
        ph = 18
        for j in range(ph):
            hw = int(half * (j + 1) / ph)
            c.hline(mx - hw, gy - 58 - ph + j, hw * 2 + 1, st[4 if j > 1 else 5])
            c.set(mx - hw, gy - 58 - ph + j, st[5]); c.set(mx + hw, gy - 58 - ph + j, st[2])
        if sun:
            c.disc(mx, gy - 65, 4, R['gold'][3]); c.disc(mx, gy - 65, 2.4, R['gold'][4])
            for a in range(8): c.set(mx + int(round(math.cos(a * .785) * 6)), gy - 65 + int(round(math.sin(a * .785) * 6)), R['gold'][4])
        c.rect(mx - half - 2, gy - 3, half * 2 + 5, 3, st[5]); c.rect(mx - half, gy - 5, half * 2 + 1, 2, st[4])
        if banners:
            for bx in (x + 10, x + w - 18): _banner(c, bx, wy + 8)
    return fn

def _crenel(c, x, ry, wy, gy, w, dx, dw, L):
    # a border fort: battlements instead of a roof line, the red standard, a barred cell window
    st = R['au_stone']
    c.rect(x - 2, ry - 2, w + 4, wy - ry + 4, st[3]); c.hline(x - 2, ry - 2, w + 4, st[5]); c.hline(x - 2, wy + 1, w + 4, st[1])
    for i in range(x - 2, x + w + 2, 10): c.rect(i, ry - 9, 6, 8, st[3]); c.hline(i, ry - 9, 6, st[5]); c.vline(i + 5, ry - 9, 8, st[2])
    for i in range(x + 6, x + w - 4, 14): c.rect(i, ry + 3, 2, 7, DARK)
    fx = x + w - 14
    c.vline(fx, ry - 34, 26, R['wood'][1])
    for j in range(10):
        for i in range(14):
            if i < 14 - abs(j - 5) * .6: c.set(fx + 1 + i, ry - 33 + j + int(math.sin(i / 3.0) * 1.2), R['red'][4 if j < 5 else 3])
    c.disc(fx + 6, ry - 28, 1.6, R['gold'][4])
    gb.lantern(c, dx - 9, gy - 40, L)
    bx = x + int(w * .78) - 9
    c.rect(bx, gy - 30, 18, 16, DARK); c.rect(bx - 1, gy - 31, 20, 2, st[5]); c.rect(bx - 1, gy - 14, 20, 2, st[2])
    for i in range(2, 18, 4): c.vline(bx + i, gy - 30, 16, R['iron'][3])

def _sacks(c, x, ry, wy, gy, w, dx, dw, L):
    for (sx, sy) in ((x + 8, gy - 2), (x + 17, gy - 2), (x + 12, gy - 9), (x + w - 20, gy - 2), (x + w - 11, gy - 2)):
        c.shaded_disc(sx + 4, sy - 4, 5, R['thatch'], ry=4.5, lo=1); c.hline(sx + 2, sy - 9, 4, R['brown'][2])
    mx = dx + dw // 2
    c.rect(mx - 6, gy - 62, 12, 10, DARK); c.rect(mx - 7, gy - 63, 14, 1, R['au_stone'][5]); c.line(mx, gy - 66, mx + 9, gy - 60, R['wood'][2]); c.vline(mx + 9, gy - 60, 8, R['brown'][1])

def buildings(meta):
    kw = dict(wall=R['au_wall'], beam='au_stone', base='au_stone', roof_kind='shingle')
    dr = dict(rm=R['dwood'], frame=R['au_stone'])
    for i, (nm, w, sh, rh, da) in enumerate([('au_house_a', 100, 'red', 40, .3), ('au_house_b', 108, 'green', 44, .6), ('au_house_c', 94, 'red', 38, .5)]):
        gb.facade(nm, w, [('stone', 16), ('plaster', 30), ('plaster', 32)], rh, 'au_slate', door_at=da, door_kw=dict(w=20, h=32, **dr),
                  windows=[W2(.25, shutter=sh, box=i % 2 == 0), W2(.75, shutter=sh, box=i % 2 == 1), W1(.8 if da < .55 else .2, w=14, h=14, shutter=sh)],
                  chimneys=[(int(w * .72), 14)], seed=310 + i, **kw)
    gb.facade('au_inn', 164, [('stone', 18), ('plaster', 34), ('plaster', 34)], 50, 'au_slate', door_at=.5, door_kw=dict(w=28, h=36, double=True, **dr),
              windows=[W2(.13, shutter='red'), W2(.37, shutter='red'), W2(.63, shutter='red'), W2(.87, shutter='red'), W1(.16, w=16, h=16), W1(.84, w=16, h=16)],
              chimneys=[(28, 18), (130, 18)], sign='mug', extras=gv._awning('red'), seed=320, **kw)
    gb.facade('au_prefect', 184, [('stone', 20), ('plaster', 40), ('plaster', 32)], 28, 'au_slate', door_at=.5, door_kw=dict(w=26, h=38, double=True, **dr),
              windows=[W2(.1, arch=True), W2(.26, arch=True), W2(.74, arch=True), W2(.9, arch=True), W1(.12, w=14, h=20, arch=True), W1(.88, w=14, h=20, arch=True)],
              extras=_portico(), pad_top=30, seed=321, **kw)
    gb.facade('au_chapel', 112, [('stone', 14), ('plaster', 50)], 10, 'au_slate', door_at=.5, door_kw=dict(w=20, h=34, rm=R['red'], frame=R['gold']),
              windows=[], extras=_portico(cols=(-2, -1, 1, 2), span=14, banners=False), pad_top=34, seed=322, **kw)
    gb.facade('au_fort', 128, [('stone', 44), ('stone', 34)], 6, 'au_slate', door_at=.35, door_kw=dict(w=22, h=34, **dr),
              windows=[W1(.3, w=10, h=14, arch=True), W1(.7, w=10, h=14, arch=True)], extras=_crenel, pad_top=40, seed=323, **kw)
    gb.facade('au_granary', 136, [('stone', 26), ('plank', 44)], 46, 'au_slate', door_at=.5, door_kw=dict(w=40, h=40, double=True, arch=False, **dr),
              windows=[W1(.14, w=10, h=10), W1(.86, w=10, h=10)], extras=_sacks, seed=324, **kw)
    # windmill: a tapering stone tower, a slate cap, four lattice sails
    c = C(96, 168); L = []; cx = 48; base = 162; st = R['au_stone']
    for j in range(60, base):
        t = (j - 60) / float(base - 60); half = int(13 + t * 9)
        for i in range(-half, half + 1):
            u = i / float(half); l = (1 - u * u) ** .5 * .9 - u * .4
            k = max(1, min(5, int(l * 5) + 1))
            if (j // 7 + (i + 40) // 9) % 5 == 0: k = max(1, k - 1)
            c.set(cx + i, j, st[k])
    c.shaded_disc(cx, 60, 15, R['au_slate'], ry=13, lo=1)
    for j in range(60, 64): c.hline(cx - 15, j, 31, st[4 if j == 60 else 2])
    for (wy_, s) in ((92, -1), (122, 1)): c.rect(cx + s * 3 - 2, wy_, 5, 8, DARK); c.disc(cx + s * 3, wy_, 2.4, DARK)
    hub = (cx, 52)
    for a in (0.35, 0.35 + math.pi / 2, 0.35 + math.pi, 0.35 + 1.5 * math.pi):
        dx_, dy_ = math.cos(a), math.sin(a); nx, ny = -dy_, dx_
        for s in range(4, 46):
            c.set(hub[0] + dx_ * s, hub[1] + dy_ * s, R['wood'][2])
            if s > 10:
                for d in range(1, 9):
                    lattice = (s % 5 == 0) or d in (4, 8)
                    c.set(hub[0] + dx_ * s + nx * d, hub[1] + dy_ * s + ny * d, R['wood'][3] if lattice else (232, 222, 196, 235))
    c.disc(hub[0], hub[1], 3, R['wood'][1]); c.disc(hub[0], hub[1], 1.5, R['iron'][3])
    gb.door(c, cx - 7, base - 22, 14, 20, rm=R['dwood'], frame=st)
    gb.drop_shadow(c, cx - 24, base, 48); c.outline(); c.save(out('bld/au_windmill.png'))
    meta['buildings']['au_windmill'] = {'w': c.w, 'h': c.h, 'door_x': cx, 'base_h': 40, 'lights': [], 'smoke': []}

def props(meta):
    def prop(name, w, h, fn, r=4):
        c = C(w, h); fn(c); c.outline(); c.save(out('env/%s.png' % name)); meta['props'][name] = {'w': w, 'h': h, 'r': r}
    def poplar(c):
        w, h = c.w, c.h; cx = w / 2.0; lf = R['au_poplar']
        c.rect(int(cx) - 1, h - 10, 3, 10, R['wood'][1])
        for y in range(2, h - 7):
            t = (y - 2) / float(h - 9)
            hw = 1.5 + 5.4 * math.sin(min(1.0, t * 1.05) * math.pi * .62) + ((y * 7) % 3) * .5
            for x in range(int(cx - hw), int(cx + hw) + 1):
                u = (x + .5 - cx) / max(hw, .5)
                k = 3 + (1 if u < -.3 else 0) - (1 if u > .25 else 0) - (1 if u > .7 else 0)
                if (x * 5 + y * 3) % 6 == 0: k += 1
                if (x * 3 + y * 5) % 8 == 0: k -= 1
                c.set(x, y, lf[max(0, min(5, k))])
    prop('poplar', 20, 72, poplar, r=3)
    def milestone(c):
        st = R['au_stone']
        c.rect(3, 6, 10, 18, st[4]); c.vline(3, 6, 18, st[5]); c.vline(12, 6, 18, st[2]); c.disc(8, 6, 5, st[4]); c.rect(2, 22, 12, 3, st[3])
        for j in (11, 14, 17): c.hline(5, j, 6, st[1])
        c.disc(8, 6, 1.6, R['gold'][3])
    prop('milestone', 16, 26, milestone, r=4)
    def aqueduct(c):
        # two broken arches of the old water bridge, ivy on one pier
        st = R['au_stone']; w, h = c.w, c.h
        for (px, top) in ((4, 8), (34, 4), (64, 20)):
            c.rect(px, top + 8, 12, h - top - 10, st[3]); c.vline(px, top + 8, h - top - 10, st[5]); c.vline(px + 11, top + 8, h - top - 10, st[1])
            for j in range(top + 12, h - 4, 7): c.hline(px + 1, j, 10, st[2])
        for (ax, top) in ((16, 8), (46, 12)):
            for i in range(0, 19):
                yy = top + 14 - int((81 - (i - 9) ** 2) ** .5 * 1.3)
                c.rect(ax + i, top, 1, max(1, yy - top + 14), st[4] if i < 10 else st[3])
            if ax == 46:
                for i in range(10, 19): c.rect(ax + i, top, 1, 30, (0, 0, 0, 0))
        c.rect(4, 4, 44, 6, st[4]); c.hline(4, 4, 44, st[5]); c.hline(4, 9, 44, st[2])
        for (i, j) in ((50, 6), (53, 9), (56, 14), (60, 18)): c.rect(i, j, 4, 3, st[3])
        for k in range(22):
            c.set(36 + (k * 5) % 9, 14 + k * 2, R['au_poplar'][2 + k % 3])
    prop('aqueduct', 80, 62, aqueduct, r=10)
    def shock(c):
        th = R['thatch']
        for i in range(-6, 7):
            for j in range(16):
                if abs(i) <= 2 + j * .3: c.set(8 + i, 3 + j, th[max(0, min(len(th) - 1, 3 - (1 if i > 1 else 0) + (1 if i < -1 else 0) - (1 if (i + j) % 4 == 0 else 0)))])
        c.hline(4, 9, 9, R['brown'][2])
    prop('wheat_shock', 17, 20, shock, r=4)

def build(meta):
    gb.META = meta
    buildings(meta)
    props(meta)

if __name__ == '__main__':
    p = out('world_meta.json')
    meta = json.load(open(p))
    build(meta)
    json.dump(meta, open(p, 'w'), indent=0)
    print('aurelia art:', [k for k in meta['buildings'] if k.startswith('au_')])

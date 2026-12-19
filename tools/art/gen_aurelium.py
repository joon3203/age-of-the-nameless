"""Aurelium, the Eternal City — the empire's capital: a colosseum, the forum's basilica and senate house, the great temple
of the Sun, domed baths, tall apartment blocks (insulae), patrician villas, the empty palace, a triumphal arch and
columns. Also the stable used in every country. Honey stone and terracotta, slate for the old north-facing roofs.

Run:  python3 tools/art/gen_aurelium.py          (gen_world.main() also calls build(meta))
"""
from pix import *
import json, math, random
import gen_buildings as gb
import gen_aurelia as ga

R['ac_marble'] = ramp('#6c665e', '#958e82', '#bdb5a6', '#dcd5c6', '#f0ebe0', '#fdfbf6')
R['ac_brick'] = ramp('#4a2418', '#6e3624', '#924a30', '#b2623e', '#cc7e52', '#e2a070')
R['ac_tile'] = ramp('#4e1e14', '#74301e', '#9a4428', '#bc5c34', '#d87a48', '#eea06a')
DARK = hexc('#1a1814')

def arcade(c, x0, x1, top, h, rm, arch_w=12, gap=4, lit=None, L=None):
    """A row of round arches on piers between x0..x1, arch tops at `top`, `h` tall."""
    x = x0
    while x + arch_w <= x1:
        c.rect(x, top, arch_w, h, DARK)
        r = arch_w // 2
        for j in range(r):
            hw = int((r * r - (r - j) ** 2) ** .5)
            c.hline(x + r - hw, top - r + j, hw * 2, DARK)
        c.hline(x - 1, top - r - 1, arch_w + 2, rm[5])
        c.vline(x - 1, top - r, h + r, rm[4]); c.vline(x + arch_w, top - r, h + r, rm[2])
        if lit and L is not None and (x // (arch_w + gap)) % 3 == 1:
            c.rect(x + r - 2, top + h - 8, 4, 5, R['fire'][3]); L.append([x + r, top + h - 6])
        x += arch_w + gap

def colosseum(meta):
    W, H = 340, 230; c = C(W, H); cx = W // 2; base = H - 8; L = []
    rx, ry = 160, 64
    # the outer wall: three tiers of arches round an ellipse seen from the south
    for tier, (top, hh, rm) in enumerate(((base - 150, 44, R['au_wall']), (base - 104, 44, R['au_wall']), (base - 58, 50, R['au_wall']))):
        for i in range(-rx, rx + 1):
            u = i / float(rx); bend = int((1 - (1 - u * u) ** .5) * 26)
            for j in range(hh):
                l = (1 - u * u) ** .5 * .7 - u * .35
                k = max(1, min(4, int(l * 4) + 1))
                c.set(cx + i, top + bend + j, rm[k])
            c.set(cx + i, top + bend, rm[4]); c.set(cx + i, top + bend + hh - 1, rm[1])
        for i in range(-rx + 8, rx - 8, 22):
            u = (i + 6) / float(rx); bend = int((1 - (1 - u * u) ** .5) * 26)
            w_ = max(4, int(14 * (1 - abs(u) * .7)))
            c.rect(cx + i + (14 - w_) // 2, top + bend + 14, w_, hh - 18, DARK)
            c.disc(cx + i + 7, top + bend + 14, w_ / 2.0, DARK, ry=w_ / 2.0)
            if tier == 2 and abs(u) < .8 and (i // 22) % 3 == 0: c.rect(cx + i + 5, top + bend + hh - 12, 4, 6, R['fire'][3]); L.append([cx + i + 7, top + bend + hh - 9])
    # the broken top tier at the back, sky through the arches
    for i in range(-rx + 20, 40):
        u = i / float(rx); bend = int((1 - (1 - u * u) ** .5) * 26)
        for j in range(26 - (0 if i < -40 else (i + 40) // 4)): c.set(cx + i, base - 176 + bend + 26 - j - 1, R['au_wall'][2 if j % 7 else 1])
    # velarium poles and banners
    for i in range(-rx + 20, rx - 10, 40):
        u = i / float(rx); bend = int((1 - (1 - u * u) ** .5) * 26)
        c.vline(cx + i, base - 168 + bend, 18, R['wood'][1])
        for j in range(8):
            for k in range(6): c.set(cx + i + 1 + k, base - 167 + bend + j, R['red'][3 if j < 4 else 2])
    # the great gate
    gw = 36
    c.rect(cx - gw // 2, base - 50, gw, 48, DARK); c.disc(cx, base - 50, gw / 2.0, DARK)
    c.rect(cx - gw // 2 - 6, base - 76, 6, 74, R['ac_marble'][4]); c.rect(cx + gw // 2, base - 76, 6, 74, R['ac_marble'][3])
    c.rect(cx - 30, base - 82, 60, 6, R['ac_marble'][4]); c.hline(cx - 30, base - 82, 60, R['ac_marble'][5])
    ga._banner(c, cx - 26, base - 74); ga._banner(c, cx + 18, base - 74)
    c.disc(cx, base - 88, 5, R['gold'][3]); c.disc(cx, base - 88, 3, R['gold'][4])
    gb.drop_shadow(c, cx - rx, base, rx * 2); c.outline(); c.save(out('bld/au_colosseum.png'))
    meta['buildings']['au_colosseum'] = {'w': W, 'h': H, 'door_x': cx, 'base_h': 60, 'lights': L, 'smoke': []}

def temple(meta, name, w, cols, sun=True, steps=6, dome=False):
    st = R['ac_marble']; H = 170; c = C(w + 16, H); x = 8; base = H - 6; L = []; cx = x + w // 2
    top = base - 96
    c.rect(x + 6, top + 22, w - 12, 74 - steps * 2, st[2])             # cella wall behind the columns
    span = (w - 24) / float(cols - 1)
    for k in range(cols):
        px = int(x + 12 + k * span)
        c.rect(px - 3, top + 22, 7, 74 - steps * 2, st[4]); c.vline(px - 3, top + 22, 74 - steps * 2, st[5]); c.vline(px + 3, top + 22, 74 - steps * 2, st[2])
        for j in range(top + 26, base - steps * 2, 6): c.set(px, j, st[3])
        c.rect(px - 4, top + 18, 9, 4, st[5])
    c.rect(x + 2, top + 10, w - 4, 8, st[4]); c.hline(x + 2, top + 10, w - 4, st[5]); c.hline(x + 2, top + 17, w - 4, st[1])
    for i in range(x + 6, x + w - 6, 6): c.rect(i, top + 12, 3, 3, st[2])
    ph = 30
    for j in range(ph):
        hw = int((w // 2 - 2) * (j + 1) / ph)
        c.hline(cx - hw, top + 10 - ph + j, hw * 2 + 1, st[4 if j > 1 else 5])
        c.set(cx - hw, top + 10 - ph + j, st[5]); c.set(cx + hw, top + 10 - ph + j, st[2])
    if sun:
        c.disc(cx, top - 6, 6, R['gold'][3]); c.disc(cx, top - 6, 4, R['gold'][4])
        for a in range(12): c.set(cx + int(round(math.cos(a * .52) * 9)), top - 6 + int(round(math.sin(a * .52) * 8)), R['gold'][4])
    if dome:
        c.shaded_disc(cx, top - 22, 30, R['ac_tile'], ry=24, lo=1)
        c.hline(cx - 30, top - 22, 61, st[4])
    for k in range(steps):
        c.rect(x - k, base - (k + 1) * 2, w + k * 2, 2, st[5 - (k % 2)])
    dw = 22
    c.rect(cx - dw // 2, base - steps * 2 - 40, dw, 40, R['dwood'][2]); c.rect(cx - dw // 2 + 2, base - steps * 2 - 38, dw // 2 - 3, 36, R['dwood'][3])
    c.rect(cx + 1, base - steps * 2 - 38, dw // 2 - 3, 36, R['dwood'][3]); c.rect(cx - 4, base - steps * 2 - 20, 3, 3, R['gold'][4]); c.rect(cx + 2, base - steps * 2 - 20, 3, 3, R['gold'][4])
    for bx in (x + 2, x + w - 8):
        c.rect(bx, base - 26, 6, 10, R['iron'][1]); c.rect(bx + 1, base - 30, 4, 4, R['fire'][3]); L.append([bx + 3, base - 28])
    gb.drop_shadow(c, x, base, w); c.outline(); c.save(out('bld/%s.png' % name))
    meta['buildings'][name] = {'w': c.w, 'h': c.h, 'door_x': cx, 'base_h': 40, 'lights': L, 'smoke': []}

def insula(meta, name, w, floors, seed, shop=None):
    kw = dict(wall=R['ac_brick'], beam='au_stone', base='au_stone', roof_kind='shingle')
    fl = [('stone', 18)] + [('plaster', 28)] * (floors - 1)
    wins = []
    for f in range(1, floors):
        for xr in (.15, .38, .62, .85): wins.append((f, xr, dict(w=10, h=14, shutter='green' if (f + seed) % 2 else 'red', box=(f == 1 and xr in (.15, .85)))))
    wins.append((0, .2, dict(w=16, h=12))); wins.append((0, .8, dict(w=16, h=12)))
    def extras(c, x, ry, wy, gy, w_, dx, dw, L):
        # a balcony on the first floor, washing on a line, an awning over the shop
        y = gy - 18 - 28 + 4
        c.rect(x + 8, y, w_ - 16, 2, R['wood'][2])
        for i in range(x + 8, x + w_ - 8, 4): c.vline(i, y - 6, 6, R['wood'][1])
        c.hline(x + 8, y - 6, w_ - 16, R['wood'][3])
        c.line(x + 10, y - 24, x + w_ - 10, y - 22, (60, 50, 40, 255))
        for k, col in enumerate(('white', 'blue', 'red', 'white')): c.rect(x + 18 + k * 18, y - 22 + k // 2, 6, 7, R[col][3])
        if shop: ga._banner(c, dx + dw + 4, gy - 40)
    gb.facade(name, w, fl, 30, 'ac_tile', door_at=.5, door_kw=dict(w=20, h=30, rm=R['dwood'], frame=R['au_stone']), windows=wins, chimneys=[(int(w * .25), 12)], extras=extras, seed=seed, **kw)

def buildings(meta):
    colosseum(meta)
    temple(meta, 'au_temple_sun', 210, 8)
    temple(meta, 'au_basilica', 260, 11, sun=False, steps=3)
    temple(meta, 'au_curia', 150, 4, sun=False, steps=4)
    temple(meta, 'au_thermae', 220, 6, sun=False, steps=2, dome=True)
    temple(meta, 'au_palace', 280, 10, sun=True, steps=8, dome=True)
    for i, (w, f) in enumerate(((120, 4), (132, 4), (112, 3), (140, 4))): insula(meta, 'au_insula_%d' % i, w, f, 330 + i, shop=(i % 2 == 0))
    kw = dict(wall=R['au_wall'], beam='au_stone', base='au_stone', roof_kind='shingle')
    for i, col in enumerate(('red', 'blue', 'gold')):   # the three great houses
        gb.facade('au_villa_%d' % i, 170, [('stone', 18), ('plaster', 36), ('plaster', 30)], 32, 'ac_tile', door_at=.5,
                  door_kw=dict(w=26, h=36, double=True, rm=R[col], frame=R['gold']),
                  windows=[(1, xr, dict(w=12, h=18, arch=True)) for xr in (.14, .32, .68, .86)] + [(0, xr, dict(w=12, h=16, arch=True)) for xr in (.16, .84)],
                  extras=ga._portico(sun=False, cols=(-2, -1, 1, 2), span=12, banners=False), pad_top=26, seed=340 + i, **kw)
    gb.facade('au_popina', 150, [('stone', 18), ('plaster', 32)], 40, 'ac_tile', door_at=.5, door_kw=dict(w=26, h=32, double=True, rm=R['dwood'], frame=R['au_stone']),
              windows=[(0, xr, dict(w=14, h=12, shutter='red')) for xr in (.15, .3, .7, .85)] + [(1, xr, dict(w=12, h=14)) for xr in (.2, .5, .8)], sign='mug', chimneys=[(110, 14)], seed=350, **kw)
    gb.facade('au_forge', 130, [('stone', 40), ('plank', 26)], 38, 'ac_tile', door_at=.4, door_kw=dict(w=26, h=34, rm=R['dwood'], frame=R['au_stone']),
              windows=[(0, .8, dict(w=16, h=14))], sign='anvil', chimneys=[(96, 22)], seed=351, **kw)
    gb.facade('au_vigiles', 130, [('stone', 44), ('plaster', 28)], 34, 'au_slate', door_at=.35, door_kw=dict(w=22, h=34, rm=R['dwood'], frame=R['au_stone']),
              windows=[(1, .3, dict(w=12, h=14, arch=True)), (1, .7, dict(w=12, h=14, arch=True))], extras=ga._crenel, pad_top=40, seed=352, **kw)
    # the stable (all countries): timber barn, half doors, hay in the loft, a horse looking out
    def stable_x(c, x, ry, wy, gy, w, dx, dw, L):
        for i in range(dx, dx + dw): c.set(i, gy - 18, R['wood'][4])
        hx = x + int(w * .78)
        c.rect(hx - 9, gy - 34, 18, 16, DARK)
        c.rect(hx - 4, gy - 32, 8, 10, R['brown'][2]); c.rect(hx - 2, gy - 36, 6, 6, R['brown'][3]); c.set(hx + 2, gy - 34, (10, 8, 8, 255)); c.vline(hx - 3, gy - 34, 4, R['dwood'][0])
        c.rect(x + 10, ry + 8, 24, 12, DARK); c.rect(x + 12, ry + 12, 20, 8, R['thatch'][3]); c.hline(x + 12, ry + 12, 20, R['thatch'][4])
        gb.lantern(c, dx - 8, gy - 40, L)
    gb.facade('stable', 150, [('plank', 48)], 46, 'thatch', wall='plaster', beam='dwood', base='cobble', roof_kind='thatch', door_at=.38,
              door_kw=dict(w=40, h=40, double=True, arch=False, rm=R['dwood'], frame=R['wood']), windows=[], extras=stable_x, seed=360)

def props(meta):
    def prop(name, w, h, fn, r=4):
        c = C(w, h); fn(c); c.outline(); c.save(out('env/%s.png' % name)); meta['props'][name] = {'w': w, 'h': h, 'r': r}
    def arch(c):
        st = R['ac_marble']; w, h = c.w, c.h
        c.rect(4, 22, w - 8, h - 24, st[3]); c.rect(4, 14, w - 8, 8, st[4]); c.hline(2, 13, w - 4, st[5]); c.hline(4, 21, w - 8, st[1])
        cx = w // 2; r = 16
        c.rect(cx - r, h - 44, 2 * r, 42, DARK); c.disc(cx, h - 44, r, DARK)
        for s in (-1, 1):
            c.rect(cx + s * 30 - 6, h - 40, 10, 22, DARK); c.disc(cx + s * 30 - 1, h - 40, 5, DARK)
            c.rect(cx + s * (r + 4) - 2, 22, 4, h - 24, st[5])
        for i in range(10, w - 10, 8): c.rect(i, 16, 4, 4, st[2])
        c.rect(cx - 18, 4, 36, 10, st[4]); c.disc(cx, 2, 4, R['gold'][4])
        for i in range(-14, 15, 7): c.vline(cx + i, 5, 8, R['gold'][2])
    prop('au_arch', 96, 92, arch, r=12)
    def column(c):
        st = R['ac_marble']
        c.rect(5, 6, 6, 50, st[4]); c.vline(5, 6, 50, st[5]); c.vline(10, 6, 50, st[2]); c.rect(3, 2, 10, 4, st[5]); c.rect(3, 56, 10, 4, st[3])
        c.disc(8, 0, 3, R['gold'][4])
    prop('au_column', 16, 62, column, r=4)
    def cypress_pot(c):
        c.rect(4, 22, 10, 8, R['ac_tile'][3]); c.hline(4, 22, 10, R['ac_tile'][5])
        for y in range(2, 22):
            hw = 1 + int(3.6 * math.sin(min(1, (y - 2) / 16.0) * math.pi * .6))
            for x in range(9 - hw, 9 + hw + 1): c.set(x, y, R['au_poplar'][3 + (1 if x < 9 else 0) - (1 if (x + y) % 5 == 0 else 0)])
    prop('au_planter', 18, 30, cypress_pot, r=4)
    def trough(c):
        c.rect(2, 8, 28, 8, R['wood'][2]); c.hline(2, 8, 28, R['wood'][4]); c.rect(4, 9, 24, 3, R['water'][3]); c.vline(4, 16, 4, R['wood'][1]); c.vline(27, 16, 4, R['wood'][1])
    prop('trough', 32, 20, trough, r=6)
    def gladius_rack(c):
        c.rect(2, 16, 22, 3, R['wood'][2]); c.vline(3, 4, 16, R['wood'][1]); c.vline(22, 4, 16, R['wood'][1])
        for i in (7, 12, 17): c.line(i, 2, i, 15, R['iron'][4]); c.hline(i - 1, 12, 3, R['gold'][3])
    prop('gladius_rack', 26, 22, gladius_rack, r=5)

def house_bits(meta):
    def prop(name, w, h, fn, r=0):
        c = C(w, h); fn(c); c.outline(); c.save(out('env/%s.png' % name)); meta['props'][name] = {'w': w, 'h': h, 'r': r}
    def stair(c):
        for k in range(6): c.rect(1 + k, 2 + k * 3, 14 - k, 3, R['wood'][4 - k % 2]); c.hline(1 + k, 4 + k * 3, 14 - k, R['wood'][1])
        c.vline(1, 0, 20, R['dwood'][2]); c.rect(0, 0, 3, 2, R['dwood'][3])
    prop('stair_up', 16, 22, stair)
    def trap(c): c.rect(1, 2, 14, 10, R['dwood'][2]); c.hline(1, 2, 14, R['wood'][3]); [c.vline(x, 2, 10, R['dwood'][1]) for x in (5, 10)]; c.disc(12, 7, 1.4, R['iron'][4])
    prop('trapdoor', 16, 14, trap)
    def idoor(c): c.rect(2, 0, 12, 22, R['dwood'][0]); c.rect(3, 1, 10, 21, R['wood'][2]); c.vline(8, 1, 21, R['wood'][1]); c.disc(11, 12, 1.2, R['gold'][4]); c.hline(1, 0, 14, R['wood'][4])
    prop('door_in', 16, 22, idoor)

def capital_more(meta):
    """v0.25 the bigger capital: obelisks and the chariot circus (stands, turning posts), an emperor on horseback, a
    great triumphal arch, roadside tombs, the domed Pantheon, the closed east gate's bronze doors, a castellum fountain."""
    def prop(name, w, h, fn, r=4):
        c = C(w, h); fn(c); c.outline(); c.save(out('env/%s.png' % name)); meta['props'][name] = {'w': w, 'h': h, 'r': r}
    st = R['ac_marble']
    def obelisk(c):
        w, h = c.w, c.h; cx = w // 2
        c.rect(cx - 9, h - 10, 18, 8, st[3]); c.hline(cx - 9, h - 10, 18, st[5]); c.rect(cx - 7, h - 14, 14, 4, st[4])
        for y in range(10, h - 14):
            hw = 3 + int((y - 10) / float(h - 24) * 3)
            c.hline(cx - hw, y, hw * 2, R['au_wall'][3] if 'au_wall' in R else st[3]); c.set(cx - hw, y, st[5]); c.set(cx + hw - 1, y, st[1])
            if y % 7 == 3: c.hline(cx - 1, y, 2, st[1])
        for j in range(8): c.hline(cx - (j * 3) // 8, 2 + j, max(1, (j * 6) // 8), R['gold'][4])
    prop('au_obelisk', 26, 92, obelisk, r=6)
    def stand(c):
        # a run of stone seating, tiers rising away from the track, a few spectators
        w, h = c.w, c.h
        for k in range(5):
            y = h - 6 - k * 5
            c.rect(0, y - 4, w, 5, st[3 - (k % 2)]); c.hline(0, y - 4, w, st[5])
        c.rect(0, 0, w, 3, R['au_wall'][2] if 'au_wall' in R else st[2])
        for i in range(3, w - 3, 5):
            k = (i * 7) % 5
            if (i * 13) % 3 == 0: continue
            col = [R['red'][3], R['blue'][3], R['white'][3], R['gold'][3], R['brown'][3]][(i * 3) % 5]
            y = h - 6 - k * 5 - 7
            c.rect(i, y + 2, 3, 3, col); c.rect(i, y, 3, 2, (196, 150, 112, 255))
    prop('au_stand', 48, 34, stand, r=0)
    def meta_post(c):
        for k, x in enumerate((3, 10, 17)):
            for y in range(4, 26):
                hw = 1 + (y - 4) // 8
                c.hline(x + 3 - hw, y, hw * 2, R['gold'][3 if y > 8 else 4])
        c.rect(0, 26, 24, 6, st[3]); c.hline(0, 26, 24, st[5])
    prop('au_meta', 24, 32, meta_post, r=6)
    def rider(c):
        # the last emperor on horseback, bronze gone green, on a marble plinth
        br = ramp('#1e3a32', '#2e5446', '#46705c', '#6a9478', '#9cbc9a')
        c.rect(6, 40, 36, 18, st[3]); c.hline(6, 40, 36, st[5]); c.rect(4, 56, 40, 4, st[2]); c.rect(12, 46, 24, 6, st[2])
        c.disc(24, 28, 11, br[2], ry=5); c.disc(15, 26, 4, br[2], ry=5)
        for x, y0 in ((15, 30), (19, 31), (29, 31), (33, 28)): c.line(x, y0, x + (2 if x == 33 else 0), 40, br[1])
        c.line(33, 26, 38, 16, br[2]); c.line(34, 27, 39, 17, br[2]); c.disc(40, 15, 3, br[3], ry=2)
        c.rect(22, 12, 6, 12, br[2]); c.disc(25, 9, 3, br[3]); c.line(28, 15, 36, 8, br[3])
        c.line(13, 24, 9, 34, br[1]); c.set(24, 23, br[4]); c.set(25, 13, br[4])
    prop('au_rider', 48, 60, rider, r=10)
    def triumph(c):
        w, h = c.w, c.h; cx = w // 2
        c.rect(6, 30, w - 12, h - 32, st[3]); c.rect(4, 18, w - 8, 12, st[4]); c.hline(2, 17, w - 4, st[5]); c.hline(4, 29, w - 8, st[1])
        c.rect(cx - 20, h - 58, 40, 56, DARK); c.disc(cx, h - 58, 20, DARK)
        for s in (-1, 1):
            c.rect(cx + s * 46 - 9, h - 50, 18, 40, DARK); c.disc(cx + s * 46, h - 50, 9, DARK)
            for xx in (cx + s * 28, cx + s * 64): c.rect(xx - 3, 30, 6, h - 32, st[5]); c.vline(xx + 2, 30, h - 32, st[2])
            c.rect(cx + s * 46 - 12, 36, 24, 10, st[2])
        for i in range(12, w - 12, 9): c.rect(i, 21, 5, 5, st[2])
        c.rect(cx - 30, 2, 60, 16, st[4]); c.hline(cx - 30, 2, 60, st[5])
        br = ramp('#2e5446', '#46705c', '#6a9478')
        for k in range(4): c.rect(cx - 22 + k * 11, 0, 6, 6, br[1]); c.rect(cx - 21 + k * 11, -2 if False else 0, 4, 2, br[2])
        c.rect(cx - 16, 7, 32, 6, R['gold'][2]); c.hline(cx - 14, 9, 28, R['gold'][4])
    prop('au_triumph', 160, 120, triumph, r=16)
    def tomb(c):
        w, h = c.w, c.h
        c.rect(4, 14, w - 8, h - 16, st[2]); c.hline(4, 14, w - 8, st[4]); c.rect(2, 10, w - 4, 4, st[4]); c.hline(2, 10, w - 4, st[5])
        c.rect(8, 18, w - 16, 8, st[1]); c.hline(10, 21, w - 20, st[3])
        for j in range(8): c.hline(w // 2 - j * 2, 2 + j, j * 4 + 1, st[3 if j > 1 else 5])
        c.rect(w // 2 - 3, h - 12, 6, 10, DARK)
    prop('au_tomb', 30, 40, tomb, r=7)
    def bronze_door(c):
        br = ramp('#3a2a14', '#5e4420', '#8a6a30', '#b8944a', '#dcc070')
        w, h = c.w, c.h
        c.rect(0, 0, w, h, br[1]); c.vline(w // 2, 0, h, br[0])
        for x0 in (2, w // 2 + 2):
            for y in range(4, h - 4, 10):
                for x in range(x0 + 2, x0 + w // 2 - 4, 6): c.disc(x, y, 1.2, br[4])
        c.rect(w // 2 - 6, h // 2 - 2, 12, 5, R['iron'][2]); c.hline(w // 2 - 6, h // 2 - 2, 12, R['iron'][4])
    prop('au_bronze_door', 34, 40, bronze_door, r=0)
    def castellum(c):
        w, h = c.w, c.h
        c.disc(w // 2, h - 12, w // 2 - 2, st[2], ry=10); c.disc(w // 2, h - 13, w // 2 - 6, R['water'][3], ry=7); c.disc(w // 2 - 6, h - 15, 5, R['water'][4], ry=2)
        c.rect(w // 2 - 12, 4, 24, h - 22, st[3]); c.hline(w // 2 - 12, 4, 24, st[5]); c.rect(w // 2 - 14, 2, 28, 3, st[4])
        for x in (w // 2 - 6, w // 2 + 4): c.rect(x, 12, 3, 8, DARK); c.vline(x + 1, 20, h - 34, R['water'][4])
    prop('au_castellum', 56, 52, castellum, r=14)
    temple(meta, 'au_pantheon', 200, 8, sun=False, steps=5, dome=True)
    insula(meta, 'au_insula_4', 124, 5, 340, shop=True)
    insula(meta, 'au_insula_5', 108, 4, 341, shop=False)

def build(meta):
    gb.META = meta
    buildings(meta)
    props(meta)
    house_bits(meta)
    capital_more(meta)
    import gen_horse; gen_horse.build(meta)

if __name__ == '__main__':
    p = out('world_meta.json')
    meta = json.load(open(p))
    build(meta)
    json.dump(meta, open(p, 'w'), indent=0)
    print('aurelium art:', [k for k in meta['buildings'] if k.startswith('au_') or k == 'stable'])

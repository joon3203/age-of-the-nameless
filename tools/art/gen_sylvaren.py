"""Sylvaren — the great western forest. Houses grown into silver-barked giants, moss roofs, blue lantern-light,
a moonwell shrine of pale stone, rune menhirs among the ferns. Darker and older than the Runheim elf camp.
Adds its sprites to assets/gen and its sizes to world_meta.json.

Run:  python3 tools/art/gen_sylvaren.py          (gen_world.main() also calls build(meta))
"""
from pix import *
import json, math, random
import gen_buildings as gb

R['syl_bark'] = ramp('#1c1e22', '#2f3337', '#474d50', '#646b6c', '#848b88', '#a8aea6')
R['syl_moss'] = ramp('#102420', '#18362c', '#245038', '#386c46', '#548c58', '#7cac70')
R['syl_leaf'] = ramp('#0c1a1c', '#13282a', '#1c3a36', '#2a5246', '#3e6c56', '#5c8c6a')
R['syl_glow'] = ramp('#1a4a5c', '#2a7890', '#4aa8c0', '#84d4e4', '#c8f2f8', '#f4feff')
R['syl_stone'] = ramp('#3a3e44', '#5a6068', '#80878e', '#a8afb4', '#cdd2d4', '#eceff0')
DARK = hexc('#0e1418')

def lantern(c, x, y, L):
    c.vline(x, y - 8, 8, R['syl_bark'][1]); c.rect(x - 2, y, 5, 6, R['syl_glow'][3]); c.rect(x - 1, y + 1, 3, 4, R['syl_glow'][5])
    c.hline(x - 2, y, 5, R['syl_bark'][2]); c.hline(x - 2, y + 6, 5, R['syl_bark'][1]); L.append([x, y + 3, 'magic'])

def tree_house(name, w, h, trunk_half, crown, door_w, seed, platform=True, windows=2, meta=None):
    """A giant silver tree with a door in its roots, round lit windows, a ring walk and hanging lanterns."""
    c = C(w, h); L = []; cx = w // 2; base = h - 6
    rnd = random.Random(seed)
    top = int(h * .38)
    for j in range(top, base):
        t = (j - top) / float(base - top); half = int(trunk_half + (t ** 3) * trunk_half * 1.3)
        for i in range(-half, half + 1):
            u = i / float(half); l = (1 - u * u) ** .5 * .85 - u * .45
            k = max(0, min(5, int(l * 6)))
            if (i * 3 + j // 3) % 9 == 0 or (i + 40) % 7 == 0: k = max(0, k - 2)            # bark furrows, running down the trunk
            if (j * 7 + i) % 23 == 0 and u < 0: k = min(5, k + 1)
            if (i * 13 + j * 5) % 31 == 0: k = min(5, k + 2)
            c.set(cx + i, j, R['syl_bark'][k])
        if j > base - 14:                                              # moss on the root flare
            for i in range(-half, half + 1):
                if (i * 5 + j * 3) % 4 == 0: c.set(cx + i, j, R['syl_moss'][2 + (i + j) % 2])
    for (dx, l_) in ((-1, 1), (1, -1)):                               # two great roots
        for s in range(18):
            x = cx + dx * (trunk_half + s); y = base - 6 + s // 3
            for d in range(4 - s // 6): c.set(x, y - d, R['syl_bark'][2 + (1 if dx < 0 else -1)])
    for _ in range(crown):                                             # canopy, dark and layered
        px = cx + rnd.randint(-w // 2 + 18, w // 2 - 18); py = rnd.randint(16, top + 14)
        c.shaded_disc(px, py, rnd.randint(16, 26), R['syl_leaf'], ry=rnd.randint(11, 17), lo=1)
    for _ in range(crown // 2 + 2):
        px = cx + rnd.randint(-w // 3, w // 3); py = rnd.randint(10, top)
        c.shaded_disc(px, py, rnd.randint(13, 20), R['syl_moss'], ry=rnd.randint(9, 13), lo=1)
    for _ in range(18): c.set(cx + rnd.randint(-w // 2 + 8, w // 2 - 8), rnd.randint(8, top + 10), R['syl_glow'][4])   # motes
    if platform:
        py = top + 30
        c.rect(cx - trunk_half - 22, py, (trunk_half + 22) * 2, 4, R['dwood'][3]); c.hline(cx - trunk_half - 22, py, (trunk_half + 22) * 2, R['wood'][4])
        for i in range(cx - trunk_half - 20, cx + trunk_half + 21, 6): c.vline(i, py - 8, 8, R['wood'][2])
        c.hline(cx - trunk_half - 22, py - 8, (trunk_half + 22) * 2, R['wood'][3])
        for lx in (cx - trunk_half - 16, cx + trunk_half + 16): lantern(c, lx, py + 6, L)
    gb.door(c, cx - door_w // 2, base - 34, door_w, 32, rm=R['dwood'], frame=R['syl_bark'])
    for k in range(windows):
        wx = cx + (-1 if k % 2 == 0 else 1) * (trunk_half // 2 + 4); wy = base - 54 - k * 22
        c.disc(wx, wy, 5, DARK); c.disc(wx, wy, 4, R['syl_glow'][2]); c.set(wx - 1, wy - 1, R['syl_glow'][4]); L.append([wx, wy, 'magic'])
    lantern(c, cx - door_w // 2 - 7, base - 30, L)
    gb.drop_shadow(c, cx - w // 2 + 10, base, w - 20); c.outline(); c.save(out('bld/%s.png' % name))
    meta['buildings'][name] = {'w': c.w, 'h': c.h, 'door_x': cx, 'base_h': 40, 'lights': L, 'smoke': []}

def _moss_roof_extras(c, x, ry, wy, gy, w, dx, dw, L):
    # ferns and lanterns at the door, moss creeping down the eaves
    for i in range(x - 4, x + w + 4):
        for j in range(3 + (i * 7) % 5): c.set(i, wy - 2 + j, R['syl_moss'][2 + (i + j) % 3])
    for px in (dx - 12, dx + dw + 6):
        for k in range(5): c.line(px + 3, gy - 2, px + 3 + (k - 2) * 3, gy - 10 + abs(k - 2), R['syl_moss'][3 + k % 2])
    lantern(c, dx - 8, gy - 44, L); lantern(c, dx + dw + 7, gy - 44, L)

def _antlers(c, x, ry, wy, gy, w, dx, dw, L):
    _moss_roof_extras(c, x, ry, wy, gy, w, dx, dw, L)
    mx = dx + dw // 2; y = gy - 48
    for s in (-1, 1):
        c.line(mx, y, mx + s * 10, y - 8, R['syl_stone'][5]); c.line(mx + s * 5, y - 4, mx + s * 5, y - 11, R['syl_stone'][5]); c.line(mx + s * 9, y - 7, mx + s * 13, y - 12, R['syl_stone'][4])
    c.disc(mx, y + 1, 2, R['syl_stone'][4])

def buildings(meta):
    tree_house('syl_hall', 208, 240, 24, 13, 26, 401, windows=3, meta=meta)
    tree_house('syl_house_a', 120, 168, 15, 8, 18, 402, platform=False, windows=1, meta=meta)
    tree_house('syl_house_b', 132, 180, 17, 9, 18, 403, windows=2, meta=meta)
    kw = dict(wall=R['syl_bark'], beam='dwood', base='syl_stone', roof_kind='thatch')
    gb.facade('syl_inn', 150, [('stone', 16), ('timber', 34)], 50, 'syl_moss', door_at=.5, door_kw=dict(w=26, h=34, double=True, rm=R['dwood'], frame=R['syl_bark']),
              windows=[(0, xr, dict(w=12, h=12, arch=True, frame=R['syl_bark'])) for xr in (.16, .32, .68, .84)], extras=_moss_roof_extras, sign='mug', seed=410, pattern='|', **kw)
    gb.facade('syl_lodge', 124, [('stone', 18), ('plank', 32)], 44, 'syl_moss', door_at=.4, door_kw=dict(w=22, h=32, rm=R['dwood'], frame=R['syl_bark']),
              windows=[(0, .78, dict(w=14, h=12, frame=R['syl_bark']))], extras=_antlers, seed=411, **kw)
    # the moonwell shrine: a ring of pale standing arches around a pool, a crescent on the keystone
    c = C(132, 120); L = []; cx = 66; base = 114; st = R['syl_stone']
    c.disc(cx, base - 14, 40, R['syl_moss'][1], ry=12); c.disc(cx, base - 14, 26, R['syl_glow'][1], ry=7); c.disc(cx, base - 15, 20, R['syl_glow'][2], ry=5)
    c.disc(cx - 6, base - 16, 6, R['syl_glow'][4], ry=1.5); L.append([cx, base - 14, 'magic'])
    for (px, hh) in ((-48, 54), (-30, 66), (30, 66), (48, 54)):
        x0 = cx + px - 4
        c.rect(x0, base - 14 - hh, 9, hh, st[3]); c.vline(x0, base - 14 - hh, hh, st[5]); c.vline(x0 + 8, base - 14 - hh, hh, st[1])
        for j in range(base - 10 - hh, base - 14, 9): c.hline(x0 + 1, j, 7, st[2])
        c.rect(x0 + 3, base - 4 - hh, 3, 4, R['syl_glow'][3])
        for k in range(6): c.set(x0 + (k * 5) % 9, base - 20 - k * 6, R['syl_moss'][3])
    # the great arch over the door
    for i in range(-24, 25):
        y = base - 82 + int((i / 24.0) ** 2 * 14)
        c.rect(cx + i, y, 1, 7, st[4] if i < 0 else st[3]); c.set(cx + i, y, st[5])
    c.disc(cx, base - 84, 6, st[4]); c.disc(cx + 2, base - 85, 5, st[3]); c.disc(cx - 1, base - 84, 3.5, R['syl_glow'][4]); c.disc(cx + 1, base - 85, 3.5, st[3])
    for x0 in (cx - 26, cx + 20):
        c.rect(x0, base - 76, 7, 62, st[4]); c.vline(x0, base - 76, 62, st[5]); c.vline(x0 + 6, base - 76, 62, st[1])
    gb.door(c, cx - 10, base - 46, 20, 32, rm=R['syl_bark'], frame=st)
    c.rect(cx - 30, base - 14, 60, 3, st[4]); c.hline(cx - 30, base - 14, 60, st[5])
    lantern(c, cx - 36, base - 40, L); lantern(c, cx + 36, base - 40, L)
    gb.drop_shadow(c, cx - 48, base, 96); c.outline(); c.save(out('bld/syl_shrine.png'))
    meta['buildings']['syl_shrine'] = {'w': c.w, 'h': c.h, 'door_x': cx, 'base_h': 40, 'lights': L, 'smoke': []}

def props(meta):
    def prop(name, w, h, fn, r=4, extra=None):
        c = C(w, h); fn(c); c.outline(); c.save(out('env/%s.png' % name)); meta['props'][name] = {'w': w, 'h': h, 'r': r}
        if extra: meta['props'][name].update(extra)
    def silver_tree(c):
        w, h = c.w, c.h; cx = w // 2; rnd = random.Random(9)
        for j in range(30, h - 3):
            half = 3 + int(((j - 30) / float(h - 33)) ** 3 * 4)
            for i in range(-half, half + 1):
                u = i / float(half); k = max(0, min(5, int(((1 - u * u) ** .5 * .8 - u * .4) * 6)))
                if (j + i * 2) % 7 == 0: k = max(0, k - 2)
                c.set(cx + i, j, R['syl_bark'][k])
        for _ in range(7): c.shaded_disc(cx + rnd.randint(-16, 16), rnd.randint(10, 34), rnd.randint(9, 14), R['syl_leaf'], ry=rnd.randint(7, 10), lo=1)
        for _ in range(4): c.shaded_disc(cx + rnd.randint(-12, 12), rnd.randint(6, 24), rnd.randint(7, 11), R['syl_moss'], ry=rnd.randint(5, 8), lo=1)
    prop('syl_tree', 48, 78, silver_tree, r=4)
    def lantern_post(c):
        c.vline(5, 6, 22, R['syl_bark'][2]); c.vline(6, 6, 22, R['syl_bark'][1]); c.hline(5, 6, 6, R['syl_bark'][3]); c.vline(10, 6, 3, R['syl_bark'][1])
        c.rect(8, 9, 5, 6, R['syl_glow'][3]); c.rect(9, 10, 3, 4, R['syl_glow'][5]); c.rect(3, 27, 6, 2, R['syl_stone'][2])
    prop('syl_lantern', 14, 30, lantern_post, r=3, extra={'h': 30})
    def fern(c):
        for k in range(7):
            a = -math.pi * (0.1 + k / 6.0 * 0.8)
            for s in range(10):
                x = 9 + math.cos(a) * s; y = 13 + math.sin(a) * s * .7 + (s / 10.0) ** 2 * 4
                c.set(x, y, R['syl_moss'][4 if s < 5 else 3]); c.set(x, y + 1, R['syl_moss'][2])
    prop('syl_fern', 18, 16, fern, r=3)
    def menhir(c):
        st = R['syl_stone']
        for j in range(4, 36):
            half = 5 - abs(j - 20) // 9
            for i in range(-half, half + 1): c.set(8 + i, j, st[4 if i < 0 else (3 if i == 0 else 2)])
        for (x, y) in ((7, 10), (8, 11), (9, 12), (8, 16), (7, 17), (9, 18), (8, 22), (8, 23), (7, 24)): c.set(x, y, R['syl_glow'][4])
        for k in range(6): c.set(4 + k * 2, 34 - (k % 2), R['syl_moss'][3])
    prop('syl_menhir', 16, 38, menhir, r=4)
    def shrooms(c):
        for (x, y, r_) in ((4, 9, 2.6), (10, 11, 2.0), (15, 8, 3.0), (8, 5, 1.8)):
            c.vline(int(x), int(y), 3, R['syl_stone'][4]); c.disc(x, y, r_, R['syl_glow'][2], ry=r_ * .6); c.set(int(x - 1), int(y - 1), R['syl_glow'][4])
    prop('syl_shrooms', 20, 14, shrooms, r=3)

def build(meta):
    gb.META = meta
    buildings(meta)
    props(meta)

if __name__ == '__main__':
    p = out('world_meta.json')
    meta = json.load(open(p))
    build(meta)
    json.dump(meta, open(p, 'w'), indent=0)
    print('sylvaren art:', [k for k in meta['buildings'] if k.startswith('syl_')])

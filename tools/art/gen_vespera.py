"""Vespera — the warm inner sea. Whitewashed walls, terracotta roofs, blue shutters, a domed guild hall;
cypress, palm and olive instead of pine. Adds its sprites to assets/gen and its sizes to world_meta.json.

Run:  python3 tools/art/gen_vespera.py          (gen_world.main() also calls build(meta))
"""
from pix import *
import json, math, random
import gen_buildings as gb

# sun-bleached palette
R['ves_wall'] = ramp('#8e8676', '#bdb4a0', '#ebe5d4', '#f6f1e2', '#fffdf5')
R['ves_stone'] = ramp('#6a6258', '#8e8576', '#b0a692', '#cfc5ae', '#e6dcc6', '#f6eedc')
R['ves_roof'] = ramp('#5c2416', '#8c3a20', '#b9552e', '#d9753c', '#ee9c58', '#f9c688')
R['ves_blue'] = ramp('#16304e', '#22507c', '#3478a8', '#58a4cc', '#90cfe6', '#c8ecf4')
R['ves_dome'] = ramp('#1c4a52', '#2a6e72', '#3c9690', '#62bca8', '#98dcc0', '#d0f4dc')
R['ves_leaf'] = ramp('#14261c', '#1c3a26', '#285232', '#3a6e3e', '#56904c', '#7cb060')
R['ves_olive'] = ramp('#2a3428', '#42523c', '#607252', '#84946c', '#a8b68c', '#ccd6b0')
R['ves_palm'] = ramp('#16321c', '#205028', '#2e7434', '#489a40', '#74bc52', '#a8dc72')

W1 = lambda xr, **k: (1, xr, k)
W0 = lambda xr, **k: (0, xr, k)
W2 = lambda xr, **k: (2, xr, k)

def _awning(col):
    def fn(c, x, ry, wy, gy, w, dx, dw, L):
        # striped cloth awning over the door, potted flowers either side
        rm = R[col]; ay = gy - 46
        for i in range(dw + 16):
            for j in range(7):
                c.set(dx - 8 + i, ay + j, (rm[4] if (i // 4) % 2 == 0 else R['ves_wall'][4]) if j < 6 else rm[1])
        for px in (dx - 12, dx + dw + 6):
            c.rect(px, gy - 9, 6, 6, R['ves_roof'][2]); c.hline(px, gy - 9, 6, R['ves_roof'][4])
            c.disc(px + 3, gy - 12, 3.2, R['ves_leaf'][3]); c.set(px + 2, gy - 14, R['pink'][4]); c.set(px + 4, gy - 12, R['gold'][4])
    return fn

def _dome(c, x, ry, wy, gy, w, dx, dw, L):
    # a copper-green dome on a drum, with a gilt finial, and a colonnaded porch
    cx = x + w // 2; base = ry + 2
    c.rect(cx - 24, base - 10, 48, 12, R['ves_wall'][2]); c.hline(cx - 24, base - 10, 48, R['ves_wall'][4])
    for i in range(-20, 21, 8): c.rect(cx + i - 1, base - 8, 3, 8, GLASS_DARK)
    c.shaded_disc(cx, base - 10, 22, R['ves_dome'], ry=20, lo=1)
    for j in range(base - 10, base + 2):
        for i in range(cx - 26, cx + 27):
            pass
    c.rect(cx - 26, base - 10, 52, 3, R['ves_wall'][3]); c.hline(cx - 26, base - 8, 52, R['ves_wall'][1])
    c.vline(cx, base - 38, 8, R['gold'][3]); c.disc(cx, base - 39, 2, R['gold'][4])
    for i in (-3, -1, 1, 3):
        px = dx + dw // 2 + i * 11
        c.rect(px - 2, gy - 46, 4, 44, R['ves_wall'][3]); c.vline(px - 2, gy - 46, 44, R['ves_wall'][4]); c.vline(px + 1, gy - 46, 44, R['ves_wall'][1])
        c.rect(px - 3, gy - 48, 6, 3, R['ves_wall'][4]); c.rect(px - 3, gy - 3, 6, 3, R['ves_wall'][2])
    c.rect(dx + dw // 2 - 38, gy - 54, 76, 6, R['ves_wall'][3]); c.hline(dx + dw // 2 - 38, gy - 54, 76, R['ves_wall'][4]); c.hline(dx + dw // 2 - 38, gy - 49, 76, R['ves_wall'][1])

def _flag(col):
    def fn(c, x, ry, wy, gy, w, dx, dw, L):
        # the customs house flies the harbour colours and keeps a brass scale over the door
        fx = x + w - 16
        c.vline(fx, ry - 26, 30, R['wood'][1])
        for j in range(10):
            for i in range(14):
                if i < 14 - abs(j - 5) * .6: c.set(fx + 1 + i, ry - 25 + j + int(math.sin(i / 3.0) * 1.2), R[col][4 if j < 5 else 3])
        mx = dx + dw // 2
        c.hline(mx - 7, gy - 46, 15, R['gold'][3]); c.vline(mx, gy - 49, 4, R['gold'][4])
        c.rect(mx - 8, gy - 44, 4, 2, R['gold'][2]); c.rect(mx + 5, gy - 44, 4, 2, R['gold'][2])
    return fn

GLASS_DARK = hexc('#1c2a3a')

def buildings():
    wall = R['ves_wall']
    kw = dict(wall=wall, beam='ves_stone', base='ves_stone', roof_kind='shingle')
    door_blue = dict(rm=R['ves_blue'], frame=R['ves_stone'])
    # row houses: two storeys of whitewash on a pale stone foot
    hv = [('ves_house_a', 96, 'ves_blue', 40, .3), ('ves_house_b', 104, 'teal', 44, .5), ('ves_house_c', 92, 'ves_blue', 38, .7), ('ves_house_d', 110, 'red', 46, .4)]
    for i, (nm, w, sh, rh, da) in enumerate(hv):
        gb.facade(nm, w, [('stone', 14), ('plaster', 30), ('plaster', 34)], rh, 'ves_roof', door_at=da, door_kw=dict(w=20, h=32, **door_blue),
                  windows=[W2(.25, shutter=sh, box=i % 2 == 0, arch=True), W2(.75, shutter=sh, box=i % 2 == 1, arch=True),
                           W1(.78 if da < .5 else .22, w=14, h=14, shutter=sh)],
                  chimneys=[(int(w * .7), 14)], seed=210 + i, **kw)
    gb.facade('ves_tavern', 156, [('stone', 16), ('plaster', 34), ('plaster', 36)], 50, 'ves_roof', door_at=.5,
              door_kw=dict(w=28, h=36, double=True, **door_blue),
              windows=[W2(.14, shutter='ves_blue', arch=True), W2(.38, shutter='ves_blue', arch=True), W2(.62, shutter='ves_blue', arch=True), W2(.86, shutter='ves_blue', arch=True),
                       W1(.16, w=16, h=16), W1(.84, w=16, h=16)],
              chimneys=[(26, 18), (124, 18)], sign='mug', extras=_awning('ves_blue'), seed=220, **kw)
    gb.facade('ves_customs', 148, [('stone', 20), ('plaster', 34), ('plaster', 32)], 44, 'ves_roof', door_at=.5,
              door_kw=dict(w=26, h=36, double=True, rm=R['dwood'], frame=R['ves_stone']),
              windows=[W2(.16, arch=True), W2(.38, arch=True), W2(.62, arch=True), W2(.84, arch=True), W1(.18, w=14, h=18, arch=True), W1(.82, w=14, h=18, arch=True)],
              extras=_flag('ves_blue'), seed=221, **kw)
    gb.facade('ves_guild', 176, [('stone', 18), ('plaster', 40), ('plaster', 30)], 34, 'ves_roof', door_at=.5,
              door_kw=dict(w=28, h=38, double=True, rm=R['dwood'], frame=R['ves_stone']),
              windows=[W2(.12, arch=True), W2(.3, arch=True), W2(.7, arch=True), W2(.88, arch=True), W1(.12, w=14, h=20, arch=True), W1(.88, w=14, h=20, arch=True)],
              extras=_dome, pad_top=52, seed=222, **kw)
    gb.facade('ves_glass', 108, [('stone', 14), ('plaster', 34), ('plaster', 30)], 40, 'ves_roof', door_at=.32,
              door_kw=dict(w=20, h=32, **door_blue),
              windows=[W2(.25, shutter='teal', arch=True), W2(.75, shutter='teal', arch=True), W1(.72, w=26, h=20)],
              chimneys=[(80, 20)], extras=_awning('teal'), seed=223, **kw)

def props(meta):
    def prop(name, w, h, fn, r=4, extra=None):
        c = C(w, h); fn(c); c.outline(); c.save(out('env/%s.png' % name))
        meta['props'][name] = {'w': w, 'h': h, 'r': r}
        if extra: meta['props'][name].update(extra)
    def cypress(c):
        # a dark flame of a tree
        w, h = c.w, c.h; cx = w / 2.0; lf = R['ves_leaf']
        c.rect(int(cx) - 1, h - 8, 3, 8, R['wood'][1])
        for y in range(2, h - 6):
            t = (y - 2) / float(h - 8)
            hw = 1.2 + 6.2 * math.sin(min(1.0, t * 1.15) * math.pi * .58)
            for x in range(int(cx - hw), int(cx + hw) + 1):
                u = (x + .5 - cx) / max(hw, .5)
                k = 3 + (1 if u < -.35 else 0) - (1 if u > .3 else 0) - (1 if u > .7 else 0)
                if (x * 5 + y * 3) % 7 == 0: k -= 1
                if (x + y * 2) % 9 == 0 and u < 0: k += 1
                c.set(x, y, lf[max(0, min(5, k))])
    prop('cypress', 20, 66, cypress, r=3)
    def palm(c):
        w, h = c.w, c.h; pm = R['ves_palm']
        # leaning ringed trunk
        for j in range(40):
            x = w // 2 - 2 + int(4 * math.sin(j / 40.0 * 1.4)); y = h - 3 - j
            for i in range(4):
                c.set(x + i, y, R['brown'][(3 if i == 0 else (2 if i < 3 else 1)) - (1 if j % 4 == 0 else 0)])
        tx = w // 2 + 2; ty = h - 44
        for k in range(9):
            a = -math.pi * (0.02 + k / 8.0 * 0.96); L = 19 + (k % 2) * 3
            for s in range(L):
                t = s / float(L)
                x = tx + math.cos(a) * s; y = ty + math.sin(a) * s * .75 + t * t * 13
                for d in (-1, 0, 1):
                    c.set(int(x), int(y + d), pm[max(0, min(5, (4 if d < 0 else (3 if d == 0 else 1)) - (1 if t > .75 else 0) + (1 if k in (2, 3) and d <= 0 else 0)))])
                if s % 2 == 0 and t > .2: c.set(int(x), int(y + 2), pm[1])
        c.disc(tx, ty + 2, 2.4, R['brown'][3]); c.disc(tx - 3, ty + 4, 1.6, R['orange'][3])
    prop('palm', 46, 64, palm, r=3)
    def olive(c):
        w, h = c.w, c.h; ol = R['ves_olive']; r = random.Random(7)
        for j in range(16):
            y = h - 3 - j; x0 = w // 2 - 3 + int(2 * math.sin(j / 4.0))
            for i in range(6 if j < 4 else 5): c.set(x0 + i, y, R['wood'][2 if i in (1, 2) else 1])
        c.line(w // 2, h - 16, w // 2 - 9, h - 26, R['wood'][1]); c.line(w // 2, h - 16, w // 2 + 10, h - 27, R['wood'][1])
        clumps = [(w / 2.0 + r.uniform(-15, 15), h - 30 + r.uniform(-9, 7), r.uniform(4.5, 7.5)) for _ in range(16)]
        clumps.sort(key=lambda q: -q[1])
        for (bx, by, rd) in clumps:
            for j in range(int(by - rd - 1), int(by + rd + 2)):
                for i in range(int(bx - rd - 1), int(bx + rd + 2)):
                    u = (i - bx) / rd; v = (j - by) / rd; dd = u * u + v * v
                    if dd > 1 or (dd > .7 and (i * 7 + j * 13) % 5 < 2): continue
                    l = -u * .6 - v * .75 + (1 - dd) * .35
                    k = 4 if l > .55 else (3 if l > .15 else (2 if l > -.3 else 1))
                    if (i * 3 + j * 5) % 11 == 0: k = min(5, k + 1)
                    c.set(i, j, ol[k])
    prop('olive', 52, 50, olive, r=4)
    def amphora(c):
        rm = R['ves_roof']
        c.shaded_disc(6, 9, 4.2, rm, ry=5, lo=1); c.rect(4, 2, 4, 3, rm[3]); c.hline(3, 1, 6, rm[4]); c.set(2, 5, rm[2]); c.set(9, 5, rm[2])
    prop('amphora', 12, 16, amphora, r=3)
    def flowerbox(c):
        c.rect(1, 8, 22, 6, R['ves_stone'][2]); c.hline(1, 8, 22, R['ves_stone'][4]); c.hline(1, 13, 22, R['ves_stone'][0])
        for i in range(8):
            x = 3 + i * 2.6; c.disc(x, 6 - (i % 2), 2.4, R['ves_leaf'][3 + (i % 2)])
            c.set(int(x), 4 - (i % 2), [R['pink'][4], R['gold'][4], R['red'][4], R['white'][4]][i % 4])
    prop('flowerbox', 24, 15, flowerbox, r=5)
    def stall(col):
        def fn(c):
            rm = R[col]
            c.rect(4, 22, 34, 10, R['wood'][2]); c.hline(4, 22, 34, R['wood'][4]); c.rect(5, 30, 3, 4, R['wood'][1]); c.rect(34, 30, 3, 4, R['wood'][1])
            c.vline(5, 6, 16, R['wood'][1]); c.vline(36, 6, 16, R['wood'][1])
            for i in range(38):
                for j in range(9):
                    c.set(2 + i, 2 + j + (1 if i % 8 in (0, 7) and j > 6 else 0), (rm[4] if (i // 5) % 2 == 0 else R['ves_wall'][4]) if j < 8 else rm[1])
            for i, cc in enumerate((R['orange'][3], R['gold'][4], R['red'][3], R['ves_palm'][4], R['ves_blue'][4])):
                c.disc(9 + i * 6, 20, 2.2, cc); c.set(8 + i * 6, 19, R['white'][4])
        return fn
    prop('ves_stall_blue', 42, 34, stall('ves_blue'), r=14)
    prop('ves_stall_gold', 42, 34, stall('gold'), r=14)

def _flag_only(col):
    def fn(c, x, ry, wy, gy, w, dx, dw, L):
        # the harbour watch: colours on the roof, a lantern by the door, iron bars on the cell window
        fx = x + w - 16
        c.vline(fx, ry - 26, 30, R['wood'][1])
        for j in range(10):
            for i in range(14):
                if i < 14 - abs(j - 5) * .6: c.set(fx + 1 + i, ry - 25 + j + int(math.sin(i / 3.0) * 1.2), R[col][4 if j < 5 else 3])
        gb.lantern(c, dx - 9, gy - 40, L)
        bx = x + int(w * .8) - 9
        c.rect(bx, gy - 30, 18, 16, GLASS_DARK); c.rect(bx - 1, gy - 31, 20, 2, R['ves_stone'][4]); c.rect(bx - 1, gy - 14, 20, 2, R['ves_stone'][1])
        for i in range(2, 18, 4): c.vline(bx + i, gy - 30, 16, R['iron'][3])
    return fn

def _shrine(c, x, ry, wy, gy, w, dx, dw, L):
    # a whitewashed sea chapel: one blue dome, a bell gable, a wave-and-star over the door
    cx = x + int(w * .62); base = ry + 3
    c.rect(cx - 20, base - 8, 40, 9, R['ves_wall'][3]); c.hline(cx - 20, base - 8, 40, R['ves_wall'][4]); c.hline(cx - 20, base, 40, R['ves_wall'][1])
    c.shaded_disc(cx, base - 8, 18, R['ves_blue'], ry=17, lo=1)
    c.rect(cx - 20, base - 8, 40, 9, R['ves_wall'][3]); c.hline(cx - 20, base - 8, 40, R['ves_wall'][4]); c.hline(cx - 20, base, 40, R['ves_wall'][1])
    for i in (-12, 0, 12): c.rect(cx + i - 1, base - 6, 3, 5, GLASS_DARK)
    c.vline(cx, base - 34, 9, R['gold'][3]); c.disc(cx, base - 35, 2, R['gold'][4]); c.hline(cx - 3, base - 30, 7, R['gold'][4])
    # bell gable
    bx = x + int(w * .2)
    c.rect(bx - 9, wy - 30, 18, 32, R['ves_wall'][3]); c.vline(bx - 9, wy - 30, 32, R['ves_wall'][4]); c.vline(bx + 8, wy - 30, 32, R['ves_wall'][1])
    for i in range(10): c.hline(bx - 9 + i, wy - 31 - i, 18 - i * 2, R['ves_wall'][4 if i < 8 else 3])
    c.rect(bx - 5, wy - 24, 10, 14, GLASS_DARK); c.disc(bx, wy - 26, 5, GLASS_DARK)
    c.disc(bx, wy - 18, 3.2, R['gold'][3]); c.rect(bx - 3, wy - 18, 7, 3, R['gold'][3]); c.hline(bx - 4, wy - 15, 9, R['gold'][4]); c.set(bx, wy - 13, R['gold'][2])
    c.vline(bx, wy - 46, 6, R['gold'][3]); c.hline(bx - 2, wy - 44, 5, R['gold'][4])
    # wave and star over the door
    mx = dx + dw // 2
    for i in range(-9, 10): c.set(mx + i, gy - 48 + int(round(math.sin(i / 2.2) * 1.6)), R['ves_blue'][3])
    c.set(mx, gy - 53, R['gold'][4]); c.hline(mx - 1, gy - 52, 3, R['gold'][4]); c.set(mx, gy - 51, R['gold'][4])
    # blue step and potted oleander
    c.rect(dx - 6, gy - 3, dw + 12, 3, R['ves_stone'][4])
    for px in (dx - 14, dx + dw + 8):
        c.rect(px, gy - 9, 6, 6, R['ves_blue'][2]); c.hline(px, gy - 9, 6, R['ves_blue'][4])
        c.disc(px + 3, gy - 13, 3.6, R['ves_leaf'][3]); c.set(px + 2, gy - 15, R['pink'][4]); c.set(px + 4, gy - 13, R['pink'][3]); c.set(px + 1, gy - 12, R['white'][4])

def _palace(c, x, ry, wy, gy, w, dx, dw, L):
    # the Pearl Palace: a royal-blue dome between two belvedere towers, an arcade along the ground floor
    wl = R['ves_wall']; cx = x + w // 2
    for tx in (x + 22, x + w - 22):
        c.rect(tx - 15, ry - 30, 30, wy - ry + 30, wl[3]); c.vline(tx - 15, ry - 30, wy - ry + 30, wl[4]); c.vline(tx - 14, ry - 30, wy - ry + 30, wl[4])
        c.vline(tx + 14, ry - 30, wy - ry + 30, wl[1]); c.vline(tx + 13, ry - 30, wy - ry + 30, wl[2])
        c.rect(tx - 17, ry - 33, 34, 4, wl[4]); c.hline(tx - 17, ry - 30, 34, wl[1])
        for i in (-8, 0, 8):
            c.rect(tx + i - 2, ry - 24, 5, 12, GLASS_DARK); c.disc(tx + i, ry - 24, 2.4, GLASS_DARK); c.rect(tx + i - 2, ry - 13, 5, 1, wl[4])
        c.rect(tx - 4, ry - 4, 8, 14, GLASS_DARK); c.disc(tx, ry - 4, 4, GLASS_DARK); L.append([tx, ry + 3])
        c.shaded_disc(tx, ry - 33, 13, R['ves_roof'], ry=11, lo=1)
        c.rect(tx - 17, ry - 33, 34, 4, wl[4]); c.hline(tx - 17, ry - 30, 34, wl[1])
        c.vline(tx, ry - 52, 8, R['gold'][3]); c.disc(tx, ry - 53, 1.6, R['gold'][4])
        for j in range(7):
            for i in range(10):
                if i < 10 - abs(j - 3) * .8: c.set(tx + 1 + i, ry - 52 + j + int(math.sin(i / 2.5) * 1.1), R['ves_blue'][4 if j < 4 else 3])
    base = ry + 2
    c.rect(cx - 34, base - 14, 68, 16, wl[2]); c.hline(cx - 34, base - 14, 68, wl[4])
    c.shaded_disc(cx, base - 14, 31, R['ves_blue'], ry=28, lo=1)
    for a in range(-3, 4):                      # gilt ribs
        for j in range(26):
            t = j / 26.0; rx = 31 * (1 - (1 - t) ** 2) ** .5 * (a / 3.5)
            c.set(int(cx + rx * .98), base - 14 - 28 + j + int((1 - t) * 0), R['gold'][3] if j % 3 else R['gold'][4])
    c.rect(cx - 36, base - 14, 72, 16, wl[3]); c.hline(cx - 36, base - 14, 72, wl[4]); c.hline(cx - 36, base + 1, 72, wl[1])
    for i in range(-28, 29, 8): c.rect(cx + i - 2, base - 11, 4, 10, GLASS_DARK); c.disc(cx + i, base - 11, 2, GLASS_DARK)
    c.rect(cx - 3, base - 50, 6, 8, wl[4]); c.disc(cx, base - 52, 4, R['gold'][3]); c.vline(cx, base - 62, 8, R['gold'][3]); c.disc(cx, base - 63, 2, R['gold'][4])
    # ground arcade: arches on slim columns either side of the gate
    for side in (-1, 1):
        for k in range(1, 5):
            ax = dx + dw // 2 + side * (20 + k * 21)
            if abs(ax - (x + (22 if side < 0 else w - 22))) < 14: continue
            c.rect(ax - 7, gy - 34, 14, 31, GLASS_DARK); c.disc(ax, gy - 34, 7, GLASS_DARK)
            for j in range(8):
                hw = int((49 - (7 - j) ** 2) ** .5)
                c.set(ax - hw - 1, gy - 41 + j, wl[4]); c.set(ax + hw, gy - 41 + j, wl[1])
            c.rect(ax - 10, gy - 34, 3, 31, wl[4]); c.rect(ax + 7, gy - 34, 3, 31, wl[2])
            c.rect(ax - 11, gy - 36, 5, 2, wl[4]); c.rect(ax + 6, gy - 36, 5, 2, wl[4])
            c.rect(ax - 3, gy - 30, 6, 4, R['fire'][3]); L.append([ax, gy - 26])
    # gate surround, steps, royal banners
    mx = dx + dw // 2
    c.rect(dx - 5, gy - 48, 4, 46, wl[4]); c.rect(dx + dw + 1, gy - 48, 4, 46, wl[3])
    c.rect(dx - 8, gy - 52, dw + 16, 5, wl[4]); c.hline(dx - 8, gy - 48, dw + 16, wl[1])
    c.disc(mx, gy - 57, 5, R['gold'][3]); c.disc(mx, gy - 57, 3, R['white'][4]); c.set(mx - 1, gy - 58, R['ves_blue'][5])
    c.rect(dx - 12, gy - 3, dw + 24, 3, R['ves_stone'][5]); c.rect(dx - 8, gy - 5, dw + 16, 2, R['ves_stone'][4])
    for bx in (dx - 20, dx + dw + 12):
        c.rect(bx, gy - 78, 8, 26, R['ves_blue'][3]); c.vline(bx, gy - 78, 26, R['ves_blue'][4]); c.vline(bx + 7, gy - 78, 26, R['ves_blue'][2])
        c.hline(bx, gy - 78, 8, R['gold'][4]); c.disc(bx + 4, gy - 66, 2, R['white'][4])
        for i in range(8): c.set(bx + i, gy - 52 - (1 if i in (0, 1, 6, 7) else (2 if i in (2, 5) else 3)) + 3, R['ves_blue'][3])

def civic():
    wall = R['ves_wall']
    kw = dict(wall=wall, beam='ves_stone', base='ves_stone', roof_kind='shingle')
    gb.facade('ves_palace', 272, [('stone', 22), ('plaster', 40), ('plaster', 38)], 26, 'ves_roof', door_at=.5,
              door_kw=dict(w=30, h=42, double=True, rm=R['ves_blue'], frame=R['gold']),
              windows=[W2(xr, arch=True, w=12, h=20) for xr in (.2, .29, .38, .62, .71, .8)],
              extras=_palace, pad_top=72, seed=230, **kw)
    gb.facade('ves_shrine', 116, [('stone', 12), ('plaster', 48)], 8, 'ves_stone', door_at=.62,
              door_kw=dict(w=20, h=34, rm=R['ves_blue'], frame=R['ves_stone']),
              windows=[W1(.9, w=8, h=16, arch=True), W1(.4, w=8, h=16, arch=True)],
              extras=_shrine, pad_top=50, seed=231, **kw)
    gb.facade('ves_watch', 112, [('stone', 42), ('plaster', 30)], 34, 'ves_roof', door_at=.35,
              door_kw=dict(w=20, h=32, rm=R['dwood'], frame=R['ves_stone']),
              windows=[W1(.25, w=12, h=14, arch=True), W1(.75, w=12, h=14, arch=True)],
              extras=_flag_only('ves_blue'), pad_top=34, seed=232, **kw)
    # the Crescent Light: a white tower with sea-blue bands, a balcony and a terracotta cap
    c = C(60, 184); L = []; cx = 30; base = 178
    for j in range(44, base):
        t = (j - 44) / float(base - 44); half = int(9 + t * 11)
        rm = R['ves_blue'] if (j - 44) % 34 in range(24, 30) else R['ves_wall']
        n = len(rm) - 1
        for i in range(-half, half + 1):
            u = i / float(half); l = (1 - u * u) ** .5 * .85 - u * .38
            c.set(cx + i, j, rm[max(1, min(n, int(l * (n + 1)) + (1 if rm is R['ves_wall'] else 0)))])
    for (wy_, s) in ((70, -1), (104, 1), (138, -1)):
        c.rect(cx + s * 3 - 2, wy_, 4, 7, GLASS_DARK); c.disc(cx + s * 3, wy_, 2, GLASS_DARK)
    c.rect(cx - 15, 40, 30, 5, R['ves_stone'][3]); c.hline(cx - 15, 40, 30, R['ves_stone'][5]); c.hline(cx - 15, 44, 30, R['ves_stone'][1])
    for i in range(-15, 16, 3): c.vline(cx + i, 34, 6, R['iron'][3])
    c.hline(cx - 15, 33, 31, R['iron'][4])
    c.rect(cx - 8, 20, 16, 20, R['gold'][4]); c.rect(cx - 6, 22, 12, 16, R['fire'][3]); c.rect(cx - 3, 25, 6, 10, R['fire'][4])
    for i in (-8, -3, 2, 7): c.vline(cx + i, 20, 20, R['iron'][1])
    c.shaded_disc(cx, 20, 11, R['ves_roof'], ry=10, lo=1)
    c.rect(cx - 11, 20, 22, 20, (0, 0, 0, 0)) if False else None
    c.rect(cx - 12, 19, 24, 2, R['ves_stone'][4])
    c.rect(cx - 8, 21, 16, 19, R['gold'][4]); c.rect(cx - 6, 22, 12, 16, R['fire'][3]); c.rect(cx - 3, 25, 6, 10, R['fire'][4])
    for i in (-8, -3, 2, 7): c.vline(cx + i, 21, 19, R['iron'][1])
    c.vline(cx, 2, 8, R['gold'][3]); c.disc(cx, 2, 1.6, R['gold'][4])
    gb.door(c, cx - 6, base - 21, 12, 19, rm=R['ves_blue'], frame=R['ves_stone'])
    L.append([cx, 30])
    gb.drop_shadow(c, cx - 22, base, 44); c.outline(); c.save(out('bld/ves_lighthouse.png'))
    gb.META['buildings']['ves_lighthouse'] = {'w': c.w, 'h': c.h, 'door_x': cx, 'base_h': 40, 'lights': L, 'smoke': []}

def _tri(c, p0, p1, p2, fn):
    xs = [p0[0], p1[0], p2[0]]; ys = [p0[1], p1[1], p2[1]]
    d = float((p1[1] - p2[1]) * (p0[0] - p2[0]) + (p2[0] - p1[0]) * (p0[1] - p2[1])) or 1e-6
    for j in range(int(min(ys)), int(max(ys)) + 1):
        for i in range(int(min(xs)), int(max(xs)) + 1):
            a = ((p1[1] - p2[1]) * (i - p2[0]) + (p2[0] - p1[0]) * (j - p2[1])) / d
            b = ((p2[1] - p0[1]) * (i - p2[0]) + (p0[0] - p2[0]) * (j - p2[1])) / d
            g = 1 - a - b
            if a >= 0 and b >= 0 and g >= 0: c.set(i, j, fn(i, j, a, b, g))

def ship(meta):
    # the White Gull: a two-masted southern caravel — white hull stripe, blue trim, lateen sails
    c = C(176, 150)
    hull = R['dwood']
    for i in range(150):
        u = i / 149.0; d = abs(u - .5) * 2
        top = int(108 - d * d * 6 - (16 * max(0, (u - .78) / .22) ** 1.3) - (8 * max(0, (.14 - u) / .14)))
        bot = int(141 - (1 - (1 - d) ** .55) * 22)
        for j in range(top, bot):
            dj = j - top
            if dj < 2: col = R['gold'][3]
            elif dj < 7: col = R['ves_wall'][4 if dj < 5 else 3]
            elif dj < 9: col = R['ves_blue'][3]
            else:
                k = 3 if j < (top + bot) // 2 else 2
                if (j - top) % 5 == 4: k -= 1
                col = hull[max(0, k)]
            c.set(13 + i, j, col)
    # stern castle windows and lantern, bowsprit
    for wx in (140, 148): c.rect(wx, 100, 4, 5, R['fire'][3]); c.rect(wx - 1, 99, 6, 1, R['gold'][3])
    c.line(160, 90, 168, 78, R['wood'][3]); c.rect(166, 72, 5, 6, R['gold'][4]); c.rect(167, 73, 3, 4, R['fire'][4])
    c.line(14, 102, 0, 92, R['wood'][3]); c.line(14, 103, 0, 93, R['wood'][2])
    for sx in range(34, 132, 12): c.disc(sx, 116, 1.6, R['black'][0])
    # masts
    for (mx, mt) in ((62, 14), (116, 30)):
        c.rect(mx - 1, mt, 3, 104 - mt, R['wood'][2]); c.vline(mx - 1, mt, 104 - mt, R['wood'][4])
    def sail(y0, y1, clew, stripe_w):
        # y0 = low forward end of the yard, y1 = high aft end; the cloth hangs to the clew
        c.line(y0[0], y0[1], y1[0], y1[1], R['wood'][1]); c.line(y0[0], y0[1] + 1, y1[0], y1[1] + 1, R['wood'][3])
        def fn(i, j, a, b, g):
            st = int((a * 1.0 + g * 0.0) * 100 // stripe_w) % 4 == 3
            rm = R['ves_blue'] if st else R['ves_wall']
            k = 4 if b > .55 else (3 if b > .2 else 2)
            if g > .8: k -= 1
            return rm[min(len(rm) - 1, k + (0 if st else 0))]
        _tri(c, (y0[0], y0[1] + 2), (y1[0], y1[1] + 2), clew, fn)
    sail((22, 84), (84, 8), (86, 92), 13)
    sail((92, 86), (136, 22), (138, 94), 13)
    # the gull on the mainsail, pennants, rigging
    gx, gy = 66, 58
    for k in range(7):
        c.set(gx - k, gy - int(abs(k - 3) * .0) - (k if k < 4 else 6 - k) + 2, R['ves_blue'][1]); c.set(gx + k, gy - (k if k < 4 else 6 - k) + 2, R['ves_blue'][1])
    for (mx, mt) in ((62, 14), (116, 30)):
        for i in range(10):
            for j in range(3): c.set(mx + 2 + i, mt - 2 + j + int(math.sin(i / 2.0) * 1.2), R['ves_blue'][4 if j == 0 else 3])
    for (a, b) in (((62, 16), (20, 102)), ((62, 16), (104, 102)), ((116, 32), (156, 96)), ((116, 32), (62, 16))): c.line(a[0], a[1], b[0], b[1], (40, 34, 40, 150))
    for j in range(141, 150):
        for i in range(8, 168, 3):
            if (i + j) % 7 == 0: c.set(i, j, R['water'][4])
    c.outline(); c.save(out('env/ves_ship.png'))
    meta['props']['ves_ship'] = {'w': c.w, 'h': c.h, 'r': 0}

def more_props(meta):
    def prop(name, w, h, fn, r=4):
        c = C(w, h); fn(c); c.outline(); c.save(out('env/%s.png' % name)); meta['props'][name] = {'w': w, 'h': h, 'r': r}
    def statue(c):
        # a queen of the old line in white marble, on a blue-tiled plinth
        st = R['ves_stone']
        c.rect(3, 34, 18, 10, st[3]); c.hline(3, 34, 18, st[5]); c.hline(3, 43, 18, st[1]); c.rect(5, 37, 14, 4, R['ves_blue'][3]); c.hline(5, 37, 14, R['ves_blue'][4])
        for j in range(14, 34):
            hw = 3 + (j - 14) * .22
            for i in range(int(12 - hw), int(12 + hw) + 1): c.set(i, j, st[5 if i < 11 else (4 if i < 13 else 2)])
        c.disc(12, 9, 3.4, st[5]); c.set(13, 9, st[3]); c.set(14, 10, st[3])
        c.rect(9, 12, 7, 3, st[4]); c.line(8, 14, 5, 22, st[4]); c.line(16, 14, 19, 8, st[5]); c.disc(19, 6, 1.5, R['gold'][4])
        c.hline(10, 5, 5, R['gold'][4]); c.set(10, 4, R['gold'][4]); c.set(12, 3, R['gold'][4]); c.set(14, 4, R['gold'][4])
    prop('ves_statue', 24, 46, statue, r=8)
    def hedge(c):
        lf = R['ves_leaf']
        for j in range(3, 15):
            for i in range(1, 31):
                if j == 3 and i in (1, 30): continue
                k = 4 if j < 6 else (3 if j < 10 else 2)
                if (i * 7 + j * 5) % 9 == 0: k += 1
                if (i * 3 + j * 11) % 13 == 0: k -= 1
                c.set(i, j, lf[max(0, min(5, k))])
        for (i, j, col) in ((5, 5, 'pink'), (13, 4, 'white'), (22, 6, 'pink'), (27, 4, 'white'), (17, 8, 'pink')): c.set(i, j, R[col][4])
    prop('ves_hedge', 32, 16, hedge, r=6)
    def shrine_lamp(c):
        c.rect(4, 22, 6, 4, R['ves_stone'][3]); c.rect(6, 8, 2, 14, R['ves_stone'][4]); c.rect(3, 2, 8, 7, R['ves_blue'][3]); c.rect(5, 3, 4, 5, R['fire'][4]); c.hline(3, 1, 8, R['gold'][4])
    prop('ves_lamp', 14, 27, shrine_lamp, r=3)

def build(meta):
    gb.META = meta
    buildings()
    civic()
    props(meta)
    more_props(meta)
    ship(meta)

if __name__ == '__main__':
    p = out('world_meta.json')
    meta = json.load(open(p))
    build(meta)
    json.dump(meta, open(p, 'w'), indent=0)
    print('vespera art:', [k for k in meta['buildings'] if k.startswith('ves_')], [k for k in ('cypress', 'palm', 'olive', 'amphora', 'flowerbox', 'ves_stall_blue', 'ves_stall_gold')])

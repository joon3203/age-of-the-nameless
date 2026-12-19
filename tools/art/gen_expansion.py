"""v0.15 art: parliament, campus colleges, elf camp, the harbour of Saltness, the Heimskar Isles (Norse longhouses,
mead hall, seeress hut, longships, barrows), the ship, and new interior furniture + item icons.
Called from gen_world.main() after gen_buildings (shares its META)."""
from pix import *
import random, math
import gen_buildings as gb
from gen_buildings import facade, roof, stones, planks, window, door, lantern, lit_disc, ivy, drop_shadow, beam_h, beam_v, W0, W1

META = None

def _bmeta(name, c, door_x, base_h, L, smoke=()):
    META['buildings'][name] = {'w': c.w, 'h': c.h, 'door_x': door_x, 'base_h': base_h, 'lights': L, 'smoke': list(smoke)}

def _psave(name, c, r, extra=None, outline=True):
    if outline: c.outline()
    c.save(out('env/%s.png' % name))
    META['props'][name] = {'w': c.w, 'h': c.h, 'r': r}
    if extra: META['props'][name].update(extra)

def _banner(c, x, y, w, h, rm, em):
    c.rect(x, y, w, h - 4, rm[2]); c.vline(x, y, h - 4, rm[3]); c.vline(x + w - 1, y, h - 4, rm[1])
    for i in range(w):
        d = abs(i - w // 2)
        c.vline(x + i, y + h - 4, 4 - d * 4 // max(1, w // 2), rm[2])
    c.hline(x - 1, y - 1, w + 2, R['wood'][3])
    c.disc(x + w / 2 - .5, y + h / 2 - 3, max(2, w / 4), em)

def _turf_roof(c, x, y, w, h, seed=1):
    """Grass-turf roof of a Norse longhouse: a low, heavy slope with ragged edges and wildflowers."""
    n = Noise(seed, 16); rnd = random.Random(seed)
    for j in range(h):
        t = j / max(1, h - 1); ins = int(10 * (1 - t))
        for i in range(ins, w - ins):
            f = n.fbm((x + i) / 3, (y + j) / 3, 3)
            k = 4 if t < .2 else (3 if t < .6 else 2)
            if f > .6: k = min(5, k + 1)
            if f < .3: k = max(1, k - 1)
            c.set(x + i, y + j, R['leaf_a'][k])
            if rnd.random() < .012: c.set(x + i, y + j, R['white'][4] if rnd.random() < .5 else R['gold'][4])
        for i in range(ins, w - ins, 3):
            if rnd.random() < .6: c.set(x + i, y + h, R['leaf_a'][1])
    c.hline(x, y + h + 1, w, R['dwood'][1])

def _dragon_gable(c, cx, top, s):
    """Crossed carved gable boards ending in dragon heads."""
    for k in range(14):
        c.set(cx + s * k, top - k // 2, R['dwood'][3]); c.set(cx + s * k, top - k // 2 + 1, R['dwood'][2])
    hx = cx + s * 14; hy = top - 7
    c.rect(hx - (3 if s > 0 else 0), hy - 2, 4, 3, R['dwood'][3]); c.set(hx + s * 2, hy - 3, R['dwood'][3]); c.set(hx + s, hy - 1, R['fire'][3])

def _log_wall(c, x, y, w, h, rm=None):
    rm = rm or R['dwood']
    for j in range(h):
        k = (j % 5)
        q = 3 if k == 1 else (2 if k in (0, 2) else (1 if k == 3 else 0))
        c.hline(x, y + j, w, rm[min(len(rm) - 1, q)])
    for j in range(0, h, 5):
        c.set(x, y + j + 1, rm[4] if len(rm) > 4 else rm[3]); c.set(x + w - 1, y + j + 2, rm[0])

# ================================================================ buildings
def buildings():
    # ---------------- parliament: a columned hall under a green copper dome
    def parl_x(c, x, ry, wy, gy, w, dx, dw, L):
        cx = x + w // 2
        for j in range(30):
            half = int((1 - ((30 - j) / 30) ** 2) ** .5 * 40)
            for i in range(-half, half + 1):
                u = i / max(1, half); l = (1 - u * u) ** .5 * .8 - u * .4
                k = max(0, min(4, int(l * 5)))
                if (i + 40) % 9 == 0: k = max(0, k - 1)
                c.set(cx + i, ry - 30 + j + 8, R['teal'][k])
        c.rect(cx - 2, ry - 30, 4, 8, R['gold'][3]); lit_disc(c, cx, ry - 32, 3, R['gold'])
        px = dx - 50; pw = dw + 100
        for i in range(6):
            cxx = px + 4 + i * (pw - 12) // 5
            c.rect(cxx, gy - 58, 8, 56, R['white'][3]); c.vline(cxx, gy - 58, 56, R['white'][4]); c.vline(cxx + 7, gy - 58, 56, R['white'][1])
            c.rect(cxx - 1, gy - 60, 10, 3, R['white'][4]); c.rect(cxx - 1, gy - 4, 10, 3, R['white'][2])
        for j in range(14):
            half = int((j + 1) / 14 * (pw / 2 + 6))
            c.hline(px + pw // 2 - half, gy - 76 + j, half * 2, R['white'][3 if j < 12 else 1])
        lit_disc(c, px + pw / 2, gy - 68, 3.5, R['gold'])
        for bx in (x + 6, x + w - 18): _banner(c, bx, wy + 8, 12, 34, R['red'], R['gold'][3])
        lantern(c, dx - 10, gy - 46, L); lantern(c, dx + dw + 10, gy - 46, L)
    facade('parliament', 244, [('stone', 56), ('stone', 44)], 40, 'teal', base='plaster', door_at=.5,
           door_kw=dict(w=30, h=42, rm=R['red'], frame=R['white'], double=True),
           windows=[(1, xr, dict(w=12, h=24, arch=True, frame=R['stone'])) for xr in (.07, .2, .8, .93)] +
                   [(0, xr, dict(w=12, h=22, arch=True, frame=R['stone'])) for xr in (.07, .93)],
           extras=parl_x, pad_top=56, seed=501)
    # ---------------- six colleges: same bones, each with its own colours and emblem
    cols = [('college_a', 'red', 'plaster', 'book', 'dwood'), ('college_b', 'blue', 'stone', 'star', 'dwood'),
            ('college_c', 'purple', 'plaster', 'antler', 'dwood'), ('college_d', 'green', 'plaster', 'potion', 'wood'),
            ('college_e', 'teal', 'stone', 'potion', 'dwood'), ('college_f', 'black', 'stone', 'scale', 'dwood')]
    for i, (nm, rc, base, sign, bm) in enumerate(cols):
        def col_x(c, x, ry, wy, gy, w, dx, dw, L, rc=rc, i=i):
            tx = x + (w - 34 if i % 2 else 6)
            stones(c, tx, 2, 28, ry + 14, R['stone'], seed=600 + i)
            gb.roof(c, tx - 4, 2, 36, 12, R[rc], slant=12)
            window(c, tx + 8, ry - 14, 12, 16, arch=True, frame=R['stone']); L.append([tx + 14, ry - 6])
            for bx in (x + 14, x + w - 26):
                _banner(c, bx, wy + 6, 12, 28, R[rc], R['gold'][3])
            lantern(c, dx - 8, gy - 42, L)
        facade(nm, 176, [('stone', 46), ('timber' if base == 'plaster' else 'stone', 40)], 46, rc, wall='plaster', beam=bm, base='stone',
               door_at=.5, door_kw=dict(w=26, h=38, rm=R[rc], frame=R['stone'], double=True),
               windows=[(1, xr, dict(w=12, h=18, arch=True, frame=R['stone'])) for xr in (.12, .3, .7, .88)] +
                       [(0, xr, dict(w=12, h=16, arch=True, frame=R['stone'])) for xr in (.18, .82)],
               sign=sign, extras=col_x, pad_top=30, seed=610 + i)
    facade('dormitory', 168, [('stone', 36), ('timber', 32), ('timber', 30)], 44, 'red', wall='plaster', beam='dwood', door_at=.5,
           windows=[(2, xr, dict(w=10, h=12)) for xr in (.12, .3, .5, .7, .88)] + [(1, xr, dict(w=10, h=14, box=True)) for xr in (.12, .3, .7, .88)] +
                   [W0(.2, w=12, h=12), W0(.8, w=12, h=12)], chimneys=[(30, 20), (130, 20)], dormers=[(.3, 20), (.7, 20)], seed=630)
    # ---------------- the harbour
    facade('harbor_tavern', 132, [('stone', 38), ('timber', 34)], 44, 'thatch', wall='plaster', beam='dwood', roof_kind='thatch', door_at=.4,
           door_kw=dict(w=22, h=32, rm=R['dwood']), windows=[W1(.22, w=12, h=12, shutter='blue'), W1(.78, w=12, h=12, shutter='blue'), W0(.8, w=16, h=14, box=True)],
           chimneys=[(104, 20)], sign='mug', moss=.5, seed=640)
    facade('harbor_office', 112, [('stone', 40), ('plank', 32)], 40, 'blue', base='stone', door_at=.5, door_kw=dict(w=20, h=32, rm=R['blue']),
           windows=[W1(.22, w=10, h=12), W1(.78, w=10, h=12), W0(.18, w=10, h=12, nolight=True), W0(.82, w=10, h=12)], sign='coin', seed=641)
    def boat_x(c, x, ry, wy, gy, w, dx, dw, L):
        for i in range(dx - 2, dx + dw + 2, 6): c.vline(i, gy - 40, 38, R['dwood'][1])
    facade('boathouse', 140, [('plank', 46)], 44, 'dwood', base='stone', door_at=.5, door_kw=dict(w=52, h=42, rm=R['dwood'], arch=False, double=True),
           windows=[], moss=.4, extras=boat_x, seed=642)
    # lighthouse: a white-and-red tapering tower with a lantern room
    c = C(56, 176); L = []; cx = 28; base = 170
    for j in range(40, base):
        t = (j - 40) / (base - 40); half = int(10 + t * 12)
        band = ((j - 40) // 22) % 2
        rm = R['white'] if band == 0 else R['red']
        for i in range(-half, half + 1):
            u = i / half; l = (1 - u * u) ** .5 * .8 - u * .4
            c.set(cx + i, j, rm[max(0, min(4, int(l * 5)))])
    c.rect(cx - 13, 36, 26, 5, R['iron'][2]); c.rect(cx - 8, 18, 16, 18, R['gold'][4]); c.rect(cx - 6, 20, 12, 14, R['fire'][3])
    for i in (-8, -2, 4): c.vline(cx + i, 18, 18, R['iron'][1])
    gb.roof(c, cx - 11, 6, 22, 12, R['red'], slant=10); c.vline(cx, 0, 6, R['iron'][3])
    door(c, cx - 6, base - 20, 12, 18, rm=R['dwood'], frame=R['stone'])
    L.append([cx, 27])
    drop_shadow(c, cx - 22, base, 44); c.outline(); c.save(out('bld/lighthouse.png'))
    _bmeta('lighthouse', c, cx, 40, L)
    # ---------------- the elf camp's great tree: a hall grown into an ancient trunk
    c = C(176, 210); L = []; cx = 88; base = 204
    rnd = random.Random(77)
    for j in range(80, base):          # trunk with buttress roots
        t = (j - 80) / (base - 80); half = int(20 + (t ** 3) * 26)
        for i in range(-half, half + 1):
            u = i / half; l = (1 - u * u) ** .5 * .8 - u * .45
            k = max(0, min(4, int(l * 5)))
            if (i * 3 + j // 2) % 11 == 0: k = max(0, k - 1)
            c.set(cx + i, j, R['wood'][k])
    for _ in range(9):                  # canopy: layered leaf clumps lit from the top-left
        px = cx + rnd.randint(-62, 62); py = rnd.randint(24, 86)
        c.shaded_disc(px, py, rnd.randint(18, 28), R['leaf_b'], ry=rnd.randint(13, 19), lo=1)
    for _ in range(7):
        px = cx + rnd.randint(-46, 46); py = rnd.randint(14, 60)
        c.shaded_disc(px, py, rnd.randint(16, 24), R['leaf_a'], ry=rnd.randint(11, 16), lo=1)
    for _ in range(26): c.set(cx + rnd.randint(-70, 70), rnd.randint(10, 90), R['wind'][4])
    # a ring platform with a rail around the trunk
    c.rect(cx - 52, 112, 104, 4, R['dwood'][3]); c.hline(cx - 52, 112, 104, R['wood'][4])
    for i in range(cx - 50, cx + 51, 6): c.vline(i, 104, 8, R['wood'][3])
    c.hline(cx - 52, 104, 104, R['wood'][4])
    for i in range(cx - 48, cx + 49, 32): c.line(i, 116, i + (8 if i < cx else -8), 132, R['dwood'][2])
    # an arched door and glowing round windows
    door(c, cx - 12, base - 38, 24, 36, rm=R['wood'], frame=R['wood'])
    for wx, wy in ((cx - 22, 150), (cx + 22, 146), (cx, 88)):
        c.disc(wx, wy, 5, R['dwood'][0]); c.disc(wx, wy, 4, R['wind'][3]); c.set(wx - 1, wy - 1, R['wind'][4]); L.append([wx, wy, 'magic'])
    for lx in (cx - 40, cx + 40):
        c.vline(lx, 116, 6, R['iron'][1]); c.disc(lx, 125, 3, R['wind'][4]); L.append([lx, 125, 'magic'])
    drop_shadow(c, cx - 40, base, 80); c.outline(); c.save(out('bld/elf_tree.png'))
    _bmeta('elf_tree', c, cx, 60, L)
    # ---------------- Norse longhouses and the jarl's mead hall
    def longhouse(name, w, h_wall, roof_h, door_rel, seed, hall=False):
        c = C(w + 40, roof_h + h_wall + 40); L = []
        x = 20; base = c.h - 6; wy = base - h_wall; ry = wy - roof_h
        _log_wall(c, x, wy, w, h_wall)
        stones(c, x, base - 8, w, 8, R['stone'], sh=4, seed=seed)
        _turf_roof(c, x - 10, ry, w + 20, roof_h, seed)
        cx = x + w // 2
        _dragon_gable(c, x - 6, ry + 4, -1); _dragon_gable(c, x + w + 6, ry + 4, 1)
        if hall:
            _dragon_gable(c, cx - 2, ry - 2, -1); _dragon_gable(c, cx + 2, ry - 2, 1)
            for bx in (x + 10, x + w - 22, cx - 40, cx + 28): _banner(c, bx, wy + 4, 12, 26, R['blood'] if bx < cx else R['blue'], R['gold'][3])
            for sx in range(x + 20, x + w - 20, 34):     # round shields along the wall
                if abs(sx - cx) < 22: continue
                c.shaded_disc(sx, wy + h_wall - 18, 6, R[['red', 'blue', 'gold', 'green'][(sx // 34) % 4]], lo=1); c.disc(sx, wy + h_wall - 18, 1.5, R['iron'][4])
        dw = 26 if hall else 18; dh = h_wall - 8
        dx = x + int(w * door_rel) - dw // 2
        c.rect(dx - 3, base - dh - 5, dw + 6, dh + 5, R['dwood'][3])
        door(c, dx, base - dh - 2, dw, dh, rm=R['dwood'], frame=R['dwood'], arch=False, double=hall)
        for wxr in ((.18, .82) if not hall else (.12, .32, .68, .88)):
            wx = x + int(w * wxr)
            c.rect(wx - 4, wy + 10, 8, 6, R['dwood'][0]); c.rect(wx - 3, wy + 11, 6, 4, R['fire'][2]); L.append([wx, wy + 13])
        cxp = x + int(w * (.7 if door_rel < .5 else .3))
        c.rect(cxp, ry + roof_h // 3, 6, 6, R['stone'][2])
        drop_shadow(c, x - 2, base, w + 4); c.outline(); c.save(out('bld/%s.png' % name))
        _bmeta(name, c, dx + dw // 2, 40, L, [[cxp + 3, ry + roof_h // 3 - 4]])
    longhouse('longhouse_a', 132, 34, 40, .35, 700)
    longhouse('longhouse_b', 112, 32, 36, .6, 701)
    longhouse('mead_hall', 240, 46, 54, .5, 702, hall=True)
    # seeress hut: round, sunk into the earth, bones and charms hanging
    c = C(88, 92); L = []; cx = 44; base = 86
    _log_wall(c, cx - 30, base - 26, 60, 26)
    for j in range(40):
        half = int((1 - ((40 - j) / 40) ** 2) ** .5 * 38)
        for i in range(-half, half + 1):
            k = 4 if j < 10 else (3 if j < 26 else 2)
            if (i * 7 + j * 3) % 13 == 0: k -= 1
            c.set(cx + i, base - 60 + j, R['leaf_d'][max(0, min(4, k))])
    door(c, cx - 8, base - 22, 16, 20, rm=R['dwood'], frame=R['dwood'], arch=True)
    for bx in (cx - 22, cx + 16, cx + 26):
        c.vline(bx, base - 22, 6, R['thatch'][2]); c.rect(bx - 1, base - 16, 3, 3, R['white'][3])
    c.disc(cx, base - 64, 3, R['white'][3]); c.line(cx - 6, base - 70, cx + 6, base - 58, R['white'][2])
    c.disc(cx + 20, base - 18, 2, R['magic'][3]); L.append([cx + 20, base - 18, 'magic'])
    drop_shadow(c, cx - 30, base, 60); c.outline(); c.save(out('bld/seer_hut.png'))
    _bmeta('seer_hut', c, cx, 30, L)

def mage_school_big():
    """A grander magic school: a wide hall, two wings and a tall star-tower."""
    def mx(c, x, ry, wy, gy, w, dx, dw, L):
        for tx, tw, ty in ((x + w - 66, 60, 0), (x + 8, 40, 40)):
            for i in range(tw):
                u = (i + .5) / tw * 2 - 1; l = (1 - u * u) ** .5 * .8 - u * .35
                k = max(0, min(4, int(l * 5)))
                for j in range(ty + 36, gy):
                    q = k - (1 if (j % 5 == 4 or (i + (j // 5) * 5) % 10 == 9) else 0)
                    c.set(tx + i, j, R['stone'][max(0, q)])
            ch = 40 if ty == 0 else 30
            for j in range(ch):
                half = int((j + 1) / ch * (tw / 2 + 7))
                for i in range(-half, half + 1):
                    u = i / max(1, half); l = (1 - u * u) ** .5 * .8 - u * .35
                    k = max(0, min(5, int(l * 5)))
                    if j % 4 == 3: k = max(0, k - 1)
                    c.set(tx + tw // 2 + i, ty + j, R['purple'][k])
            c.vline(tx + tw // 2, max(0, ty - 4), 5, R['gold'][4])
            for wy2 in range(ty + 50, gy - 40, 34):
                cxw = tx + tw // 2 - 4
                c.rect(cxw - 2, wy2 - 2, 12, 20, R['stone'][0]); c.rect(cxw, wy2, 8, 16, R['magic'][3]); c.vline(cxw + 4, wy2, 16, R['magic'][1])
                L.append([cxw + 4, wy2 + 8, 'magic'])
        for bx in (dx - 30, dx + dw + 18): _banner(c, bx, wy + 6, 12, 32, R['purple'], R['magic'][4])
        lantern(c, dx - 8, gy - 44, L); lantern(c, dx + dw + 8, gy - 44, L)
    facade('mage_school', 252, [('stone', 48), ('stone', 40), ('stone', 34)], 46, 'purple', base='purple', door_at=.42,
           door_kw=dict(w=28, h=40, rm=R['purple'], double=True),
           windows=[(2, xr, dict(w=12, h=16, arch=True, frame=R['stone'], curtain='purple')) for xr in (.3, .45, .6)] +
                   [(1, xr, dict(w=14, h=20, arch=True, frame=R['stone'], curtain='purple')) for xr in (.3, .55)] + [W0(.6, w=14, h=18, arch=True, frame=R['stone'])],
           sign='star', extras=mx, pad_top=60, seed=58)

# ================================================================ props
def props():
    # elf tent: a curved leaf-green canopy on bent poles
    c = C(48, 40)
    for j in range(30):
        half = int((1 - ((30 - j) / 30) ** 1.6) * 22)
        for i in range(-half, half + 1):
            u = i / max(1, half); k = 3 if u < -.2 else (2 if u < .4 else 1)
            if j < 4: k += 1
            c.set(24 + i, 8 + j, R['leaf_b'][min(4, k)])
    c.line(24, 2, 24, 10, R['wood'][3]); c.line(4, 39, 22, 6, R['wood'][4]); c.line(44, 39, 26, 6, R['wood'][3])
    for j in range(22, 39): c.hline(20, j, 8, R['dwood'][0])
    c.disc(24, 3, 1.5, R['wind'][4])
    _psave('elf_tent', c, 10)
    # moonwell: a ring of pale stones around silver water
    c = C(40, 26)
    c.disc(20, 15, 18, R['stone'][2], ry=10); c.disc(20, 14, 16, R['stone'][3], ry=8)
    c.disc(20, 15, 13, R['frost'][1], ry=6); c.disc(20, 14, 11, R['frost'][2], ry=5); c.disc(17, 13, 5, R['frost'][3], ry=2); c.set(14, 12, R['white'][4])
    for k in range(8):
        t = k / 8 * 6.28; c.rect(19 + math.cos(t) * 16, 13 + math.sin(t) * 8, 3, 3, R['white'][3])
    _psave('moonwell', c, 12)
    # elf lantern: a tall curved pole with a glowing seed
    c = C(14, 34); c.line(7, 33, 7, 8, R['wood'][3]); c.line(7, 8, 11, 4, R['wood'][3]); c.disc(11, 8, 3, R['wind'][4], ry=4); c.set(11, 7, R['white'][4])
    _psave('elf_lantern', c, 2)
    # herb drying rack
    c = C(30, 26); c.line(2, 25, 6, 4, R['wood'][3]); c.line(28, 25, 24, 4, R['wood'][3]); c.hline(4, 6, 22, R['wood'][4])
    for i in range(7, 25, 4): c.vline(i, 7, 7, R['leaf_a'][3]); c.set(i, 14, R['leaf_c'][3])
    _psave('drying_rack', c, 4)
    # elf statue: a slender figure with a raised lantern, moss on the plinth
    c = C(22, 52); c.rect(3, 44, 16, 8, R['stone'][2]); c.hline(3, 44, 16, R['stone'][4])
    c.rect(8, 16, 6, 28, R['stone'][3]); c.disc(11, 12, 3.5, R['stone'][4]); c.line(14, 20, 18, 8, R['stone'][3]); c.disc(18, 6, 2.5, R['wind'][4])
    c.line(8, 22, 5, 34, R['stone'][2]); [c.set(4 + i, 50, R['leaf_a'][3]) for i in range(0, 14, 2)]
    _psave('elf_statue', c, 6, {'light': [18, 6]})
    # campus fountain
    c = C(48, 34); c.disc(24, 24, 22, R['stone'][2], ry=9); c.disc(24, 23, 20, R['stone'][3], ry=7); c.disc(24, 24, 17, R['water'][2], ry=5); c.disc(21, 23, 7, R['water'][3], ry=2)
    c.rect(21, 8, 6, 16, R['stone'][3]); c.disc(24, 8, 6, R['stone'][4], ry=2); c.vline(24, 0, 8, R['water'][4]); c.set(23, 2, R['water'][4]); c.set(25, 3, R['water'][4])
    _psave('fountain', c, 14)
    # fish drying rack and net rack
    c = C(32, 30); c.line(2, 29, 4, 4, R['wood'][3]); c.line(30, 29, 28, 4, R['wood'][3]); c.hline(2, 5, 28, R['wood'][4]); c.hline(2, 14, 28, R['wood'][3])
    for i in range(6, 28, 4):
        c.vline(i, 6, 6, R['silver'][3]); c.set(i, 12, R['silver'][1]); c.vline(i + 2, 15, 5, R['silver'][2])
    _psave('fish_rack', c, 4)
    c = C(30, 28); c.vline(3, 2, 26, R['wood'][3]); c.vline(26, 2, 26, R['wood'][3]); c.hline(3, 3, 24, R['wood'][4])
    for j in range(5, 22, 3):
        for i in range(5, 25, 3): c.set(i + (j % 2), j, R['thatch'][2])
    _psave('net_rack', c, 4)
    # longship drawn up on the beach
    c = C(112, 44)
    for i in range(100):
        u = i / 99; d = abs(u - .5) * 2
        top = int(18 + d * d * -8); bot = int(34 - (1 - (1 - d) ** .5) * 12)
        for j in range(top, bot):
            k = 3 if j - top < 3 else (2 if j < (top + bot) // 2 else 1)
            if (j - top) % 4 == 3: k = max(0, k - 1)
            c.set(6 + i, j, R['wood'][k])
    c.line(6, 10, 2, 2, R['wood'][3]); c.disc(2, 2, 2, R['wood'][4]); c.line(105, 10, 110, 3, R['wood'][3]); c.set(110, 2, R['fire'][3])
    for sx in range(18, 96, 10): c.shaded_disc(sx, 18, 4, R[['red', 'gold', 'blue'][(sx // 10) % 3]], lo=1)
    c.vline(56, 0, 18, R['dwood'][2])
    _psave('longship', c, 0, {'solid': [96, 14]})
    # carved idol pillar
    c = C(18, 50); c.rect(5, 6, 8, 44, R['dwood'][3]); c.vline(5, 6, 44, R['wood'][4])
    for fy in (10, 24, 38): c.rect(6, fy, 2, 2, R['fire'][3]); c.rect(10, fy, 2, 2, R['fire'][3]); c.hline(6, fy + 5, 6, R['dwood'][0])
    c.line(3, 6, 9, 0, R['dwood'][3]); c.line(15, 6, 9, 0, R['dwood'][3])
    _psave('idol', c, 4)
    # weapon & shield rack
    c = C(36, 30); c.rect(2, 26, 32, 4, R['wood'][2]); c.hline(2, 8, 32, R['wood'][3])
    for sx in (8, 18, 28): c.shaded_disc(sx, 16, 5, R[['red', 'blue', 'gold'][sx % 3]], lo=1); c.disc(sx, 16, 1.2, R['iron'][4])
    c.line(4, 26, 12, 2, R['iron'][3]); c.line(30, 26, 26, 2, R['iron'][3])
    _psave('shield_rack', c, 5)
    # barrow mound with a stone door
    c = C(64, 34)
    for j in range(30):
        half = int((1 - ((30 - j) / 30) ** 2) ** .5 * 30)
        for i in range(-half, half + 1):
            u = i / max(1, half); l = (1 - u * u) ** .5 * .7 - u * .4
            c.set(32 + i, 4 + j, R['leaf_d'][max(0, min(4, int(l * 5)))])
    c.rect(26, 16, 12, 18, R['stone'][2]); c.rect(28, 18, 8, 16, R['black'][0]); c.hline(25, 15, 14, R['stone'][4])
    c.set(30, 22, R['frost'][4]); c.set(33, 22, R['frost'][4])
    _psave('barrow', c, 18)
    # troll cave mouth in a rock face
    c = C(80, 56)
    for j in range(50):
        half = int((1 - ((50 - j) / 50) ** 2) ** .5 * 38)
        for i in range(-half, half + 1):
            u = i / max(1, half); l = (1 - u * u) ** .5 * .8 - u * .4
            k = max(0, min(4, int(l * 5))); k -= 1 if (i * 5 + j * 3) % 17 == 0 else 0
            c.set(40 + i, 6 + j, R['stone'][max(0, k)])
    for j in range(26):
        half = int((1 - ((26 - j) / 26) ** 2) ** .5 * 14)
        c.hline(40 - half, 30 + j, half * 2, R['black'][0])
    for (bx, by) in ((26, 52), (52, 50), (34, 54)): c.disc(bx, by, 2, R['white'][2])
    _psave('cave', c, 22)
    # raider tent: dark hide over a ridge pole
    c = C(40, 30)
    for j in range(24):
        half = int((j + 1) / 24 * 18)
        for i in range(-half, half + 1): c.set(20 + i, 4 + j, R['brown'][1 if i > 0 else 2])
    c.line(20, 0, 20, 6, R['wood'][3]); c.rect(17, 18, 6, 10, R['black'][0]); c.disc(20, 2, 1, R['white'][3])
    _psave('raider_tent', c, 9)
    # the ship: a single-masted trading knarr with a striped sail
    c = C(176, 150); cx = 88
    for i in range(150):
        u = i / 149; d = abs(u - .5) * 2
        top = int(110 - d * d * 12); bot = int(140 - (1 - (1 - d) ** .6) * 20)
        for j in range(top, bot):
            k = 3 if j - top < 3 else (2 if j < (top + bot) // 2 else 1)
            if (j - top) % 5 == 4: k = max(0, k - 1)
            c.set(13 + i, j, R['wood'][k])
    c.line(13, 104, 6, 88, R['wood'][3]); c.disc(6, 87, 3, R['wood'][4]); c.line(162, 104, 170, 86, R['wood'][3]); c.set(170, 85, R['fire'][3])
    c.rect(cx - 2, 8, 4, 104, R['dwood'][3]); c.vline(cx - 2, 8, 104, R['wood'][4])
    c.rect(cx - 48, 14, 96, 4, R['dwood'][3])
    for j in range(18, 92):
        sag = int(math.sin((j - 18) / 74 * 3.14) * 6)
        for i in range(-46 - sag, 47 + sag):
            stripe = ((i + 46) // 12) % 2
            k = 3 if i < 0 else 2
            c.set(cx + i, j, (R['red'] if stripe else R['white'])[k])
    for k_ in range(6): c.line(cx, 10, 14 + k_ * 2, 104, (40, 30, 30, 160)); c.line(cx, 10, 160 - k_ * 2, 104, (40, 30, 30, 160))
    for sx in range(28, 150, 14): c.shaded_disc(sx + 6, 112, 5, R[['red', 'gold', 'blue', 'green'][(sx // 14) % 4]], lo=1)
    for j in range(140, 150):
        for i in range(10, 166, 3):
            if (i + j) % 7 == 0: c.set(i, j, R['water'][4])
    _psave('ship', c, 0, outline=True)
    # ---------------- interior furniture
    c = C(64, 22); c.rect(2, 6, 60, 8, R['wood'][3]); c.hline(2, 6, 60, R['wood'][4]); c.hline(2, 13, 60, R['wood'][1])
    for lx in (6, 56): c.rect(lx, 14, 3, 8, R['wood'][1])
    for px in (12, 26, 40, 52): c.disc(px, 8, 2.5, R['gold'][3], ry=1.5); c.set(px + 4, 7, R['silver'][3])
    _psave('long_table', c, 0, {'solid': [64, 10]})
    c = C(28, 40); c.rect(4, 2, 20, 28, R['dwood'][3]); c.rect(6, 4, 16, 24, R['blood'][2]); c.rect(2, 26, 24, 8, R['dwood'][2]); c.rect(4, 34, 4, 6, R['dwood'][1]); c.rect(20, 34, 4, 6, R['dwood'][1])
    c.line(4, 2, 0, -2 + 4, R['white'][3]); c.line(24, 2, 27, 2, R['white'][3]); c.disc(14, 8, 3, R['gold'][3])
    _psave('throne', c, 0, {'solid': [28, 12]})
    c = C(48, 24); c.disc(24, 14, 22, R['stone'][2], ry=9); c.disc(24, 13, 18, R['black'][0], ry=6); c.disc(24, 12, 12, R['fire'][2], ry=4); c.rect(20, 3, 8, 9, R['fire'][3]); c.set(24, 0, R['fire'][4])
    _psave('fire_pit', c, 0, {'solid': [44, 14], 'light': [24, 8]})
    c = C(18, 30); c.rect(7, 18, 4, 10, R['wood'][2]); c.rect(3, 27, 12, 3, R['wood'][1]); c.shaded_disc(9, 11, 7, R['blue'], lo=1); c.line(4, 9, 13, 13, R['green'][3]); c.line(5, 13, 10, 7, R['thatch'][3])
    _psave('globe', c, 0, {'solid': [14, 6]})
    c = C(26, 34); c.line(4, 33, 13, 18, R['wood'][2]); c.line(22, 33, 13, 18, R['wood'][2]); c.line(13, 33, 13, 18, R['wood'][2])
    c.line(6, 20, 22, 6, R['gold'][3]); c.line(7, 21, 23, 7, R['gold'][2]); c.disc(23, 6, 2, R['gold'][4])
    _psave('telescope', c, 0, {'solid': [20, 6]})
    c = C(16, 40); c.vline(8, 2, 38, R['iron'][2]); c.rect(3, 38, 10, 2, R['iron'][1]); c.disc(8, 6, 3.5, R['white'][4]); c.set(7, 6, R['black'][0]); c.set(9, 6, R['black'][0])
    for j in range(12, 24, 3): c.hline(4, j, 9, R['white'][3])
    c.vline(8, 10, 18, R['white'][4]); c.line(8, 26, 5, 36, R['white'][3]); c.line(8, 26, 11, 36, R['white'][3]); c.line(8, 13, 3, 22, R['white'][3]); c.line(8, 13, 13, 22, R['white'][3])
    _psave('skeleton', c, 0, {'solid': [10, 4]})
    c = C(18, 30); c.rect(7, 12, 4, 16, R['wood'][2]); c.rect(3, 27, 12, 3, R['wood'][1]); c.rect(1, 6, 16, 7, R['wood'][3]); c.hline(1, 6, 16, R['wood'][4]); c.rect(3, 4, 12, 3, R['white'][4]); c.vline(9, 4, 3, R['red'][2])
    _psave('lectern', c, 0, {'solid': [12, 6]})
    c = C(32, 30); c.rect(2, 0, 28, 26, R['blue'][2]); c.rect(4, 2, 24, 22, R['blue'][3]); c.hline(2, 0, 28, R['gold'][3])
    for i in range(4, 28, 4): c.vline(i, 26, 4, R['gold'][2])
    c.disc(16, 13, 6, R['gold'][3]); c.disc(16, 13, 3, R['blue'][2])
    _psave('tapestry', c, 0, {'flat': True})
    c = C(32, 40); c.rect(1, 2, 30, 38, R['wood'][1]); c.rect(3, 4, 26, 34, R['wood'][0])
    for sy in (12, 24, 36):
        c.hline(3, sy, 26, R['wood'][3])
        for i in range(4, 28, 4): c.shaded_disc(i + 1, sy - 4, 2, R[['red', 'magic', 'green', 'gold', 'frost', 'fire'][(i // 4 + sy) % 6]], lo=1)
    _psave('potion_shelf', c, 0, {'solid': [32, 10]})
    c = C(32, 40); c.rect(1, 2, 30, 38, R['wood'][1]); c.rect(3, 4, 26, 34, R['wood'][0])
    for sy in (12, 24, 36):
        c.hline(3, sy, 26, R['wood'][3])
        for i in range(4, 28, 3): c.rect(i, sy - 7, 2, 7, R['thatch'][3 + (i % 2)]); c.set(i, sy - 4, R['red'][2])
    _psave('scroll_rack', c, 0, {'solid': [32, 10]})
    c = C(30, 16); c.rect(1, 4, 28, 6, R['wood'][3]); c.hline(1, 4, 28, R['wood'][4]); c.rect(2, 10, 3, 6, R['wood'][1]); c.rect(25, 10, 3, 6, R['wood'][1]); c.rect(1, 0, 28, 4, R['wood'][2])
    _psave('pew', c, 0, {'solid': [30, 6]})
    c = C(30, 26); c.rect(1, 6, 28, 14, R['wood'][2]); c.hline(1, 6, 28, R['wood'][4]); c.rect(4, 2, 10, 5, R['white'][4]); c.rect(16, 3, 8, 3, R['red'][2]); c.rect(2, 20, 3, 6, R['wood'][1]); c.rect(25, 20, 3, 6, R['wood'][1])
    _psave('podium', c, 0, {'solid': [28, 10]})
    c = C(24, 30); c.rect(4, 4, 16, 24, R['white'][3]); c.rect(6, 6, 12, 20, R['white'][2]); c.rect(2, 0, 20, 4, R['gold'][3]); c.disc(12, 14, 4, R['frost'][3])
    _psave('mirror', c, 0, {'solid': [16, 4]})

# ================================================================ icons
def icons(add):
    def hat(rm, brim=True):
        def f(c):
            c.shaded_disc(8, 8, 5, R[rm], lo=1); c.rect(3, 8, 10, 3, R[rm][2])
            if brim: c.hline(1, 11, 14, R[rm][1]); c.hline(1, 12, 14, R[rm][0])
        return f
    add('hat', hat('brown')); add('hat_fancy', hat('red')); add('hat_fur', hat('wolf'))
    def crown(rm):
        def f(c):
            c.rect(3, 7, 10, 5, R[rm][3]); [c.rect(3 + i * 4, 4, 2, 4, R[rm][4]) for i in range(3)]; c.set(8, 9, R['red'][3]); c.hline(3, 11, 10, R[rm][1])
        return f
    add('circlet', crown('silver')); add('crown', crown('gold'))
    def helm(c):
        c.shaded_disc(8, 9, 5, R['iron'], lo=1); c.rect(3, 9, 10, 3, R['iron'][2]); c.line(3, 7, 0, 2, R['white'][3]); c.line(13, 7, 15, 2, R['white'][3])
    add('helm_horn', helm)
    def dye(rm):
        def f(c):
            c.rect(5, 3, 6, 2, R['wood'][3]); c.rect(4, 5, 8, 9, R['white'][2]); c.rect(5, 8, 6, 5, R[rm][3]); c.set(5, 8, R[rm][4])
        return f
    add('dye', dye('red'))
    def cloth(rm):
        def f(c):
            c.rect(4, 3, 8, 11, R[rm][2]); c.rect(1, 3, 3, 6, R[rm][1]); c.rect(12, 3, 3, 6, R[rm][1]); c.vline(4, 3, 11, R[rm][3]); c.hline(6, 3, 4, R['white'][3])
        return f
    add('cloth', cloth('teal')); add('cloth_fur', cloth('brown')); add('cloth_elf', cloth('green')); add('cloth_gown', cloth('purple'))
    def shell(c): c.shaded_disc(8, 9, 6, R['orange'], ry=5, lo=1); [c.line(8, 13, 3 + i * 2, 5, R['orange'][1]) for i in range(6)]
    add('shell', shell)
    def amber(c): c.shaded_disc(8, 8, 5, R['gold'], lo=1); c.set(6, 6, R['white'][4]); c.set(9, 9, R['orange'][2])
    add('amber', amber)
    def silk(c): [c.line(2, 2 + i * 3, 14, 4 + i * 3, R['white'][3 + (i % 2)]) for i in range(4)]
    add('silk', silk)
    def mead(c): c.rect(4, 4, 8, 10, R['gold'][3]); c.hline(4, 3, 8, R['white'][4]); c.vline(12, 6, 5, R['gold'][2]); c.vline(4, 4, 10, R['gold'][4])
    add('mead', mead)
    def claw(c): [c.line(4 + i * 3, 13, 8 + i * 3, 3, R['white'][3]) for i in range(3)]
    add('claw', claw)
    def charm(c): c.line(8, 1, 8, 5, R['thatch'][2]); c.shaded_disc(8, 9, 4, R['frost'], lo=1); c.line(6, 8, 10, 10, R['frost'][0]); c.line(8, 7, 8, 11, R['frost'][0])
    add('charm', charm)
    def moss(c): [c.shaded_disc(4 + i * 4, 10 - (i % 2) * 2, 3, R['frost'], lo=1) for i in range(3)]
    add('frostmoss', moss)
    def petal(c): [c.shaded_disc(8 + math.cos(t) * 3, 8 + math.sin(t) * 3, 2.5, R['white'], lo=2) for t in (0, 2.1, 4.2)]; c.disc(8, 8, 1.5, R['gold'][4])
    add('moonpetal', petal)
    def skull_ring(c):
        for k in range(24):
            t = k / 24 * 6.283; c.set(int(8 + math.cos(t) * 4.5), int(10 + math.sin(t) * 4), R['silver'][3 if k < 12 else 2])
        c.shaded_disc(8, 5, 2.5, R['frost'], lo=1)
    add('ring_cold', skull_ring)
    def scroll(c): c.rect(3, 4, 10, 8, R['thatch'][4]); c.rect(2, 3, 12, 2, R['thatch'][2]); c.rect(2, 11, 12, 2, R['thatch'][2]); [c.hline(5, 6 + j * 2, 6, R['brown'][1]) for j in range(2)]
    add('scroll', scroll)
    def fish_dried(c): c.shaded_disc(8, 8, 6, R['thatch'], ry=3, lo=1); c.line(13, 8, 15, 5, R['thatch'][2]); c.line(13, 8, 15, 11, R['thatch'][2]); c.set(4, 7, R['black'][0])
    add('fish_dried', fish_dried)
    def hide(c): c.rect(3, 3, 10, 10, R['gray'][3]); c.rect(1, 5, 2, 6, R['gray'][2]); c.rect(13, 5, 2, 6, R['gray'][2]); [c.set(4 + i, 5 + (i * 3) % 7, R['gray'][1]) for i in range(8)]
    add('hide_troll', hide)
    def bow(c): c.line(4, 2, 12, 8, R['wood'][3]); c.line(12, 8, 4, 14, R['wood'][3]); c.line(4, 2, 4, 14, R['white'][4])
    add('bow', bow)

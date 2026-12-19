"""Builds data/world.json (the walled city of Runheim and its wilds) from the v0.12 base layout.
Run from the repo root:  python3 tools/layout/build_city.py  [--preview out.png]

The old town keeps its exact internal layout. Space is opened north of it (castle ward, noble row) and
west of it (west-gate ward, slums) by moving everything north of old y=58 up and everything west of old
x=28 left. New wilderness is added east (deep forest, old quarry) and south (barrow moor, gallows hill).
Also rewrites the farm plot coordinates in data/balance.json.
"""
import json, os, sys, math, random

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASE = os.path.join(ROOT, 'tools/layout/world_v12_base.json')
OUT = os.path.join(ROOT, 'data/world.json')
SIZE = [330, 250]

def tx(x): return x + 10 if x < 28 else x + 60
def ty(y): return y + 4 if y < 58 else y + 44
def tp(p): return [tx(p[0]), ty(p[1])] + list(p[2:])
def trect(r):
    cx, cy = r[0] + r[2] / 2, r[1] + r[3] / 2
    dx, dy = tx(cx) - cx, ty(cy) - cy
    return [r[0] + dx, r[1] + dy, r[2], r[3]]

def transform(w):
    w['size'] = SIZE
    w['town']['center'] = tp(w['town']['center'])
    w['plaza'] = trect(w['plaza'])
    for r in w['roads']: r['pts'] = [tp(p) for p in r['pts']]
    w['cobble_bounds'] = [40, 66, 166, 122]
    w['river']['pts'] = [tp(p) for p in w['river']['pts']]
    w['river']['pts'][0][1] = -3
    w['river']['pts'][-1][1] = SIZE[1] + 3
    w['ponds'] = [tp(p) for p in w['ponds']]
    for b in w['bridges']:
        r = trect([b['x'], b['y'], b['w'], b['h']]); b['x'], b['y'] = r[0], r[1]
    w['farm'] = [trect(f) for f in w['farm']]
    w['forest']['dark_from_x'] = tx(w['forest']['dark_from_x'])
    for b in w['buildings']: b['x'], b['y'] = tx(b['x']), ty(b['y'])
    w['props'] = [[p[0], tx(p[1]), ty(p[2])] + p[3:] for p in w['props']]
    w['anchors'] = {k: tp(v) for k, v in w['anchors'].items()}
    w['starts'] = {k: tp(v) for k, v in w['starts'].items()}
    w['elf_camp']['center'] = tp(w['elf_camp']['center'])
    for z in w['zones']: z['rect'] = trect(z['rect'])
    for s in w['spawners']: s['pos'] = tp(s['pos'])
    w['paved'] = [trect(p) for p in w['paved']]
    w['clearings'] = [tp(c) for c in w['clearings']]
    return w

# ---------------------------------------------------------------- the new city
WALL = dict(x0=40, y0=66, x1=204, y1=188)
GATES = {'north': [144, 66], 'west': [40, 130], 'south': [152, 188]}

def city(w):
    rnd = random.Random(7)
    B = w['buildings']; Pp = w['props']; A = w['anchors']; roads = w['roads']
    def bld(id_, sprite, x, y, name, interior=''):
        B.append({'id': id_, 'sprite': sprite, 'x': x, 'y': y, 'interior': interior, 'name': name})
    def prop(name, x, y): Pp.append([name, x, y])
    def road(pts, wd=1.3): roads.append({'pts': pts, 'w': wd})
    # walls: segments are runs between gates; the river closes the east side
    x0, y0, x1, y1 = WALL['x0'], WALL['y0'], WALL['x1'], WALL['y1']
    w['walls'] = {
        'segments': [[[x0, y0], [x1, y0]], [[x0, y0], [x0, y1]], [[x0, y1], [x1 - 4, y1]]],
        'gates': [dict(pos=GATES['north'], side='h', name='북문'), dict(pos=GATES['south'], side='h', name='남문'), dict(pos=GATES['west'], side='v', name='서문')],
        'towers': [[x0, y0], [x0, y1], [x1, y0], [x1 - 4, y1], [x0, 98], [x0, 160], [96, y0], [196, y0], [100, y1], [196, y1]],
    }
    w['no_forest'] = [[x0, y0, x1 - x0 + 2, y1 - y0 + 1]]
    # ---------------- castle ward (north)
    road([[144, 60], [144, 104]], 1.6)            # north road through the ward (joins the old one)
    road([[46, 102], [200, 102]], 1.4)            # ward street along the old town's north edge
    road([[52, 87], [138, 87]], 1.2)              # noble row
    road([[150, 96], [192, 96]], 1.2)             # castle forecourt street
    road([[172, 96], [172, 93]], 1.4)
    w['paved'] += [[150, 72, 50, 26], [46, 85, 96, 4], [44, 100, 160, 4]]
    bld('keep', 'keep', 172, 92, '룬하임 성채')
    bld('barracks_e', 'barracks', 191, 92, '동쪽 병영')
    bld('barracks_w', 'barracks', 156, 82, '서쪽 병영')
    for i, x in enumerate((60, 78, 96, 116)):
        bld('manor_%d' % i, 'manor', x, 84, ['얼음매 가문 저택', '붉은참나무 가문 저택', '세 갈까마귀 저택', '은사슬 가문 저택'][i])
        prop('banner_pole', x - 5, 86); prop('banner_pole', x + 5, 86)
    th = ['townhouse_a', 'townhouse_b', 'townhouse_c', 'townhouse_d', 'townhouse_e', 'townhouse_f']
    x = 48; k = 0
    while x < 138:
        sp = th[k % len(th)]
        bld('th_n%d' % k, sp, x, 99, '연립주택'); x += 6 if sp in ('townhouse_c', 'townhouse_f', 'townhouse_a') else 7; k += 1
    for i in range(4): prop('dummy', 180 + i * 3, 97)
    prop('brazier', 166, 94); prop('brazier', 178, 94); prop('well', 186, 99); prop('cart', 158, 98)
    for x_ in (150, 162, 182, 198): prop('lamp', x_, 101)
    A['castle_gate'] = [172, 94]; A['parade'] = [184, 98]; A['noble_row'] = [96, 88]
    # ---------------- west-gate ward and the slums (west)
    road([[40, 130], [102, 124]], 1.6)            # west road inside the wall (old road continues outside)
    road([[70, 104], [70, 186]], 1.2)             # crow street
    road([[42, 116], [98, 116]], 1.1)
    road([[42, 142], [96, 142]], 1.1)
    road([[42, 162], [82, 162]], 1.0)
    w['paved'] += [[46, 126, 20, 12], [42, 114, 56, 4], [68, 104, 5, 82], [42, 140, 54, 4]]
    for i, x in enumerate(range(46, 98, 7)):
        if 66 <= x <= 74: continue
        bld('th_w1_%d' % i, th[(i + 2) % 6], x, 114, '연립주택')
    for i, x in enumerate(range(76, 98, 7)):
        bld('th_w2_%d' % i, th[(i + 4) % 6], x, 127, '연립주택')
    bld('tavern_crow', 'tavern_crow', 58, 140, '검은 까마귀 선술집')
    bld('warehouse_w', 'warehouse', 84, 140, '토르발 방직 공방')
    # market square at the west gate
    for (n, px, py) in (('stall_red', 49, 131), ('stall_blue', 55, 134), ('stall_red', 61, 131), ('pillory', 56, 128), ('cart', 50, 136), ('well', 63, 136), ('lamp', 47, 127), ('lamp', 65, 127)):
        prop(n, px, py)
    A['west_market'] = [56, 132]; A['west_gate_in'] = [44, 130]
    A['crow_door'] = [61, 142]; A['warehouse_door'] = [86, 142]
    w['starts'].update({'slums': [58, 168], 'dock': [190, 172], 'west_gate': [46, 131]})
    # slums: shacks packed into crooked rows
    sh = ['shack_a', 'shack_b', 'shack_c']
    k = 0
    for row_y in (152, 160, 170, 178, 186):
        x = 44 + (row_y % 3)
        while x < 80:
            if 67 <= x <= 73: x = 74; continue
            if row_y == 186: break
            bld('shack_%d' % k, sh[k % 3], x, row_y, '판잣집'); x += 5 + rnd.randint(0, 2); k += 1
    for (n, px, py) in (('barrel', 47, 154), ('crate', 52, 163), ('brazier', 62, 164), ('cart', 76, 172), ('barrel', 78, 181), ('gibbet', 65, 156)):
        prop(n, px, py)
    A['slums'] = [60, 166]
    # properties for sale, from a slum shack to a manor (the concept: many homes, very different prices)
    npc_homes = {'th_w1_1', 'tavern_crow'}
    sale = {}
    for b_ in B:
        if b_['id'] in npc_homes: continue
        if b_['sprite'].startswith('shack') and int(b_['id'].split('_')[1]) % 5 == 2:
            sale[b_['id']] = dict(price=70, tier='빈민가 판잣집', comfort=-3, tax=0.4, fame=0)
        elif b_['sprite'].startswith('townhouse') and (b_['id'].startswith('th_w2') or b_['id'] in ('th_n3', 'th_n8', 'th_n12', 'th_w1_6')):
            sale[b_['id']] = dict(price=340 if b_['id'].startswith('th_n') else 300, tier='연립주택', comfort=2, tax=1.6, fame=2)
        elif b_['id'] in ('manor_1', 'manor_3'):
            sale[b_['id']] = dict(price=2400 if b_['id'] == 'manor_1' else 2800, tier='귀족 저택', comfort=6, tax=5.0, fame=8)
    for b_ in B:
        if b_['id'] in sale: b_['sale'] = sale[b_['id']]
    # ---------------- outside the walls
    # gallows hill and the graveyard beside the south road
    road([[152, 188], [152, 246]], 1.4)
    road([[152, 214], [176, 220]], 1.0)
    for (n, px, py) in (('gallows', 172, 218), ('gibbet', 178, 222), ('tree_dead', 182, 216), ('tree_dead', 168, 224), ('brazier', 168, 219)):
        prop(n, px, py)
    for i in range(18):
        prop('grave1' if rnd.random() < .6 else 'grave2', 124 + (i % 6) * 3 + rnd.randint(-1, 1), 210 + (i // 6) * 4 + rnd.randint(-1, 1))
    prop('tree_dead', 120, 208); prop('tree_dead', 142, 222); prop('shack_c', 0, 0) if False else None
    A['gallows_hill'] = [172, 222]; A['graveyard'] = [131, 216]
    # the barrow moor: open, dead trees, standing stones
    for i in range(60):
        prop('tree_dead' if i % 4 else 'rock_moss', rnd.randint(20, 250), rnd.randint(200, 246))
    for i in range(7): prop('runestone', rnd.randint(40, 230), rnd.randint(206, 244))
    # east: the deep forest and the old quarry
    road([[259, 118], [292, 104], [300, 80]], 1.2)
    for (n, px, py) in (('ruin', 296, 70), ('ruin', 304, 76), ('runestone', 300, 64), ('rock2', 290, 72), ('rock2', 310, 70), ('rock1', 306, 82), ('ruin', 288, 80)):
        prop(n, px, py)
    A['old_quarry'] = [300, 78]
    # zones: districts first (zone_at returns the first match)
    z = w['zones']
    old = {zz['id']: zz for zz in z}
    old['farmland']['rect'] = [78, 190, 70, 30]          # farmland now lies outside the south wall
    new_z = [
        dict(id='dock', rect=old['dock']['rect'], safe=True),
        dict(id='castle_ward', rect=[146, 67, 58, 33], safe=True),
        dict(id='noble_row', rect=[41, 67, 104, 24], safe=True),
        dict(id='slums', rect=[41, 146, 40, 41], safe=True),
        dict(id='west_ward', rect=[41, 104, 57, 42], safe=True),
        dict(id='town', rect=[41, 67, 165, 121], safe=True),
        dict(id='elf_camp', rect=old['elf_camp']['rect'], safe=True),
        dict(id='gallows_hill', rect=[160, 206, 30, 24]),
        dict(id='barrow_moor', rect=[0, 196, 260, 54]),
        dict(id='old_quarry', rect=[276, 50, 50, 46]),
        dict(id='farmland', rect=old['farmland']['rect']),
        dict(id='north_woods', rect=[30, 0, 180, 64]),
        dict(id='west_woods', rect=[0, 60, 40, 136]),
        dict(id='dark_forest', rect=[210, 0, 120, 196]),
        dict(id='south_woods', rect=[150, 188, 60, 10]),
    ]
    w['zones'] = new_z
    w['moors'] = [[0, 196, 260, 54]]
    # spawners: anything that landed inside the walls moves out; new wilds get their own
    for s_ in w['spawners']:
        x_, y_ = s_['pos']
        if WALL['x0'] - 2 <= x_ <= WALL['x1'] + 2 and WALL['y0'] - 2 <= y_ <= WALL['y1'] + 2:
            s_['pos'] = [x_, WALL['y1'] + 10] if y_ > 140 else [x_, WALL['y0'] - 12]
            if s_['zone'] in ('farmland',): s_['pos'] = [rnd.randint(90, 140), 204]
    w['spawners'] += [
        dict(zone='barrow_moor', pos=[60, 224], mon='wolf', n=3, r=8, night_only=True),
        dict(zone='barrow_moor', pos=[110, 236], mon='goblin', n=4, r=5),
        dict(zone='barrow_moor', pos=[210, 230], mon='bandit', n=2, r=6, night_only=True),
        dict(zone='barrow_moor', pos=[30, 206], mon='boar', n=2, r=6),
        dict(zone='gallows_hill', pos=[176, 226], mon='wisp', n=2, r=4, night_only=True),
        dict(zone='old_quarry', pos=[298, 74], mon='goblin', n=5, r=6),
        dict(zone='old_quarry', pos=[310, 60], mon='wolf_mut', n=1, r=4),
        dict(zone='dark_forest', pos=[280, 140], mon='wisp', n=3, r=6),
        dict(zone='dark_forest', pos=[300, 180], mon='slime_mut', n=3, r=6),
        dict(zone='dark_forest', pos=[270, 20], mon='wolf', n=4, r=6),
        dict(zone='north_woods', pos=[120, 24], mon='boar', n=2, r=6),
        dict(zone='west_woods', pos=[16, 170], mon='wolf', n=3, r=6),
        dict(zone='barrow_moor', pos=[131, 216], mon='ghoul', n=3, r=6, night_only=True),
        dict(zone='barrow_moor', pos=[204, 214], mon='drowned', n=3, r=5, night_only=True),
        dict(zone='north_woods', pos=[204, 36], mon='drowned', n=2, r=5, night_only=True),
        dict(zone='barrow_moor', pos=[90, 232], mon='wight', n=2, r=6, night_only=True),
    ]
    w['gather'] += [dict(item='herb', n=10, zone='barrow_moor', tag='flora'), dict(item='glowcap', n=8, zone='old_quarry', tag='flora')]
    w['clearings'] += [[300, 74, 12], [172, 220, 9], [131, 216, 8]]
    w['folk'] = [
        dict(area=[100, 104, 100, 56], n=14, kind='commoner'),   # old town
        dict(area=[42, 104, 54, 40], n=8, kind='commoner'),      # west-gate ward
        dict(area=[42, 146, 38, 40], n=8, kind='poor'),          # slums
        dict(area=[46, 84, 96, 6], n=5, kind='noble'),           # noble row
        dict(area=[146, 92, 56, 10], n=5, kind='guard'),         # castle forecourt
        dict(area=[140, 66, 10, 36], n=2, kind='guard'),         # north road
        dict(area=[178, 166, 22, 18], n=4, kind='commoner'),     # dock
    ]
    return w

def balance_plots():
    p = os.path.join(ROOT, 'data/balance.json'); b = json.load(open(p))
    base = json.load(open(os.path.join(ROOT, 'tools/layout/balance_v12_plots.json'))) if os.path.exists(os.path.join(ROOT, 'tools/layout/balance_v12_plots.json')) else None
    if base is None:
        base = b['farm']['plots']; json.dump(base, open(os.path.join(ROOT, 'tools/layout/balance_v12_plots.json'), 'w'))
    b['farm']['plots'] = [tp(q) for q in base]
    b['zones'].update({'castle_ward': {'name': '성채 구역'}, 'noble_row': {'name': '귀족 거리'}, 'west_ward': {'name': '서문 구역'},
                       'slums': {'name': '까마귀 골목 (빈민가)'}, 'barrow_moor': {'name': '망자의 황야'}, 'gallows_hill': {'name': '교수대 언덕'},
                       'old_quarry': {'name': '옛 채석장'}, 'south_woods': {'name': '남쪽 숲'}, 'farmland': {'name': '성 밖 농지'},
                       'campus': {'name': '룬하임 대학 캠퍼스'}, 'saltness': {'name': '소금곶 항구'}, 'coast': {'name': '남쪽 해안'},
                       'heimskar_sea': {'name': '서리바다'}, 'ringholm': {'name': '링홀름 마을'}, 'ringholm_isle': {'name': '링홀름 섬'},
                       'skeggen': {'name': '스케겐 섬'}, 'ravenrock': {'name': '까마귀바위'}})
    json.dump(b, open(p, 'w'), ensure_ascii=False, indent=1)

def main():
    w = transform(json.load(open(BASE)))
    w = city(w)
    import expansion
    w = expansion.expand(w)
    json.dump(w, open(OUT, 'w'), ensure_ascii=False, indent=1)
    balance_plots()
    if '--preview' in sys.argv: preview(w, sys.argv[sys.argv.index('--preview') + 1])

def preview(w, path):
    sys.path.insert(0, os.path.join(ROOT, 'tools/art'))
    from pix import C, hexc
    W, H = w['size']; k = 3
    c = C(W * k, H * k)
    def fill(x, y, col):
        for j in range(k):
            for i in range(k): c.set(x * k + i, y * k + j, col)
    forest, grass, moor = hexc('#24361f'), hexc('#4a5a34'), hexc('#3a3a30')
    for y in range(H):
        for x in range(W):
            col = forest
            for r in w['no_forest'] + w['clearings'] and w['no_forest']:
                if r[0] <= x < r[0] + r[2] and r[1] <= y < r[1] + r[3]: col = grass
            for r in w['moors']:
                if r[0] <= x < r[0] + r[2] and r[1] <= y < r[1] + r[3]: col = moor
            if x >= w['forest']['dark_from_x'] and col == forest: col = hexc('#141e18')
            fill(x, y, col)
    sea = w.get('sea')
    if sea:
        for y in range(H):
            for x in range(W):
                land = y < sea['y0']
                for il in w.get('isles', []):
                    u = (x - il['c'][0]) / il['r'][0]; v = (y - il['c'][1]) / il['r'][1]
                    if u * u + v * v < 1: land = True
                if not land: fill(x, y, hexc('#1c3450'))
    for f in w['farm']:
        for y in range(int(f[1]), int(f[1] + f[3])):
            for x in range(int(f[0]), int(f[0] + f[2])): fill(x, y, hexc('#6a5030'))
    def seg(pts, r, col):
        for a, b in zip(pts, pts[1:]):
            n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 2) + 1
            for i in range(n + 1):
                t = i / n; x = a[0] + (b[0] - a[0]) * t; y = a[1] + (b[1] - a[1]) * t
                for dy in range(-int(r), int(r) + 1):
                    for dx in range(-int(r), int(r) + 1): fill(int(x + dx), int(y + dy), col)
    for p in w['paved']:
        for y in range(int(p[1]), int(p[1] + p[3])):
            for x in range(int(p[0]), int(p[0] + p[2])): fill(x, y, hexc('#6a6660'))
    for r in w['roads']: seg(r['pts'], r['w'] / 2, hexc('#8a7a5a'))
    seg(w['river']['pts'], w['river']['w'] / 2, hexc('#2a4a6a'))
    for p in w['ponds']: seg([p[:2], p[:2]], p[2], hexc('#2a4a6a'))
    for s in w['walls']['segments']: seg(s, 0.5, hexc('#c8c0b0'))
    for g in w['walls']['gates']: seg([g['pos'], g['pos']], 1, hexc('#e0a040'))
    for b in w['buildings']:
        for dx in range(-3, 4):
            for dy in range(-4, 1): fill(int(b['x'] + dx), int(b['y'] + dy), hexc('#a04040') if b.get('interior') else hexc('#806060'))
    for s in w['spawners']: seg([s['pos'], s['pos']], 1, hexc('#ff40ff'))
    for a in w['anchors'].values(): fill(int(a[0]), int(a[1]), hexc('#ffff80'))
    c.save(path)

if __name__ == '__main__': main()

"""Aurelia, the middle of the continent: Verna Ford (베르나 나루), a market town where the north–south road crosses the
imperial highway at the great river bridge. Wheat, poplars, a windmill and a broken aqueduct on the far bank.
Same world.json schema as the others, in its own file (data/world_aurelia.json).

Run:  python3 tools/layout/build_aurelia.py
"""
import json, os, random
ROOT = os.path.join(os.path.dirname(__file__), '..', '..')
W, H = 150, 110

def build():
    r = random.Random(5521)
    b = []
    def bld(id_, sprite, x, y, name, interior=''):
        b.append(dict(id=id_, sprite=sprite, x=x, y=y, interior=interior, name=name))
    # north side of the highway
    bld('au_inn', 'au_inn', 21, 55, '황금 이삭 역참', 'au_inn')
    bld('au_stable', 'stable', 8, 55, '역참 마굿간')
    bld('au_prefect', 'au_prefect', 49, 50, '집정관 청사', 'au_prefect')
    bld('au_chapel', 'au_chapel', 67, 55, '태양 사당', 'au_chapel')
    bld('au_house_n0', 'au_house_a', 78, 55, '방앗간 주인의 집')
    bld('au_granary', 'au_granary', 89, 55, '베르나 곡물 창고', 'au_granary')
    # the back street
    bld('au_fort', 'au_fort', 18, 72, '가도 수비대 요새', 'au_fort')
    bld('au_house_s0', 'au_house_b', 46, 72, '역마차 마부의 집')
    bld('au_house_s1', 'au_house_c', 57, 72, '퇴역병의 집')
    bld('au_house_s2', 'au_house_a', 70, 72, '빵집 가족의 집')
    bld('au_house_s3', 'au_house_b', 82, 72, '나루지기의 집')
    # the far bank
    bld('au_windmill', 'au_windmill', 124, 48, '언덕 풍차')

    plaza = [40, 51, 19, 10]
    roads = [
        dict(pts=[[2, 58.5], [148, 58.5]], w=2.0),                 # the imperial highway, over the bridge
        dict(pts=[[34, 2], [34, 108]], w=1.6),                     # the north–south road: Runheim one way, Vespera the other
        dict(pts=[[12, 75.5], [90, 75.5]], w=1.3),                 # back street
        dict(pts=[[62, 58.5], [62, 75.5]], w=1.2), dict(pts=[[88, 58.5], [88, 75.5]], w=1.2),
        dict(pts=[[124, 58.5], [124, 50]], w=1.1),                 # up to the mill
        dict(pts=[[112, 58.5], [112, 80]], w=1.0),                 # field track
    ]
    paved = [[40, 51, 19, 10], [95, 56, 16, 5]]
    river = dict(pts=[[103, -3], [99, 28], [103, 58], [100, 84], [102, 113]], w=3.2, bank=4.8)
    bridges = [dict(x=96, y=57, w=14, h=3)]
    farm = [[108, 63, 3, 15], [114, 63, 28, 15], [108, 28, 30, 14]]

    blocked = []
    for e in b: blocked.append((e['x'] - 7, e['y'] - 9, 14, 13))
    blocked.append((38, 40, 23, 22)); blocked.append((92, 0, 16, H))
    def free(x, y, pad=0):
        for (bx, by, bw, bh) in blocked:
            if bx - pad <= x < bx + bw + pad and by - pad <= y < by + bh + pad: return False
        for (fx, fy, fw, fh) in farm:
            if fx - 1 <= x < fx + fw + 1 and fy - 1 <= y < fy + fh + 1: return False
        for rd in roads:
            p = rd['pts']
            for i in range(len(p) - 1):
                (ax, ay), (cx, cy) = p[i], p[i + 1]
                dx, dy = cx - ax, cy - ay; L2 = dx * dx + dy * dy or 1e-6
                t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / L2))
                if ((ax + dx * t - x) ** 2 + (ay + dy * t - y) ** 2) ** .5 < rd['w'] + 1.2 + pad: return False
        return True

    props = []
    def P(name, x, y): props.append([name, x, y])
    # the square: the emperor's statue, stalls, benches, banners
    P('statue', 49, 56); P('well', 43, 53)
    for (x, y, k) in ((43, 60, 'stall_red'), (55, 60, 'stall_red'), (55, 53, 'stall_blue')): P(k, x, y)
    for x in (46, 52): P('bench', x, 60)
    for x in (41, 57): P('banner_pole', x, 51)
    for (x, y) in ((39, 56), (60, 56)): P('lamp', x, y)
    # the highway: poplars both sides, lamps in town, milestones out of it
    for x in range(4, 148, 7):
        for y in (55, 62):
            if free(x, y, .5): P('poplar', x, y)
    for x in (12, 28, 66, 80): P('lamp', x, 57)
    for (x, y) in ((6, 60), (140, 60), (36, 10), (36, 100)): P('milestone', x, y)
    for y in range(6, 106, 9):
        for x in (31, 37):
            if free(x, y, .3) and abs(y - 58) > 6 and abs(y - 75) > 3: P('poplar', x, y)
    # the bridge end, the granary yard, the inn yard
    for (x, y) in ((92, 60), (93, 60), (86, 57), (91, 57)): P('barrel' if (x + y) % 2 else 'crate', x, y)
    P('cart', 27, 57); P('cart', 84, 57); P('hay', 14, 56); P('hay', 15, 57); P('signpost', 32, 57); P('signpost', 110, 57)
    # far bank: wheat in the fields, shocks along the track, the broken aqueduct marching north-east
    for (fx, fy, fw, fh) in farm:
        for yy in range(fy, fy + fh, 2):
            for xx in range(fx, fx + fw, 2):
                if r.random() < .8: P('crop_wheat_3' if r.random() < .8 else 'crop_wheat_2', xx + r.random() * .6, yy + r.random() * .6)
    for (x, y) in ((110, 81), (113, 81), (143, 66), (143, 72), (106, 44), (139, 34)): P('wheat_shock', x, y)
    P('scarecrow', 127, 70); P('scarecrow', 122, 34); P('hay', 128, 52); P('fence', 119, 51); P('fence', 129, 51)
    for i, x in enumerate((108, 118, 128, 138)): P('aqueduct', x, 20 - i)
    # scattered trees and stones on the open plain
    n = 0
    while n < 40:
        x = r.randint(4, W - 5); y = r.randint(4, H - 5)
        if not free(x, y, 1.5): continue
        if any(abs(x - q[1]) < 4 and abs(y - q[2]) < 3 for q in props): continue
        P(r.choice(['oak1', 'oak2', 'birch', 'bush1', 'bush2', 'rock1', 'poplar', 'hay']), x, y); n += 1

    anchors = dict(plaza=[49, 59], au_plaza=[49, 59], market=[45, 61.5], au_market=[44, 61.5], au_market2=[55, 61.5], au_bridge=[103, 58.5], au_bridge_west=[93, 59],
                   au_inn_front=[21, 57], au_mill=[124, 51], au_fields=[112, 72], au_north=[34, 14], au_south=[34, 96], au_east=[140, 58.5],
                   au_fort_front=[18, 74], au_chapel_front=[67, 57], au_riverside=[93, 68], au_backstreet=[62, 75.5], au_granary_front=[89, 57], au_stable_front=[8, 57.5])
    world = dict(
        size=[W, H], seed=5521, region='aurelia',
        town=dict(center=[49, 60], radii=[90, 80]), plaza=plaza, roads=roads, cobble_bounds=[0, 40, 96, 40],
        river=river, ponds=[], bridges=bridges, farm=farm,
        forest=dict(clear_road=3, town_margin=6, dark_from_x=9999), buildings=b, props=props, anchors=anchors,
        starts=dict(town=[49, 60]), elf_camp=dict(center=[-80, -80], r=0),
        zones=[dict(id='au_town', rect=[0, 40, 96, 40], safe=True), dict(id='au_fields', rect=[106, 0, 44, H], safe=False), dict(id='au_plain', rect=[0, 0, W, H], safe=True)],
        spawners=[dict(zone='au_fields', pos=[136, 90], mon='boar', n=2, r=5), dict(zone='au_fields', pos=[140, 10], mon='wolf', n=2, r=5)],
        gather=[dict(item='herb', n=8, zone='au_plain', tag='flora')],
        paved=paved, clearings=[], walls={}, no_forest=[], moors=[], open=[[0, 0, W, H]],
        folk=[dict(area=[40, 52, 19, 9], n=7, kind='commoner'), dict(area=[6, 57, 84, 4], n=6, kind='commoner'), dict(area=[14, 74, 74, 3], n=4, kind='noble')],
        ships=[],
        borders=[dict(id='north', x=36, y=6, route='aurelia_runheim_road', routes=['aurelia_runheim_road', 'aurelia_sylvaren_road'], name='북행 가도 — 룬하임·실바렌 방면'),
                 dict(id='south', x=36, y=103, route='aurelia_vespera_road', name='남행 가도 — 베스페라 방면'),
                 dict(id='east', x=146, y=57, route='aurelia_aurelium_road', name='제국 동쪽 가도 — 아우렐리움 방면'),
                 dict(id='coach', x=57, y=60, route='aurelia_aurelium_road', routes=['aurelia_aurelium_road', 'aurelia_runheim_road', 'aurelia_vespera_road', 'aurelia_sylvaren_road'],
                      name='광장 역마차 정류장 — 수도 아우렐리움행')],
    )
    return world

if __name__ == '__main__':
    w = build()
    p = os.path.join(ROOT, 'data', 'world_aurelia.json')
    json.dump(w, open(p, 'w'), ensure_ascii=False, separators=(',', ':'))
    print('aurelia: %d buildings, %d props -> %s' % (len(w['buildings']), len(w['props']), os.path.normpath(p)))

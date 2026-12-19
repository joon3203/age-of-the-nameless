"""Sylvaren, the great western forest: Silverleaf Hollow (은잎골), an elven village in a glade among silver giants.
The forest closes in on every side (the whole wood is the dark kind); roads leave east toward Runheim and south-east
toward Aurelia. Same world.json schema, in its own file (data/world_sylvaren.json).

Run:  python3 tools/layout/build_sylvaren.py
"""
import json, os, random
ROOT = os.path.join(os.path.dirname(__file__), '..', '..')
W, H = 150, 110

def build():
    r = random.Random(6603)
    b = []
    def bld(id_, sprite, x, y, name, interior=''):
        b.append(dict(id=id_, sprite=sprite, x=x, y=y, interior=interior, name=name))
    bld('syl_shrine', 'syl_shrine', 66, 38, '달샘 성소', 'syl_shrine')
    bld('syl_hall', 'syl_hall', 44, 46, '은잎 회당', 'syl_hall')
    bld('syl_inn', 'syl_inn', 90, 46, '이끼 등불 객사', 'syl_inn')
    bld('syl_lodge', 'syl_lodge', 96, 64, '숲지기 산막', 'syl_lodge')
    bld('syl_house_0', 'syl_house_a', 36, 66, '약초꾼의 나무집', 'syl_herbalist')
    bld('syl_house_1', 'syl_house_b', 52, 70, '활장이의 나무집')
    bld('syl_house_2', 'syl_house_a', 80, 72, '노래꾼의 나무집')

    plaza = [56, 48, 22, 12]
    roads = [
        dict(pts=[[67, 54], [67, 40]], w=1.2),                                         # up to the moonwell
        dict(pts=[[44, 54], [92, 54]], w=1.4),                                         # the glade walk
        dict(pts=[[92, 54], [112, 50], [130, 40], [148, 34]], w=1.4),                 # east road: Runheim
        dict(pts=[[67, 60], [70, 74], [96, 84], [118, 96], [126, 108]], w=1.4),       # south-east road: Aurelia
        dict(pts=[[36, 54], [36, 68]], w=1.0), dict(pts=[[52, 60], [52, 72]], w=1.0), dict(pts=[[80, 60], [80, 74]], w=1.0), dict(pts=[[96, 60], [96, 66]], w=1.0),
        dict(pts=[[44, 54], [44, 48]], w=1.0), dict(pts=[[90, 54], [90, 48]], w=1.0),
    ]
    paved = []
    blocked = []
    for e in b: blocked.append((e['x'] - 7, e['y'] - 9, 14, 13))
    def free(x, y, pad=0):
        for (bx, by, bw, bh) in blocked:
            if bx - pad <= x < bx + bw + pad and by - pad <= y < by + bh + pad: return False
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
    # the glade: lantern posts along the walk, a ring of menhirs, ferns and toadstools
    for x in range(46, 92, 6): P('syl_lantern', x, 52)
    for x in range(48, 92, 8): P('syl_lantern', x, 57)
    for (x, y) in ((58, 41), (75, 41), (56, 46), (78, 46)): P('syl_menhir', x, y)
    P('moonwell', 67, 50)
    for (x, y) in ((60, 50), (74, 50)): P('bench', x, y)
    for (x, y) in ((62, 58), (72, 58)): P('elf_tent', x, y)                        # the traders' awnings
    P('elf_statue', 67, 61)
    for (x, y) in ((86, 50), (87, 50)): P('barrel', x, y)
    P('target', 104, 62); P('target', 106, 64); P('drying_rack', 100, 70); P('fire_pit', 92, 68)
    # silver giants and their undergrowth inside the glade, kept off the paths
    n = 0
    while n < 70:
        x = r.uniform(30, 104); y = r.uniform(34, 80)
        if not free(x, y, 1.0): continue
        if any(abs(x - q[1]) < 2.5 and abs(y - q[2]) < 2 for q in props): continue
        P(r.choice(['syl_tree', 'syl_tree', 'syl_fern', 'syl_fern', 'syl_shrooms', 'bush_dark', 'syl_fern']), round(x, 1), round(y, 1)); n += 1
    # waymarks along the roads out
    for (x, y) in ((112, 48), (128, 39), (96, 82), (116, 93)): P('syl_menhir', x + 2, y - 2)
    for (x, y) in ((140, 34), (124, 104)): P('syl_lantern', x, y - 2)

    anchors = dict(plaza=[67, 55], syl_glade=[67, 55], market=[64, 59], syl_market=[62, 60], syl_market2=[72, 60], syl_well=[67, 52],
                   syl_hall_front=[44, 48], syl_inn_front=[90, 48], syl_lodge_front=[96, 66], syl_range=[104, 66], syl_fire=[92, 70],
                   syl_east=[130, 41], syl_southeast=[110, 92], syl_shrine_front=[67, 40], syl_grove=[40, 76])
    world = dict(
        size=[W, H], seed=6603, region='sylvaren',
        town=dict(center=[68, 57], radii=[42, 28]), plaza=plaza, roads=roads, cobble_bounds=[0, 0, 0, 0],
        river=dict(pts=[[-60, -60], [-50, -60]], w=0.1, bank=0.1), ponds=[[30, 40, 3.5]], bridges=[], farm=[],
        forest=dict(clear_road=3, town_margin=6, dark_from_x=0), buildings=b, props=props, anchors=anchors,
        starts=dict(town=[67, 55]), elf_camp=dict(center=[-80, -80], r=0),
        zones=[dict(id='syl_glade', rect=[26, 28, 84, 54], safe=True), dict(id='syl_deepwood', rect=[0, 0, W, H], safe=False)],
        spawners=[dict(zone='syl_deepwood', pos=[20, 94], mon='wolf', n=3, r=6), dict(zone='syl_deepwood', pos=[132, 70], mon='spider', n=3, r=5),
                  dict(zone='syl_deepwood', pos=[18, 14], mon='boar', n=2, r=5)],
        gather=[dict(item='herb', n=10, zone='syl_glade', tag='flora'), dict(item='moonpetal', n=5, zone='syl_deepwood', tag='flora'), dict(item='glowcap', n=6, zone='syl_deepwood', tag='flora')],
        paved=paved, clearings=[[67, 55, 30], [140, 34, 5], [126, 104, 5], [30, 40, 6]], walls={}, no_forest=[], moors=[], open=[],
        folk=[dict(area=[48, 50, 40, 10], n=7, kind='elf'), dict(area=[32, 62, 70, 12], n=4, kind='elf')],
        ships=[],
        borders=[dict(id='east', x=144, y=33, route='sylvaren_runheim_road', name='동쪽 숲길 — 룬하임 방면'),
                 dict(id='southeast', x=124, y=104, route='sylvaren_aurelia_road', routes=['sylvaren_aurelia_road', 'sylvaren_aurelium_road'], name='남동 숲길 — 아우렐리아 방면')],
    )
    return world

if __name__ == '__main__':
    w = build()
    p = os.path.join(ROOT, 'data', 'world_sylvaren.json')
    json.dump(w, open(p, 'w'), ensure_ascii=False, separators=(',', ':'))
    print('sylvaren: %d buildings, %d props -> %s' % (len(w['buildings']), len(w['props']), os.path.normpath(p)))

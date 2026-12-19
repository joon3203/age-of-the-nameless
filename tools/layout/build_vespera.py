"""Vespera, first region across the sea: the Crescent Harbour (초승달 항구).
A small, complete living loop — quay, tavern, customs house, market square, guild hall — written in the same
world.json schema World.gd already reads, as its own file (data/world_vespera.json). Runheim's world.json is untouched.

Run:  python3 tools/layout/build_vespera.py
"""
import json, os, random
ROOT = os.path.join(os.path.dirname(__file__), '..', '..')
W, H = 150, 110
SEA_Y = 82

def build():
    r = random.Random(7781)
    b = []    # buildings: x = centre tile, y = bottom tile row
    def bld(id_, sprite, x, y, name, interior=''):
        b.append(dict(id=id_, sprite=sprite, x=x, y=y, interior=interior, name=name))
    # the square: customs house at its head, facing the sea
    bld('ves_customs', 'ves_customs', 76, 58, '베스페라 세관', 'ves_customs')
    # the quay front
    bld('ves_tavern', 'ves_tavern', 52, 70, '은고래 주막', 'ves_tavern')
    bld('ves_house_q1', 'ves_house_a', 37, 70, '어부의 집')
    bld('ves_glass', 'ves_glass', 93, 70, '미렐라 유리 공방', 'ves_glass')
    bld('ves_guild', 'ves_guild', 106, 70, '해운 조합 회관', 'ves_guild')
    # the back street
    for i, (x, sp, nm) in enumerate([(42, 'ves_house_b', '선원의 집'), (54, 'ves_house_c', '그물 장인의 집'), (98, 'ves_house_d', '상인의 집'), (111, 'ves_house_a', '돛 장인의 집')]):
        bld('ves_house_b%d' % i, sp, x, 50, nm)
    # the hill
    bld('ves_house_h0', 'ves_house_d', 64, 36, '언덕 위의 집')
    bld('ves_house_h1', 'ves_house_b', 89, 36, '포도밭지기의 집')
    bld('ves_lighthouse', 'ves_lighthouse', 125, 94, '초승달 등대')
    # the hilltop: the Pearl Palace and its forecourt; the sea shrine on the west shoulder; the harbour watch by the east road
    bld('ves_palace', 'ves_palace', 72, 15, '진주궁', 'ves_palace')
    bld('ves_shrine', 'ves_shrine', 46, 36, '파도의 성소', 'ves_shrine')
    bld('ves_watch', 'ves_watch', 127, 50, '항만 경비대 초소', 'ves_watch')
    bld('ves_stable', 'stable', 108, 37, '북쪽 가도 마굿간')

    plaza = [66, 60, 20, 11]
    roads = [
        dict(pts=[[30, 76], [122, 76]], w=2.0),                 # the quay
        dict(pts=[[76, 70], [76, 76]], w=1.6),
        dict(pts=[[34, 53.5], [133, 53.5]], w=1.4),             # back street
        dict(pts=[[63.5, 60], [63.5, 53.5]], w=1.3), dict(pts=[[88.5, 60], [88.5, 53.5]], w=1.3),
        dict(pts=[[32, 53.5], [32, 76]], w=1.3), dict(pts=[[119, 53.5], [119, 76]], w=1.3),
        dict(pts=[[76, 53.5], [76, 40], [72, 28], [72, 17]], w=1.5),   # the hill road up to the palace forecourt
        dict(pts=[[40, 39.5], [94, 39.5]], w=1.2),
        dict(pts=[[84, 20.5], [98, 20.5]], w=1.0),                # into the palace garden
        dict(pts=[[94, 39.5], [112, 39.5], [122, 24], [126, 2]], w=1.4),   # the north road: overland to Runheim
        dict(pts=[[122, 76], [136, 76], [146, 72]], w=1.2),     # out to the east beach
    ]
    paved = [[28, 72, 96, 10], [62, 59, 28, 13], [118, 82, 3, 2], [58, 16, 28, 9], [41, 37, 10, 3]]
    bridges = [dict(x=74, y=82, w=3, h=12), dict(x=52, y=82, w=2, h=6), dict(x=98, y=82, w=2, h=7), dict(x=118, y=82, w=2, h=9)]
    isles = [dict(id='ves_mole', c=[125, 95], r=[9, 6]), dict(id='ves_rock', c=[24, 94], r=[8, 5]), dict(id='ves_rock2', c=[10, 103], r=[5, 3])]

    blocked = []   # rects (tile) props must stay out of: buildings with door apron, roads
    for e in b: blocked.append((e['x'] - 7, e['y'] - 9, 14, 13))
    blocked.append((54, 0, 50, 27))   # palace, forecourt and garden are laid out by hand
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
    # square: fountain, market stalls, benches
    P('fountain', 76, 66)
    for (x, y, k) in ((69, 63, 'ves_stall_blue'), (83, 63, 'ves_stall_gold'), (69, 69, 'ves_stall_gold'), (83, 69, 'ves_stall_blue')): P(k, x, y)
    for x in (72, 80): P('bench', x, 70)
    for (x, y) in ((66, 60), (85, 60)): P('palm', x, y)
    # quay: lamps, palms, cargo
    for x in range(34, 122, 11): P('lamp', x, 72)
    for x in (30, 45, 60, 87, 100, 113, 122): P('palm', x, 72)
    for (x, y) in ((70, 80), (71, 80), (71, 79), (80, 80), (81, 80), (56, 80), (101, 80), (102, 79)): P('barrel' if (x + y) % 2 else 'crate', x, y)
    for (x, y) in ((48, 80), (58, 80), (95, 80)): P('fish_rack', x, y)
    P('net_rack', 105, 80); P('net_rack', 44, 80); P('cart', 64, 79)
    P('signpost', 78, 81); P('signpost', 74, 30)
    for (x, y) in ((88, 71), (97, 71), (90, 71), (67, 68), (86, 67)): P('amphora', x, y)
    for (x, y) in ((47, 71), (57, 71), (101, 71), (111, 71), (34, 71), (40, 71), (71, 59), (81, 59)): P('flowerbox', x, y)
    # cypresses line the hill road; olives and bushes dot the slopes
    for y in (29, 33, 37):
        P('cypress', 68, y); P('cypress', 80, y)
    # palace forecourt: marble queens, clipped hedges, lamps, palms at the corners
    for x in (65, 79): P('ves_statue', x, 20)
    for x in (60, 62, 82, 84): P('ves_hedge', x, 24)
    for x in (68, 76): P('ves_lamp', x, 18); P('ves_lamp', x, 23)
    for (x, y) in ((58, 17), (86, 17), (58, 24), (86, 24)): P('palm', x, y)
    for x in (61, 83): P('flowerbox', x, 16)
    # the garden east of the court
    P('fountain', 93, 17)
    for (x, y) in ((89, 15), (97, 15), (89, 23), (97, 23)): P('ves_hedge', x, y)
    P('bench', 91, 22); P('bench', 95, 22); P('olive', 100, 18); P('cypress', 101, 14); P('cypress', 87, 13); P('flowerbox', 93, 24)
    # the shrine: lamps at the step, cypress either side
    P('ves_lamp', 43, 38); P('ves_lamp', 49, 38); P('cypress', 38, 35); P('cypress', 54, 34)
    P('crate', 122, 51); P('barrel', 133, 51)
    n = 0
    while n < 46:
        x = r.randint(6, W - 7); y = r.randint(5, 68)
        if not free(x, y, 1.5): continue
        if any(abs(x - q[1]) < 4 and abs(y - q[2]) < 3 for q in props): continue
        P(r.choice(['olive', 'olive', 'olive', 'cypress', 'bush1', 'bush2', 'rock1']), x, y); n += 1
    blocked.append((60, 58, 32, 14))
    # the lighthouse mole and the rocks
    P('rock2', 131, 96); P('rock1', 120, 98); P('cypress', 22, 93); P('rock2', 27, 95); P('rock_moss', 11, 103)

    anchors = dict(plaza=[76, 68], ves_plaza=[76, 68], market=[72, 65], ves_market=[71, 65], ves_market2=[81, 65], ves_quay=[76, 77],
                   ves_quay_west=[48, 77], ves_quay_east=[102, 77], ves_pier=[75.5, 89], ves_hill=[76, 41], ves_beach=[134, 77],
                   ves_light=[119, 88], ves_backstreet=[76, 53.5], ves_gate=[73.5, 27], ves_court=[72, 21], ves_garden=[93, 20.5], ves_garden2=[91, 20.5],
                   ves_shrine_front=[47, 38.5], ves_north_road=[124, 12], ves_stable_front=[108, 39.5], ves_watch_front=[125, 53], ves_light_door=[124, 96])
    world = dict(
        size=[W, H], seed=7781, region='vespera',
        town=dict(center=[76, 60], radii=[90, 80]), plaza=plaza, roads=roads, cobble_bounds=[0, 0, W, H],
        river=dict(pts=[[-60, -60], [-50, -60]], w=0.1, bank=0.1), ponds=[], bridges=bridges, farm=[],
        forest=dict(clear_road=3, town_margin=6, dark_from_x=9999), buildings=b, props=props, anchors=anchors,
        starts=dict(town=[76, 75], pier=[75.5, 88]), elf_camp=dict(center=[-80, -80], r=0),
        zones=[dict(id='ves_palace', rect=[52, 0, 52, 27], safe=True), dict(id='ves_beach', rect=[124, 58, 26, 24], safe=False), dict(id='ves_hill', rect=[0, 0, W, 44], safe=True),
               dict(id='ves_port', rect=[0, 44, W, 66], safe=True)],
        spawners=[dict(zone='ves_beach', pos=[138, 78], mon='crab', n=3, r=4)],
        gather=[dict(item='herb', n=8, zone='ves_hill', tag='flora')],
        paved=paved, clearings=[], walls={}, no_forest=[], moors=[], open=[[0, 0, W, H]],
        folk=[dict(area=[30, 72, 92, 9], n=9, kind='sailor'), dict(area=[62, 59, 28, 13], n=7, kind='commoner'), dict(area=[34, 51, 84, 5], n=5, kind='noble'), dict(area=[60, 18, 24, 5], n=3, kind='noble')],
        ships=[dict(id='gull_ves', x=82, y=93, pier=[75.5, 92.5], to='saltness', route='vespera_saltness', name='흰갈매기호', sprite='ves_ship')],
        sea=dict(y0=SEA_Y, calm=[26, 124]), isles=isles,
        borders=[dict(id='north_road', x=127, y=6, route='vespera_aurelia_road', routes=['vespera_aurelia_road', 'vespera_aurelium_road'], name='북행 가도 — 국경 표석')],
    )
    return world

if __name__ == '__main__':
    w = build()
    p = os.path.join(ROOT, 'data', 'world_vespera.json')
    json.dump(w, open(p, 'w'), ensure_ascii=False, separators=(',', ':'))
    print('vespera: %d buildings, %d props -> %s' % (len(w['buildings']), len(w['props']), os.path.normpath(p)))

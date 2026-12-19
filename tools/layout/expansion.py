"""v0.15 expansion of the world layout (called from build_city.py after city()).

- The elf camp becomes a real settlement around a great tree (west woods).
- The university moves out to a walled campus north of the city: main hall, six colleges, dormitory.
  Its old lot in the old town becomes the parliament (의사당).
- The south road runs on to the coast: the harbour of Saltness (소금곶), piers and a ship.
- Across the sea: the Heimskar Isles (헤임스카르 군도) — Ringholm (jarl's village), Skeggen (barrows,
  troll cave, raiders) and Ravenrock (the barrow lord).
"""
import random

SIZE = [330, 420]
SEA_Y = 272                     # the open coast
ISLES = [
    dict(id='ringholm', c=[110, 340], r=[62, 30]),
    dict(id='skeggen', c=[238, 346], r=[48, 34]),
    dict(id='ravenrock', c=[262, 398], r=[20, 12]),
]
CAMPUS = [64, 6, 76, 52]        # x, y, w, h
COLLEGES = [
    # id, sprite, x, y, name
    ('col_humanities', 'college_a', 80, 24, '인문대학'),
    ('col_science', 'college_b', 124, 24, '자연과학대학'),
    ('col_theology', 'college_c', 72, 40, '신학대학'),
    ('col_life', 'college_d', 80, 54, '생명과학대학'),
    ('col_medicine', 'college_e', 102, 54, '의과대학'),
    ('col_law', 'college_f', 124, 54, '법과대학'),
]

def expand(w):
    rnd = random.Random(15)
    w['size'] = SIZE
    B = w['buildings']; Pp = w['props']; A = w['anchors']; roads = w['roads']; Z = w['zones']
    def bld(id_, sprite, x, y, name, interior=''):
        B.append({'id': id_, 'sprite': sprite, 'x': x, 'y': y, 'interior': interior, 'name': name})
    def prop(name, x, y): Pp.append([name, x, y])
    def road(pts, wd=1.3): roads.append({'pts': pts, 'w': wd})
    def zone(id_, rect, safe=False, at=0):
        z = dict(id=id_, rect=rect)
        if safe: z['safe'] = True
        Z.insert(at, z)

    # ------------------------------------------------ elf camp
    w['elf_camp'] = {'center': [24, 45], 'r': 13}
    w['starts']['elf_camp'] = [24, 47]
    for z in Z:
        if z['id'] == 'elf_camp': z['rect'] = [9, 26, 30, 32]
    bld('elf_tree', 'elf_tree', 24, 36, '장로의 나무', 'elf_hall')
    for (x, y) in ((13, 41), (15, 50), (34, 49), (35, 41)): prop('elf_tent', x, y)
    prop('moonwell', 30, 44); prop('elf_lantern', 18, 38); prop('elf_lantern', 30, 38); prop('elf_lantern', 20, 52)
    prop('elf_lantern', 29, 52); prop('drying_rack', 11, 46); prop('drying_rack', 37, 45)
    prop('target', 12, 33); prop('target', 15, 32); prop('elf_statue', 24, 54); prop('runestone', 9, 40)
    road([[24, 56], [22, 70], [26, 92], [20, 112], [18, 129]], 1.0)
    w['clearings'].append([24, 45, 14])
    A['elf_fire'] = [24, 46]; A['elf_well'] = [30, 46]; A['elf_range'] = [14, 35]; A['elf_tent'] = [16, 51]
    A['elf_gate'] = [24, 56]

    # ------------------------------------------------ parliament replaces the old university lot
    for b in B:
        if b['id'] == 'university':
            b.update(id='parliament', sprite='parliament', interior='parliament', name='룬하임 의사당')

    # ------------------------------------------------ the campus north of the walls
    cx, cy, cw, ch = CAMPUS
    w.setdefault('open', []).append([cx, cy, cw, ch + 2])   # cleared lawns: no forest, but grass rather than trodden earth
    bld('university', 'university', 101, 24, '룬하임 대학 본관', 'university')
    for (id_, sp, x, y, nm) in COLLEGES:
        bld(id_, sp, x, y, nm, id_)
    bld('dormitory', 'dormitory', 132, 40, '학생 기숙사')
    w['paved'] += [[80, 27, 44, 14], [66, 42, 72, 3], [100, 24, 4, 4], [136, 42, 9, 3]]
    road([[136, 43.5], [144, 43.5]], 1.4)
    prop('fountain', 102, 34)
    for (x, y) in ((86, 30), (118, 30), (86, 38), (118, 38)): prop('bench', x, y)
    for (x, y) in ((82, 28), (122, 28), (82, 40), (122, 40), (94, 41), (110, 41)): prop('lamp', x, y)
    for (x, y) in ((92, 33), (112, 33)): prop('statue', x, y)
    prop('board', 98, 41)
    for (x, y) in ((70, 10), (134, 10), (66, 28), (138, 30), (88, 47), (116, 47)): prop('oak1', x, y)
    # a low fence closes the grounds; gaps for the east gate and the south lawn
    for x in range(cx, cx + cw, 2):
        prop('fence', x, cy)
        if not (96 <= x <= 108): prop('fence', x, cy + ch)
    for y in range(cy + 2, cy + ch, 2):
        prop('fence', cx, y)
        if not (40 <= y <= 46): prop('fence', cx + cw - 1, y)
    zone('campus', [cx, cy, cw, ch + 1], safe=True)
    A['campus_quad'] = [102, 36]; A['campus_gate'] = [138, 43]; A['dorm'] = [132, 42]
    for (id_, sp, x, y, nm) in COLLEGES: A['door_area_' + id_] = [x, y + 1]
    w['folk'] += [dict(area=[80, 27, 44, 14], n=14, kind='student'), dict(area=[66, 42, 70, 3], n=6, kind='student')]

    # ------------------------------------------------ the coast and the harbour of Saltness
    road([[152, 246], [152, 266]], 1.4)
    road([[120, 268], [196, 268]], 1.3)
    w['paved'] += [[118, 265, 80, 6], [146, 258, 12, 8]]
    w['open'].append([110, 248, 96, 26])
    bld('harbor_tavern', 'harbor_tavern', 128, 263, '소금곶 주막', 'harbor_tavern')
    bld('harbor_office', 'harbor_office', 141, 263, '항만 관리소')
    bld('fish_store', 'warehouse', 170, 263, '생선 창고')
    bld('boathouse', 'boathouse', 186, 264, '배 창고')
    for i, (x, sp) in enumerate(((122, 'house3'), (134, 'house5'), (162, 'house7'), (178, 'house2'), (194, 'house6'))):
        bld('salt_house_%d' % i, sp, x, 257, '어부의 집')
    bld('lighthouse', 'lighthouse', 203, 270, '소금곶 등대')
    for (n, x, y) in (('barrel', 146, 270), ('barrel', 147, 270), ('crate', 157, 270), ('crate', 158, 269), ('fish_rack', 125, 270),
                      ('fish_rack', 176, 270), ('lamp', 138, 267), ('lamp', 166, 267), ('cart', 160, 265), ('signpost', 154, 262), ('net_rack', 190, 270)):
        prop(n, x, y)
    w['bridges'] += [dict(x=150, y=270, w=3, h=12), dict(x=170, y=270, w=2, h=7), dict(x=132, y=270, w=2, h=6)]
    w['ships'] = [dict(id='sea_crow', x=158, y=281, pier=[151.5, 280.5], to='ringholm', name='바다까마귀호'),
                  dict(id='sea_crow_isle', x=118, y=305, pier=[109.5, 304.5], to='saltness', name='바다까마귀호'),
                  # v0.19: the long-haul ship to Vespera moors at the east pier (see data/regions.json routes)
                  dict(id='gull', x=177, y=277, pier=[170.5, 276.5], to='vespera', route='saltness_vespera', name='흰갈매기호', sprite='ves_ship')]
    # the land way out: the west road runs on through the woods to the border stone
    road([[10, 130], [2, 130]], 1.5)
    # the stable outside the west gate, where the roads leave the country
    B.append(dict(id='rh_stable', sprite='stable', x=30, y=126, interior='', name='서문 밖 마굿간')); A['rh_stable_front'] = [30, 128.5]
    w['borders'] = [dict(id='west_road', x=5, y=129, route='runheim_aurelia_road', routes=['runheim_aurelia_road', 'runheim_sylvaren_road', 'runheim_aurelium_road'], name='서쪽 국경 표석 — 아우렐리아·실바렌 방면')]
    A['harbor_square'] = [152, 264]; A['harbor_pier'] = [151, 279]; A['harbor_quay'] = [164, 268]
    A['harbor_office_front'] = [141, 265]
    w['starts']['harbor'] = [152, 266]
    zone('saltness', [112, 248, 96, 36], safe=True)   # includes the piers
    w['folk'] += [dict(area=[120, 264, 76, 6], n=8, kind='sailor')]
    w['river']['pts'][-1] = [206, 281]

    # ------------------------------------------------ the sea and the Heimskar Isles
    w['sea'] = {'y0': SEA_Y, 'calm': [114, 202]}
    w['isles'] = ISLES
    # Ringholm: the jarl's village on the north shore
    w['open'].append([72, 312, 80, 32])
    w['bridges'] += [dict(x=108, y=302, w=3, h=12), dict(x=170, y=341, w=22, h=2), dict(x=261, y=373, w=2, h=16)]
    bld('mead_hall', 'mead_hall', 110, 333, '할프단의 연회장', 'mead_hall')
    for i, (x, y, sp) in enumerate(((86, 326, 'longhouse_a'), (134, 326, 'longhouse_b'), (84, 340, 'longhouse_b'), (138, 341, 'longhouse_a'), (122, 344, 'longhouse_a'))):
        bld('longhouse_%d' % i, sp, x, y, ['토르게일의 대장간', '아스라우그의 교역소', '긴 집', '긴 집', '방패처녀의 집'][i])
    bld('seer_hut', 'seer_hut', 58, 352, '볼바의 오두막', 'seer_hut')
    bld('boathouse_isle', 'boathouse', 128, 316, '배 창고')
    road([[110, 312], [110, 334]], 1.4)
    road([[80, 330], [140, 330]], 1.1)
    road([[110, 336], [96, 346], [70, 350], [60, 353]], 1.0)
    road([[140, 330], [172, 342]], 1.0)
    road([[192, 342], [214, 336], [232, 330], [262, 336], [262, 372]], 1.0)
    w['paved'] += [[100, 328, 20, 8]]
    for (n, x, y) in (('longship', 92, 315), ('longship', 132, 312), ('runestone', 104, 322), ('runestone', 117, 322), ('idol', 110, 340),
                      ('brazier', 104, 334), ('brazier', 116, 334), ('fish_rack', 78, 318), ('fish_rack', 143, 318), ('shield_rack', 100, 336),
                      ('barrel', 122, 334), ('barrel', 123, 335), ('dummy', 146, 336), ('dummy', 148, 337), ('well', 124, 330), ('signpost', 112, 314)):
        prop(n, x, y)
    A['isle_pier'] = [110, 312]; A['jarl_hall_front'] = [110, 336]; A['ringholm_green'] = [112, 330]
    A['isle_smithy'] = [86, 328]; A['isle_trade'] = [134, 328]; A['shield_yard'] = [146, 338]; A['seer_door'] = [58, 354]
    w['starts']['ringholm'] = [110, 314]
    w['folk'] += [dict(area=[80, 326, 62, 14], n=10, kind='norse'), dict(area=[96, 312, 30, 6], n=3, kind='norse')]
    # Skeggen: barrows, a troll cave and raiders
    for (x, y) in ((214, 324), (226, 320), (240, 326), (222, 334)): prop('barrow', x, y)
    for i in range(6): prop('runestone', rnd.randint(206, 250), rnd.randint(318, 340))
    prop('cave', 272, 330)
    for (x, y) in ((218, 368), (226, 372), (212, 374)): prop('raider_tent', x, y)
    prop('brazier', 220, 372); prop('longship', 232, 378)
    for i in range(16): prop('tree_dead' if i % 3 else 'rock_moss', rnd.randint(196, 284), rnd.randint(316, 376))
    A['barrows'] = [226, 328]; A['troll_cave'] = [272, 333]; A['raider_camp'] = [220, 371]
    w['clearings'] += [[226, 326, 12], [272, 334, 6], [220, 370, 8]]
    # Ravenrock: the barrow lord
    for (n, x, y) in (('ruin', 256, 396), ('ruin', 268, 398), ('runestone', 262, 392), ('tree_dead', 252, 402), ('tree_dead', 272, 402), ('gibbet', 262, 404)):
        prop(n, x, y)
    A['ravenrock'] = [262, 398]
    w['clearings'] += [[262, 398, 12]]
    # zones (most specific first)
    zone('ringholm', [72, 300, 82, 46], safe=True)   # includes the pier
    zone('ravenrock', [240, 384, 46, 28], at=len(Z))
    zone('skeggen', [188, 310, 102, 74], at=len(Z))
    zone('ringholm_isle', [46, 304, 128, 72], at=len(Z))
    zone('heimskar_sea', [0, 272, 330, 148], at=len(Z))
    zone('coast', [0, 250, 330, 22], at=len(Z))

    # ------------------------------------------------ monsters and herbs of the new lands
    camp_r = [cx, cy, cw, ch + 2]
    for s in w['spawners']:
        x_, y_ = s['pos']
        if camp_r[0] - 6 <= x_ <= camp_r[0] + camp_r[2] + 6 and camp_r[1] - 6 <= y_ <= camp_r[1] + camp_r[3] + 6:
            s['pos'] = [rnd.randint(168, 204), rnd.randint(10, 50)]
    w['spawners'] += [
        dict(zone='coast', pos=[60, 268], mon='giant_crab', n=3, r=6),
        dict(zone='coast', pos=[250, 268], mon='giant_crab', n=3, r=6),
        dict(zone='north_woods', pos=[186, 30], mon='spider', n=3, r=5),
        dict(zone='north_woods', pos=[200, 12], mon='bear', n=1, r=5),
        dict(zone='west_woods', pos=[10, 84], mon='spider', n=3, r=5),
        dict(zone='dark_forest', pos=[300, 124], mon='spider', n=4, r=6),
        dict(zone='dark_forest', pos=[252, 60], mon='bear', n=1, r=6),
        dict(zone='ringholm_isle', pos=[60, 334], mon='giant_crab', n=3, r=5),
        dict(zone='ringholm_isle', pos=[150, 360], mon='giant_crab', n=2, r=5),
        dict(zone='ringholm_isle', pos=[70, 362], mon='frost_wolf', n=3, r=6),
        dict(zone='skeggen', pos=[226, 330], mon='draugr', n=3, r=7),
        dict(zone='skeggen', pos=[226, 330], mon='draugr', n=3, r=8, night_only=True),
        dict(zone='skeggen', pos=[272, 336], mon='troll', n=1, r=3),
        dict(zone='skeggen', pos=[220, 370], mon='sea_raider', n=4, r=5),
        dict(zone='skeggen', pos=[200, 362], mon='giant_crab', n=3, r=5),
        dict(zone='skeggen', pos=[256, 356], mon='frost_wolf', n=3, r=6),
        dict(zone='skeggen', pos=[282, 352], mon='bear', n=1, r=4),
        dict(zone='ravenrock', pos=[262, 399], mon='draugr_lord', n=1, r=2),
        dict(zone='ravenrock', pos=[262, 396], mon='draugr', n=2, r=5),
    ]
    w['gather'] += [dict(item='frostmoss', n=10, zone='ringholm_isle', tag='flora'), dict(item='frostmoss', n=8, zone='skeggen', tag='flora'),
                    dict(item='amber', n=5, zone='coast', tag='mineral'), dict(item='moonpetal', n=8, zone='elf_camp', tag='flora')]
    return w

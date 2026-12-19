"""Aurelium, the Eternal City (v0.25 rebuilt at full size): the empire's capital and by far the largest city on the
continent — about 270 x 200 tiles inside the walls, more than twice Runheim's walled town.

  * the Via Imperialis runs straight from the west gate to the sealed east gate (bronze doors, act three)
  * the river Aurel flows through the west of the city: three bridges, the docks and the emporium on the east bank,
    granaries and the poor quarter across the water
  * the forum at the heart: senate house, the great basilica, the temple of the Sun, the arch, the market
  * the Palatine above it: the empty palace and the three great houses, the imperial gardens with the emperor on
    horseback, the aqueduct marching in from the eastern hills to a castellum fountain
  * the Pantheon, the great baths, the colosseum, the chariot circus with its obelisk, the praetorian camp
  * apartment blocks (insulae) filling every other block, street shrines, lamps and planters at every crossing
  * outside: the stable at the west gate, tombs along the roads, fields and olive groves
Same world.json schema, own file (data/world_aurelium.json). Ids and anchors the content builders use are kept.

Run:  python3 tools/layout/build_aurelium.py
"""
import json, os, random
ROOT = os.path.join(os.path.dirname(__file__), '..', '..')
W, H = 320, 240
X0, X1, Y0, Y1 = 28, 300, 22, 226     # the city wall
VIA = 128                              # the Via Imperialis
SACRA = 170                            # the Via Sacra, north-south through the forum
RIVER_X = 62

META = json.load(open(os.path.join(ROOT, 'assets', 'gen', 'world_meta.json')))
def tiles_w(sprite):
    m = META['buildings'].get(sprite) or META['props'].get(sprite)
    return (m['w'] / 16.0) if m else 8.0
def tiles_h(sprite):
    m = META['buildings'].get(sprite) or META['props'].get(sprite)
    return (m['h'] / 16.0) if m else 9.0

TRADES = ['밀가루 상인', '필경사', '도공', '향료 상인', '마부들', '퇴역병들', '염색공', '대장장이 견습', '세탁부', '등잔장이', '빵굽는 이', '무두장이',
          '노점상들', '석공', '통장이', '유리공', '밧줄장이', '이발사', '포도주 상인', '모자이크 장인', '구두장이', '향수 장인', '서기', '양초장이',
          '바구니장이', '가죽장이', '수레꾼들', '물장수', '고물상', '천막장이', '악사들', '뱃사공들', '하역꾼들', '전령', '산파', '약초상', '비누장이', '채소장수']

def build():
    r = random.Random(9011)
    b = []
    taken = []                         # (x0, y0, x1, y1) in tiles: footprints and keep-clear areas
    def clear(x0, y0, x1, y1): taken.append((x0, y0, x1, y1))
    def free(x0, y0, x1, y1):
        return all(x1 <= a or x0 >= c or y1 <= bb or y0 >= d for (a, bb, c, d) in taken)
    def bld(id_, sprite, x, y, name, interior='', **kw):
        w = tiles_w(sprite)
        b.append(dict(id=id_, sprite=sprite, x=x, y=y, interior=interior, name=name, **kw))
        clear(x - w / 2.0 + .5, y - tiles_h(sprite) + 1.5, x + w / 2.0 - .5, y + 1.0)

    STREETS_Y = [36, 50, 64, 78, 92, 106, 117, 150, 164, 178, 192, 206, 220]
    STREETS_X = [84, 108, 132, 208, 232, 256, 280]

    # ---------------------------------------------------------------- keep-clear: forum, gardens, circus, docks, river
    clear(146, VIA + 1, 194, 149)                  # the forum square
    clear(134, 60, 230, 85)                        # the imperial gardens
    clear(104, 180, 236, 220)                      # the circus
    clear(RIVER_X - 8, Y0, RIVER_X + 8, Y1)        # the river and its banks
    clear(RIVER_X + 6, 130, RIVER_X + 18, 200)     # the emporium docks

    # ---------------------------------------------------------------- the forum's front (north of the Via)
    bld('au_c_curia', 'au_curia', 146, 126, '원로원 의사당', 'au_c_curia')
    bld('au_c_basilica', 'au_basilica', SACRA, 126, '아우렐 대회당')
    bld('au_c_temple', 'au_temple_sun', 195, 126, '태양 대신전', 'au_c_temple')
    bld('au_c_pantheon', 'au_pantheon', 116, 126, '만신전')
    bld('au_c_vigiles', 'au_vigiles', 222, 126, '야경대 초소', 'au_c_vigiles')
    bld('au_c_ins_v0', 'au_insula_1', 92, 126, '가도변 공동주택')
    # south of the Via: the baths, the tavern, the forge
    bld('au_c_thermae', 'au_thermae', 118, 148, '아우렐 대욕장', 'au_c_thermae')
    bld('au_c_popina', 'au_popina', 210, 148, '붉은 투구 주점', 'au_c_popina')
    bld('au_c_forge', 'au_forge', 94, 148, '제국 대장간', 'au_c_forge')
    # the Palatine: the palace and the three houses
    bld('au_c_palace', 'au_palace', SACRA, 104, '빈 옥좌의 궁', 'au_c_palace')
    bld('au_c_villa_varro', 'au_villa_0', 143, 104, '바로 가문 저택', 'au_c_villa_varro')
    bld('au_c_villa_selene', 'au_villa_1', 197, 104, '셀레네 가문 저택', 'au_c_villa_selene')
    bld('au_c_villa_cask', 'au_villa_2', 221, 104, '카스크 가문 저택', 'au_c_villa_cask')
    bld('au_c_ins_h0', 'au_insula_2', 120, 104, '언덕 아래 공동주택'); bld('au_c_ins_h1', 'au_insula_3', 244, 104, '언덕 곁 공동주택')
    # the colosseum and the praetorian camp
    bld('au_c_colosseum', 'au_colosseum', 252, 170, '대경기장', 'au_c_arena')
    bld('au_c_castra', 'au_fort', 272, 84, '근위대 병영')
    # the river: granaries across the water, the warehouse on the docks
    bld('au_c_horrea0', 'au_granary', 42, 150, '제국 곡물 창고'); bld('au_c_horrea1', 'au_granary', 42, 172, '강변 곡물 창고')
    bld('au_c_emporium', 'warehouse', 78, 194, '강변 상관')
    bld('au_c_inn', 'au_inn', 78, 106, '나루터 여인숙')
    bld('au_c_shrine', 'au_chapel', 280, 150, '거리의 성소')
    bld('au_c_prefect', 'au_prefect', 98, 86, '도시 장관 관저')

    # named apartment blocks the people of the city live in (ids kept from 0.24)
    named = [('au_c_ins_n%d' % i, x, 36 - 1.5) for i, x in enumerate((92, 118, 146, 194, 220, 246))] + \
            [('au_c_ins_s%d' % i, x, 164 - 1.5) for i, x in enumerate((96, 120, 146, 196, 222))] + \
            [('au_c_ins_t%d' % i, x, 220 - 1.5) for i, x in enumerate((256, 280, 40, 52, 92, 240))]
    names_n = ['밀가루 상인의 집', '필경사의 집', '도공의 집', '향료 상인의 집', '마부들의 집', '퇴역병들의 집']
    names_s = ['염색공의 집', '대장장이 견습의 집', '세탁부의 집', '등잔장이의 집', '목욕탕 일꾼의 집']
    names_t = ['검투사 숙소', '빵굽는 이의 집', '무두장이의 집', '노점상들의 집', '석공의 집', '통장이의 집']
    for i, (id_, x, y) in enumerate(named):
        grp = id_[9]; k = int(id_[10:])
        nm = {'n': names_n, 's': names_s, 't': names_t}[grp][k]
        spr = 'au_insula_%d' % ((i + 1) % 6)
        w = tiles_w(spr)
        hh = tiles_h(spr) - 1.5
        if free(x - w / 2, y - hh, x + w / 2, y + 1): bld(id_, spr, x, y, nm)
        else:   # slide along the row until it fits
            for dx in (6, -6, 12, -12, 18, -18, 24, -24, 30, -30):
                if free(x + dx - w / 2, y - hh, x + dx + w / 2, y + 1): bld(id_, spr, x + dx, y, nm); break

    # ---------------------------------------------------------------- fill every other block with insulae and houses
    edges_x = [X0 + 2] + [x for x in STREETS_X if x > RIVER_X] + [X1 - 2]
    n = 0
    sprites = ['au_insula_0', 'au_insula_1', 'au_insula_2', 'au_insula_3', 'au_insula_4', 'au_insula_5', 'au_house_a', 'au_house_b', 'au_house_c']
    for sy in STREETS_Y + [VIA, Y1 - 1]:
        y = sy - 1.5
        x = X0 + 3.0
        while x < X1 - 4:
            spr = sprites[r.randrange(len(sprites))] if r.random() < .8 else sprites[r.randrange(6)]
            w = tiles_w(spr)
            cx = x + w / 2.0
            # don't sit on a north-south street
            on_street = any(abs(cx - sx) < w / 2.0 + 1.6 for sx in STREETS_X + [SACRA, RIVER_X + 9, X0 + 3])
            if on_street or not free(x + .5, y - tiles_h(spr) + 1.5, x + w - .5, y + 1) or x + w > X1 - 2 or y - tiles_h(spr) + 1.5 < Y0 + 1:
                x += 1.0; continue
            nm = TRADES[n % len(TRADES)] + ('의 집' if not TRADES[n % len(TRADES)].endswith('들') else '의 공동주택')
            bld('au_c_ins_x%d' % n, spr, round(cx, 1), y, nm, deco=True if n % 4 else False)
            n += 1
            x += w + 1.2 + r.random() * 1.5

    # outside the west gate: the stable and the post station
    bld('au_c_stable', 'stable', 14, VIA - 3, '서문 마굿간')

    # ---------------------------------------------------------------- streets
    plaza = [146, VIA + 1, 48, 20]
    roads = [dict(pts=[[2, VIA + .5], [X1 + 6, VIA + .5]], w=3.0), dict(pts=[[SACRA + .5, Y0 - 6], [SACRA + .5, 120]], w=2.4),
             dict(pts=[[SACRA + .5, 149], [SACRA + .5, 180]], w=2.4), dict(pts=[[SACRA + .5, 219], [SACRA + .5, H - 2]], w=2.4)]
    OPEN = [(134, 60, 230, 85), (104, 180, 236, 216), (232, 150, 272, 172)]     # gardens, circus, colosseum square: no streets through
    def seg_h(y, x0, x1):
        cuts = sorted([(a, c) for (a, bb, c, d) in OPEN if bb <= y <= d])
        x = x0
        for (a, c) in cuts:
            if a > x: roads.append(dict(pts=[[x, y + .5], [a, y + .5]], w=1.6))
            x = max(x, c)
        if x < x1: roads.append(dict(pts=[[x, y + .5], [x1, y + .5]], w=1.6))
    def seg_v(x, y0, y1):
        cuts = sorted([(bb, d) for (a, bb, c, d) in OPEN if a <= x <= c])
        y = y0
        for (bb, d) in cuts:
            if bb > y: roads.append(dict(pts=[[x + .5, y], [x + .5, bb]], w=1.6))
            y = max(y, d)
        if y < y1: roads.append(dict(pts=[[x + .5, y], [x + .5, y1]], w=1.6))
    for y in STREETS_Y: seg_h(y, X0 + 3, X1 - 3)
    for x in STREETS_X: seg_v(x, Y0 + 3, Y1 - 3)
    roads.append(dict(pts=[[RIVER_X + 9.5, Y0 + 3], [RIVER_X + 9.5, Y1 - 3]], w=1.8))       # the river quay
    roads.append(dict(pts=[[X0 + 3, 40.5], [X0 + 3, Y1 - 3]], w=1.4))
    # the circus track: a long loop round the spina
    cx0, cx1, cy0, cy1 = 112, 228, 190, 210
    roads.append(dict(pts=[[cx0 + 6, cy0], [cx1 - 6, cy0], [cx1, cy0 + 4], [cx1 + 1, (cy0 + cy1) / 2], [cx1, cy1 - 4], [cx1 - 6, cy1], [cx0 + 6, cy1], [cx0, cy1 - 4],
                           [cx0 - 1, (cy0 + cy1) / 2], [cx0, cy0 + 4], [cx0 + 6, cy0]], w=5.0))
    # roads beyond the walls
    roads.append(dict(pts=[[SACRA + .5, Y1], [SACRA + 6, H - 1]], w=2.0))
    paved = [[146, VIA + 1, 48, 20], [RIVER_X + 6, 132, 12, 68], [232, 170, 40, 8], [134, 104, 100, 4], [X0 + 1, VIA - 3, X1 - X0 - 2, 7]]
    walls = dict(segments=[[[X0, Y0], [X1, Y0]], [[X0, Y0], [X0, Y1]], [[X0, Y1], [X1, Y1]], [[X1, Y0], [X1, Y1]]],
                 gates=[dict(pos=[X0, VIA], side='v', name='서문'), dict(pos=[SACRA, Y0], side='h', name='북문'), dict(pos=[SACRA, Y1], side='h', name='남문')],
                 towers=[[X0, Y0], [X1, Y0], [X0, Y1], [X1, Y1]] + [[X0, y] for y in range(46, Y1 - 10, 26) if abs(y - VIA) > 8] +
                        [[X1, y] for y in range(46, Y1 - 10, 26) if abs(y - VIA) > 8] + [[x, Y0] for x in range(54, X1 - 10, 30) if abs(x - SACRA) > 8] +
                        [[x, Y1] for x in range(54, X1 - 10, 30) if abs(x - SACRA) > 8] + [[X1, VIA - 4], [X1, VIA + 4]])

    props = []
    def P(name, x, y): props.append([name, x, y])
    # the forum: the arch, the emperor, columns, fountains, the market
    P('au_arch', SACRA, 148.5); P('statue', SACRA, 138); P('fountain', 158, 141); P('fountain', 182, 141)
    for x in (150, 156, 184, 190): P('au_column', x, 132)
    for (x, y, k) in ((152, 145, 'stall_red'), (188, 145, 'stall_blue'), (160, 146, 'stall_blue'), (180, 146, 'stall_red'), (165, 135, 'stall_red'), (175, 135, 'stall_blue')): P(k, x, y)
    for x in (154, 186): P('bench', x, 137)
    P('au_triumph', 132.5, VIA + .5)                 # the great arch over the Via
    P('au_rider', SACRA, 80)                         # the last emperor, on horseback, in the gardens
    P('au_castellum', SACRA, 68)                     # where the aqueduct ends
    for x in range(140, 228, 8):
        if abs(x - SACRA) > 8: P('au_planter', x, 84); P('au_planter', x + 2, 62)
    for (x, y) in ((142, 70), (152, 76), (188, 76), (198, 70), (208, 78), (218, 70), (226, 76), (138, 78)): P(r.choice(['olive', 'cypress', 'poplar']), x, y)
    for (x, y) in ((156, 72), (184, 72), (212, 74)): P('fountain', x, y)
    for (x, y) in ((146, 66), (194, 66), (160, 82), (180, 82)): P('statue', x, y)
    for x in range(140, 228, 12): P('ves_hedge', x, 64.5)
    for (x, y) in ((150, 80), (190, 80), (206, 68), (134, 70)): P('bench', x, y)
    # the aqueduct from the eastern hills to the gardens
    for x in range(W - 4, 226, -5): P('aqueduct', x, 52)
    # the circus: spina, obelisk, turning posts, stands
    for x in range(cx0 + 12, cx1 - 10, 12): P('statue' if (x // 12) % 3 else 'au_column', x, (cy0 + cy1) / 2)
    P('au_obelisk', (cx0 + cx1) / 2, (cy0 + cy1) / 2 + 1); P('au_meta', cx0 + 7, (cy0 + cy1) / 2 + 1); P('au_meta', cx1 - 7, (cy0 + cy1) / 2 + 1)
    for x in range(cx0 + 2, cx1 - 1, 3): P('au_stand', x, cy0 - 3.5); P('au_stand', x, cy1 + 6)
    for x in (cx0 - 4, cx1 + 4): P('banner_pole', x, cy0); P('banner_pole', x, cy1)
    # the colosseum's square
    P('gladius_rack', 240, 174); P('gladius_rack', 264, 174); P('banner_pole', 236, 172); P('banner_pole', 268, 172); P('statue', 252, 176)
    # the docks on the east bank: crates, barrels, stalls, carts; boats' moorings
    for y in range(136, 200, 6):
        P(r.choice(['crate', 'barrel', 'amphora', 'crate']), RIVER_X + 7, y); P(r.choice(['barrel', 'amphora', 'net_rack']), RIVER_X + 12, y + 2)
    for (x, y) in ((RIVER_X + 14, 144), (RIVER_X + 14, 160), (RIVER_X + 14, 176)): P(r.choice(['stall_red', 'stall_blue', 'ves_stall_gold']), x, y)
    P('cart', RIVER_X + 16, 152); P('cart', RIVER_X + 16, 186); P('well', 40, 128 + 6); P('well', 260, 140)
    # street life: lamps at crossings, planters, troughs, shrines
    for y in STREETS_Y + [VIA]:
        for x in STREETS_X + [SACRA]:
            if x == SACRA and 120 < y < 160: continue
            P('lamp', x + 2.5, y - 1.2)
    for x in range(36, X1 - 4, 18):
        if not (RIVER_X - 9 < x < RIVER_X + 9) and abs(x - 132.5) > 7: P('au_planter', x, VIA + 2.2)
    for (x, y) in ((84, 66), (232, 152), (280, 108), (108, 172), (256, 88), (208, 44)): P('trough', x + 3, y)
    for (x, y) in ((96, 64), (232, 88), (130, 44), (284, 196), (44, 106)): P('idol', x, y)
    # the sealed east gate: bronze doors and towers, an iron chain
    P('au_bronze_door', X1, VIA + 1); P('signpost', X1 - 4, VIA + 3)
    # outside the west gate: the stable yard, the road of tombs
    P('trough', 18, VIA + 2); P('hay', 17, VIA - 6); P('hay', 18, VIA - 5); P('cart', 6, VIA - 2)
    P('signpost', 4, VIA + 2); P('milestone', 25, VIA + 3)
    for x in range(4, X0 - 2, 6): P('au_tomb', x, VIA - 5); P('cypress', x + 3, VIA + 6)
    for y in range(Y1 + 4, H - 2, 5): P('au_tomb', SACRA - 5, y); P('au_tomb', SACRA + 8, y + 2)
    # cypresses along the north wall, olives and fields outside
    for x in range(34, X1 - 4, 9):
        if abs(x - SACRA) > 6 and abs(x - RIVER_X) > 8: P('cypress', x, Y0 + 3)
    m = 0
    while m < 90:
        x = r.randint(1, W - 2); y = r.randint(1, H - 2)
        if X0 - 3 <= x <= X1 + 3 and Y0 - 3 <= y <= Y1 + 3: continue
        if abs(y - VIA) < 4 or abs(x - RIVER_X) < 7 or (abs(x - SACRA) < 6 and y > Y1): continue
        P(r.choice(['poplar', 'olive', 'olive', 'cypress', 'oak1', 'bush1', 'rock1', 'wheat_shock']), x, y); m += 1

    # courtyards behind the streets: wells, laundry, olive trees, jars, carts, little shrines
    def near_street(x, y):
        if abs(y - VIA - .5) < 4.5: return True
        if any(abs(y - sy - .5) < 2.8 for sy in STREETS_Y): return True
        if any(abs(x - sx - .5) < 2.8 for sx in STREETS_X + [SACRA, RIVER_X + 9, X0 + 3]): return True
        return abs(x - RIVER_X) < 8
    CLUTTER = ['olive'] * 5 + ['cypress'] * 4 + ['poplar'] * 2 + ['well'] * 2 + ['drying_rack'] * 4 + ['washtub'] * 3 + ['amphora'] * 4 + ['barrel'] * 3 + \
              ['crate'] * 3 + ['cart'] * 2 + ['bench'] * 3 + ['plant_pot'] * 3 + ['flowerbox'] * 2 + ['hay'] + ['idol'] + ['au_planter'] * 3 + ['bush1'] * 3 + ['bush2'] * 2 + ['fountain']
    tries = 0; placed = 0
    while placed < 340 and tries < 20000:
        tries += 1
        x = r.uniform(X0 + 2, X1 - 2); y = r.uniform(Y0 + 3, Y1 - 2)
        if near_street(x, y) or any(a - 1 < x < c + 1 and bb - 1 < y < d + 1 for (a, bb, c, d) in OPEN): continue
        if not free(x - 1.4, y - 1.2, x + 1.4, y + 1.2): continue
        k = r.choice(CLUTTER)
        P(k, round(x, 1), round(y, 1)); clear(x - 1.5, y - 1.5, x + 1.5, y + 1.0); placed += 1
    # drop small props that landed on a building's base or a street crossing inside the open places
    def on_building(x, y):
        for bb in b:
            w = tiles_w(bb['sprite'])
            if abs(x - bb['x']) < w / 2.0 - .3 and bb['y'] - 3.0 < y < bb['y'] + 1.0: return True
        return False
    BIG = ('aqueduct', 'au_triumph', 'au_stand', 'au_bronze_door')
    props = [pr for pr in props if pr[0] in BIG or not on_building(pr[1], pr[2])]
    props = [pr for pr in props if not (pr[0] == 'lamp' and any(a < pr[1] < c and bb < pr[2] < d for (a, bb, c, d) in OPEN))]
    anchors = dict(plaza=[SACRA, 142], au_forum=[SACRA, 142], market=[164, 144], au_c_market=[160, 144], au_c_market2=[180, 144],
                   au_c_via=[100, VIA + 1], au_c_gate=[X0 + 3, VIA + 1], au_c_hill=[SACRA, 108], au_c_baths_front=[118, 150], au_c_arena_front=[252, 173],
                   au_c_stable_front=[14, VIA - 1], au_c_south=[SACRA, 182], au_c_north=[SACRA, 44], au_c_steps=[195, 128], au_c_curia_front=[146, 128],
                   au_c_gardens=[SACRA, 74], au_c_circus=[SACRA, 186], au_c_docks=[RIVER_X + 10, 160], au_c_bridge=[RIVER_X, VIA + 1], au_c_east_gate=[X1 - 4, VIA + 1],
                   au_c_pantheon_front=[116, 128], au_c_castra_front=[272, 87], au_c_across=[44, VIA + 1], au_c_tombs=[SACRA, Y1 + 6])
    river = dict(pts=[[RIVER_X - 4, -3], [RIVER_X + 1, 40], [RIVER_X - 2, 85], [RIVER_X, VIA], [RIVER_X - 2, 175], [RIVER_X + 3, H + 3]], w=3.6, bank=4.4)
    bridges = [dict(x=RIVER_X - 8, y=VIA - 1, w=16, h=3), dict(x=RIVER_X - 8, y=63, w=16, h=3), dict(x=RIVER_X - 8, y=193, w=16, h=3)]
    world = dict(
        size=[W, H], seed=9011, region='aurelium',
        town=dict(center=[SACRA, VIA], radii=[160, 120]), plaza=plaza, roads=roads, cobble_bounds=[X0, Y0, X1 - X0, Y1 - Y0],
        river=river, ponds=[], bridges=bridges,
        farm=[[2, 150, 20, 18], [2, 40, 18, 30], [304, 60, 14, 40], [200, 230, 40, 8], [80, 230, 40, 8]],
        forest=dict(clear_road=3, town_margin=6, dark_from_x=9999), buildings=b, props=props, anchors=anchors,
        starts=dict(town=[SACRA, 142]), elf_camp=dict(center=[-80, -80], r=0),
        zones=[dict(id='au_c_city', rect=[X0, Y0, X1 - X0, Y1 - Y0], safe=True), dict(id='au_c_fields', rect=[0, 0, W, H], safe=True)],
        spawners=[], gather=[dict(item='herb', n=8, zone='au_c_fields', tag='flora')],
        paved=paved, clearings=[], walls=walls, no_forest=[[X0, Y0, X1 - X0, Y1 - Y0]], moors=[], open=[[0, 0, W, H]],
        folk=[dict(area=[148, VIA + 2, 44, 16], n=22, kind='commoner'), dict(area=[34, VIA - 1, 262, 3], n=20, kind='commoner'), dict(area=[136, 86, 96, 3], n=8, kind='noble'),
              dict(area=[140, 66, 86, 16], n=8, kind='noble'), dict(area=[34, 150, 260, 3], n=10, kind='poor'), dict(area=[236, 172, 34, 3], n=8, kind='commoner'),
              dict(area=[84, 42, 200, 3], n=8, kind='commoner'), dict(area=[RIVER_X + 8, 134, 8, 64], n=10, kind='poor'), dict(area=[30, 64, 22, 150], n=8, kind='poor'),
              dict(area=[112, 186, 116, 2], n=8, kind='commoner'), dict(area=[84, 172, 200, 3], n=6, kind='commoner'), dict(area=[34, VIA - 1, 262, 3], n=8, kind='guard'),
              dict(area=[262, 88, 20, 3], n=4, kind='guard'), dict(area=[SACRA - 2, 30, 4, 180], n=6, kind='commoner')],
        ships=[],
        borders=[dict(id='west', x=3, y=VIA - 1, route='aurelium_aurelia_road', name='제국 서쪽 가도 — 베르나 나루 방면'),
                 dict(id='coach', x=22, y=VIA + 3, route='aurelium_aurelia_road', routes=['aurelium_aurelia_road', 'aurelium_runheim_road', 'aurelium_vespera_road', 'aurelium_sylvaren_road'], name='서문 역마차 정류장 — 각 나라행')],
    )
    return world

if __name__ == '__main__':
    w = build()
    p = os.path.join(ROOT, 'data', 'world_aurelium.json')
    json.dump(w, open(p, 'w'), ensure_ascii=False, separators=(',', ':'))
    print('aurelium: %d buildings, %d props -> %s' % (len(w['buildings']), len(w['props']), os.path.normpath(p)))

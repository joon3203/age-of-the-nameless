"""The continent map (Witcher-style world map): one painted sheet of the whole land with its seven kingdoms,
drawn as dark-fantasy cartography — ink coasts, stamped peaks and woods, a drowned-teal sea.

Layout follows the user's world-map painting: NW Runheim (cold, fjords, pines) · NE Kardun (mountains) · W Sylvaren
(deep forest) · centre Aurelia (plains) · E Seoryeon (misty hills) · SW Vespera (white cliffs, crescent harbour on the
warm inner sea) · SE Qadira (desert).

Writes assets/gen/ui/continent.png and data/continent.json (kingdom label points, known places, sea lanes — all in
image pixels, so the markers always sit on the generated coast).

Run:  python3 tools/art/gen_continent.py
"""
import json, math, os, random
from collections import deque
from pix import C, out

W, H = 592, 392
SEED = 4107
ROOT = os.path.join(os.path.dirname(__file__), '..', '..')

def _h(ix, iy, s):
    n = (ix * 374761393 + iy * 668265263 + s * 2147483647) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535.0

def vn(x, y, s):
    ix, iy = math.floor(x), math.floor(y); fx, fy = x - ix, y - iy
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    a = _h(ix, iy, s); b = _h(ix + 1, iy, s); c = _h(ix, iy + 1, s); d = _h(ix + 1, iy + 1, s)
    return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy

def fbm(x, y, s, o=5):
    t = 0.0; a = 0.5; f = 1.0
    for i in range(o):
        t += vn(x * f, y * f, s + i * 17) * a; a *= 0.5; f *= 2.0
    return t / (1 - 0.5 ** o)

def hexc(h): return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16))
def mix(a, b, t): return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)

# id, name, centre (u, v), ground, dark ground, wood density, mountain weight, kind of tree, blurb
K = [
 ('runheim', '룬하임', (.25, .25), '#66756a', '#4a5a50', .8, .25, 'pine', '차가운 북방. 성곽 도시와 침엽수, 의회와 가문.'),
 ('kardun', '카르둔', (.71, .22), '#787268', '#5c5850', .22, 1.0, 'pine', '북동의 산맥. 깊은 광산과 돌의 요새.'),
 ('sylvaren', '실바렌', (.17, .53), '#476a4c', '#34523a', 1.0, .10, 'leaf', '서쪽의 큰 숲. 오래된 나무와 숲의 사람들.'),
 ('aurelia', '아우렐리아', (.47, .46), '#8f8c5e', '#74744e', .16, .08, 'leaf', '대륙의 한가운데. 넓은 들과 큰 강, 옛 제국의 심장.'),
 ('seoryeon', '서련', (.80, .52), '#6b8474', '#50685a', .55, .45, 'leaf', '동쪽의 안개 낀 산과 강. 기와와 누각의 왕조.'),
 ('vespera', '베스페라', (.25, .79), '#9aa06c', '#7c845a', .16, .10, 'leaf', '따뜻한 내해. 흰 회벽과 붉은 지붕, 해상 왕실과 조합.'),
 ('qadira', '카디라', (.70, .80), '#c8a66c', '#a88a5a', .0, .16, 'none', '남동의 모래 바다. 대상(隊商)과 오아시스의 도시.'),
]

def field(u, v):
    """> 0.18 is land."""
    d = math.sqrt(((u - .5) / .50) ** 2 + ((v - .5) / .49) ** 2)
    e = .94 - d + (fbm(u * 3.2, v * 3.2 * H / W, SEED) - .5) * .50 + (fbm(u * 12, v * 12 * H / W, SEED + 2, 4) - .5) * .13
    def bite(cx, cy, rx, ry, k):
        dd = math.sqrt(((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2)
        return k * max(0.0, 1 - dd)
    e -= bite(.475, 1.0, .125, .40, 1.25)        # the warm inner sea, a long gulf running up from the south
    e -= bite(.45, .68, .075, .10, .5)          # its head
    e -= bite(.165, .80, .075, .085, 1.5)
    e += bite(.135, .735, .03, .03, .5) + bite(.14, .865, .03, .03, .5)   # the horns of the crescent       # Vespera's crescent bay
    e -= bite(1.0, .44, .10, .11, 1.0)           # Seoryeon's eastern bight
    e -= bite(.50, .0, .10, .13, .9)           # the northern sound between Runheim and Kardun
    if u < .42 and v < .36:                     # Runheim's fjord coast
        e += (fbm(u * 15, v * 15, SEED + 5, 3) - .5) * .42 * min(1.0, (.42 - u) * 6)
    for (cx, cy, r) in ((.045, .13, .034), (.085, .065, .026), (.03, .23, .022), (.95, .90, .03), (.965, .13, .022)):
        dd = math.hypot((u - cx), (v - cy) * H / W) / r
        e += 1.5 * max(0.0, 1 - dd) * (.45 + .7 * fbm(u * 26, v * 26, SEED + 4, 3))             # the Ringholm isles off the north-west, two far skerries
    edge = min(u, 1 - u, v, 1 - v)
    if edge < .07 and e < .5: e -= (.07 - edge) * 9.0        # the sheet's margin stays sea (the far isles excepted)
    return e

RANGES = [   # (weight, sigma, polyline in u,v): the mountain chains
 (1.0, .060, [(.56, .11), (.66, .17), (.76, .21), (.85, .29), (.89, .39)]),     # the Kardun wall
 (.85, .030, [(.635, .33), (.655, .45), (.63, .57), (.655, .68)]),               # the spine between Aurelia and Seoryeon
 (.75, .030, [(.17, .11), (.29, .115), (.41, .15)]),                             # Runheim's northern fells
 (.5, .022, [(.31, .39), (.325, .56)]),                                           # the wooded ridge west of the plains
 (.6, .028, [(.80, .71), (.87, .80)]),                                            # Qadira's mesas
]
def mountain(u, v):
    m = 0.0
    for (w, sg, pts) in RANGES:
        best = 9.0
        for (a, b) in zip(pts, pts[1:]):
            dx, dy = b[0] - a[0], (b[1] - a[1]) * H / W
            px, py = u - a[0], (v - a[1]) * H / W
            t = max(0.0, min(1.0, (px * dx + py * dy) / (dx * dx + dy * dy)))
            best = min(best, math.hypot(px - dx * t, py - dy * t))
        m = max(m, w * math.exp(-(best / sg) ** 2))
    return m

def build():
    rnd = random.Random(SEED)
    E = [[0.0] * W for _ in range(H)]
    for y in range(H):
        v = y / H
        for x in range(W): E[y][x] = field(x / W, v)
    land = [[E[y][x] > .0 for x in range(W)] for y in range(H)]
    # distance to the coast (in px), both ways
    INF = 9999
    dist = [[INF] * W for _ in range(H)]
    q = deque()
    for y in range(H):
        for x in range(W):
            for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and land[ny][nx] != land[y][x]:
                    dist[y][x] = 1; q.append((x, y)); break
    while q:
        x, y = q.popleft(); d = dist[y][x] + 1
        for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H and dist[ny][nx] > d and land[ny][nx] == land[y][x]:
                dist[ny][nx] = d; q.append((nx, ny))
    # territories: warped nearest-centre, with soft weights for blending the ground
    def weights(x, y):
        u = x / W + (fbm(x * .012, y * .012, SEED + 31, 3) - .5) * .10
        v = y / H + (fbm(x * .012 + 9, y * .012, SEED + 37, 3) - .5) * .10
        ws = []
        for k in K:
            dd = math.hypot(u - k[2][0], (v - k[2][1]) * H / W) + 1e-4
            ws.append(dd ** -5)
        s = sum(ws)
        return [w / s for w in ws]
    own = [[-1] * W for _ in range(H)]
    elev = [[0.0] * W for _ in range(H)]
    wood = [[0.0] * W for _ in range(H)]
    base = [[None] * W for _ in range(H)]
    cols = [(hexc(k[3]), hexc(k[4])) for k in K]
    for y in range(H):
        for x in range(W):
            if not land[y][x]: continue
            ws = weights(x, y)
            i = max(range(len(K)), key=lambda j: ws[j]); own[y][x] = i
            mw = sum(ws[j] * K[j][6] for j in range(len(K)))
            wd = sum(ws[j] * K[j][5] for j in range(len(K)))
            ridge = (1 - abs(2 * fbm(x * .020, y * .020, SEED + 71, 4) - 1)) ** 2
            inland = min(1.0, dist[y][x] / 9.0)
            elev[y][x] = inland * mountain(x / W, y / H) * (.5 + .75 * ridge) + fbm(x * .03, y * .03, SEED + 77, 3) * .16
            wood[y][x] = wd * (.35 + fbm(x * .028, y * .028, SEED + 83, 3) * 1.1)
            patch = fbm(x * .05, y * .05, SEED + 91, 3)
            g = (0, 0, 0)
            for j in range(len(K)):
                g = (g[0] + mix(cols[j][1], cols[j][0], patch)[0] * ws[j], g[1] + mix(cols[j][1], cols[j][0], patch)[1] * ws[j], g[2] + mix(cols[j][1], cols[j][0], patch)[2] * ws[j])
            base[y][x] = g
    c = C(W, H)
    sea_far, sea_mid, sea_near, foam = hexc('#141f29'), hexc('#1f313c'), hexc('#2f4c58'), hexc('#6c9296')
    snow = hexc('#b9c0c2'); cliff = hexc('#cbc5b2'); ink = hexc('#120e0c')
    for y in range(H):
        for x in range(W):
            if not land[y][x]:
                d = dist[y][x]
                t = min(1.0, d / 46.0)
                col = mix(sea_near, sea_mid, min(1.0, t * 2)) if t < .5 else mix(sea_mid, sea_far, (t - .5) * 2)
                n = fbm(x * .04, y * .08, SEED + 3, 3)
                col = mix(col, sea_near, (n - .5) * .5 if n > .5 else 0)
                if d in (2, 3) and (x + y * 3) % 7 != 0: col = mix(col, foam, .55)
                elif d in (7, 8) and (x * 3 + y) % 5 < 3: col = mix(col, foam, .22)
                elif d in (14,) and (x + y) % 4 < 2: col = mix(col, foam, .10)
                if (x + y * 2) % 23 == 0 and d > 10 and n > .55: col = mix(col, foam, .18)     # wave ticks out at sea
            else:
                col = base[y][x]; k = own[y][x]; v = y / H
                cold = max(0.0, 1 - v / .26) * .9 + (max(0.0, (elev[y][x] - .62) * 3.0))
                if K[k][0] == 'qadira': cold = max(0.0, (elev[y][x] - .8) * 3.0)
                if cold > 0: col = mix(col, snow, min(.85, cold * (.5 + fbm(x * .09, y * .09, SEED + 9, 2))))
                if K[k][0] == 'vespera' and dist[y][x] <= 3: col = mix(col, cliff, .8 if dist[y][x] <= 2 else .45)   # the white cliffs
                if K[k][0] == 'qadira' and (int(y + math.sin(x * .09) * 3) % 9 == 0) and fbm(x * .03, y * .03, SEED + 13, 2) > .45: col = mix(col, hexc('#c4a66e'), .5)  # dune lines
                # light from the north-west
                dz = elev[max(0, y - 1)][max(0, x - 1)] - elev[min(H - 1, y + 1)][min(W - 1, x + 1)]
                col = mix(col, (0, 0, 0), min(.3, max(0.0, dz * 4.0))) if dz > 0 else mix(col, (255, 244, 220), min(.22, -dz * 3.0))
                if dist[y][x] == 1: col = mix(col, ink, .82)
                # kingdom borders: a dotted line of old red ink
                if (x + y) % 3 == 0:
                    for (dx, dy) in ((1, 0), (0, 1)):
                        nx, ny = x + dx, y + dy
                        if nx < W and ny < H and land[ny][nx] and own[ny][nx] != k: col = mix(col, hexc('#4a1c18'), .9)
            c.set(x, y, (int(col[0]), int(col[1]), int(col[2]), 255))
    # rivers: from the high ground, always stepping nearer the sea, wandering a little
    river = hexc('#4f7884')
    srcs = []
    tries = 0
    while len(srcs) < 15 and tries < 6000:
        tries += 1
        x = rnd.randint(20, W - 20); y = rnd.randint(20, H - 20)
        if land[y][x] and elev[y][x] > .42 and dist[y][x] > 22 and K[own[y][x]][0] != 'qadira' and all(math.hypot(x - sx, y - sy) > 46 for (sx, sy) in srcs): srcs.append((x, y))
    for (x, y) in srcs:
        for _ in range(900):
            if not land[y][x]: break
            c.set(x, y, river + (255,))
            best = []
            for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and (not land[ny][nx] or dist[ny][nx] <= dist[y][x]):
                    best.append((dist[ny][nx] if land[ny][nx] else 0, elev[ny][nx] + rnd.random() * .25, nx, ny))
            if not best: break
            best.sort(key=lambda b: (b[1] + b[0] * .012))
            _, _, x, y = best[0]
    # stamps: peaks and woods, back to front
    def peak(px, py, big, cold_):
        hh = 7 if big else 5
        for j in range(hh):
            half = j * (5 if big else 4) // hh + 0
            for i in range(-half, half + 1):
                lit = i < 0 or (i == 0 and j < 2)
                col = hexc('#a39c8c') if lit else hexc('#4a4640')
                if cold_ and j < hh // 2: col = hexc('#d8dcdc') if lit else hexc('#8e9698')
                if abs(i) == half: col = ink
                c.set(px + i, py - hh + j, col + (255,))
        for i in range(-(5 if big else 4), (5 if big else 4) + 1): c.set(px + i, py, mix(c.get(px + i, py)[:3], ink, .5) and tuple(int(t) for t in mix(c.get(px + i, py)[:3], ink, .5)) + (255,))
    def tree(px, py, kind, tone):
        dk, md, lt = tone
        if kind == 'pine':
            for j, half in enumerate((0, 1, 1, 2)):
                for i in range(-half, half + 1): c.set(px + i, py - 4 + j, (lt if i < 0 else (md if i == 0 else dk)) + (255,))
            c.set(px, py, ink + (255,))
        else:
            for (i, j, col) in ((-1, -3, lt), (0, -3, md), (-1, -2, lt), (0, -2, md), (1, -2, dk), (-1, -1, md), (0, -1, dk), (1, -1, dk)): c.set(px + i, py + j, col + (255,))
            c.set(px, py, ink + (255,))
    tones = {'runheim': (hexc('#1a2a26'), hexc('#27403a'), hexc('#3b5a50')), 'kardun': (hexc('#1c2824'), hexc('#2a3c36'), hexc('#3e544a')),
             'sylvaren': (hexc('#12261a'), hexc('#1e3c28'), hexc('#34603c')), 'aurelia': (hexc('#27341e'), hexc('#3c4e2a'), hexc('#5a7038')),
             'seoryeon': (hexc('#182c28'), hexc('#28463e'), hexc('#44685a')), 'vespera': (hexc('#2a3a22'), hexc('#42562e'), hexc('#66783e')), 'qadira': (hexc('#3a3a22'),) * 3}
    for gy in range(6, H - 2, 5):
        for gx in range(4, W - 4, 6):
            x = gx + rnd.randint(-2, 2) + (3 if (gy // 5) % 2 else 0); y = gy + rnd.randint(-1, 1)
            if not (3 < x < W - 4 and 8 < y < H - 1) or not land[y][x] or dist[y][x] < 4: continue
            k = K[own[y][x]]
            if elev[y][x] > .50:
                if ((gx // 6) + (gy // 5)) % 2: continue
                peak(x, y, elev[y][x] > .78, y / H < .34 or elev[y][x] > .9)
            elif wood[y][x] > .55 and k[7] != 'none' and rnd.random() < min(1.0, wood[y][x]):
                tree(x, y, k[7], tones[k[0]])
            elif k[0] == 'qadira' and rnd.random() < .16:
                for (i, j) in ((-2, 0), (-1, -1), (0, -1), (1, -1), (2, 0)): c.set(x + i, y + j, hexc('#e0c288') + (255,))
                for i in (-1, 0, 1, 2): c.set(x + i, y, hexc('#8c6e44') + (255,))                                       # dunes
            elif k[0] == 'aurelia' and rnd.random() < .10:
                for i in range(4): c.set(x + i, y, tuple(int(t) for t in mix(c.get(x + i, y)[:3], hexc('#b0a664'), .6)) + (255,))   # field strips
    # aged sheet: grain, and the edges burnt dark
    for y in range(H):
        for x in range(W):
            p = c.get(x, y)
            e = min(x, y, W - 1 - x, H - 1 - y)
            g = (fbm(x * .11, y * .11, SEED + 101, 2) - .5) * 20
            vg = max(0.0, 1 - e / 30.0) ** 2 * .55
            lum = p[0] * .3 + p[1] * .59 + p[2] * .11
            col = [p[i] * .86 + lum * .12 + g for i in range(3)]          # muted: a little colour drained out
            col = [max(0, min(255, int(t * (1 - vg)))) for t in col]
            c.set(x, y, (col[0], col[1], col[2], 255))
    c.save(out('ui/continent.png'))

    # ---- data: where things are on this sheet
    def coast_near(u, v, sea=False):
        cx, cy = int(u * W), int(v * H); best = None
        for y in range(max(0, cy - 40), min(H, cy + 40)):
            for x in range(max(0, cx - 40), min(W, cx + 40)):
                if land[y][x] != (not sea) or dist[y][x] != (2 if not sea else 5): continue
                d = math.hypot(x - cx, y - cy)
                if best is None or d < best[0]: best = (d, x, y)
        return [best[1], best[2]] if best else [cx, cy]
    def inland(u, v):
        cx, cy = int(u * W), int(v * H); best = None
        for y in range(max(0, cy - 30), min(H, cy + 30)):
            for x in range(max(0, cx - 30), min(W, cx + 30)):
                if not land[y][x] or dist[y][x] < 8 or elev[y][x] > .4: continue
                d = math.hypot(x - cx, y - cy)
                if best is None or d < best[0]: best = (d, x, y)
        return [best[1], best[2]] if best else [cx, cy]
    kingdoms = {}
    for k in K: kingdoms[k[0]] = {'name': k[1], 'pos': inland(k[2][0], k[2][1]), 'blurb': k[8]}
    salt = coast_near(.14, .30); ves = coast_near(.20, .80); city = inland(.24, .27)
    verna = inland(.37, .50)
    silverleaf = inland(.15, .50)
    aurelium = inland(.50, .45)
    places = [
        {'id': 'runheim_city', 'name': '룬하임 성곽 도시', 'pos': city, 'region': 'runheim', 'kingdom': 'runheim', 'kind': 'city'},
        {'id': 'saltness', 'name': '소금곶 항구', 'pos': salt, 'region': 'runheim', 'kingdom': 'runheim', 'kind': 'port'},
        {'id': 'ringholm', 'name': '링홀름 군도', 'pos': [int(.045 * W), int(.13 * H)], 'region': 'runheim', 'kingdom': 'runheim', 'kind': 'isle'},
        {'id': 'crescent', 'name': '초승달 항구', 'pos': ves, 'region': 'vespera', 'kingdom': 'vespera', 'kind': 'port'},
        {'id': 'verna', 'name': '베르나 나루', 'pos': verna, 'region': 'aurelia', 'kingdom': 'aurelia', 'kind': 'city'},
        {'id': 'aurelium', 'name': '영원의 도시 아우렐리움', 'pos': aurelium, 'region': 'aurelium', 'kingdom': 'aurelia', 'kind': 'city'},
        {'id': 'silverleaf', 'name': '은잎골', 'pos': silverleaf, 'region': 'sylvaren', 'kingdom': 'sylvaren', 'kind': 'city'},
    ]
    # the sea lane hugs the west coast, a steady way off shore
    lane = [coast_near(.14, .30, True)]
    for v in (.38, .46, .54, .62, .70):
        y = int(v * H); x = next((x for x in range(W) if land[y][x]), 40)
        lane.append([max(6, x - 13), y])
    lane.append(coast_near(.20, .80, True))
    # the overland road: out of Runheim's west woods, down the edge of Sylvaren, across Aurelia's western fields
    road_n = [city] + [inland(u, v) for (u, v) in ((.23, .36), (.30, .44))] + [verna]          # Runheim to Verna Ford
    road_s = [verna] + [inland(u, v) for (u, v) in ((.33, .60), (.28, .71))] + [ves]           # Verna Ford to Vespera
    data = {'size': [W, H], 'kingdoms': kingdoms, 'places': places,
            'lanes': [{'kind': 'sea', 'routes': ['saltness_vespera', 'vespera_saltness'], 'pts': lane},
                      {'kind': 'road', 'routes': ['runheim_aurelia_road', 'aurelia_runheim_road'], 'pts': road_n},
                      {'kind': 'road', 'routes': ['aurelia_vespera_road', 'vespera_aurelia_road'], 'pts': road_s},
                      {'kind': 'road', 'routes': ['runheim_sylvaren_road', 'sylvaren_runheim_road'], 'pts': [city, inland(.19, .40), silverleaf]},
                      {'kind': 'road', 'routes': ['aurelia_aurelium_road', 'aurelium_aurelia_road'], 'pts': [verna, inland(.43, .48), aurelium]},
                      {'kind': 'road', 'routes': ['sylvaren_aurelia_road', 'aurelia_sylvaren_road'], 'pts': [silverleaf, inland(.26, .52), verna]}],
            'here': {'runheim': 'runheim_city', 'vespera': 'crescent', 'aurelia': 'verna', 'sylvaren': 'silverleaf', 'aurelium': 'aurelium'}}
    json.dump(data, open(os.path.join(ROOT, 'data', 'continent.json'), 'w'), ensure_ascii=False, indent=1)
    print('continent: %dx%d, %d rivers, kingdoms at %s' % (W, H, len(srcs), {k: v['pos'] for k, v in kingdoms.items()}))

if __name__ == '__main__':
    build()

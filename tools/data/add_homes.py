"""v0.23 homes you can enter: every lived-in house (and the plain cottages nobody is named for) gets a small room of
its own, furnished in its country's way. Who may come in is decided in the game (Interact._home_door): friends by
day, strangers turned away, an empty house locked — and a lock can always be picked, at a price.
Writes interiors 'home_<building id>' (region-tagged abroad). Idempotent. Run after the layout builders.

Run:  python3 tools/data/add_homes.py
"""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n + '.json')))
def save(n, o, indent=1): json.dump(o, open(os.path.join(D, n + '.json'), 'w'), ensure_ascii=False, indent=indent)

HOUSEY = ('house', 'longhouse', 'manor', 'th_', 'shack', 'salt_house', 'farmhouse', 'dock_house', 'au_insula')
SKIP = {'house_player', 'dormitory', 'keep', 'lighthouse', 'ves_lighthouse', 'au_windmill', 'barracks_e', 'barracks_w', 'tavern_crow', 'warehouse_w', 'harbor_office', 'boathouse', 'boathouse_isle', 'fish_store', 'dock_shed'}
STYLE = {   # floor tile, wall style, light, the things in the room
 'runheim': dict(floor=[5, 0], wall=0, light=[1.0, 0.86, 0.66], deco=[["fireplace", 4, 0], ["rug_red", 4, 4], ["shield_rack", 7, 0], ["barrel", 0, 1]]),
 'vespera': dict(floor=[4, 0], wall=1, light=[1.0, 0.95, 0.84], deco=[["plant_pot", 4, 0], ["rug_blue", 4, 4], ["amphora", 7, 0], ["flowerbox", 0, 1]]),
 'aurelia': dict(floor=[5, 0], wall=0, light=[1.0, 0.9, 0.72], deco=[["fireplace", 4, 0], ["rug_red", 4, 4], ["barrel", 7, 0], ["hay", 0, 1]]),
 'aurelium': dict(floor=[4, 0], wall=1, light=[1.0, 0.9, 0.74], deco=[["amphora", 4, 0], ["rug_red", 4, 4], ["barrel", 7, 0], ["au_planter", 0, 1]]),
 'sylvaren': dict(floor=[5, 0], wall=2, light=[0.78, 0.92, 0.96], deco=[["syl_fern", 4, 0], ["rug_blue", 4, 4], ["syl_shrooms", 7, 0], ["syl_fern", 0, 1]]),
}
LOOT = {'aurelium': [["coin_pouch", 1], ["olives", 1]], 'runheim': [["coin_pouch", 1], ["cheese", 1]], 'vespera': [["coin_pouch", 1], ["glass_bead", 1]], 'aurelia': [["coin_pouch", 1], ["ham", 1]], 'sylvaren': [["moonpetal", 2], ["figurine", 1]]}

npcs = load('npcs')
residents = {}
for k, v in npcs.items(): residents.setdefault(v.get('home', ''), []).append(k)
it = load('interiors')
for k in [k for k in it if k.startswith('home_')]: del it[k]
made = 0
for wf, region in (('world', 'runheim'), ('world_vespera', 'vespera'), ('world_aurelia', 'aurelia'), ('world_sylvaren', 'sylvaren'), ('world_aurelium', 'aurelium')):
    for b in load(wf)['buildings']:
        bid = b['id']
        if b.get('interior') or b.get('deco') or bid in SKIP or b.get('sale') or b.get('buyable'): continue
        if not (any(bid.startswith(h) or b['sprite'].startswith(h) for h in HOUSEY) or b['sprite'].startswith(('ves_house', 'au_house', 'syl_house'))): continue
        st = STYLE[region]; who = residents.get(bid, [])
        owner = who[0] if who else ''
        room = {"w": 9, "h": 7, "floor": st['floor'], "floor_alt": st['floor'], "wall": st['wall'], "light": st['light'],
                "props": [["bed_plain", 7, 4], ["table", 2, 4], ["chair", 1, 4], ["chair", 4, 4], ["chest", 0, 5], ["bookshelf", 1, 0], ["torch", 6, 0]] + st['deco'],
                "anchors": {"homein_%s_0" % bid: [3, 3], "homein_%s_1" % bid: [5, 5], "homein_%s_2" % bid: [2, 6], "homebed_%s" % bid: [7, 3]},
                "use": [{"kind": "steal", "x": 0, "y": 5, "owner": owner, "loot": LOOT[region], "label": "궤짝"}],
                "home_of": who}
        if not who:   # a family with no name in the story: someone is usually in, sitting by the table
            room["seated"] = [[1, 4, "commoner", 1, "always"], [4, 4, "commoner", 2, "evening"]]
        if region != 'runheim': room["region"] = region
        it['home_' + bid] = room; made += 1
save('interiors', it)
print('homes: %d rooms' % made)

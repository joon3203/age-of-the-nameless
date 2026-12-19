"""One-time data patch: 물레목 부두 (riverside dock hamlet) — area, buildings, 4 NPCs, shops, toll case."""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n), encoding='utf-8'))
def save(n, o): json.dump(o, open(os.path.join(D, n), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
w = load('world.json')
w['clearings'] = [[132, 127, 9]]
w['bridges'] = [b for b in w['bridges'] if b.get('x') != 136] + [{"x": 136, "y": 126, "w": 6, "h": 2}]
w['buildings'] = [b for b in w['buildings'] if not b['id'].startswith('dock_')] + [
  {"id": "dock_house", "sprite": "house7", "x": 130, "y": 124, "interior": "", "name": "물레목 어부집"},
  {"id": "dock_shed", "sprite": "house4", "x": 124, "y": 131, "interior": "", "name": "그물 창고"}]
w['roads'] = [r for r in w['roads'] if r['pts'][0] != [136, 110.5]] + [{"pts": [[136, 110.5], [134, 118], [133, 127], [136, 127]], "w": 1.1}]
w['anchors'].update({"dock_pier": [140, 127], "dock_square": [133, 128], "fish_stall": [134, 130], "dock_crates": [128, 127], "far_bank": [146, 126]})
w['zones'] = [z for z in w['zones'] if z['id'] != 'dock']
w['zones'].insert(0, {"id": "dock", "rect": [120, 117, 22, 20], "safe": True})
w['props'] = [p for p in w['props'] if not (len(p) > 3 and p[3] == 'dock')]
for p in [['stall_blue', 134, 130], ['barrel', 129, 128], ['barrel', 130, 128], ['crate', 127, 128], ['crate', 127, 129], ['crate', 128, 129],
          ['lamp', 132, 126], ['lamp', 136, 131], ['signpost', 134, 119], ['bush1', 123, 125], ['plant_pot', 133, 125], ['fence', 125, 134], ['fence', 126, 134]]:
    w['props'].append(p + ['dock'])
save('world.json', w)
b = load('balance.json')
b['zones']['dock'] = {"name": "물레목 부두"}
save('balance.json', b)

n = load('npcs.json')
n['asbjorn'] = {"name": "뱃사공 아스비에른", "race": "human", "job": "뱃사공", "role": "ferry", "faction": "citizens",
  "look": {"body": "human", "outfit": "hunter", "hair": "beard", "hair_color": "gray"}, "home": "dock_house", "personality": "gruff",
  "likes": ["ale", "fish_eel"], "dislikes": [], "wealth": 60, "friends": ["sten", "gunhild"], "rivals": ["odil"], "core": False,
  "desire": "강 위에서 죽는 것", "problem": "의회가 부두에 통행세를 매기려 한다.",
  "schedule": [{"from": 6, "to": 20, "at": "dock_pier"}, {"from": 20, "to": 6, "at": "home"}]}
n['gunhild'] = {"name": "생선장수 군힐드", "race": "human2", "job": "생선장수", "role": "fishmonger", "faction": "citizens",
  "look": {"body": "human2", "outfit": "apron", "hair": "bun", "hair_color": "red"}, "home": "dock_house", "personality": "shrewd",
  "likes": ["dish_fish_pie", "flower"], "dislikes": ["fish_blackscale"], "wealth": 140, "friends": ["harald", "asbjorn"], "rivals": ["liv"],
  "desire": "룬하임 사람들이 생선을 즐겨 먹게 하는 것", "problem": "통행세가 붙으면 생선값을 올려야 한다.",
  "schedule": [{"from": 7, "to": 18, "at": "fish_stall"}, {"from": 18, "to": 21, "at": "inn_floor"}, {"from": 21, "to": 7, "at": "home"}]}
n['bardo'] = {"name": "외지 상인 바르도", "race": "dwarf", "job": "떠돌이 상인", "role": "trader", "faction": "citizens",
  "look": {"body": "dwarf", "outfit": "noble", "hair": "beard", "hair_color": "black"}, "home": "inn", "personality": "jovial",
  "likes": ["gem", "ale"], "dislikes": [], "wealth": 400, "friends": ["solveig"], "rivals": ["bern"],
  "desire": "남쪽 왕국까지 가는 강 무역로", "problem": "통행세가 붙으면 다음부턴 룬하임에 안 들를지도.",
  "schedule": [{"from": 8, "to": 19, "at": "dock_square"}, {"from": 19, "to": 8, "at": "home"}]}
n['kalle'] = {"name": "어부 아이 칼레", "race": "human", "job": "아이", "role": "citizen", "faction": "citizens",
  "look": {"body": "human", "outfit": "rags", "hair": "spiky", "hair_color": "blond"}, "home": "dock_house", "personality": "curious",
  "likes": ["apple", "fish_minnow"], "dislikes": [], "wealth": 1, "friends": ["kid"], "rivals": [],
  "patrol": ["dock_pier", "dock_square", "fish_stall", "dock_crates"], "schedule": [{"from": 8, "to": 19, "at": "patrol"}, {"from": 19, "to": 8, "at": "home"}]}
n['kid']['friends'] = ["ylva", "kalle"]
n['sten']['friends'] = ["harald", "ylva", "asbjorn"]
n['odil']['rivals'] = ["harald", "asbjorn"]
save('npcs.json', n)

sh = load('shops.json')
sh['gunhild'] = {"name": "군힐드의 생선 가판", "buy_markup": 1.1, "sell_markdown": 0.65, "stock": ["worm", "fish_minnow", "fish_carp"], "buys": ["food"]}
sh['bardo'] = {"name": "바르도의 외지 물건", "buy_markup": 1.3, "sell_markdown": 0.5, "stock": ["spice", "gem", "potion_hp", "glowcap"], "buys": ["valuable", "material"]}
save('shops.json', sh)
it = load('items.json')
it['spice'] = {"name": "남쪽 향신료", "type": "material", "price": 8, "weight": 0.1, "desc": "요리할 때 가지고 있으면 하나를 써서 실패 확률을 절반으로 줄인다."}
save('items.json', it)
cs = load('cases.json')
cs['toll'] = {"start_day": 5, "days": 5, "signatures": ["asbjorn", "gunhild", "sten"], "compromise_council": 20}
save('cases.json', cs)
print('ok')

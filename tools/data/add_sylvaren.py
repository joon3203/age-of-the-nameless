"""Sylvaren content: Silverleaf Hollow — the region, its road legs (to Runheim and to Aurelia), rooms, people, shops,
faces, date spots and rumours. Idempotent. Run AFTER add_vespera.py and add_aurelia.py.
Everything carries region='sylvaren' and ids prefixed syl_.

Run:  python3 tools/data/add_sylvaren.py
"""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n + '.json')))
def save(n, o, indent=1): json.dump(o, open(os.path.join(D, n + '.json'), 'w'), ensure_ascii=False, indent=indent)

reg = load('regions')
reg['regions']['sylvaren'] = {"name": "실바렌", "kingdom": "sylvaren", "world": "world_sylvaren", "tone": [0.9, 0.98, 1.02], "arrive": "border_east", "music": "music_town",
                              "blurb": "서쪽의 큰 숲. 은빛 거목 속에 사는 숲의 사람들과 장로회."}
reg['kingdoms']['sylvaren'] = {"name": "실바렌", "guard": "숲지기", "court": ["syl_folk", "syl_elders"], "priest": "달샘 성소의 이실", "temple": "달샘 성소"}
def road(frm, to, arrive, hours, cfee, chours, name, dest, pitch):
    return {"kind": "road", "from": frm, "to": to, "arrive": arrive, "fee": 0, "hours": hours, "coach_fee": cfee, "coach_hours": chours, "ship": name, "dest": dest, "pitch": pitch}
CART = "\n숲 사람들의 짐수레가 사흘에 한 번 지나간다. 삯을 내면 태워 준다."
reg['routes'].update({
 "runheim_sylvaren_road": road("runheim", "sylvaren", "border_east", 30, 14, 12, "서쪽 숲길", "실바렌 은잎골",
    "이끼 낀 국경 표석. 서쪽으로 갈라지는 좁은 길은 나무가 점점 커지고 빛이 점점 푸르러지는 쪽으로 이어진다." + CART),
 "sylvaren_runheim_road": road("sylvaren", "runheim", "border_west_road", 30, 14, 12, "동쪽 숲길", "룬하임 서쪽 숲길",
    "은빛 거목들이 끝나는 곳의 선돌. 숲 사람의 글씨로 '인간의 성벽까지 하루 남짓'이라 새겨져 있다." + CART),
 "sylvaren_aurelia_road": road("sylvaren", "aurelia", "border_north", 30, 14, 12, "남동 숲길", "아우렐리아 베르나 나루",
    "선돌에 새겨진 밀 이삭 그림. 숲을 벗어나면 끝없는 들이다." + CART),
 "aurelia_sylvaren_road": road("aurelia", "sylvaren", "border_southeast", 30, 14, 12, "서쪽 숲길", "실바렌 은잎골",
    "제국의 이정표 옆에 숲 사람의 선돌이 하나 더 서 있다. 서쪽으로 갈라지는 길은 곧 거목들 사이로 사라진다." + CART),
})
save('regions', reg, 1)

it = load('interiors')
it.update({
 "syl_hall": {"region": "sylvaren", "w": 16, "h": 11, "floor": [0, 0], "floor_alt": [0, 0], "wall": 2, "light": [0.78, 0.92, 1.0],
   "props": [["throne", 7, 1], ["long_table", 5, 5], ["chair", 4, 5], ["chair", 11, 5], ["chair", 4, 6], ["chair", 11, 6], ["tapestry", 3, 0], ["tapestry", 11, 0],
             ["bookshelf", 0, 0], ["bookshelf", 14, 0], ["plant_pot", 0, 9], ["plant_pot", 15, 9], ["rug_blue", 7, 8], ["runecircle", 1, 3], ["torch", 6, 0], ["torch", 9, 0]],
   "anchors": {"syl_elder_seat": [8, 3], "syl_elder2_seat": [12, 5], "syl_hall_floor": [8, 9]},
   "use": []},
 "syl_shrine": {"region": "sylvaren", "w": 12, "h": 10, "floor": [2, 0], "floor_alt": [2, 0], "wall": 2, "light": [0.72, 0.9, 1.0],
   "props": [["moonwell", 5, 2], ["bench", 1, 6], ["bench", 7, 6], ["bench", 1, 8], ["bench", 7, 8], ["torch", 2, 0], ["torch", 9, 0], ["bed_plain", 10, 3], ["plant_pot", 0, 2], ["plant_pot", 8, 2]],
   "anchors": {"syl_altar_desk": [8, 4], "temple_rest": [10, 5]},
   "use": [{"kind": "pray", "x": 5, "y": 5}]},
 "syl_inn": {"region": "sylvaren", "w": 14, "h": 9, "floor": [5, 0], "floor_alt": [5, 0], "wall": 0, "light": [0.86, 0.94, 0.9],
   "props": [["counter", 2, 3], ["fireplace", 8, 0], ["barrel", 0, 2], ["torch", 5, 0], ["torch", 11, 0], ["rug_blue", 7, 5], ["table", 6, 5], ["chair", 5, 5], ["chair", 8, 5],
             ["table", 10, 5], ["chair", 9, 5], ["chair", 12, 5], ["bed_plain", 12, 7], ["bed_plain", 10, 7], ["plant_pot", 13, 3], ["drying_rack", 0, 7]],
   "seated": [[5, 5, "patron", 2, "evening"], [8, 5, "patron", 2, "always"], [12, 5, "patron", 2, "evening"]],
   "anchors": {"syl_inn_counter": [3, 2], "syl_inn_floor": [7, 4], "syl_inn_table": [10, 4]},
   "use": [{"kind": "bed", "x": 12, "y": 8, "fee": 5, "owner": "syl_galen"}, {"kind": "bed", "x": 10, "y": 8, "fee": 5, "owner": "syl_galen"}, {"kind": "cook", "x": 9, "y": 2}]},
 "syl_lodge": {"region": "sylvaren", "w": 10, "h": 7, "floor": [5, 0], "floor_alt": [5, 0], "wall": 0, "light": [0.84, 0.9, 0.86],
   "props": [["desk", 0, 2], ["bed_plain", 8, 2], ["torch", 3, 0], ["shield_rack", 5, 0], ["drying_rack", 6, 0], ["chest", 0, 5], ["target", 5, 5]],
   "anchors": {"syl_warden_desk": [1, 4], "jail_cell": [8, 5]},
   "use": []},
 "syl_herbalist": {"region": "sylvaren", "w": 9, "h": 7, "floor": [5, 0], "floor_alt": [5, 0], "wall": 0, "light": [0.86, 0.96, 0.88],
   "props": [["counter", 3, 3], ["potion_shelf", 0, 0], ["potion_shelf", 6, 0], ["drying_rack", 8, 3], ["cauldron", 7, 5], ["plant_pot", 0, 5], ["plant_pot", 1, 5]],
   "anchors": {"syl_herb_counter": [4, 2]},
   "use": []},
})
save('interiors', it)

def npc(name, job, role, look, home, pers, sched, greet, lines, **kw):
    d = {"name": name, "race": kw.pop("race", "elf"), "job": job, "role": role, "faction": kw.pop("faction", "syl_folk"), "region": "sylvaren",
         "look": look, "home": home, "personality": pers, "likes": kw.pop("likes", ["herb"]), "dislikes": kw.pop("dislikes", ["meat"]),
         "wealth": kw.pop("wealth", 80), "schedule": sched, "desire": kw.pop("desire", ""), "values": "", "greet": greet, "lines": lines}
    d.update(kw); return d
S = lambda a, f=7, t=20: [{"from": f, "to": t, "at": a}, {"from": t, "to": f, "at": "home"}]
E = lambda o, h, c, **k: dict({"body": "elf", "outfit": o, "hair": h, "hair_color": c}, **k)
npcs = load('npcs')
npcs.update({
 "syl_elowen": npc("장로 엘로웬", "은잎 장로회 수장", "syl_elder", E("elf_gown", "long", "white", hat="silver_circlet"), "syl_hall", "regal",
     S("syl_elder_seat", 8, 20), ["짧은 삶의 손님이군요. 앉아요.", "숲이 당신의 발소리를 들었어요."],
     ["나는 이 숲이 지금의 절반일 때를 기억해요. 그때도 인간들은 서두르고 있었죠.", "장로회는 결정을 천천히 해요. 너무 천천히라고들 하죠. 나무에게는 빠른 편이에요."],
     faction="syl_elders", likes=["moonpetal", "book_elf_songs", "flower"], wealth=400, desire="달샘이 다음 천 년도 마르지 않는 것"),
 "syl_thalion": npc("장로 탈리온", "은잎 장로회 장로", "syl_elder2", E("elf_robe", "long", "black"), "syl_hall", "stern",
     S("syl_elder2_seat", 9, 19), ["...인간인가.", "용건을 짧게."],
     ["너희 성벽이 한 뼘 자랄 때마다 이 숲은 한 걸음 물러섰다.", "인간의 금화로 살 수 있는 건 인간의 것뿐이다."],
     faction="syl_elders", likes=["book_elf_songs", "crystal"], dislikes=["coin_pouch", "meat"], wealth=300, desire="숲 경계에 다시 선돌을 세우는 것"),
 "syl_aerin": npc("숲지기 대장 아에린", "숲지기 대장", "syl_warden", E("elf_ranger", "ponytail", "silver"), "syl_lodge", "dutiful",
     S("syl_warden_desk", 6, 21), ["숲에서는 소리를 줄이시오.", "길을 잃었소, 일부러 왔소?"],
     ["숲지기는 열둘. 숲은 끝이 없고.", "다른 나라 수배서는 이 숲에서 낙엽이오. 여기서 저지른 일만 여기서 갚으면 되오."],
     faction="syl_elders", likes=["elf_blade", "herb"], wealth=120, desire="깊은 숲에서 덫이 사라지는 것"),
 "syl_lirael": npc("숲지기 리라엘", "숲지기", "guard", E("elf_ranger", "braid", "blond"), "syl_lodge", "curious",
     [{"from": 6, "to": 21, "at": "patrol"}, {"from": 21, "to": 6, "at": "syl_fire"}], ["쉿. 사슴이 놀라요.", "아, 인간! 진짜 인간이네. 안녕?"],
     ["흰 사슴 발자국은 달빛 아래서만 보여요.", "인간 성벽은 어떻게 생겼어요? 돌로 된 숲 같아요?"],
     guard=True, patrol=["syl_glade", "syl_inn_front", "syl_range", "syl_hall_front", "syl_glade"], likes=["apple", "herb", "flower"], wealth=30, desire="흰 사슴 무리를 다시 백 마리로"),
 "syl_ithil": npc("사제 이실", "달샘 성소 사제", "syl_priest", E("elf_robe", "bob", "silver"), "syl_shrine", "gentle",
     [{"from": 5, "to": 22, "at": "syl_altar_desk"}, {"from": 22, "to": 5, "at": "home"}], ["달이 당신을 비추길.", "샘물이 맑네요. 좋은 날이에요."],
     ["달샘은 기억하는 물이에요. 마신 사람의 꿈을 조금씩 담아 두죠.", "인간의 나무 신과 우리의 달은 사이가 나쁘지 않아요. 서로 모를 뿐이죠."],
     likes=["moonpetal", "flower", "herb"], wealth=40, desire="샘에 비친 달이 흐려지지 않는 것"),
 "syl_galen": npc("갈렌", "이끼 등불 객사 주인", "merchant", E("tunic_green", "short", "brown"), "syl_inn", "jovial",
     [{"from": 0, "to": 24, "at": "syl_inn_counter"}], ["어서 와요. 신발은 문 앞에.", "인간 손님은 오랜만이네! 꿀술 한잔?"],
     ["객사는 숲의 귀예요. 소문은 다 여기로 흘러와요.", "이끼 등불은 기름이 안 들어요. 대신 말을 걸어 줘야 해요. 진짜로요."], likes=["mead", "spice"], wealth=160, desire="객사에 인간 노래 한 곡을 배워 두는 것"),
 "syl_oren": npc("오렌", "활장이", "merchant", E("hunter", "spiky", "brown"), "syl_house_1", "gruff",
     S("syl_market"), ["활 볼 거요?", "만지지 마시오. 줄이 섰소."],
     ["주목나무는 천천히 자라야 좋은 활이 되지. 너희 성급한 인간들처럼은 안 돼.", "덫 놓는 놈들은 활도 못 쏘는 겁쟁이요."], likes=["plank", "spider_silk"], wealth=200, desire="백 걸음 밖 달을 맞히는 활"),
 "syl_nimue": npc("니무에", "약초꾼", "merchant", E("elf_gown", "braid", "purple"), "syl_house_0", "kind",
     [{"from": 7, "to": 13, "at": "syl_herb_counter"}, {"from": 13, "to": 18, "at": "syl_grove"}, {"from": 18, "to": 21, "at": "syl_herb_counter"}, {"from": 21, "to": 7, "at": "home"}],
     ["어머, 다쳤어요? 아니면 그냥 놀러 왔어요?", "안녕하세요. 손에서 약초 냄새 나죠? 미안해요."],
     ["달잎은 보름 밤에 따야 약이 돼요. 그 전엔 그냥 풀이에요.", "인간 약사들은 약초를 말려서 가루로 만든다면서요? 불쌍한 약초."],
     likes=["herb", "moonpetal", "glowcap", "flower"], wealth=110, desire="숲 밖 사람들도 달잎 연고를 쓰게 되는 것", romance=True,
     schedule_away=[{"from": 7, "to": 19, "at": "market"}, {"from": 19, "to": 7, "at": "home"}]),
 "syl_faelan": npc("파엘란", "노래꾼", "syl_singer", E("bard", "long", "blond"), "syl_house_2", "dreamy",
     [{"from": 9, "to": 14, "at": "syl_well"}, {"from": 14, "to": 18, "at": "syl_grove"}, {"from": 18, "to": 23, "at": "syl_inn_floor"}, {"from": 23, "to": 9, "at": "home"}],
     ["오, 새 얼굴! 노래가 하나 생기겠는데.", "안녕. 오늘 숲이 무슨 음으로 우는지 들었어?"],
     ["숲의 노래는 삼백 년짜리야. 난 아직 첫 소절이고.", "인간 노래는 짧아서 좋아. 끝을 들을 수 있잖아."],
     likes=["book_elf_songs", "mead", "flower"], dislikes=["coin_pouch"], wealth=50, desire="인간과 숲 사람이 같이 부를 노래 한 곡", romance=True,
     schedule_away=[{"from": 9, "to": 19, "at": "plaza"}, {"from": 19, "to": 9, "at": "home"}]),
 "syl_brannoc": npc("브란녹", "아우렐리아 모피 상인", "syl_trader", {"body": "human", "outfit": "merchant_coat", "hair": "beard", "hair_color": "red", "hat": "wide_hat"}, "syl_inn", "shrewd",
     [{"from": 8, "to": 18, "at": "syl_market2"}, {"from": 18, "to": 23, "at": "syl_inn_table"}, {"from": 23, "to": 8, "at": "home"}], ["거래하러 왔소? 동족끼리 반갑구려.", "숲 사람들은 흥정을 몰라. 당신은 알 것 같은데."],
     ["수도 귀족들이 흰 모피에 미쳐 있소. 한 장에 금화 오십.", "덫이요? 나는 덫 같은 거 안 놓소. 사기만 하지."], race="human", faction="au_citizens", likes=["coin_pouch", "gem"], dislikes=[], wealth=600,
     desire="흰 사슴 가죽 열 장을 싣고 수도로 가는 것"),
})
save('npcs', npcs)

shops = load('shops')
shops.update({
 "syl_galen": {"name": "이끼 등불 객사", "buy_markup": 1.1, "sell_markdown": 0.4, "stock": ["elven_bread", "stew", "mead", "apple", "waterskin"], "buys": ["food", "material"], "room": 5},
 "syl_oren": {"name": "오렌의 활방", "buy_markup": 1.2, "sell_markdown": 0.5, "stock": ["elf_blade", "dagger", "armor_hunter", "cloth_elf_ranger", "spider_silk", "plank"], "buys": ["material", "weapon"], "buys_ids": ["spider_silk", "pelt_wolf", "plank"]},
 "syl_nimue": {"name": "니무에의 약초방", "buy_markup": 1.1, "sell_markdown": 0.6, "stock": ["elf_tonic", "potion_hp", "potion_mp", "bandage", "herb", "moonpetal"], "buys": ["potion", "material"], "buys_ids": ["herb", "glowcap", "moonpetal", "frostmoss"]},
})
save('shops', shops)

faces = load('portraits')
faces.update({
 "syl_elowen": {"sex": "f", "eyes": "f_gentle", "eye_color": "violet"}, "syl_thalion": {"sex": "m", "eyes": "m_sharp", "eye_color": "gray"},
 "syl_aerin": {"sex": "f", "eyes": "f_sharp", "eye_color": "green"}, "syl_lirael": {"sex": "f", "eyes": "f_soft", "eye_color": "green"},
 "syl_ithil": {"sex": "f", "eyes": "f_gentle", "eye_color": "blue"}, "syl_galen": {"sex": "m", "eyes": "m_soft", "eye_color": "amber"},
 "syl_oren": {"sex": "m", "eyes": "m_sharp", "eye_color": "brown"}, "syl_nimue": {"sex": "f", "eyes": "f_soft", "eye_color": "green"},
 "syl_faelan": {"sex": "m", "eyes": "m_soft", "eye_color": "violet"}, "syl_brannoc": {"sex": "m", "eyes": "m_sharp", "eye_color": "brown"},
})
save('portraits', faces)

bal = load('balance')
bal.setdefault('zones', {}).update({"syl_glade": {"name": "실바렌 · 은잎골"}, "syl_deepwood": {"name": "실바렌 · 깊은 숲"}})
bal.setdefault('factions', {}).update({"syl_folk": "은잎골 숲 사람들", "syl_elders": "은잎 장로회"})
save('balance', bal)

rom = load('romance')
rom['dates'].update({
 "syl_walk": {"region": "sylvaren", "name": "거목 사이 숲길 산책", "at": "syl_grove", "cost": 0, "minutes": 90, "aff": 4, "hours": [6, 21]},
 "syl_dinner": {"region": "sylvaren", "name": "이끼 등불 객사에서 저녁 식사", "at": "syl_inn", "cost": 12, "minutes": 120, "aff": 7, "hours": [17, 23], "food": 20},
 "syl_stars": {"region": "sylvaren", "name": "달샘가에서 달 보기", "at": "syl_well", "cost": 0, "minutes": 90, "aff": 6, "night": True},
})
rom['npcs'].update({
 "syl_nimue": {"loves": ["nature", "home"], "hates": ["money"], "faction": "syl_folk",
   "confess_yes": "\"약초는 따는 때가 있어요. 지금이 그때인 것 같아요. ...네.\"", "proposal_yes": "\"인간의 삶은 짧다고들 하죠. 그럼 하루도 낭비하지 말아요. 좋아요.\""},
 "syl_faelan": {"loves": ["magic", "adventure"], "hates": ["money"], "faction": "syl_folk",
   "confess_yes": "\"삼백 년짜리 노래 한가운데 네 이름을 넣을게. 첫 소절부터 다시 써야겠다.\"", "proposal_yes": "\"인간 노래는 짧아서 좋다고 했지? 취소. 너랑 부를 노래는 끝나지 않았으면 해.\""},
})
save('romance', rom)

dlg = load('dialog')
dlg["rumors_sylvaren"] = ["깊은 숲에서 흰 사슴이 덫에 걸린 채 발견됐대.", "탈리온 장로는 인간을 숲에 들이지 말자고 했었지.", "엘로웬 장로는 룬하임 성벽이 세워지던 날을 기억한대.",
  "달샘 물을 마시면 잊었던 꿈이 돌아온대.", "객사의 인간 상인은 왜 사슴 가죽 얘기만 할까?", "숲 북쪽 끝, 인간들이 세계수라 부르는 나무는 우리 거목의 손녀뻘이래.",
  "보름 밤에는 달잎을 따러 다들 깊은 숲에 들어가.", "숲지기가 열둘뿐이라 서쪽 끝은 아무도 안 지킨대.", "파엘란이 인간 노래를 배우겠다고 객사에 죽치고 있어.", "아우렐리아 들판 쪽에서 나무꾼들이 숲 가장자리를 베고 있대."]
save('dialog', dlg)
print('sylvaren content: 5 interiors, 10 people, 3 shops, 4 road legs')

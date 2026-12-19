"""Aurelium content: the capital — region, the imperial road from Verna Ford, rooms (senate, temple, tavern, baths,
forge, watch house, the empty palace, the three villas, the arena), people, shops, faces, date spots, rumours.
Idempotent. Run after add_sylvaren.py (and before add_goods / add_homes / add_story).

Run:  python3 tools/data/add_aurelium.py
"""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n + '.json')))
def save(n, o, indent=1): json.dump(o, open(os.path.join(D, n + '.json'), 'w'), ensure_ascii=False, indent=indent)

reg = load('regions')
reg['regions']['aurelium'] = {"name": "아우렐리움", "kingdom": "aurelia", "world": "world_aurelium", "tone": [1.02, 0.98, 0.92], "arrive": "border_west", "music": "music_town",
                              "blurb": "영원의 도시. 제국의 수도, 비어 있는 옥좌, 원형 경기장과 공중목욕탕."}
def road(frm, to, arrive, hours, cfee, chours, name, dest, pitch):
    return {"kind": "road", "from": frm, "to": to, "arrive": arrive, "fee": 0, "hours": hours, "coach_fee": cfee, "coach_hours": chours, "ship": name, "dest": dest, "pitch": pitch}
reg['routes'].update({
 "aurelia_aurelium_road": road("aurelia", "aurelium", "border_west", 26, 15, 10, "제국 동쪽 가도", "영원의 도시 아우렐리움",
    "다리 건너 동쪽으로 곧게 뻗은 제국 가도. 이정표마다 '아우렐리움까지 몇 리'가 새겨져 있다. 하루를 걸으면 수도의 성벽이 보인다고 한다.\n표석 옆에 역마차 정류 말뚝이 박혀 있다."),
 "aurelium_aurelia_road": road("aurelium", "aurelia", "border_east", 26, 15, 10, "제국 서쪽 가도", "아우렐리아 베르나 나루",
    "서문 밖 첫 이정표. 수도의 소음이 등 뒤로 멀어진다. 길은 밀밭을 지나 큰 강의 다리까지 곧게 이어진다.\n표석 옆에 역마차 정류 말뚝이 박혀 있다."),
})
# v0.25 the imperial post: coaches straight to the capital from every country, and back
reg['routes'].update({
 "runheim_aurelium_road": road("runheim", "aurelium", "border_coach", 66, 34, 26, "제국 역마차 — 수도 직행", "영원의 도시 아우렐리움",
    "제국 우편 역마차의 정류 말뚝. 마부가 외친다. \"아우렐리움 직행! 베르나 나루에서 말만 갈고 곧장 수도로 가오. 하루 하고 반나절!\""),
 "aurelium_runheim_road": road("aurelium", "runheim", "border_west_road", 66, 34, 26, "제국 역마차 — 북방행", "룬하임 서쪽 숲길",
    "서문 역마차 정류장. 북방행 마차는 털가죽을 두른 마부가 몬다. \"룬하임 국경까지, 하루 하고 반나절.\""),
 "vespera_aurelium_road": road("vespera", "aurelium", "border_coach", 60, 30, 24, "제국 역마차 — 수도 직행", "영원의 도시 아우렐리움",
    "올리브 언덕을 넘어 들판을 가로지르는 제국 우편 마차. \"아우렐리움 직행이오, 하루면 성벽이 보이오!\""),
 "aurelium_vespera_road": road("aurelium", "vespera", "border_north_road", 60, 30, 24, "제국 역마차 — 내해행", "베스페라 사이프러스 언덕",
    "서문 역마차 정류장. 내해행 마차 지붕에 소금 궤짝이 묶여 있다. \"베스페라까지 하루요.\""),
 "sylvaren_aurelium_road": road("sylvaren", "aurelium", "border_coach", 56, 28, 22, "제국 역마차 — 수도 직행", "영원의 도시 아우렐리움",
    "숲 가장자리에서 기다리는 제국 우편 마차. 숲 사람들은 타지 않는다. \"수도 직행, 하루 남짓!\""),
 "aurelium_sylvaren_road": road("aurelium", "sylvaren", "border_southeast", 56, 28, 22, "제국 역마차 — 서쪽 숲행", "실바렌 은잎골",
    "서문 역마차 정류장. 숲으로 가는 마차는 드물다. \"은잎골 어귀까지, 하루 남짓.\""),
})
save('regions', reg, 1)

it = load('interiors')
R = "aurelium"
def room(w, h, props, anchors, use=(), floor=(4, 0), wall=4, light=(1.0, 0.92, 0.8), seated=None):
    d = {"region": R, "w": w, "h": h, "floor": list(floor), "floor_alt": list(floor), "wall": wall, "light": list(light), "props": props, "anchors": anchors, "use": list(use)}
    if seated: d["seated"] = seated
    return d
it.update({
 "au_c_curia": room(18, 12, [["podium", 8, 2], ["tapestry", 4, 0], ["tapestry", 12, 0], ["wall_banner", 7, 0], ["wall_banner", 10, 0], ["torch", 2, 0], ["torch", 15, 0],
                    ["pew", 1, 5], ["pew", 3, 5], ["pew", 13, 5], ["pew", 15, 5], ["pew", 1, 8], ["pew", 3, 8], ["pew", 13, 8], ["pew", 15, 8], ["rug_red", 8, 6], ["rug_red", 8, 9]],
                   {"au_c_seat_varro": [4, 4], "au_c_seat_selene": [13, 4], "au_c_seat_cask": [9, 7], "au_c_curia_floor": [9, 10]},
                   seated=[[1, 5, "noble", 2, "always"], [15, 5, "noble", 2, "always"], [1, 8, "noble", 2, "always"], [15, 8, "noble", 3, "always"]]),
 "au_c_temple": room(14, 11, [["altar", 5, 1], ["bench", 1, 6], ["bench", 9, 6], ["bench", 1, 8], ["bench", 9, 8], ["torch", 2, 0], ["torch", 11, 0], ["bed_plain", 12, 3], ["rug_red", 5, 5],
                     ["brazier", 3, 2], ["brazier", 9, 2]], {"au_c_altar_desk": [8, 3], "temple_rest": [12, 5]}, [{"kind": "pray", "x": 6, "y": 4}], floor=(2, 0), wall=2, light=(1.0, 0.86, 0.6)),
 "au_c_popina": room(16, 10, [["counter", 2, 3], ["fireplace", 9, 0], ["barrel", 0, 2], ["barrel", 0, 3], ["amphora", 1, 0], ["torch", 5, 0], ["torch", 13, 0], ["rug_red", 8, 6],
                     ["table", 6, 6], ["chair", 5, 6], ["chair", 8, 6], ["table", 11, 6], ["chair", 10, 6], ["chair", 13, 6], ["table", 6, 8], ["chair", 5, 8], ["chair", 8, 8], ["bed", 14, 7], ["bed_plain", 12, 7]],
                    {"au_c_popina_counter": [3, 2], "au_c_popina_floor": [9, 5], "au_c_popina_table": [12, 5]},
                    [{"kind": "bed", "x": 14, "y": 8, "fee": 9, "owner": "au_c_fortuna"}, {"kind": "bed", "x": 12, "y": 8, "fee": 9, "owner": "au_c_fortuna"}, {"kind": "cook", "x": 10, "y": 2}],
                    floor=(5, 0), wall=0, light=(1.0, 0.84, 0.62), seated=[[5, 6, "patron", 2, "evening"], [8, 6, "patron", 3, "always"], [10, 6, "patron", 2, "evening"], [13, 6, "patron", 2, "always"]]),
 "au_c_thermae": room(16, 11, [["rug_blue", 4, 4], ["rug_blue", 9, 4], ["rug_blue", 4, 7], ["rug_blue", 9, 7], ["bench", 1, 2], ["bench", 13, 2], ["au_column", 3, 0], ["au_column", 12, 0],
                      ["plant_pot", 0, 9], ["plant_pot", 15, 9], ["brazier", 7, 1]], {"au_c_bath_desk": [2, 8], "au_c_bath_floor": [8, 9]},
                     [{"kind": "bath", "x": 7, "y": 5, "label": "온탕에 몸을 담근다"}], floor=(4, 0), wall=1, light=(0.95, 0.98, 1.0), seated=[[1, 2, "noble", 2, "always"], [13, 2, "commoner", 2, "always"]]),
 "au_c_forge": room(12, 8, [["anvil", 5, 3], ["fire_pit", 8, 1], ["counter", 1, 3], ["shield_rack", 10, 0], ["gladius_rack", 0, 0], ["barrel", 11, 5], ["crate", 10, 6]],
                    {"au_c_smith_counter": [2, 2]}, floor=(4, 0), wall=1, light=(1.0, 0.8, 0.6)),
 "au_c_vigiles": room(10, 7, [["desk", 0, 2], ["bed_plain", 8, 2], ["torch", 3, 0], ["shield_rack", 5, 0], ["chest", 0, 5]], {"au_c_watch_desk": [1, 4], "jail_cell": [8, 5]}, floor=(4, 0), wall=1, light=(0.86, 0.86, 0.9)),
 "au_c_palace": room(20, 13, [["throne", 9, 1], ["tapestry", 4, 0], ["tapestry", 14, 0], ["wall_banner", 7, 0], ["wall_banner", 12, 0], ["torch", 2, 0], ["torch", 17, 0], ["rug_red", 9, 4], ["rug_red", 9, 7],
                     ["rug_red", 9, 10], ["au_column", 4, 4], ["au_column", 15, 4], ["au_column", 4, 9], ["au_column", 15, 9]], {"au_c_throne_floor": [10, 4], "au_c_palace_hall": [10, 10]}, light=(0.8, 0.78, 0.86)),
 "au_c_villa_varro": room(12, 8, [["bed", 10, 4], ["long_table", 3, 3], ["chair", 2, 3], ["chair", 7, 3], ["shield_rack", 0, 0], ["wall_banner", 5, 0], ["torch", 9, 0], ["rug_red", 4, 5], ["chest", 0, 6]],
                         {"au_c_varro_home": [5, 5], "au_c_varro_bed": [10, 3]}, [{"kind": "steal", "x": 0, "y": 6, "owner": "au_c_varro", "loot": [["coin_pouch", 2], ["imperial_seal", 1]], "label": "궤짝"}], floor=(4, 0), wall=4),
 "au_c_villa_selene": room(12, 8, [["bed_blue", 10, 4], ["altar", 4, 0], ["bookshelf", 0, 0], ["chair", 3, 3], ["torch", 9, 0], ["rug_blue", 4, 5], ["chest", 0, 6], ["plant_pot", 11, 7]],
                          {"au_c_selene_home": [5, 5], "au_c_selene_bed": [10, 3]}, [{"kind": "steal", "x": 0, "y": 6, "owner": "au_c_selene", "loot": [["gem", 1], ["candle_scented", 2]], "label": "궤짝"}], floor=(4, 0), wall=4),
 "au_c_villa_cask": room(12, 8, [["bed", 10, 4], ["desk", 3, 2], ["bookshelf", 0, 0], ["globe", 7, 1], ["torch", 9, 0], ["rug_purple", 4, 5], ["chest", 0, 6], ["chest", 1, 6]],
                        {"au_c_cask_home": [5, 5], "au_c_cask_bed": [10, 3]}, [{"kind": "steal", "x": 0, "y": 6, "owner": "au_c_cask", "loot": [["coin_pouch", 4], ["gem", 1]], "label": "금고"}], floor=(4, 0), wall=4),
 "au_c_arena": room(24, 16, [["banner_pole", 2, 1], ["banner_pole", 21, 1], ["gladius_rack", 1, 13], ["gladius_rack", 21, 13], ["brazier", 6, 1], ["brazier", 17, 1], ["brazier", 6, 14], ["brazier", 17, 14]],
                   {"arena_gate": [12, 14], "arena_center": [12, 7], "au_c_lanista_spot": [3, 13], "arena_a": [8, 5], "arena_b": [16, 5], "arena_c": [12, 4], "arena_d": [9, 9], "arena_e": [15, 9]},
                   floor=(3, 0), wall=1, light=(1.0, 0.9, 0.74)),
})
save('interiors', it)

def npc(name, job, role, look, home, pers, sched, greet, lines, **kw):
    d = {"name": name, "race": kw.pop("race", "human"), "job": job, "role": role, "faction": kw.pop("faction", "au_citizens"), "region": R,
         "look": look, "home": home, "personality": pers, "likes": kw.pop("likes", ["bread"]), "dislikes": kw.pop("dislikes", []),
         "wealth": kw.pop("wealth", 120), "schedule": sched, "desire": kw.pop("desire", ""), "values": "", "greet": greet, "lines": lines}
    d.update(kw); return d
S = lambda a, f=8, t=20, h="home": [{"from": f, "to": t, "at": a}, {"from": t, "to": f, "at": h}]
npcs = load('npcs')
npcs.update({
 "au_c_varro": npc("마르쿠스 바로", "원로원 의원 · 바로 가문 수장", "au_c_house", {"body": "human", "outfit": "guard", "hair": "short", "hair_color": "gray"}, "au_c_villa_varro", "stern",
     [{"from": 9, "to": 15, "at": "au_c_seat_varro"}, {"from": 15, "to": 9, "at": "au_c_varro_home"}], ["말은 짧게.", "칼을 찬 손님은 반갑지. 쓸모가 있으니까."],
     ["옥좌는 칼이 지킨다. 기도도 장부도 아니고.", "동쪽 산 너머가 시끄럽다. 군단이 있어야 할 때다."], faction="au_varro", likes=["sword_steel", "wine_red"], wealth=4000, desire="군단의 손으로 옥좌를 세우는 것"),
 "au_c_selene": npc("옥타비아 셀레네", "원로원 의원 · 셀레네 가문 수장", "au_c_house", {"body": "human", "outfit": "dress_gold", "hair": "bun", "hair_color": "black", "hat": "silver_circlet"}, "au_c_villa_selene", "devout",
     [{"from": 9, "to": 15, "at": "au_c_seat_selene"}, {"from": 15, "to": 9, "at": "au_c_selene_home"}], ["해가 그대 위에.", "...이마에 룬이 없군요."],
     ["이름의 의식이 무너지면 질서도 무너져요.", "태양 신전이 다시 서면, 혜성도 물러갈 거예요."], faction="au_selene", likes=["candle_scented", "bouquet"], dislikes=["wasp_nest"], wealth=3500, desire="태양 신전 아래 하나 된 제국"),
 "au_c_cask": npc("루키아 카스크", "원로원 의원 · 카스크 가문 수장", "au_c_house", {"body": "human", "outfit": "noble_gown", "hair": "long", "hair_color": "red"}, "au_c_villa_cask", "shrewd",
     [{"from": 9, "to": 15, "at": "au_c_seat_cask"}, {"from": 15, "to": 9, "at": "au_c_cask_home"}], ["시간은 금화예요. 짧게.", "어머, 무명인. 계약서에 이름 대신 뭘 쓰려나요?"],
     ["황제가 없어도 빵값은 매일 정해져요.", "두 가문 다 나한테 빚이 있죠. 그게 이 도시의 진짜 옥좌예요."], faction="au_cask", likes=["gem", "coin_pouch", "music_box"], wealth=6000, desire="옥좌보다 무거운 장부"),
 "au_c_crassus": npc("크라수스", "경기장 조련사", "au_c_lanista", {"body": "human2", "outfit": "black_coat", "hair": "bald_beard", "hair_color": "black"}, "au_c_arena", "shrewd",
     [{"from": 8, "to": 22, "at": "au_c_lanista_spot"}, {"from": 22, "to": 8, "at": "au_c_popina_table"}], ["싸우러 왔나, 구경하러 왔나?", "관중은 피를 원하지. 당신 피든 짐승 피든."],
     ["무명인 검투사는 인기가 좋아. 죽어도 아무도 안 우니까.", "바로 가문이 짐승을 대 주지. 요즘 짐승들 눈빛이 이상해."], faction="au_varro", likes=["coin_pouch", "wine_red"], wealth=900),
 "au_c_tigris": npc("티그리스", "경기장 챔피언", "au_c_gladiator", {"body": "human2", "outfit": "shieldmaiden", "hair": "ponytail", "hair_color": "black"}, "au_c_ins_t0", "proud",
     [{"from": 8, "to": 16, "at": "au_c_arena_front"}, {"from": 16, "to": 21, "at": "au_c_popina_floor"}, {"from": 21, "to": 8, "at": "home"}], ["뭘 봐. 사인이라도 해 줘?", "아, 경기장 신참이구나."],
     ["관중이 내 이름을 부를 때만 내가 누군지 알아.", "나도 무명인이었어. 경기장이 이름을 줬지 — 티그리스, 호랑이."], likes=["meat_cooked", "ham", "wine_red"], dislikes=["poem_book"], wealth=300,
     desire="경기장 밖에서 이름이 불리는 날", romance=True, schedule_away=[{"from": 8, "to": 19, "at": "plaza"}, {"from": 19, "to": 8, "at": "home"}]),
 "au_c_septimus": npc("셉티무스", "대욕장 주인", "au_c_bath", {"body": "human", "outfit": "noble", "hair": "curly", "hair_color": "white"}, "au_c_thermae", "jovial",
     [{"from": 6, "to": 22, "at": "au_c_bath_desk"}, {"from": 22, "to": 6, "at": "home"}], ["어서 오시오! 길 먼지부터 씻읍시다.", "냄새를 보니 먼 길을 왔구먼."],
     ["원로원 결정의 절반은 여기 온탕에서 나오지.", "땀과 함께 근심도 빠진다오. 근심은 따로 값을 받지만."], likes=["wine_red", "perfume"], wealth=800),
 "au_c_aurora": npc("대사제 아우로라", "태양 대신전 대사제", "au_c_priest", {"body": "human", "outfit": "robe_priest", "hair": "long", "hair_color": "blond", "hat": "gold_crown"}, "au_c_temple", "devout",
     [{"from": 5, "to": 21, "at": "au_c_altar_desk"}, {"from": 21, "to": 5, "at": "home"}], ["해가 그대를 비추길.", "길손이여, 이마를 보여 주겠소? ...그렇군."],
     ["룬이 스며들지 않는 아이가 하루에도 몇씩 태어나요. 신이 등을 돌린 건지, 하늘이 흐린 건지.", "혜성이 돌아오면, 이름도 다시 흐려질 거예요."], likes=["candle_scented", "bouquet"], wealth=400),
 "au_c_fortuna": npc("포르투나", "붉은 투구 주점 주인", "merchant", {"body": "human2", "outfit": "apron", "hair": "curly", "hair_color": "red"}, "au_c_popina", "jovial",
     [{"from": 0, "to": 24, "at": "au_c_popina_counter"}], ["앉아요! 오늘 생선 소스가 좋아요.", "검투사들은 외상 안 돼. 내일 죽을지 모르거든."], ["이 도시는 세 가문이 다스리고, 그 세 가문은 내 주점에서 술을 마셔.", "경기 있는 날엔 앉을 자리가 없어요."], wealth=500),
 "au_c_vulcan": npc("불카누스", "제국 대장장이", "au_c_smith", {"body": "dwarf", "outfit": "smith", "hair": "long_beard", "hair_color": "red"}, "au_c_forge", "gruff",
     S("au_c_smith_counter", 7, 19), ["칼 고칠 거요, 살 거요?", "드워프라고 쳐다보지 마시오. 망치는 종족을 안 가리오."],
     ["제국 강철은 이제 없소. 다 녹여서 동전을 만들었지.", "날이 무딘 칼은 주인을 먼저 벤다."], race="dwarf", likes=["iron_ore", "ale"], wealth=600),
 "au_c_severus": npc("야경대장 세베루스", "아우렐리움 야경대장", "au_c_captain", {"body": "human", "outfit": "chain", "hair": "short", "hair_color": "black"}, "au_c_vigiles", "dutiful",
     S("au_c_watch_desk", 7, 21), ["수도에서는 칼집에서 칼 빼지 마시오.", "볼일이 뭐요?"],
     ["불과 도둑과 폭동. 야경대가 막는 세 가지요.", "요즘 밤마다 동쪽 성문으로 수레가 들어오오. 바로 가문 인장이 찍힌."], faction="au_empire", likes=["bread", "ale"], wealth=150),
 "au_c_vigil": npc("야경대원 카토", "야경대원", "guard", {"body": "human2", "outfit": "guard", "hair": "short", "hair_color": "brown"}, "au_c_vigiles", "dutiful",
     [{"from": 6, "to": 22, "at": "patrol"}, {"from": 22, "to": 6, "at": "au_c_gate"}], ["통행에 문제 없소.", "광장에서 소란 피우지 마시오."], ["수도는 크고 야경대는 적소.", "경기장 날엔 소매치기가 두 배요."],
     faction="au_empire", guard=True, patrol=["au_forum", "au_c_via", "au_c_gate", "au_c_hill", "au_forum"], likes=["ale"], wealth=40),
 "au_c_epona": npc("에포나", "서문 마굿간지기", "stable", {"body": "human", "outfit": "hunter", "hair": "braid", "hair_color": "blond"}, "au_c_stable", "kind",
     S("au_c_stable_front", 6, 20), ["말 보러 왔어요?", "쉿, 방금 망아지가 잠들었어요."], ["말은 주인을 닮아요. 급한 사람 말은 급하고.", "빗질을 매일 해 주면 말이 먼저 알아요."], likes=["carrot", "apple"], wealth=200),
 "au_c_ptolema": npc("프톨레마", "별지기 · 천문 학자", "au_c_astro", {"body": "human", "outfit": "robe_mage", "hair": "long", "hair_color": "silver"}, "au_c_ins_n1", "curious",
     [{"from": 10, "to": 18, "at": "au_c_steps"}, {"from": 18, "to": 22, "at": "au_c_north"}, {"from": 22, "to": 10, "at": "home"}], ["아, 하늘 좀 봐요. 아니, 지금 말고 밤에.", "별 이야기 들으러 왔어요?"],
     ["혜성의 꼬리는 열두 밤마다 손가락 한 마디씩 길어져요.", "삼백 년 전 기록이 신전에 있대요. 대사제가 안 보여 주지만."], likes=["book_stars", "crystal", "telescope"], wealth=60,
     desire="혜성이 어디서 오는지 끝까지 계산하는 것", romance=True, schedule_away=[{"from": 10, "to": 19, "at": "plaza"}, {"from": 19, "to": 10, "at": "home"}]),
 "au_c_nova": npc("노바", "무명인", "au_c_nameless", {"body": "human", "outfit": "rags", "hair": "hood", "hair_color": "brown"}, "au_c_ins_t3", "weary",
     [{"from": 7, "to": 20, "at": "au_c_market2"}, {"from": 20, "to": 7, "at": "home"}], ["...동전 한 닢만.", "당신도... 이마가 비었군요."],
     ["셀레네 가문이 무명인을 성 밖으로 내보내자고 한대요.", "이름이 없으면 일도 못 해요. 길드가 안 받아 주니까."], likes=["bread", "porridge"], wealth=2),
 "au_c_marius": npc("마리우스", "비단·향료 상인", "merchant", {"body": "human", "outfit": "merchant_coat", "hair": "beard", "hair_color": "black", "hat": "beret"}, "au_c_ins_n3", "shrewd",
     S("au_c_market", 8, 19), ["비단, 향료, 유리! 동쪽 물건은 이제 없어요, 그래서 비싸요.", "구경은 공짜."], ["동쪽 관문이 닫히고 향료값이 세 배가 됐소.", "카스크 은행에 빚 안 진 상인은 이 도시에 없소."], likes=["gem", "spice"], wealth=1200),
})
save('npcs', npcs)

shops = load('shops')
shops.update({
 "au_c_fortuna": {"name": "붉은 투구 주점", "buy_markup": 1.15, "sell_markdown": 0.4, "stock": ["stew", "ham", "sausage", "bread", "wine_red", "spiced_wine", "cider", "olives", "waterskin"], "buys": ["food", "drink"], "room": 9},
 "au_c_vulcan": {"name": "제국 대장간", "buy_markup": 1.2, "sell_markdown": 0.5, "stock": ["sword_steel", "sword_iron", "dagger", "axe", "armor_chain", "armor_leather", "armor_gambeson", "shovel"], "buys": ["weapon", "armor", "material"]},
 "au_c_marius": {"name": "마리우스의 동방 물건", "buy_markup": 1.35, "sell_markdown": 0.55, "stock": ["perfume", "music_box", "locket", "comb_silver", "spice", "gem", "cloth_noble_gown", "cloth_doublet", "furn_tapestry", "furn_statue", "furn_globe"], "buys": ["valuable", "gift", "curio"]},
})
save('shops', shops)

faces = load('portraits')
faces.update({
 "au_c_varro": {"sex": "m", "eyes": "m_sharp", "eye_color": "gray"}, "au_c_selene": {"sex": "f", "eyes": "f_sharp", "eye_color": "violet"}, "au_c_cask": {"sex": "f", "eyes": "f_sharp", "eye_color": "green"},
 "au_c_crassus": {"sex": "m", "eyes": "m_sharp", "eye_color": "brown"}, "au_c_tigris": {"sex": "f", "eyes": "f_sharp", "eye_color": "amber"}, "au_c_septimus": {"sex": "m", "eyes": "m_soft", "eye_color": "brown"},
 "au_c_aurora": {"sex": "f", "eyes": "f_gentle", "eye_color": "amber"}, "au_c_fortuna": {"sex": "f", "eyes": "f_soft", "eye_color": "brown"}, "au_c_vulcan": {"sex": "m", "eyes": "m_sharp", "eye_color": "amber"},
 "au_c_severus": {"sex": "m", "eyes": "m_sharp", "eye_color": "gray"}, "au_c_vigil": {"sex": "m", "eyes": "m_soft", "eye_color": "brown"}, "au_c_epona": {"sex": "f", "eyes": "f_soft", "eye_color": "blue"},
 "au_c_ptolema": {"sex": "m", "eyes": "m_soft", "eye_color": "violet"}, "au_c_nova": {"sex": "f", "eyes": "f_gentle", "eye_color": "gray"}, "au_c_marius": {"sex": "m", "eyes": "m_sharp", "eye_color": "brown"},
})
save('portraits', faces)

bal = load('balance')
bal.setdefault('zones', {}).update({"au_c_city": {"name": "아우렐리움 · 영원의 도시"}, "au_c_fields": {"name": "아우렐리움 · 성 밖 들"}})
bal.setdefault('factions', {}).update({"au_varro": "바로 가문", "au_selene": "셀레네 가문", "au_cask": "카스크 가문"})
save('balance', bal)

rom = load('romance')
rom['dates'].update({
 "auc_walk": {"region": R, "name": "포럼 저녁 산책", "at": "au_forum", "cost": 0, "minutes": 90, "aff": 4, "hours": [6, 21]},
 "auc_dinner": {"region": R, "name": "붉은 투구 주점에서 저녁 식사", "at": "au_c_popina", "cost": 18, "minutes": 120, "aff": 7, "hours": [17, 23], "food": 20},
 "auc_baths": {"region": R, "name": "대욕장에서 함께 쉬기", "at": "au_c_baths_front", "cost": 10, "minutes": 120, "aff": 8, "hours": [10, 21]},
})
rom['npcs'].update({
 "au_c_tigris": {"loves": ["adventure", "ambition"], "hates": ["books"], "faction": "au_citizens",
   "confess_yes": "\"관중이 부르는 이름 말고... 네가 부르는 이름이 듣고 싶어. 응.\"", "proposal_yes": "\"경기장을 떠나도 된다는 거지? 같이라면. 좋아, 받을게.\""},
 "au_c_ptolema": {"loves": ["books", "magic"], "hates": ["money"], "faction": "au_citizens",
   "confess_yes": "\"계산에 없던 변수예요. ...좋은 쪽으로요.\"", "proposal_yes": "\"혜성이 돌아오기 전에 답을 정하고 싶었어요. 네. 당신이요.\""},
})
save('romance', rom)

dlg = load('dialog')
dlg["rumors_aurelium"] = ["바로 가문 수레가 밤마다 동쪽 성문으로 들어온대. 뭘 싣고?", "셀레네 의원이 무명인들을 성 밖으로 내보내자고 원로원에 안건을 올렸대.", "카스크 은행이 바로 가문 빚 독촉을 미뤄 줬다던데. 무슨 거래가 있었을까.",
  "경기장 짐승들 눈이 보랏빛이래. 변이체를 싸움에 쓰는 거야.", "빈 옥좌의 궁엔 밤마다 불이 하나 켜진대.", "프톨레마가 혜성 꼬리가 길어진다고 광장에서 떠들다 쫓겨났어.",
  "대욕장 온탕에선 원로원보다 많은 게 결정돼.", "동쪽 관문은 삼 년째 닫혀 있어. 카르둔에서 온 상인을 못 봤어.", "티그리스는 서른 번 싸워 서른 번 이겼대.", "태양 대신전 지하에 삼백 년 전 기록이 있대."]
save('dialog', dlg)

# Aurelia's Verna Ford gets an east stone toward the capital (the layout builder adds it; this documents the route)
print('aurelium content: %d interiors, %d people, 3 shops, 2 road legs' % (11, 15))

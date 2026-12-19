"""One-time data patch: fishing, cooking, goals, river incident, items for the riverside slice."""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n), encoding='utf-8'))
def save(n, o): json.dump(o, open(os.path.join(D, n), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

fishing = {
 "attempt_minutes": 15, "no_bait_chance": 0.55, "trouble_mul": 0.25,
 "bait": {"worm": "지렁이", "bread": "호밀빵", "meat": "날고기", "glowcap": "빛버섯"},
 "fish": {
  "minnow":     {"name": "은빛 피라미", "where": ["river", "pond"], "bait": ["", "worm", "bread"], "w": 10, "diff": 0.2, "size": [6, 11], "hours": [], "desc": "어디서나 잡힌다. 아이들이 처음 낚는 물고기."},
  "carp":       {"name": "붕어", "where": ["pond"], "bait": ["", "bread", "worm"], "w": 7, "diff": 0.35, "size": [14, 28], "hours": [7, 18], "desc": "연못의 낮 손님. 빵 부스러기를 좋아한다."},
  "trout":      {"name": "강송어", "where": ["river"], "bait": ["worm"], "w": 7, "diff": 0.45, "size": [22, 40], "hours": [5, 9, 16, 20], "desc": "새벽과 해질녘에 강에서 문다. 하랄드의 스튜 재료."},
  "catfish":    {"name": "진흙 메기", "where": ["pond"], "bait": ["meat", "worm"], "w": 6, "diff": 0.55, "size": [30, 60], "hours": [20, 5], "desc": "밤의 연못 바닥에 산다. 드워프들이 탕으로 즐긴다."},
  "rainbow":    {"name": "무지개 송어", "where": ["river"], "bait": ["worm"], "w": 5, "diff": 0.6, "size": [28, 50], "weather": ["rain"], "desc": "비 오는 날에만 얕은 여울로 올라온다."},
  "eel":        {"name": "달빛 장어", "where": ["river"], "bait": ["glowcap"], "w": 5, "diff": 0.7, "size": [50, 90], "hours": [21, 4], "research": "eel", "desc": "빛버섯 냄새를 따라온다. 몸에서 희미한 빛이 난다."},
  "smelt":      {"name": "얼음빙어", "where": ["river", "pond"], "bait": ["worm", "bread"], "w": 9, "diff": 0.3, "size": [8, 14], "season": [3], "desc": "겨울에만 떼로 몰려온다."},
  "blackscale": {"name": "검은비늘 잉어", "where": ["river"], "bait": ["", "worm", "bread", "meat", "glowcap"], "w": 8, "diff": 0.5, "size": [20, 45], "requires": "river_trouble", "research": "mutation", "desc": "비늘이 검게 썩어 있다. 강물이 이상해진 뒤로만 잡힌다."}
 }
}
save('fishing.json', fishing)

cooking = {
 "burnt_base": 0.35, "burnt_per_level": 0.012,
 "recipes": {
  "grilled_fish": {"name": "생선 구이", "need": {"#fish": 1}, "out": "dish_grilled_fish"},
  "fish_stew":    {"name": "생선 스튜", "need": {"#fish": 1, "turnip": 1}, "out": "dish_fish_stew"},
  "herb_trout":   {"name": "허브 송어구이", "need": {"fish_trout": 1, "herb": 1}, "out": "dish_herb_trout"},
  "catfish_soup": {"name": "메기 매운탕", "need": {"fish_catfish": 1, "turnip": 1}, "out": "dish_catfish_soup"},
  "fish_pie":     {"name": "생선 파이", "need": {"#fish": 1, "bread": 1}, "out": "dish_fish_pie"},
  "eel_skewer":   {"name": "달빛 장어꼬치", "need": {"fish_eel": 1}, "out": "dish_eel_skewer"},
  "turnip_soup":  {"name": "순무 수프", "need": {"turnip": 2}, "out": "dish_turnip_soup"},
  "hunter_skewer":{"name": "사냥꾼 꼬치", "need": {"meat": 1, "herb": 1}, "out": "dish_hunter_skewer"}
 }
}
save('cooking.json', cooking)

it = load('items.json')
fish_price = {"minnow": 3, "carp": 5, "trout": 9, "catfish": 11, "rainbow": 16, "eel": 22, "smelt": 8, "blackscale": 1}
for k, p in fish_price.items():
    it['fish_' + k] = {"name": fishing['fish'][k]['name'], "type": "food", "price": p, "weight": 0.5, "tags": ["fish"],
                       "use": {"food_h": 3, "hp": -2}, "desc": fishing['fish'][k]['desc'] + " (날로 먹으면 탈이 날 수 있다)"}
it['fish_blackscale']['use'] = {"food_h": 2, "hp": -8}
it['rod'] = {"name": "낡은 낚싯대", "type": "tool", "price": 10, "weight": 1.5, "desc": "물가에서 R. 미끼를 가지고 있으면 더 다양한 물고기가 문다."}
it['worm'] = {"name": "지렁이", "type": "bait", "price": 1, "weight": 0, "desc": "낚시 미끼. 송어·무지개 송어가 좋아한다."}
it['junk_boot'] = {"name": "낡은 장화", "type": "misc", "price": 0, "weight": 1, "desc": "누군가의 잃어버린 장화. 물이 줄줄 샌다."}
it['river_sample'] = {"name": "검은 강물 시료", "type": "misc", "price": 0, "weight": 0.3, "desc": "탁하고 미끈거린다. 학자라면 원인을 알아낼지도."}
it['purifier'] = {"name": "정화제", "type": "misc", "price": 0, "weight": 0.5, "desc": "에이나르 교수가 만든 약품. 강가의 검은 물에 부으면 된다."}
it['dish_burnt'] = {"name": "그을린 음식", "type": "food", "price": 1, "weight": 0.4, "use": {"food_h": 5}, "desc": "타긴 했지만 먹을 수는 있다."}
dishes = {"grilled_fish": ("생선 구이", 6, {"food_h": 10, "hp": 6}), "fish_stew": ("생선 스튜", 14, {"food_h": 20, "water_h": 4, "hp": 10}),
          "herb_trout": ("허브 송어구이", 18, {"food_h": 16, "hp": 22}), "catfish_soup": ("메기 매운탕", 20, {"food_h": 22, "water_h": 4, "hp": 16}),
          "fish_pie": ("생선 파이", 12, {"food_h": 18, "hp": 6}), "eel_skewer": ("달빛 장어꼬치", 26, {"food_h": 12, "hp": 8, "mp": 30}),
          "turnip_soup": ("순무 수프", 9, {"food_h": 12, "water_h": 6, "hp": 4}), "hunter_skewer": ("사냥꾼 꼬치", 12, {"food_h": 14, "hp": 12})}
for k, (nm, p, use) in dishes.items():
    it['dish_' + k] = {"name": nm, "type": "food", "price": p, "weight": 0.5, "use": use, "tags": ["dish"], "desc": "직접 만든 요리. 함께 나눠 먹으면 더 맛있다."}
save('items.json', it)

goals = {
 "paths": {
  "life":    {"name": "생활", "desc": "강가에서 낚시를 배우고, 먹고, 사람들과 어울린다.", "goals": ["g_rod", "g_fish1", "g_cook1"]},
  "explore": {"name": "탐구", "desc": "도서관과 대학에서 세상을 이해한다.", "goals": ["g_study", "g_lecture", "g_income"]},
  "venture": {"name": "모험", "desc": "길드 의뢰로 숲에 나가 몸으로 부딪친다.", "goals": ["g_board", "g_slime", "g_income"]}},
 "goals": {
  "g_rod":     {"name": "낚싯대 구하기", "hint": "강변의 어부 스텐에게 낚시를 배워 보자", "when": {"has": "rod"}, "next": ["g_fish1"]},
  "g_fish1":   {"name": "물고기 한 마리 낚기", "hint": "물가에서 R. 미끼가 있으면 더 잘 문다", "when": {"count": {"fish_caught": 1}}, "next": ["g_cook1", "g_fish5"]},
  "g_fish5":   {"name": "물고기 5종 기록하기", "hint": "장소·시간·날씨·미끼를 바꿔 보자 (Tab > 일지)", "when": {"count": {"fish_species": 5}}},
  "g_cook1":   {"name": "요리 하나 만들기", "hint": "모닥불이나 여관 화덕에서 요리", "when": {"count": {"dishes_cooked": 1}}, "next": ["g_meal1"]},
  "g_meal1":   {"name": "누군가와 함께 식사하기", "hint": "친해진 사람에게 '함께 먹자'", "when": {"count": {"meals_shared": 1}}},
  "g_income":  {"name": "처음으로 30G 벌기", "hint": "물고기·전리품 팔기, 품팔이, 의뢰", "when": {"count": {"gold_earned": 30}}},
  "g_study":   {"name": "도서관에서 자료 열람하기", "hint": "공공 도서관(북쪽 거리)의 책상에서 E", "when": {"count": {"study_sessions": 1}}, "next": ["g_lecture"]},
  "g_lecture": {"name": "대학 강의 들어 보기", "hint": "룬하임 대학 강의실에서 E (낮)", "when": {"count": {"lectures": 1}}},
  "g_board":   {"name": "길드 의뢰 하나 완료하기", "hint": "헌터 길드 앞 게시판에서 의뢰를 받자", "when": {"count": {"contracts_done": 1}}},
  "g_slime":   {"name": "슬라임 3마리 처치", "hint": "농장 근처 들판", "when": {"count": {"kills_slime": 3}}},
  "g_river":   {"name": "강의 이상 해결에 관여하기", "hint": "스텐·하랄드·에이나르에게 물어보자", "when": {"fact": "river_clean"}}
 }
}
save('goals.json', goals)

n = load('npcs.json')
n['sten'].update({"role": "fisher", "home": "house9", "desire": "강이 예전처럼 살아나는 것", "values": "정직, 인내",
  "friends": ["harald", "ylva"], "rivals": ["liv"], "activity": "새벽 낚시", "hates_acts": ["waste", "lie"],
  "patrol": ["riverside", "door_house9", "riverside", "market", "door_inn"]})
n['harald'].update({"friends": ["sten", "torbjorn"], "rivals": [], "values": "손님 대접, 평화", "activity": "요리", "hates_acts": ["brawl"]})
for k, fr in {"einar": ["astrid"], "astrid": ["einar"], "torbjorn": ["harald", "sigrid"], "sigrid": ["torbjorn"], "ylva": ["sten"], "liv": [], "brun": ["gunnar"], "gunnar": ["brun"]}.items():
    n[k].setdefault("friends", fr)
save('npcs.json', n)

sh = load('shops.json')
print({k: v.get('buys') for k, v in sh.items()})

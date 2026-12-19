"""Aurelia content: Verna Ford — the region, the four road legs that meet there, its rooms, people, shops, faces,
date spots and rumours. Idempotent. Run AFTER add_vespera.py (which rewrites regions.json from scratch).
Everything carries region='aurelia' and ids prefixed au_.

Run:  python3 tools/data/add_aurelia.py
"""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n + '.json')))
def save(n, o, indent=1): json.dump(o, open(os.path.join(D, n + '.json'), 'w'), ensure_ascii=False, indent=indent)

# ---------------------------------------------------------------- region, kingdom, roads
reg = load('regions')
reg['regions']['aurelia'] = {"name": "아우렐리아", "kingdom": "aurelia", "world": "world_aurelia", "tone": [1.04, 1.0, 0.92], "arrive": "border_north", "music": "music_town",
                             "blurb": "대륙의 한가운데. 넓은 밀밭과 큰 강, 옛 제국의 가도."}
reg['kingdoms']['aurelia'] = {"name": "아우렐리아", "guard": "가도 수비대", "court": ["au_citizens", "au_empire"], "priest": "태양 사당의 마르셀라", "temple": "태양 사당"}
def road(frm, to, arrive, hours, cfee, chours, name, dest, pitch):
    return {"kind": "road", "from": frm, "to": to, "arrive": arrive, "fee": 0, "hours": hours, "coach_fee": cfee, "coach_hours": chours, "ship": name, "dest": dest, "pitch": pitch}
STAKE = "\n표석 옆에 역마차 정류 말뚝이 박혀 있다."
reg['routes'].update({
 "runheim_aurelia_road": road("runheim", "aurelia", "border_north", 40, 18, 16, "남행 가도", "아우렐리아 베르나 나루",
    "이끼 낀 국경 표석. 길은 서쪽 숲을 벗어나 실바렌의 가장자리를 따라 남동쪽으로, 아우렐리아의 밀밭으로 내려간다." + STAKE),
 "aurelia_runheim_road": road("aurelia", "runheim", "border_west_road", 40, 18, 16, "북행 가도", "룬하임 서쪽 숲길",
    "제국의 이정표. 닳은 글씨로 '북쪽 변경까지 이틀'이라 새겨져 있다. 포플러가 끝나는 곳부터 숲 그늘이 시작된다." + STAKE),
 "aurelia_vespera_road": road("aurelia", "vespera", "border_north_road", 34, 16, 14, "남행 가도", "베스페라 사이프러스 언덕",
    "제국의 이정표. '내해까지 하루 반'. 길은 밀밭을 지나 올리브 언덕으로 내려간다." + STAKE),
 "vespera_aurelia_road": road("vespera", "aurelia", "border_south", 34, 16, 14, "북행 가도", "아우렐리아 베르나 나루",
    "사이프러스가 끝나는 곳의 국경 표석. 길은 올리브 언덕을 넘어 아우렐리아의 넓은 들로 올라간다." + STAKE),
})
for k in ("runheim_vespera_road", "vespera_runheim_road"): reg['routes'].pop(k, None)
save('regions', reg, 1)

# ---------------------------------------------------------------- interiors
it = load('interiors')
it.update({
 "au_inn": {"region": "aurelia", "w": 16, "h": 10, "floor": [5, 0], "floor_alt": [5, 0], "wall": 0, "light": [1.0, 0.86, 0.66],
   "props": [["counter", 2, 3], ["fireplace", 9, 0], ["barrel", 0, 2], ["barrel", 0, 3], ["torch", 5, 0], ["torch", 13, 0], ["rug_red", 8, 6],
             ["table", 6, 6], ["chair", 5, 6], ["chair", 8, 6], ["table", 11, 6], ["chair", 10, 6], ["chair", 13, 6], ["table", 6, 8], ["chair", 5, 8], ["chair", 8, 8],
             ["bed", 14, 7], ["bed_plain", 12, 7], ["plant_pot", 15, 4], ["shield_rack", 14, 0]],
   "seated": [[5, 6, "patron", 2, "evening"], [8, 6, "patron", 3, "always"], [10, 6, "patron", 2, "evening"], [8, 8, "patron", 2, "evening"]],
   "anchors": {"au_inn_counter": [3, 2], "au_inn_floor": [9, 5], "au_inn_table": [12, 5]},
   "use": [{"kind": "bed", "x": 14, "y": 8, "fee": 6, "owner": "au_livia"}, {"kind": "bed", "x": 12, "y": 8, "fee": 6, "owner": "au_livia"}, {"kind": "cook", "x": 10, "y": 2}]},
 "au_prefect": {"region": "aurelia", "w": 16, "h": 10, "floor": [4, 0], "floor_alt": [4, 0], "wall": 4, "light": [1.0, 0.94, 0.84],
   "props": [["desk", 7, 3], ["wall_banner", 5, 0], ["wall_banner", 10, 0], ["tapestry", 7, 0], ["bookshelf", 0, 0], ["bookshelf", 14, 0], ["scroll_rack", 2, 0], ["scroll_rack", 12, 0],
             ["desk", 1, 5], ["rug_red", 7, 6], ["bench", 3, 8], ["bench", 10, 8], ["torch", 4, 0], ["torch", 11, 0], ["chest", 14, 4], ["globe", 14, 7], ["plant_pot", 0, 8]],
   "anchors": {"au_prefect_desk": [8, 2], "au_scribe_desk": [1, 4], "au_prefect_floor": [8, 7]},
   "use": []},
 "au_chapel": {"region": "aurelia", "w": 12, "h": 10, "floor": [2, 0], "floor_alt": [2, 0], "wall": 2, "light": [1.0, 0.9, 0.7],
   "props": [["altar", 4, 1], ["bench", 1, 6], ["bench", 7, 6], ["bench", 1, 8], ["bench", 7, 8], ["torch", 2, 0], ["torch", 9, 0], ["bed_plain", 10, 3], ["rug_red", 4, 5],
             ["plant_pot", 0, 2], ["plant_pot", 8, 2]],
   "anchors": {"au_altar_desk": [7, 3], "temple_rest": [10, 5]},
   "use": [{"kind": "pray", "x": 5, "y": 3}]},
 "au_fort": {"region": "aurelia", "w": 10, "h": 7, "floor": [4, 0], "floor_alt": [4, 0], "wall": 1, "light": [0.86, 0.86, 0.9],
   "props": [["desk", 0, 2], ["bed_plain", 8, 2], ["torch", 3, 0], ["shield_rack", 5, 0], ["shield_rack", 6, 0], ["chest", 0, 5], ["barrel", 4, 2], ["target", 5, 5]],
   "anchors": {"au_fort_desk": [1, 4], "jail_cell": [8, 5]},
   "use": []},
 "au_granary": {"region": "aurelia", "w": 12, "h": 8, "floor": [5, 0], "floor_alt": [5, 0], "wall": 0, "light": [0.9, 0.84, 0.72],
   "props": [["counter", 4, 3], ["crate", 0, 0], ["crate", 1, 0], ["crate", 0, 1], ["barrel", 9, 0], ["barrel", 10, 0], ["barrel", 11, 0], ["barrel", 10, 1], ["crate", 10, 5], ["crate", 11, 5], ["crate", 11, 6],
             ["chest", 0, 5], ["torch", 5, 0], ["scroll_rack", 7, 0]],
   "anchors": {"au_granary_counter": [5, 2]},
   "use": []},
})
save('interiors', it)

# ---------------------------------------------------------------- people
def npc(name, job, role, look, home, pers, sched, greet, lines, **kw):
    d = {"name": name, "race": kw.pop("race", "human"), "job": job, "role": role, "faction": kw.pop("faction", "au_citizens"), "region": "aurelia",
         "look": look, "home": home, "personality": pers, "likes": kw.pop("likes", ["bread"]), "dislikes": kw.pop("dislikes", []),
         "wealth": kw.pop("wealth", 100), "schedule": sched, "desire": kw.pop("desire", ""), "values": "", "greet": greet, "lines": lines}
    d.update(kw); return d
S = lambda a, f=7, t=20: [{"from": f, "to": t, "at": a}, {"from": t, "to": f, "at": "home"}]
npcs = load('npcs')
npcs.update({
 "au_livia": npc("리비아", "황금 이삭 역참 주인", "merchant", {"body": "human", "outfit": "apron", "hair": "bun", "hair_color": "brown"}, "au_inn", "jovial",
     [{"from": 0, "to": 24, "at": "au_inn_counter"}], ["먼 길 오셨네. 발부터 씻어요.", "북쪽에서? 남쪽에서? 어느 쪽이든 여기서 하루는 쉬어야 해요."],
     ["역참은 길이 살아 있어야 살아요. 요새는 마차가 반으로 줄었어.", "제국이 뭘 남겼냐고요? 길이요. 그거 하나는 진짜 잘 깔았어요."], likes=["spice", "apple"], wealth=240, desire="역참 마구간이 다시 꽉 차는 것"),
 "au_cassius": npc("집정관 카시우스", "베르나 집정관", "au_prefect", {"body": "human", "outfit": "noble", "hair": "short", "hair_color": "black"}, "au_prefect", "proud",
     S("au_prefect_desk", 8, 19), ["용건은 서기를 통해 주시오.", "베르나에 온 것을 환영하오. 법은 지키시고."],
     ["제국은 무너진 게 아니오. 쉬고 있을 뿐이지.", "수도에서 명령이 오면 따르고, 안 오면 기다리는 것. 그게 변경의 집정관이오."], faction="au_empire", likes=["book_law", "mead"], wealth=900, desire="수도로 다시 불려 올라가는 것"),
 "au_lucius": npc("루키우스", "청사 서기", "au_scribe", {"body": "human2", "outfit": "gown_scholar", "hair": "short", "hair_color": "brown"}, "au_house_s0", "quiet",
     [{"from": 8, "to": 18, "at": "au_scribe_desk"}, {"from": 18, "to": 21, "at": "au_riverside"}, {"from": 21, "to": 8, "at": "home"}],
     ["아, 네. 무슨 문서가 필요하세요?", "안녕하세요. 잉크 조심하세요."],
     ["옛 칙령은 아직 다 유효해요. 아무도 안 읽을 뿐이죠.", "저녁엔 강둑에서 책을 읽어요. 물소리가 글자 사이를 메워 줘서."], faction="au_empire", likes=["book_method", "book_law", "apple"], dislikes=["ale"], wealth=70,
     desire="먼지 쌓인 칙령집을 한 권으로 정리해 내는 것", romance=True, schedule_away=[{"from": 8, "to": 19, "at": "riverside"}, {"from": 19, "to": 8, "at": "home"}]),
 "au_drusus": npc("드루수스", "곡물 창고지기", "au_granary", {"body": "human", "outfit": "merchant_coat", "hair": "bald_beard", "hair_color": "gray"}, "au_granary", "shrewd",
     S("au_granary_counter", 7, 19), ["곡물은 지금 안 팝니다.", "볼일이 뭐요?"],
     ["밀은 기다릴수록 값이 오르지. 사람은 그걸 못 기다리고.", "창고 열쇠는 하나요. 그리고 내 허리에 있소."], faction="au_empire", likes=["coin_pouch", "gem"], wealth=700, desire="봄이 오기 전에 값이 한 번 더 뛰는 것"),
 "au_marcella": npc("사제 마르셀라", "태양 사당 사제", "au_priest", {"body": "human", "outfit": "robe_priest", "hair": "long", "hair_color": "blond"}, "au_chapel", "devout",
     [{"from": 5, "to": 21, "at": "au_altar_desk"}, {"from": 21, "to": 5, "at": "home"}], ["해가 그대 위에.", "어서 오세요, 길손."],
     ["해는 황제에게도 걸인에게도 똑같이 떠요. 사당은 그걸 잊지 않으려고 있는 곳이에요.", "빵이 없는 기도는 짧아져요. 요즘 기도가 다 짧아요."], likes=["flower", "bread", "herb"], wealth=60, desire="사당 문 앞에 굶는 사람이 없는 것"),
 "au_titus": npc("백인대장 티투스", "가도 수비대장", "au_captain", {"body": "human2", "outfit": "chain", "hair": "short", "hair_color": "gray"}, "au_fort", "stern",
     S("au_fort_desk", 6, 21), ["용건.", "가도에서 문제를 일으켰나?"],
     ["가도 백 리에 병사 열둘. 제국이 남긴 숫자요.", "퇴역병이 광장에서 굶는 걸 보면, 현역이 무슨 생각을 하겠소."], faction="au_empire", likes=["ale", "meat_cooked"], wealth=130, desire="봉급이 제때 오는 것"),
 "au_rufus": npc("수비대원 루푸스", "가도 수비대원", "guard", {"body": "human", "outfit": "guard", "hair": "spiky", "hair_color": "red"}, "au_fort", "dutiful",
     [{"from": 6, "to": 22, "at": "patrol"}, {"from": 22, "to": 6, "at": "au_bridge_west"}], ["다리 위에서는 멈추지 마시오.", "별일 없소."],
     ["다리 통행세는 없어졌소. 걷을 사람이 없어서.", "밤엔 밭 쪽에 늑대가 내려오니 강 건너는 조심하시오."], faction="au_empire", guard=True,
     patrol=["au_plaza", "au_bridge_west", "au_granary_front", "au_inn_front", "au_plaza"], likes=["ale"], wealth=40),
 "au_felix": npc("펠릭스", "방앗간 주인", "au_miller", {"body": "human", "outfit": "tunic_ochre", "hair": "beard", "hair_color": "brown", "hat": "straw_hat"}, "au_house_n0", "gruff",
     [{"from": 6, "to": 18, "at": "au_mill"}, {"from": 18, "to": 21, "at": "au_inn_table"}, {"from": 21, "to": 6, "at": "home"}], ["바람이 좋군.", "밀 가져왔소? 아니면 구경이오?"],
     ["풍차는 바람이 돌리지만, 빻을 밀은 사람이 내놔야 하지.", "창고에 밀이 썩어 가는데 내 맷돌은 논다니. 말이 되오?"], likes=["ale", "wheat"], wealth=180, desire="맷돌이 하루도 쉬지 않는 가을"),
 "au_vera": npc("베라", "빵집 주인", "au_baker", {"body": "human2", "outfit": "apron", "hair": "braid", "hair_color": "red", "hat": "bandana"}, "au_house_s2", "kind",
     S("au_market", 6, 19), ["갓 구운 거 있어요! ...조금이지만.", "어서 와요. 오늘은 빵이 작아요, 미안해요."],
     ["밀가루 값이 석 달 새 두 배예요. 빵을 작게 굽는 수밖에 없죠.", "퇴역병 아저씨들한테는 외상으로 줘요. 받을 생각은 안 하고."], likes=["flower", "apple"], wealth=90, desire="빵을 예전 크기로 굽는 것"),
 "au_gaius": npc("가이우스", "퇴역병", "au_veteran", {"body": "human", "outfit": "gambeson", "hair": "bald_beard", "hair_color": "white"}, "au_house_s1", "weary",
     [{"from": 7, "to": 19, "at": "au_market2"}, {"from": 19, "to": 22, "at": "au_inn_floor"}, {"from": 22, "to": 7, "at": "home"}], ["...길손이군.", "앉으시오. 서 있으면 다리가 내 다리 같아서."],
     ["스무 해를 가도에서 보냈소. 제국은 연금 대신 빵을 약속했지.", "칼은 팔았고, 방패는 문짝이 됐소. 남은 건 약속 하나요."], likes=["bread", "ale", "meat_cooked"], wealth=8, desire="약속받은 빵을 받는 것"),
 "au_quintus": npc("퀸투스", "역마차 마부", "au_coachman", {"body": "human2", "outfit": "ranger_coat", "hair": "curly", "hair_color": "black", "hat": "wide_hat"}, "au_inn", "jovial",
     [{"from": 6, "to": 20, "at": "au_inn_front"}, {"from": 20, "to": 6, "at": "au_inn_table"}], ["어디까지 가시오? 북이오, 남이오?", "말들이 쉬는 중이오. 나도."],
     ["북쪽 길은 숲이 무섭고, 남쪽 길은 해가 무섭지.", "동쪽 수도 길? 다리 건너 사흘인데, 요즘은 통행증 없이는 관문에서 돌려보낸다오."], likes=["ale", "apple"], wealth=120, desire="새 바퀴 네 짝"),
 "au_julia": npc("율리아", "가도 측량사", "au_surveyor", {"body": "human", "outfit": "ranger_coat", "hair": "ponytail", "hair_color": "brown"}, "au_house_s3", "curious",
     [{"from": 7, "to": 12, "at": "au_bridge_west"}, {"from": 12, "to": 17, "at": "au_fields"}, {"from": 17, "to": 21, "at": "au_inn_table"}, {"from": 21, "to": 7, "at": "home"}],
     ["잠깐, 그 자리 밟지 마요. 방금 표시했거든.", "안녕! 여행자죠? 어느 길로 왔어요?"],
     ["이 다리는 이백 년 됐는데 한 치도 안 내려앉았어요. 누가 지었는지 이름도 안 남았고.", "무너진 수도교를 다시 이을 수 있어요. 돌은 다 저기 있어요. 없는 건 명령서뿐이죠."],
     faction="au_empire", likes=["book_method", "crystal", "apple"], dislikes=["coin_pouch"], wealth=110, desire="끊어진 수도교에 다시 물이 흐르는 것", romance=True,
     schedule_away=[{"from": 7, "to": 19, "at": "south_road"}, {"from": 19, "to": 7, "at": "home"}]),
})
save('npcs', npcs)

shops = load('shops')
shops.update({
 "au_livia": {"name": "황금 이삭 역참", "buy_markup": 1.1, "sell_markdown": 0.4, "stock": ["stew", "meat_cooked", "bread", "ale", "mead", "waterskin", "bandage"], "buys": ["food", "material"], "room": 6},
 "au_vera": {"name": "베라의 빵 좌판", "buy_markup": 1.25, "sell_markdown": 0.5, "stock": ["bread", "apple", "elven_bread", "spice", "waterskin"], "buys": ["food"], "buys_ids": ["wheat", "apple"]},
 "au_drusus": {"name": "베르나 곡물 창고", "buy_markup": 1.4, "sell_markdown": 0.6, "stock": ["wheat", "seed_wheat", "seed", "turnip", "nails", "plank", "cloth_tunic_ochre", "hat_straw"], "buys": ["material", "food"], "buys_ids": ["wheat", "turnip"]},
})
save('shops', shops)

faces = load('portraits')
faces.update({
 "au_livia": {"sex": "f", "eyes": "f_soft", "eye_color": "brown"}, "au_cassius": {"sex": "m", "eyes": "m_sharp", "eye_color": "gray"},
 "au_lucius": {"sex": "m", "eyes": "m_soft", "eye_color": "blue"}, "au_drusus": {"sex": "m", "eyes": "m_sharp", "eye_color": "brown"},
 "au_marcella": {"sex": "f", "eyes": "f_gentle", "eye_color": "amber"}, "au_titus": {"sex": "m", "eyes": "m_sharp", "eye_color": "gray"},
 "au_rufus": {"sex": "m", "eyes": "m_soft", "eye_color": "green"}, "au_felix": {"sex": "m", "eyes": "m_soft", "eye_color": "brown"},
 "au_vera": {"sex": "f", "eyes": "f_soft", "eye_color": "green"}, "au_gaius": {"sex": "m", "eyes": "m_soft", "eye_color": "gray"},
 "au_quintus": {"sex": "m", "eyes": "m_soft", "eye_color": "brown"}, "au_julia": {"sex": "f", "eyes": "f_sharp", "eye_color": "amber"},
})
save('portraits', faces)

bal = load('balance')
bal.setdefault('zones', {}).update({"au_town": {"name": "아우렐리아 · 베르나 나루"}, "au_fields": {"name": "아우렐리아 · 강 건너 밀밭"}, "au_plain": {"name": "아우렐리아 · 가도의 들"}})
bal.setdefault('factions', {}).update({"au_citizens": "베르나 주민", "au_empire": "아우렐리아 제국 관청"})
save('balance', bal)

rom = load('romance')
rom['dates'].update({
 "au_walk": {"region": "aurelia", "name": "강둑 산책", "at": "au_riverside", "cost": 0, "minutes": 90, "aff": 4, "hours": [6, 21]},
 "au_dinner": {"region": "aurelia", "name": "황금 이삭 역참에서 저녁 식사", "at": "au_inn", "cost": 15, "minutes": 120, "aff": 7, "hours": [17, 23], "food": 20},
 "au_stars": {"region": "aurelia", "name": "풍차 언덕에서 별 보기", "at": "au_mill", "cost": 0, "minutes": 90, "aff": 6, "night": True},
})
rom['npcs'].update({
 "au_julia": {"loves": ["ambition", "adventure"], "hates": ["faith"], "faction": "au_empire",
   "confess_yes": "\"측량은 두 점이 있어야 시작돼요. ...나는 여기, 당신은 거기. 됐네요, 이제 잴 수 있어요.\"", "proposal_yes": "\"길은 어디로든 이어져요. 북쪽이라도 좋아요. 대신 가는 길은 내가 잴게요.\""},
 "au_lucius": {"loves": ["books", "home"], "hates": ["money"], "faction": "au_empire",
   "confess_yes": "\"...문서로 남기고 싶은데, 손이 떨려서 못 쓰겠어요. 네. 저도요.\"", "proposal_yes": "\"칙령집보다 먼저 끝내고 싶은 문장이 생겼어요. '예'라고요.\""},
})
save('romance', rom)

dlg = load('dialog')
dlg["rumors_aurelia"] = ["곡물 창고에 밀이 천장까지 찼는데 문은 석 달째 잠겨 있대.", "퇴역병들한테 주기로 한 빵 배급이 끊겼다지.", "수도에서는 황제 자리를 두고 세 가문이 다툰대.",
  "다리 건너 수도교는 백 년 전 지진에 끊어졌어. 돌은 아직 그 자리에 있고.", "풍차 주인 펠릭스는 제 몫의 밀을 따로 숨겨 뒀다던데.", "동쪽 수도 길은 통행증 없이는 관문을 못 넘어.",
  "북쪽 룬하임에서는 왕 없이 의회가 다스린다며? 여기 사람들은 못 믿어.", "남쪽 베스페라 상인들이 밀을 사러 왔다가 빈손으로 갔대.", "밤에 강 건너 밭에 늑대가 내려와.", "집정관은 수도에서 좌천돼 온 사람이래."]
save('dialog', dlg)
print('aurelia content: 5 interiors, 12 people, 3 shops, 4 road legs')

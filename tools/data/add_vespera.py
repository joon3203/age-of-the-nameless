"""Vespera content: the region table, its interiors, people, shops and faces. Idempotent — run after add_expansion.py.
Everything here carries region='vespera' and ids prefixed ves_, so nothing collides with Runheim's inn / harald / plaza.

Run:  python3 tools/data/add_vespera.py
"""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n + '.json')))
def save(n, o, indent=1): json.dump(o, open(os.path.join(D, n + '.json'), 'w'), ensure_ascii=False, indent=indent)

# ---------------------------------------------------------------- regions and sea routes
regions = {
 "regions": {
  "runheim": {"name": "룬하임", "kingdom": "runheim", "world": "world", "tone": [1.0, 1.0, 1.0], "arrive": "pier_gull", "music": "music_town",
              "blurb": "차가운 북방. 성곽과 침엽수, 의회와 가문."},
  "vespera": {"name": "베스페라", "kingdom": "vespera", "world": "world_vespera", "tone": [1.07, 1.02, 0.93], "arrive": "pier_gull_ves", "music": "music_town",
              "blurb": "따뜻한 내해. 흰 회벽과 붉은 지붕, 해상 왕실과 조합."},
 },
 "kingdoms": {
  "runheim": {"name": "룬하임", "guard": "경비대", "court": ["citizens", "council"], "priest": "신전의 헬가", "temple": "세계수 신전"},
  "vespera": {"name": "베스페라", "guard": "항만 경비대", "court": ["ves_citizens", "ves_crown"], "priest": "파도의 성소의 클라라", "temple": "파도의 성소"},
 },
 "routes": {
  "saltness_vespera": {"from": "runheim", "to": "vespera", "arrive": "pier_gull_ves", "fee": 40, "hours": 10, "ship": "흰갈매기호",
                       "dest": "베스페라 초승달 항구", "pitch": "남쪽 내해로 가는 장거리 화물선. 흰 돛에 갈매기 문장이 그려져 있다.\n\"베스페라 초승달 항구행! 열 시간 뱃길이오.\""},
  "vespera_saltness": {"from": "vespera", "to": "runheim", "arrive": "pier_gull", "fee": 40, "hours": 10, "ship": "흰갈매기호",
                       "dest": "룬하임 소금곶 항구", "pitch": "북쪽으로 돌아가는 흰갈매기호. 선원들이 유리와 소금 궤짝을 싣고 있다.\n\"룬하임 소금곶행! 열 시간이면 닿소.\""},
 },
}
save('regions', regions, 1)

# ---------------------------------------------------------------- interiors
it = load('interiors')
it.update({
 "ves_tavern": {"region": "vespera", "w": 16, "h": 10, "floor": [5, 0], "floor_alt": [5, 0], "wall": 0, "light": [1.0, 0.88, 0.7],
   "props": [["counter", 2, 3], ["fireplace", 9, 0], ["barrel", 0, 2], ["barrel", 0, 3], ["torch", 5, 0], ["torch", 13, 0], ["net_rack", 14, 2], ["rug_blue", 8, 6],
             ["table", 6, 6], ["chair", 5, 6], ["chair", 8, 6], ["table", 11, 6], ["chair", 10, 6], ["chair", 13, 6], ["table", 6, 8], ["chair", 5, 8], ["chair", 8, 8],
             ["bed_blue", 14, 7], ["bed_plain", 12, 7], ["plant_pot", 15, 4], ["plant_pot", 1, 8]],
   "seated": [[5, 6, "patron", 2, "evening"], [8, 6, "patron", 3, "always"], [10, 6, "patron", 2, "evening"], [5, 8, "patron", 2, "evening"]],
   "anchors": {"ves_bianca_counter": [3, 2], "ves_tavern_floor": [9, 5], "ves_tavern_table": [12, 5]},
   "use": [{"kind": "bed", "x": 14, "y": 8, "fee": 7, "owner": "ves_bianca"}, {"kind": "bed", "x": 12, "y": 8, "fee": 7, "owner": "ves_bianca"}, {"kind": "cook", "x": 10, "y": 2}]},
 "ves_customs": {"region": "vespera", "w": 14, "h": 9, "floor": [5, 0], "floor_alt": [4, 0], "wall": 1, "light": [0.98, 0.95, 0.88],
   "props": [["counter", 5, 3], ["desk", 1, 2], ["desk", 10, 5], ["bookshelf", 0, 0], ["bookshelf", 11, 0], ["scroll_rack", 3, 0], ["wall_banner", 7, 0], ["torch", 5, 0], ["torch", 9, 0],
             ["crate", 11, 2], ["crate", 12, 2], ["crate", 12, 3], ["chest", 12, 7], ["barrel", 0, 6], ["barrel", 0, 7], ["bench", 3, 7]],
   "anchors": {"ves_customs_counter": [6, 2], "ves_customs_floor": [7, 6], "ves_customs_desk": [10, 4]},
   "use": []},
 "ves_guild": {"region": "vespera", "w": 16, "h": 10, "floor": [0, 0], "floor_alt": [1, 0], "wall": 0, "light": [1.0, 0.92, 0.78],
   "props": [["long_table", 5, 4], ["chair", 4, 5], ["chair", 11, 5], ["tapestry", 7, 0], ["desk", 12, 2], ["bookshelf", 0, 0], ["bookshelf", 14, 0], ["scroll_rack", 3, 0],
             ["rug_blue", 7, 7], ["globe", 1, 7], ["torch", 5, 0], ["torch", 10, 0], ["plant_pot", 15, 8], ["chest", 14, 6]],
   "anchors": {"ves_guild_desk": [13, 2], "ves_guild_floor": [8, 8]},
   "use": []},
 "ves_glass": {"region": "vespera", "w": 10, "h": 8, "floor": [5, 0], "floor_alt": [5, 0], "wall": 0, "light": [0.95, 0.98, 1.0],
   "props": [["counter", 3, 3], ["potion_shelf", 0, 0], ["potion_shelf", 7, 0], ["crate", 9, 5], ["plant_pot", 1, 6], ["torch", 4, 0], ["cauldron", 8, 2]],
   "anchors": {"ves_glass_counter": [4, 2]},
   "use": []},
 "ves_palace": {"region": "vespera", "w": 20, "h": 13, "floor": [4, 0], "floor_alt": [4, 0], "wall": 4, "light": [1.0, 0.95, 0.86],
   "props": [["throne", 9, 1], ["tapestry", 4, 0], ["tapestry", 14, 0], ["wall_banner", 7, 0], ["wall_banner", 12, 0], ["torch", 2, 0], ["torch", 17, 0],
             ["rug_blue", 8, 4], ["rug_blue", 8, 7], ["rug_blue", 8, 10], ["desk", 1, 4], ["bookshelf", 0, 0], ["scroll_rack", 2, 0], ["globe", 0, 7],
             ["pew", 4, 6], ["pew", 4, 9], ["pew", 14, 6], ["pew", 14, 9], ["plant_pot", 6, 2], ["plant_pot", 13, 2], ["plant_pot", 0, 11], ["plant_pot", 19, 11],
             ["chest", 18, 3], ["long_table", 15, 3]],
   "anchors": {"ves_throne": [9.5, 3], "ves_chancel_desk": [2, 3], "ves_palace_hall": [10, 9], "ves_harp": [16, 6]},
   "use": []},
 "ves_shrine": {"region": "vespera", "w": 12, "h": 10, "floor": [2, 0], "floor_alt": [2, 0], "wall": 0, "light": [0.92, 0.98, 1.0],
   "props": [["altar", 4, 1], ["bench", 1, 6], ["bench", 7, 6], ["bench", 1, 8], ["bench", 7, 8], ["torch", 2, 0], ["torch", 9, 0], ["bed_plain", 10, 3], ["rug_blue", 4, 5],
             ["plant_pot", 0, 2], ["plant_pot", 8, 2]],
   "anchors": {"ves_altar_desk": [7, 3], "temple_rest": [10, 5], "ves_shrine_floor": [5, 6]},
   "use": [{"kind": "pray", "x": 5, "y": 3}]},
 "ves_watch": {"region": "vespera", "w": 9, "h": 7, "floor": [4, 0], "floor_alt": [4, 0], "wall": 1, "light": [0.85, 0.88, 0.95],
   "props": [["desk", 0, 2], ["bed_plain", 7, 2], ["torch", 3, 0], ["shield_rack", 5, 0], ["chest", 0, 5], ["barrel", 4, 2]],
   "anchors": {"ves_watch_desk": [1, 4], "jail_cell": [7, 5]},
   "use": []},
})
save('interiors', it)

# ---------------------------------------------------------------- people
def npc(name, job, role, look, home, pers, sched, **kw):
    d = {"name": name, "race": kw.pop("race", "human"), "job": job, "role": role, "faction": kw.pop("faction", "ves_citizens"), "region": "vespera",
         "look": look, "home": home, "personality": pers, "likes": kw.pop("likes", ["fish_trout"]), "dislikes": kw.pop("dislikes", []),
         "wealth": kw.pop("wealth", 120), "schedule": sched, "desire": kw.pop("desire", ""), "values": ""}
    d.update(kw); return d
day = lambda a, b=None: [{"from": 6, "to": 20, "at": a}, {"from": 20, "to": 6, "at": b or "home"}]
npcs = load('npcs')
npcs.update({
 "ves_bianca": npc("비앙카", "은고래 주막 주인", "merchant", {"body": "human2", "outfit": "apron", "hair": "curly", "hair_color": "black", "hat": "bandana"}, "ves_tavern", "jovial",
     [{"from": 0, "to": 24, "at": "ves_bianca_counter"}], likes=["flower", "spice"], wealth=220, desire="북쪽 손님도 반할 생선 스튜를 끓이는 것"),
 "ves_lucio": npc("루치오 세관장", "베스페라 세관장", "ves_customs", {"body": "human", "outfit": "captain_coat", "hair": "short", "hair_color": "gray"}, "ves_customs", "stern",
     [{"from": 7, "to": 19, "at": "ves_customs_counter"}, {"from": 19, "to": 22, "at": "ves_tavern_table"}, {"from": 22, "to": 7, "at": "home"}],
     faction="ves_customs", likes=["mead", "book_law"], wealth=400, desire="장부가 하루도 틀리지 않는 것", core=False),
 "ves_serafina": npc("세라피나", "해운 조합 대표", "ves_guild", {"body": "human", "outfit": "noble_gown", "hair": "long", "hair_color": "red"}, "ves_guild", "shrewd",
     [{"from": 8, "to": 20, "at": "ves_guild_desk"}, {"from": 20, "to": 8, "at": "home"}], faction="ves_guild", likes=["gem", "amber"], wealth=900,
     desire="내해의 모든 선적이 조합 도장을 거치는 것"),
 "ves_alma": npc("의사 알마", "항구 의사", "ves_doctor", {"body": "human2", "outfit": "robe_mage_white", "hair": "bun", "hair_color": "brown"}, "ves_house_b0", "kind",
     [{"from": 7, "to": 19, "at": "ves_market2"}, {"from": 19, "to": 7, "at": "home"}], likes=["herb", "moonpetal"], wealth=90, desire="열병이 번지기 전에 약을 푸는 것"),
 "ves_nico": npc("니코", "부두 인부", "ves_smuggler", {"body": "human", "outfit": "sailor", "hair": "spiky", "hair_color": "brown"}, "ves_house_q1", "sly",
     [{"from": 6, "to": 18, "at": "ves_quay_west"}, {"from": 18, "to": 24, "at": "ves_tavern_floor"}, {"from": 0, "to": 6, "at": "home"}], likes=["ale", "coin_pouch"], wealth=30,
     desire="조합 눈치 안 보고 제 배를 한 척 갖는 것"),
 "ves_teo": npc("테오", "시장 상인", "merchant", {"body": "human", "outfit": "merchant_coat", "hair": "beard", "hair_color": "black", "hat": "straw_hat"}, "ves_house_b2", "jovial",
     day("ves_market"), likes=["apple", "spice"], wealth=260, desire="북쪽 호박(琥珀)을 직접 들여오는 것"),
 "ves_mirella": npc("미렐라", "유리 장인", "merchant", {"body": "human", "outfit": "summer_dress", "hair": "braid", "hair_color": "blond"}, "ves_glass", "curious",
     [{"from": 8, "to": 20, "at": "ves_glass_counter"}, {"from": 20, "to": 8, "at": "home"}], likes=["crystal", "gem"], wealth=340,
     desire="바닷빛을 그대로 가둔 유리를 부는 것", romance=True, schedule_away=[{"from": 8, "to": 19, "at": "market"}, {"from": 19, "to": 8, "at": "home"}]),
 "ves_dario": npc("경비대원 다리오", "항만 경비대원", "guard", {"body": "human2", "outfit": "guard", "hair": "short", "hair_color": "black"}, "ves_customs", "dutiful",
     [{"from": 6, "to": 22, "at": "patrol"}, {"from": 22, "to": 6, "at": "ves_quay"}], faction="ves_customs", guard=True,
     patrol=["ves_quay", "ves_quay_east", "ves_plaza", "ves_quay_west", "ves_quay"], likes=["ale"], wealth=40),
 "ves_orso": npc("오르소 선장", "흰갈매기호 선장", "ves_skipper", {"body": "human", "outfit": "captain_coat", "hair": "long_beard", "hair_color": "white", "hat": "wide_hat"}, "ves_tavern", "gruff",
     [{"from": 5, "to": 21, "at": "ves_pier"}, {"from": 21, "to": 5, "at": "ves_tavern_floor"}], likes=["mead", "fish_dried"], wealth=300, desire="은퇴 전에 폭풍 없는 한 해를 보내는 것"),
 "ves_isadora": npc("이사도라 여왕", "베스페라의 여왕", "ves_queen", {"body": "human", "outfit": "dress_gold", "hair": "long", "hair_color": "black", "hat": "gold_crown"}, "ves_palace", "regal",
     [{"from": 9, "to": 18, "at": "ves_throne"}, {"from": 18, "to": 9, "at": "home"}], faction="ves_crown", likes=["gem", "book_law"], wealth=5000,
     desire="왕관이 조합의 장부보다 무거운 나라"),
 "ves_ottavio": npc("재상 오타비오", "진주궁 재상", "ves_chancellor", {"body": "human", "outfit": "noble", "hair": "short", "hair_color": "gray"}, "ves_palace", "shrewd",
     [{"from": 8, "to": 20, "at": "ves_chancel_desk"}, {"from": 20, "to": 8, "at": "home"}], faction="ves_crown", likes=["book_law", "mead"], wealth=1200,
     desire="여왕의 치세가 한 세대는 조용한 것"),
 "ves_paolo": npc("근위병 파올로", "진주궁 근위병", "ves_gate", {"body": "human2", "outfit": "chain", "hair": "short", "hair_color": "brown"}, "ves_palace", "dutiful",
     [{"from": 0, "to": 24, "at": "ves_gate"}], faction="ves_crown", likes=["ale", "bread"], wealth=60, desire="교대 시간이 제때 오는 것"),
 "ves_clara": npc("사제 클라라", "파도의 성소 사제", "ves_priest", {"body": "human", "outfit": "robe_priest", "hair": "bob", "hair_color": "blond"}, "ves_shrine", "kind",
     [{"from": 5, "to": 21, "at": "ves_altar_desk"}, {"from": 21, "to": 5, "at": "home"}], likes=["flower", "herb", "bread"], wealth=70,
     desire="돌아오지 못한 배의 이름을 하나도 잊지 않는 것"),
 "ves_bruno": npc("경비대장 브루노", "항만 경비대장", "ves_captain", {"body": "human2", "outfit": "guard", "hair": "bald_beard", "hair_color": "black"}, "ves_watch", "gruff",
     [{"from": 7, "to": 21, "at": "ves_watch_desk"}, {"from": 21, "to": 7, "at": "home"}], faction="ves_customs", likes=["ale", "fish_dried"], wealth=110,
     desire="부두에서 칼 뽑는 놈이 한 달만 안 나오는 것"),
 "ves_leandro": npc("레안드로", "왕실 함대 항해사", "ves_navigator", {"body": "human", "outfit": "doublet", "hair": "ponytail", "hair_color": "black"}, "ves_house_h1", "dreamy",
     [{"from": 7, "to": 12, "at": "ves_light"}, {"from": 12, "to": 17, "at": "ves_quay_east"}, {"from": 17, "to": 21, "at": "ves_tavern_table"}, {"from": 21, "to": 7, "at": "home"}],
     faction="ves_crown", likes=["book_method", "crystal", "mead"], dislikes=["coin_pouch"], wealth=150, desire="해도의 빈칸에 제 이름으로 섬 하나를 그려 넣는 것", romance=True,
     schedule_away=[{"from": 7, "to": 19, "at": "harbor_quay"}, {"from": 19, "to": 7, "at": "home"}]),
 "ves_celeste": npc("첼레스테", "궁정 하프 연주자", "ves_harpist", {"body": "human", "outfit": "dress_blue", "hair": "long", "hair_color": "silver", "hat": "silver_circlet"}, "ves_house_h0", "gentle",
     [{"from": 9, "to": 13, "at": "ves_garden"}, {"from": 13, "to": 18, "at": "ves_harp"}, {"from": 18, "to": 21, "at": "ves_garden2"}, {"from": 21, "to": 9, "at": "home"}],
     faction="ves_crown", likes=["flower", "moonpetal", "book_method"], dislikes=["meat"], wealth=180, desire="궁 밖 사람들도 흥얼거릴 노래를 한 곡 남기는 것", romance=True,
     schedule_away=[{"from": 9, "to": 19, "at": "riverside"}, {"from": 19, "to": 9, "at": "home"}]),
})
voice = {
 "ves_bianca": (["어서 와요, 북쪽 손님!", "배고픈 얼굴이네. 앉아요."], ["스튜는 생선 머리를 넣어야 맛이 나요. 북쪽 사람들은 그걸 버린다면서요?", "주막이 조용하면 항구에 탈이 난 거예요."]),
 "ves_lucio": (["용건을 말씀하시오.", "서류는 갖추셨소?"], ["장부는 거짓말을 안 하오. 사람이 장부에 거짓말을 적을 뿐.", "조합이든 왕실이든, 내 창고에서는 숫자가 맞아야 하오."]),
 "ves_serafina": (["시간은 금이에요. 짧게.", "북쪽 분이군요. 호박(琥珀)은 좀 가져오셨나요?"], ["도장 한 번이 비싸 보여도, 가라앉은 배보다는 싸요.", "왕관은 물려받지만 장부는 벌어야 하죠."]),
 "ves_alma": (["어디 아픈 데는 없죠?", "아, 안녕하세요."], ["열병은 부두에서 시작해요. 물이 고이는 데서요.", "북쪽 약초는 향이 세다면서요. 한번 써 보고 싶어요."]),
 "ves_nico": (["뭐 나를 짐 있어요?", "쉿. 목소리 낮춰요."], ["짐 나르고, 밧줄 감고, 입 다물고. 셋째가 제일 돈이 돼요.", "조합 배지 없으면 이 부두에선 평생 남의 짐이나 져요."]),
 "ves_teo": (["어서 옵쇼! 오늘 무화과가 달아요!", "북쪽 손님! 뭐 가져오셨소?"], ["북쪽 모피는 여기서 두 배요. 여기 향신료는 북쪽에서 세 배고. 배만 안 가라앉으면 다 부자지.", "시장은 아침에 사고 저녁에 팔아야 남소."]),
 "ves_mirella": (["어, 잠깐만요. 지금 식히는 중이라.", "안녕하세요! 유리 보러 오셨어요?"], ["바다는 하루에 색이 열두 번 바뀌어요. 전 아직 세 가지밖에 못 가뒀어요.", "북쪽 호수는 겨울에 통째로 언다면서요? 그게 유리랑 뭐가 다른지 보고 싶어요."]),
 "ves_dario": (["부두에서는 뛰지 마시오.", "무슨 일이오?"], ["밤 부두는 낮 부두랑 다른 나라요.", "경비대는 봉급이 짜도 제복은 다려 입소."]),
 "ves_orso": (["배 탈 거요, 구경이요?", "바람이 좋소."], ["북쪽 바다는 차고, 여기 바다는 속이 깊지.", "마흔 해를 탔는데 아직도 출항 전날은 잠이 안 오오."]),
 "ves_isadora": (["말하라.", "북쪽에서 온 이로군."], ["왕관은 머리가 아니라 목으로 쓰는 것이다. 무겁거든.", "선왕은 바다를 사랑했고, 바다는 선왕을 돌려주지 않았다."]),
 "ves_ottavio": (["폐하의 시간은 귀합니다. 제 시간은 덜 귀하니, 제게 말씀하시지요.", "어서 오십시오."], ["궁에서 제일 위험한 건 칼이 아니라 듣기 좋은 말입니다.", "조합이 없으면 항구가 굶고, 왕관이 없으면 조합끼리 물어뜯지요."]),
 "ves_paolo": (["용무를 말씀하십시오.", "정원은 저쪽입니다."], ["서 있는 게 일입니다. 생각보다 어렵습니다.", "교대가 늦으면 발이 먼저 압니다."]),
 "ves_clara": (["파도가 잔잔하길.", "어서 오세요. 문은 늘 열려 있어요."], ["돌아온 이름을 지울 때가 제일 좋아요.", "기도는 대답을 듣는 게 아니라, 기다리는 법을 배우는 거예요."]),
 "ves_bruno": (["사고 쳤소?", "신고요, 자수요?"], ["부두에서 칼 뽑는 놈이 한 달만 안 나왔으면 좋겠소.", "밀수꾼은 잡아도 그 짐을 사는 놈은 못 잡지."]),
 "ves_leandro": (["아, 안녕. 오늘 수평선이 맑지?", "북쪽 별자리는 여기랑 다르다며?"], ["해도의 빈칸을 보면 잠이 안 와.", "등대에서 보면 만이 정말 초승달이야. 올라가 봤어?"]),
 "ves_celeste": (["안녕하세요. 좋은 바람이에요.", "아, 들으셨어요? 아직 연습 중인데."], ["노래는 궁보다 부두에서 오래 살아요.", "분수 소리는 늘 같은 박자예요. 그래서 여기서 연습해요."]),
}
for k, (g, l) in voice.items(): npcs[k]["greet"] = g; npcs[k]["lines"] = l
save('npcs', npcs)
dlg = load('dialog')
dlg["rumors_vespera"] = ["조합 도장이 없는 배는 세관에서 열흘씩 묶인대.", "진주궁 돔이 파란 건 왕이 바다를 잊지 말라는 뜻이래.", "선왕의 배는 아직도 못 찾았다지.", "해적이 다시 만 어귀에 보였다는 선원이 있어.",
  "은고래 주막 스튜는 생선 머리가 비결이래.", "밤에 세관 창고 뒷문이 열려 있는 걸 봤다는 사람이 있어.", "유리 공방의 미렐라가 바다색 유리를 만들었다던데.", "함대 선원들 급료가 석 달째 밀렸대.",
  "등대지기 자리가 비어서 항해사가 대신 올라간다더라.", "북쪽에서 온 배가 호박(琥珀)을 싣고 오면 시장이 뒤집어져."]
save('dialog', dlg)

shops = load('shops')
shops.update({
 "ves_bianca": {"name": "은고래 주막", "buy_markup": 1.1, "sell_markdown": 0.4, "stock": ["dish_fish_stew", "dish_grilled_fish", "bread", "mead", "ale", "waterskin"], "buys": ["food", "material"], "room": 7},
 "ves_teo": {"name": "초승달 시장 — 테오의 좌판", "buy_markup": 1.05, "sell_markdown": 0.55, "stock": ["apple", "bread", "fish_dried", "spice", "crab_meat", "waterskin", "bandage", "hat_straw", "cloth_summer", "cloth_sailor", "dye_sky", "dye_gold"],
             "buys": ["material", "valuable", "food", "weapon", "armor"], "buys_ids": ["amber", "pelt_wolf", "frost_pelt", "bear_pelt"]},
 "ves_mirella": {"name": "미렐라 유리 공방", "buy_markup": 1.15, "sell_markdown": 0.6, "stock": ["potion_hp", "potion_mp", "potion_st", "elf_tonic", "gem", "furn_mirror", "pendant"], "buys": ["valuable", "potion"], "buys_ids": ["crystal", "gem", "amber"]},
})
save('shops', shops)

faces = load('portraits')
faces.update({
 "ves_bianca": {"sex": "f", "eyes": "f_soft", "eye_color": "amber"}, "ves_lucio": {"sex": "m", "eyes": "m_sharp", "eye_color": "gray"},
 "ves_serafina": {"sex": "f", "eyes": "f_sharp", "eye_color": "green"}, "ves_alma": {"sex": "f", "eyes": "f_gentle", "eye_color": "brown"},
 "ves_nico": {"sex": "m", "eyes": "m_sharp", "eye_color": "brown"}, "ves_teo": {"sex": "m", "eyes": "m_soft", "eye_color": "brown"},
 "ves_mirella": {"sex": "f", "eyes": "f_soft", "eye_color": "blue"}, "ves_dario": {"sex": "m", "eyes": "m_soft", "eye_color": "brown"},
 "ves_orso": {"sex": "m", "eyes": "m_soft", "eye_color": "blue"},
 "ves_isadora": {"sex": "f", "eyes": "f_sharp", "eye_color": "amber"}, "ves_ottavio": {"sex": "m", "eyes": "m_sharp", "eye_color": "gray"},
 "ves_paolo": {"sex": "m", "eyes": "m_soft", "eye_color": "brown"}, "ves_clara": {"sex": "f", "eyes": "f_gentle", "eye_color": "blue"},
 "ves_bruno": {"sex": "m", "eyes": "m_sharp", "eye_color": "brown"}, "ves_leandro": {"sex": "m", "eyes": "m_soft", "eye_color": "green"},
 "ves_celeste": {"sex": "f", "eyes": "f_gentle", "eye_color": "violet"},
})
save('portraits', faces)

bal = load('balance')
bal.setdefault('zones', {}).update({"ves_port": {"name": "베스페라 · 초승달 항구"}, "ves_hill": {"name": "베스페라 · 사이프러스 언덕"}, "ves_beach": {"name": "베스페라 · 게 모래톱"}, "ves_palace": {"name": "베스페라 · 진주궁 언덕"}})
bal.setdefault('factions', {}).update({"ves_citizens": "베스페라 시민", "ves_guild": "해운 조합", "ves_customs": "베스페라 세관", "ves_crown": "베스페라 왕실"})
save('balance', bal)
# ---------------------------------------------------------------- romance across the sea
rom = load('romance')
for k in ('walk', 'dinner', 'stars'): rom['dates'][k].pop('region', None)
rom['dates'].update({
 "ves_walk": {"region": "vespera", "name": "초승달 부두 산책", "at": "ves_quay", "cost": 0, "minutes": 90, "aff": 4, "hours": [6, 21]},
 "ves_dinner": {"region": "vespera", "name": "은고래 주막에서 저녁 식사", "at": "ves_tavern", "cost": 15, "minutes": 120, "aff": 7, "hours": [17, 23], "food": 20},
 "ves_stars": {"region": "vespera", "name": "등대 곶에서 별 보기", "at": "ves_light", "cost": 0, "minutes": 90, "aff": 6, "night": True},
})
rom['npcs'].update({
 "ves_mirella": {"loves": ["ambition", "nature"], "hates": ["money"], "faction": "ves_citizens",
   "confess_yes": "\"...유리는 식기 전에 모양을 잡아야 해요. 지금 말해 줘서 다행이에요.\"", "proposal_yes": "\"북쪽은 춥다면서요. 가마 하나만 놓게 해 줘요. 그럼 어디든 가요.\""},
 "ves_leandro": {"loves": ["adventure", "books"], "hates": ["money"], "faction": "ves_crown",
   "confess_yes": "\"별자리는 다 외웠는데, 당신 앞에서는 방위를 잃어. ...나도 좋아해.\"", "proposal_yes": "\"해도의 빈칸은 이제 됐어. 내가 닿고 싶던 데가 여기였으니까.\""},
 "ves_celeste": {"loves": ["books", "home"], "hates": ["ambition"], "faction": "ves_crown",
   "confess_yes": "\"당신 생각을 하면 손이 먼저 현을 찾았어요. 이제 가사를 붙여도 되겠네요.\"", "proposal_yes": "\"궁의 노래는 여왕님 것이지만... 이 노래는 당신 거예요. 네, 좋아요.\""},
})
save('romance', rom)
print('vespera content: %d interiors, %d people, %d shops' % (7, 16, 3))

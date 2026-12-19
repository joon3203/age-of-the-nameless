"""v0.23 goods: about ninety new things to buy, find, give and collect — food and drink from every country, gifts made
to be given, curios dug out of the ground, critters shaken out of trees, forage, a shovel, and furniture built from
props the world already draws. Puts them on shop shelves and lets collectors buy what you find.
Idempotent. Run after add_sylvaren.py.

Run:  python3 tools/data/add_goods.py
"""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n + '.json')))
def save(n, o, indent=1): json.dump(o, open(os.path.join(D, n + '.json'), 'w'), ensure_ascii=False, indent=indent)

def F(name, price, food_h, desc, w=0.3, **use):
    u = {"food_h": food_h}; u.update(use)
    return {"name": name, "type": "food", "price": price, "weight": w, "use": u, "desc": desc}
def Dr(name, price, water_h, desc, **use):
    u = {"water_h": water_h}; u.update(use)
    return {"name": name, "type": "drink", "price": price, "weight": 0.5, "use": u, "desc": desc}
def T(t, name, price, desc, w=0.3, **kw):
    d = {"name": name, "type": t, "price": price, "weight": w, "desc": desc}; d.update(kw); return d

GOODS = {
 # --- food: every country has its own table
 "cheese": F("치즈 덩이", 6, 8, "북방 양젖 치즈. 칼로 깎아 먹는다."),
 "honey": F("벌꿀 단지", 9, 4, "숟가락 하나에 기운이 난다.", st=20),
 "grapes": F("포도송이", 4, 4, "베스페라 언덕의 검은 포도.", water_h=1),
 "figs": F("무화과", 4, 4, "속이 붉고 달다."),
 "olives": F("올리브 절임", 5, 5, "소금물에 절인 초록 올리브."),
 "pear": F("배", 2, 3, "물이 많다.", water_h=1),
 "plum": F("자두", 2, 3, "시고 달다."),
 "peach": F("복숭아", 3, 3, "껍질에 솜털이 보송하다.", water_h=1),
 "cherry": F("버찌 한 줌", 2, 2, "입술이 빨개진다."),
 "carrot": F("당근", 2, 3, "흙을 털면 먹을 만하다."),
 "onion": F("양파", 2, 2, "날로 먹으면 눈물이 난다."),
 "egg": F("달걀", 2, 3, "삶으면 든든하다."),
 "sausage": F("훈제 소시지", 7, 12, "연기 냄새가 밴 돼지고기."),
 "ham": F("훈제 햄", 15, 20, "아우렐리아 역참의 자랑.", w=1.0),
 "honey_cake": F("꿀 케이크", 12, 8, "베르나 빵집의 잔치 과자.", st=30),
 "apple_pie": F("사과 파이", 14, 14, "계피 냄새가 난다.", st=10),
 "porridge": F("귀리죽", 4, 9, "뜨겁고 심심하다. 그래도 배는 부르다."),
 "chestnut": F("군밤", 3, 4, "껍질이 손을 데운다."),
 "berry_tart": F("산딸기 타르트", 10, 7, "숲의 산딸기를 얹었다.", st=15),
 "cream_pastry": F("크림 과자", 9, 6, "베스페라 항구의 아침 과자.", st=10),
 "mushroom_skewer": F("버섯 꼬치", 6, 8, "숲 사람들의 불가 음식."),
 "salted_pork": F("소금 절인 돼지고기", 9, 14, "뱃사람과 군인의 식량. 짜다.", w=0.8),
 # --- drink
 "wine_red": Dr("붉은 포도주", 12, 3, "베스페라 언덕의 포도로 빚었다.", st=10),
 "cider": Dr("사과주", 6, 4, "시큼하고 가볍다."),
 "tea_herb": Dr("약초차", 5, 4, "숲 사람들이 아침마다 마신다.", mp=10),
 "milk": Dr("우유", 3, 5, "막 짠 것이다."),
 "grape_juice": Dr("포도즙", 4, 5, "아이들도 마신다."),
 "spiced_wine": Dr("향신 데운 포도주", 14, 3, "겨울밤의 술. 속이 뜨거워진다.", st=20),
 # --- gifts: made to be given (everyone is glad of them; the right person, more so)
 "bouquet": T("gift", "들꽃 다발", 8, "길가 꽃을 묶었다. 받는 사람이 웃는다."),
 "perfume": T("gift", "향수병", 40, "베스페라 유리병에 담긴 장미 향."),
 "music_box": T("gift", "오르골", 90, "뚜껑을 열면 낯선 자장가가 흐른다.", w=0.8),
 "ribbon_silk": T("gift", "비단 리본", 15, "머리에 묶으면 바람에 날린다.", w=0.1),
 "figurine": T("gift", "나무 조각상", 25, "숲 사람이 깎은 작은 사슴."),
 "candle_scented": T("gift", "향초", 12, "불을 붙이면 꿀 냄새가 난다."),
 "hand_mirror": T("gift", "손거울", 35, "은테를 두른 작은 거울."),
 "comb_silver": T("gift", "은빗", 45, "머리카락이 잘 빗긴다.", w=0.1),
 "locket": T("gift", "로켓 목걸이", 70, "안에 그림 한 장이 들어간다.", w=0.1),
 "poem_book": T("gift", "얇은 시집", 30, "누군가 여백에 연필로 밑줄을 그었다."),
 # --- curios: dug out of the ground with a shovel
 "old_coin": T("curio", "녹슨 옛 금화", 18, "얼굴이 닳아 없어진 황제의 금화.", w=0.05),
 "imperial_seal": T("curio", "제국 봉인 조각", 40, "금빛 태양이 찍힌 납 봉인의 반쪽."),
 "rune_shard": T("curio", "룬 조각", 30, "손을 대면 미지근하다."),
 "fossil_shell": T("curio", "조개 화석", 22, "산에서 나온 바다."),
 "fossil_fern": T("curio", "고사리 화석", 26, "돌에 눌린 아주 오래된 잎."),
 "arrowhead": T("curio", "옛 화살촉", 12, "흑요석을 쪼아 만들었다.", w=0.05),
 "broken_amulet": T("curio", "깨진 부적", 28, "반쪽만 남은 새김. 무슨 신의 이름일까."),
 "clay_idol": T("curio", "흙 우상", 24, "눈이 셋 달린 작은 흙 인형."),
 "bone_dice": T("curio", "뼈 주사위", 16, "한 면에만 눈이 없다.", w=0.05),
 "sea_glass": T("curio", "바다 유리", 10, "파도에 닳아 동그래진 푸른 유리.", w=0.05),
 "glass_bead": T("curio", "유리 구슬", 14, "옛 장신구에서 떨어진 구슬.", w=0.05),
 "ancient_key": T("curio", "옛 열쇠", 35, "어느 문에 맞을까."),
 # --- critters: shaken out of trees, found under leaves
 "beetle_stag": T("critter", "사슴벌레", 20, "턱이 사슴뿔 같다.", w=0.05),
 "beetle_jewel": T("critter", "비단벌레", 30, "등이 무지개처럼 반짝인다.", w=0.05),
 "moth_moon": T("critter", "달나방", 26, "날개에 달무늬가 있다.", w=0.05),
 "cicada_shell": T("critter", "매미 허물", 6, "나무껍질에 붙어 있던 빈 껍질.", w=0.02),
 "firefly_jar": T("critter", "반딧불이 병", 18, "병 속에서 초록 불빛이 깜빡인다.", w=0.3),
 "snail": T("critter", "달팽이", 4, "느리다. 아주.", w=0.05),
 "ladybug": T("critter", "무당벌레", 5, "점이 일곱 개.", w=0.02),
 "wasp_nest": T("critter", "말벌집", 2, "...왜 이걸 주웠을까.", w=0.4),
 # --- forage
 "branch": T("material", "나뭇가지", 1, "불쏘시개로 좋다.", w=0.2),
 "acorn": T("material", "도토리", 1, "다람쥐가 아까워한다.", w=0.05),
 "pinecone": T("material", "솔방울", 1, "불에 넣으면 탁탁 튄다.", w=0.05),
 "wildflower": T("material", "들꽃", 2, "몇 송이 모으면 다발이 된다.", w=0.05),
 "feather": T("material", "깃털", 3, "펜으로 깎을 수 있다.", w=0.02),
 "shell_pink": T("material", "분홍 조개", 6, "모래 속에서 빛났다.", w=0.05),
 # --- tools
 "shovel": T("tool", "삽", 15, "땅에 갈라진 자국이 보이면 파 볼 수 있다.", w=2.0),
 "lantern_hand": T("tool", "손등불", 30, "밤길이 덜 무섭다. 들고 다니면 주위가 밝아진다.", w=1.0),
 "whetstone": T("kit", "숫돌과 기름", 12, "무딘 날을 세운다. 들고 있는 무기의 상태를 되살린다.", w=0.4, kit="weapon", restore=40),
 "armor_kit": T("kit", "갑옷 손질 꾸러미", 18, "바늘, 가죽끈, 리벳. 입고 있는 옷과 갑옷을 기운다.", w=0.6, kit="armor", restore=40),
 "camp_kit": T("camp", "야영 꾸러미", 35, "침낭, 부싯돌, 작은 냄비. 길 위 어디서든 모닥불을 피우고 제대로 잔다. 여러 번 쓴다.", w=3.0),
 "hay_bale": T("material", "건초 한 단", 2, "말이 좋아한다.", w=1.0),
}
# --- furniture: each is a prop the world already draws (see furniture.json by_item)
FURN = [  # item id, name, price, prop, comfort, extra
 ("furn_bench", "나무 벤치", 25, "bench", 3, {}), ("furn_barrel", "술통", 12, "barrel", 1, {}), ("furn_crate", "나무 궤짝", 8, "crate", 1, {"stash": True}),
 ("furn_lamp", "가로등", 40, "lamp", 3, {}), ("furn_brazier", "화로", 35, "brazier", 4, {}), ("furn_globe", "지구의", 90, "globe", 5, {"study": True}),
 ("furn_telescope", "망원경", 140, "telescope", 6, {"study": True}), ("furn_tapestry", "벽걸이 융단", 70, "tapestry", 7, {}), ("furn_banner", "가문 깃발", 30, "wall_banner", 3, {}),
 ("furn_cauldron", "가마솥", 45, "cauldron", 2, {}), ("furn_potion_shelf", "물약 선반", 60, "potion_shelf", 4, {}), ("furn_wardrobe", "옷장", 80, "wardrobe", 4, {"wardrobe": True}),
 ("furn_fireplace", "벽난로", 120, "fireplace", 12, {}), ("furn_bed_blue", "푸른 침대", 90, "bed_blue", 14, {"bed": True}), ("furn_rug_blue", "푸른 양탄자", 30, "rug_blue", 5, {"flat": True}),
 ("furn_rug_purple", "보랏빛 양탄자", 35, "rug_purple", 5, {"flat": True}), ("furn_flowerbox", "꽃상자", 15, "flowerbox", 3, {}), ("furn_amphora", "암포라 항아리", 18, "amphora", 2, {}),
 ("furn_statue", "대리석 여왕상", 150, "ves_statue", 9, {}), ("furn_fern", "고사리 화분", 6, "syl_fern", 2, {}), ("furn_shrooms", "빛버섯 무리", 10, "syl_shrooms", 3, {}),
 ("furn_lantern_elf", "숲 등불 기둥", 35, "syl_lantern", 4, {}), ("furn_long_table", "긴 식탁", 55, "long_table", 5, {}), ("furn_lectern", "독서대", 40, "lectern", 3, {"study": True}),
 ("furn_hay", "건초 더미", 4, "hay", 1, {}),
]
# --- shelves: who sells what
SHELF = {
 "brun": ["whetstone", "armor_kit"],
 "torgeir": ["whetstone", "armor_kit"],
 "au_c_vulcan": ["whetstone", "armor_kit", "camp_kit"],
 "syl_oren": ["whetstone"],
 "solveig": ["hay_bale", "cheese", "honey", "egg", "milk", "carrot", "onion", "shovel", "lantern_hand", "candle_scented", "furn_barrel", "furn_crate", "furn_bench", "furn_lamp", "furn_wardrobe", "furn_rug_blue"],
 "harald": ["sausage", "porridge", "cider", "apple_pie", "chestnut"],
 "bardo": ["perfume", "music_box", "locket", "ribbon_silk", "comb_silver", "figs", "furn_globe", "furn_telescope", "furn_tapestry", "furn_rug_purple"],
 "marta": ["salted_pork", "cider", "chestnut"],
 "aslaug": ["camp_kit", "salted_pork", "feather", "furn_brazier", "furn_banner", "furn_fireplace", "furn_hay"],
 "astrid": ["poem_book", "furn_lectern"],
 "ilianel": ["tea_herb", "furn_cauldron", "furn_potion_shelf"],
 "ves_bianca": ["wine_red", "grapes", "figs", "olives", "spiced_wine", "cream_pastry"],
 "ves_teo": ["peach", "cherry", "grape_juice", "perfume", "hand_mirror", "furn_amphora", "furn_flowerbox", "furn_statue", "furn_bed_blue"],
 "ves_mirella": ["perfume", "glass_bead"],
 "au_livia": ["ham", "porridge", "cider", "spiced_wine"],
 "au_vera": ["honey_cake", "apple_pie", "berry_tart", "cream_pastry"],
 "au_drusus": ["hay_bale", "carrot", "onion", "egg", "milk", "pear", "plum", "shovel", "furn_long_table", "furn_lectern", "furn_barrel", "furn_crate", "furn_hay"],
 "syl_galen": ["tea_herb", "mushroom_skewer", "honey", "berry_tart"],
 "syl_nimue": ["tea_herb", "candle_scented", "bouquet"],
 "syl_oren": ["figurine", "furn_lantern_elf", "furn_fern", "furn_shrooms"],
}
# --- collectors: who buys what you dig up and shake down
COLLECT = {"einar_buy": ["curio", "critter"], "bardo": ["curio", "gift"], "ves_mirella": ["curio"], "au_drusus": ["critter"], "syl_nimue": ["critter"], "ves_teo": ["curio", "gift"], "solveig": ["gift", "critter"]}

items = load('items')
for k, v in GOODS.items():
    items[k] = v
fur = load('furniture')
for (iid, name, price, prop, comfort, extra) in FURN:
    items[iid] = {"name": name, "type": "furniture", "price": price, "weight": 4 if comfort > 2 else 2, "desc": "집에 들여놓을 수 있다. (편안함 %+d)" % comfort, "icon": "fur_" + prop}
    key = prop if prop not in fur['items'] else prop + "_2"
    fur['items'][key] = dict({"item": iid, "prop": prop, "comfort": comfort}, **extra)
    fur['by_item'][iid] = key
for iid, key in fur['by_item'].items(): items[iid]['icon'] = 'fur_' + fur['items'][key]['prop']
save('items', items); save('furniture', fur)

shops = load('shops')
shops['elin']['stock'] = [i for i in shops['elin']['stock'] if i not in ('ribbon_silk', 'comb_silver', 'hand_mirror')]   # the tailor keeps to clothes
for sid, ids in SHELF.items():
    st = shops[sid]['stock']
    for i in ids:
        if i not in st: st.append(i)
for sid, types in COLLECT.items():
    b = shops[sid].setdefault('buys', [])
    for t in types:
        if t not in b: b.append(t)
save('shops', shops)

# a few people are especially fond of the new things
npcs = load('npcs')
LIKES = {"inga": ["bouquet", "ribbon_silk"], "astrid": ["poem_book", "candle_scented"], "sigrid": ["sausage", "ham"], "roan": ["cider", "old_coin"], "kael": ["figurine", "arrowhead"],
         "harald": ["cheese", "sausage"], "solveig": ["honey", "music_box"], "einar": ["fossil_shell", "fossil_fern", "beetle_jewel"], "helga": ["candle_scented", "bouquet"],
         "ves_mirella": ["sea_glass", "glass_bead", "perfume"], "ves_leandro": ["ancient_key", "old_coin"], "ves_celeste": ["music_box", "bouquet", "ribbon_silk"],
         "au_julia": ["imperial_seal", "old_coin"], "au_lucius": ["poem_book", "imperial_seal"], "au_gaius": ["ham", "salted_pork"], "au_vera": ["honey", "egg"],
         "syl_nimue": ["moth_moon", "wildflower", "bouquet"], "syl_faelan": ["music_box", "firefly_jar"], "syl_lirael": ["beetle_jewel", "figurine"]}
for k, add in LIKES.items():
    if k in npcs:
        for i in add:
            if i not in npcs[k]["likes"]: npcs[k]["likes"].append(i)
save('npcs', npcs)
print('goods: %d items, %d furniture; shelves %d shops' % (len(GOODS), len(FURN), len(SHELF)))

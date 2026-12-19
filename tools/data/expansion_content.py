"""v0.15 content tables: monsters, items, shops, factions, quests (data/quests.json), library books (data/books.json)
and the wardrobe (data/style.json). Called by add_expansion.py."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def J(name): return json.load(open(os.path.join(ROOT, 'data', name)))
def W(name, d): json.dump(d, open(os.path.join(ROOT, 'data', name), 'w'), ensure_ascii=False, indent=1)

# ======================================================================= monsters
MONSTERS = {
    'giant_crab': {"name": "거대 집게게", "sheet": "mon_crab", "size": 48, "hp": 30, "dmg": 8, "speed": 40, "ai": "lunge", "aggro": 90, "reach": 30, "windup": 0.6, "cool": 1.5,
                   "xp": 5, "loot": [["crab_shell", 1, 0.9], ["crab_meat", 1, 0.8]], "danger_drop": 0.05, "radius": 7.0},
    'spider': {"name": "숲거미", "sheet": "mon_spider", "size": 48, "hp": 24, "dmg": 9, "speed": 68, "ai": "lunge", "aggro": 140, "reach": 40, "windup": 0.45, "cool": 1.3,
               "xp": 6, "loot": [["spider_silk", 1, 0.8], ["venom_sac", 1, 0.4]], "danger_drop": 0.1, "pack": True, "radius": 6.0},
    'bear': {"name": "불곰", "sheet": "mon_bear", "size": 64, "hp": 150, "dmg": 21, "speed": 58, "ai": "charge", "aggro": 90, "reach": 80, "windup": 0.85, "cool": 2.2,
             "xp": 22, "loot": [["bear_pelt", 1, 1.0], ["bear_claw", 2, 0.8], ["meat", 3, 1.0]], "danger_drop": 0.4, "neutral": True, "radius": 11.0},
    'frost_wolf': {"name": "서리늑대", "sheet": "mon_frost_wolf", "size": 48, "hp": 40, "dmg": 12, "speed": 74, "ai": "lunge", "aggro": 140, "reach": 50, "windup": 0.5, "cool": 1.5,
                   "xp": 9, "loot": [["frost_pelt", 1, 0.9], ["fang", 1, 1.0], ["meat", 1, 0.5]], "danger_drop": 0.15, "pack": True, "radius": 7.0},
    'troll': {"name": "바위 트롤", "sheet": "humanoid", "look": {"body": "troll", "outfit": "rags", "hair": ""}, "weapon": "", "scale": 1.7, "size": 64, "hp": 280, "dmg": 26,
              "speed": 44, "ai": "fighter", "aggro": 130, "reach": 30, "windup": 0.85, "cool": 1.9, "xp": 45, "loot": [["troll_hide", 1, 1.0], ["coin_pouch", 1, 0.6], ["gem", 1, 0.4]],
              "danger_drop": 1.0, "flee_hp": 0.0, "boss": True, "radius": 10.0},
    'draugr': {"name": "드라우그", "sheet": "humanoid", "look": {"body": "draugr", "outfit": "chain", "hair": "long", "hair_color": "gray"}, "weapon": "w_axe", "size": 32, "hp": 70,
               "dmg": 13, "speed": 50, "ai": "fighter", "aggro": 150, "reach": 22, "windup": 0.55, "cool": 1.2, "xp": 12,
               "loot": [["draugr_ring", 1, 0.55], ["barrow_trinket", 1, 0.25], ["coin_pouch", 1, 0.2]], "danger_drop": 0.3, "flee_hp": 0.0},
    'draugr_lord': {"name": "까마귀바위의 군주", "sheet": "humanoid", "look": {"body": "draugr", "outfit": "viking", "hair": "long_beard", "hair_color": "white", "hat": "horned_helm"},
                    "weapon": "w_sword_steel", "scale": 1.35, "size": 48, "hp": 420, "dmg": 25, "speed": 56, "ai": "fighter", "aggro": 170, "reach": 26, "windup": 0.5, "cool": 1.1,
                    "xp": 90, "loot": [["draugr_crown", 1, 1.0], ["draugr_ring", 2, 1.0], ["gem", 2, 1.0]], "danger_drop": 2.0, "flee_hp": 0.0, "boss": True, "radius": 8.0},
    'sea_raider': {"name": "바다 약탈자", "sheet": "humanoid", "look": {"body": "human", "outfit": "viking", "hair": "braid", "hair_color": "black", "hat": "bandana"}, "weapon": "w_axe",
                   "size": 32, "hp": 50, "dmg": 11, "speed": 60, "ai": "fighter", "aggro": 150, "reach": 21, "windup": 0.45, "cool": 1.0, "xp": 0,
                   "loot": [["coin_pouch", 1, 0.7], ["seax", 1, 0.15], ["amber", 1, 0.3]], "danger_drop": 0.0, "flee_hp": 0.15, "human": True},
}

# ======================================================================= items
def it(name, type_, price, desc, **kw):
    d = {"name": name, "type": type_, "price": price, "weight": kw.pop('weight', 0.3), "desc": desc}
    d.update(kw); return d

ITEMS = {
    # materials & valuables from the new lands
    'crab_shell': it('게 껍데기', 'material', 9, '단단하고 가볍다. 갑옷장이들이 산다.', icon='shell'),
    'crab_meat': it('게살', 'food', 7, '구우면 달다. 날로 먹어도 배는 찬다.', icon='meat', use={"food_h": 8}),
    'spider_silk': it('거미줄 실', 'material', 14, '엘프 직조공이 탐내는 질긴 실.', icon='silk'),
    'venom_sac': it('독주머니', 'material', 12, '약사와 연금술사가 쓴다.', icon='gel_mut'),
    'bear_pelt': it('곰 가죽', 'material', 38, '두껍고 따뜻하다.', icon='pelt_boar', weight=3),
    'bear_claw': it('곰 발톱', 'material', 10, '사냥 증표. 섬사람들은 목걸이로 건다.', icon='claw'),
    'frost_pelt': it('서리늑대 가죽', 'material', 26, '눈처럼 흰 털. 섬 교역상이 좋은 값을 쳐 준다.', icon='pelt_wolf', weight=1.5),
    'troll_hide': it('트롤 가죽', 'material', 70, '돌처럼 굳은 가죽. 토르게일이 이걸로 무언가 만들 수 있다고 한다.', icon='hide_troll', weight=4),
    'draugr_ring': it('드라우그의 반지', 'valuable', 28, '차가운 은반지. 손가락에서 떨어지지 않으려 한 흔적이 있다.', icon='ring_cold', weight=0.1),
    'draugr_crown': it('고분 군주의 관', 'valuable', 260, '까마귀바위의 군주가 쓰던 녹슨 왕관. 야를에게 가져가야 한다.', icon='crown', weight=1),
    'amber': it('호박(琥珀)', 'valuable', 30, '바닷가에서 줍는 송진 보석. 섬의 화폐나 다름없다.', icon='amber', weight=0.1),
    'frostmoss': it('서리이끼', 'material', 6, '섬의 바위에서 자라는 푸른 이끼. 룬 예언자가 쓴다.', icon='frostmoss', weight=0.1),
    'moonpetal': it('달꽃잎', 'material', 8, '엘프 야영지 주변에만 피는 꽃. 밤에 희미하게 빛난다.', icon='moonpetal', weight=0.1),
    'rune_charm': it('룬 부적', 'valuable', 45, '볼바가 새긴 부적. 지니고 있으면 마음이 차분해진다.', icon='charm', weight=0.1),
    # food & drink
    'mead': it('꿀술', 'drink', 4, '섬사람들의 달고 독한 술.', icon='mead', use={"water_h": 6, "st": 18}),
    'fish_dried': it('말린 생선', 'food', 5, '오래 간다. 뱃사람의 양식.', icon='fish_dried', use={"food_h": 10}),
    'elven_bread': it('엘프 여행빵', 'food', 12, '한 조각이면 하루를 걷는다.', icon='bread', use={"food_h": 24, "st": 20}),
    'elf_tonic': it('달샘 강장제', 'potion', 30, '달샘 물과 달꽃잎으로 만든 약. 몸과 마음이 함께 낫는다.', icon='potion_mp', use={"hp": 30, "mp": 20, "st": 30}),
    # weapons
    'axe_bearded': it('턱수염 도끼', 'weapon', 160, '섬의 대장장이가 벼린 긴 날 도끼. 무겁지만 한 방이 크다.', icon='axe', weight=5,
                      weapon={"dmg": 17, "speed": 0.78, "reach": 23, "stamina": 18, "sprite": "w_axe"}),
    'seax': it('색스 단검', 'weapon', 55, '외날 단검. 빠르고 날카롭다.', icon='dagger', weight=1,
               weapon={"dmg": 8, "speed": 1.35, "reach": 17, "stamina": 7, "sprite": "w_dagger"}),
    'sword_viking': it('바이킹 장검', 'weapon', 240, '물결무늬 강철. 섬에서도 귀한 검.', icon='sword_steel', weight=3,
                       weapon={"dmg": 15, "speed": 1.05, "reach": 24, "stamina": 12, "sprite": "w_sword_steel"}),
    'elf_blade': it('엘프 곡검', 'weapon', 210, '가볍게 휘어진 칼. 숲의 사람들이 신뢰의 증표로 준다.', icon='sword_steel', weight=1.5,
                    weapon={"dmg": 12, "speed": 1.3, "reach": 23, "stamina": 8, "sprite": "w_sword_steel"}),
}
# books carried as items (quest, shop)
ITEMS['book_elf_songs'] = it('엘프 노래책 (사본)', 'book', 40, '세렌디엘이 잃어버린 노래들을 옮겨 적은 사본.', icon='book_magic', book={"hours": 1, "prof": "humanist", "xp": 3, "notes": 1})
ITEMS['book_saga'] = it('링홀름 사가', 'book', 35, '외른이 부르는 섬의 영웅담을 받아 적은 책.', icon='book_old', book={"hours": 2, "prof": "humanist", "xp": 5, "notes": 1})
ITEMS['book_stars'] = it('서리바다 별자리표', 'book', 45, '솔리 교수의 관측 기록.', icon='book', book={"hours": 2, "prof": "scholar", "xp": 6, "notes": 3})
ITEMS['book_law'] = it('룬하임 법전 요약', 'book', 30, '법과대학 신입생의 필독서.', icon='book_red', book={"hours": 2, "prof": "politician", "xp": 5, "notes": 1})

# ---------------- clothing (armor items that set the outfit), hats, dyes
CLOTHES = [
    # id, name, outfit, price, def, desc, icon
    ('cloth_viking', '섬사람 가죽옷', 'viking', 60, 1.5, '털가죽을 덧댄 섬사람의 옷.', 'cloth_fur'),
    ('cloth_fur_coat', '털외투', 'fur_coat', 110, 1.0, '서리바다의 바람도 막는다.', 'cloth_fur'),
    ('armor_shieldmaiden', '방패처녀 사슬옷', 'shieldmaiden', 220, 3.5, '바다빛 덧옷을 걸친 사슬 갑옷.', 'armor_chain'),
    ('cloth_jarl', '야를의 예복', 'jarl', 480, 1.0, '진홍 옷에 털망토. 입으면 섬사람들이 길을 비킨다.', 'cloth_gown'),
    ('cloth_skald', '스칼드의 망토옷', 'skald', 70, 0.5, '노래하는 이의 황토색 옷.', 'cloth'),
    ('cloth_seer', '예언자의 로브', 'seer_robe', 150, 0.5, '룬을 수놓은 자주색 로브.', 'cloth_gown'),
    ('cloth_sailor', '뱃사람 옷', 'sailor', 25, 0.0, '소매를 걷은 리넨 셔츠.', 'cloth'),
    ('cloth_captain', '선장 외투', 'captain_coat', 140, 0.5, '놋쇠 단추의 남색 외투.', 'cloth'),
    ('cloth_elf_ranger', '엘프 레인저 옷', 'elf_ranger', 160, 2.0, '숲빛 망토. 숲에서 눈에 덜 띈다.', 'cloth_elf'),
    ('cloth_elf_robe', '엘프 장로의 로브', 'elf_robe', 260, 0.5, '은빛 실로 짠 흰 로브.', 'cloth_elf'),
    ('cloth_elf_gown', '엘프 드레스', 'elf_gown', 200, 0.0, '바다빛 천에 금실 끈.', 'cloth_elf'),
    ('cloth_scholar', '학자 가운', 'gown_scholar', 90, 0.0, '대학 교수진의 검은 가운.', 'cloth_gown'),
    ('cloth_doublet', '더블릿', 'doublet', 130, 0.5, '어깨가 부푼 도시 신사의 옷.', 'cloth'),
    ('cloth_merchant', '상인 외투', 'merchant_coat', 95, 0.5, '주머니가 많다.', 'cloth'),
    ('cloth_noble_gown', '귀부인 드레스', 'noble_gown', 420, 0.0, '털 숄을 두른 자주색 드레스.', 'cloth_gown'),
    ('cloth_monk', '수도사 옷', 'monk', 20, 0.0, '거친 갈색 천에 밧줄 띠.', 'cloth'),
    ('armor_gambeson', '누비 갑옷', 'gambeson', 75, 2.0, '천을 겹겹이 누빈 값싼 갑옷.', 'armor_leather'),
    ('cloth_bard', '음유시인 옷', 'bard', 85, 0.0, '장밋빛 조끼와 짧은 망토.', 'cloth'),
    ('cloth_summer', '여름 드레스', 'summer_dress', 60, 0.0, '하늘색 가벼운 옷.', 'cloth'),
    ('cloth_ranger_coat', '숲 사냥꾼 외투', 'ranger_coat', 150, 2.5, '이끼색 외투에 가죽 끈.', 'armor_leather'),
    ('cloth_festival', '축제 옷', 'festival', 70, 0.0, '금빛 조끼. 장터의 날에 어울린다.', 'cloth'),
    ('cloth_black_coat', '검은 외투', 'black_coat', 180, 1.0, '밤거리에 녹아드는 긴 외투.', 'cloth'),
    ('cloth_tunic_ochre', '황토색 튜닉', 'tunic_ochre', 20, 0.0, '흙빛이지만 밝다.', 'cloth'),
    ('cloth_tunic_sky', '하늘색 튜닉', 'tunic_sky', 22, 0.0, '맑은 날 같은 색.', 'cloth'),
    ('cloth_tunic_plum', '자두색 튜닉', 'tunic_plum', 24, 0.0, '염료값이 비싼 색.', 'cloth'),
    ('cloth_tunic_rust', '녹빛 튜닉', 'tunic_rust', 20, 0.0, '대장장이 동네에서 흔한 색.', 'cloth'),
    ('dress_plum', '자두색 드레스', 'dress_plum', 45, 0.0, '', 'cloth_gown'),
    ('dress_gold', '금빛 드레스', 'dress_gold', 70, 0.0, '', 'cloth_gown'),
    ('dress_snow', '눈빛 드레스', 'dress_snow', 65, 0.0, '', 'cloth_gown'),
    ('robe_mage_red', '진홍 마법사 로브', 'robe_mage_red', 140, 0.5, '불 계열을 좋아하는 마법사들이 입는다.', 'armor_robe'),
    ('robe_mage_white', '서리 마법사 로브', 'robe_mage_white', 160, 0.5, '얼음처럼 흰 로브.', 'armor_robe'),
]
for (iid, nm, outfit, price, df, desc, icon) in CLOTHES:
    armor = {"def": df, "outfit": outfit}
    if outfit in ('robe_mage_red', 'robe_mage_white'): armor['mana'] = 8
    ITEMS[iid] = it(nm, 'armor', price, desc or '옷.', icon=icon, weight=2 if df >= 2 else 1, armor=armor)

HATS = [
    ('hat_fur', '털모자', 'fur_hat', 35, '섬사람들의 둥근 털모자.', 'hat_fur'),
    ('hat_feather', '깃털 모자', 'feather_cap', 40, '붉은 깃털이 달린 초록 모자.', 'hat_fancy'),
    ('hat_silver_circlet', '은 머리띠', 'silver_circlet', 180, '엘프 장인이 만든 은 서클릿.', 'circlet'),
    ('hat_gold_crown', '금관 (장식용)', 'gold_crown', 900, '진짜 금이다. 쓰고 다니면 오해를 산다.', 'crown'),
    ('hat_horned', '뿔 투구 (장식용)', 'horned_helm', 120, '실전에서 뿔은 거추장스럽다. 그래도 멋있다.', 'helm_horn'),
    ('hat_straw', '밀짚모자', 'straw_hat', 8, '농부와 어부의 친구.', 'hat'),
    ('hat_scholar', '학사모', 'scholar_cap', 30, '대학 교수진과 졸업생이 쓴다.', 'hat'),
    ('hat_beret', '베레모', 'beret', 28, '포도주색 베레모. 예술가 흉내를 내기 좋다.', 'hat_fancy'),
    ('hat_flower', '꽃관', 'flower_crown', 15, '엘프 처녀들이 엮는다.', 'moonpetal'),
    ('hat_bandana', '두건', 'bandana', 6, '뱃사람의 붉은 두건.', 'hat_fancy'),
    ('hat_headband', '머리끈', 'headband', 5, '머리카락이 눈을 가리지 않게.', 'hat_fancy'),
    ('hat_wide', '챙 넓은 모자', 'wide_hat', 55, '놋쇠 띠를 두른 검은 모자.', 'hat'),
    ('hat_hood_fur', '털 두건', 'hood_fur', 60, '눈보라 속 예언자의 두건.', 'hat_fur'),
]
for (iid, nm, hat, price, desc, icon) in HATS:
    ITEMS[iid] = it(nm, 'hat', price, desc, icon=icon, weight=0.3, hat=hat)

DYES = [('dye_crimson', '진홍 염료', 'crimson', [1.0, 0.55, 0.55]), ('dye_sky', '하늘 염료', 'sky', [0.62, 0.8, 1.0]), ('dye_forest', '숲빛 염료', 'forest', [0.6, 0.95, 0.6]),
        ('dye_gold', '황금 염료', 'gold', [1.0, 0.9, 0.5]), ('dye_plum', '자두 염료', 'plum', [0.88, 0.62, 1.0]), ('dye_snow', '표백제', 'snow', [1.25, 1.25, 1.25]),
        ('dye_char', '먹물 염료', 'char', [0.6, 0.6, 0.66]), ('dye_rose', '장미 염료', 'rose', [1.0, 0.72, 0.8])]
for (iid, nm, col, rgb) in DYES:
    ITEMS[iid] = it(nm, 'dye', 25 if col not in ('gold', 'plum') else 40, '입고 있는 옷을 이 색으로 물들인다 (한 번 쓰면 사라진다).', icon='dye', weight=0.2, dye=col, rgb=rgb)
ITEMS['dye_wash'] = it('세탁 비누', 'dye', 4, '옷의 염색을 지워 원래 색으로 되돌린다.', icon='gel', weight=0.2, dye='', rgb=[1, 1, 1])
ITEMS['furn_mirror'] = it('전신 거울', 'furniture', 80, '집에 두면 언제든 옷장과 거울을 쓸 수 있다.', icon='furniture', weight=6)

# ======================================================================= shops
SHOPS = {
    'nimril': {"name": "니므릴의 약초 천막", "buy_markup": 1.0, "sell_markdown": 0.55, "stock": ["potion_hp", "potion_st", "bandage", "elf_tonic", "elven_bread", "moonpetal"],
               "buys": ["herb", "glowcap", "moonpetal", "frostmoss", "venom_sac", "spider_silk"], "fact_gate": {"elf_tonic": "q_elf_1_done"}},
    'elowen': {"name": "엘로웬의 베틀", "buy_markup": 1.0, "sell_markdown": 0.5,
               "stock": ["cloth_elf_ranger", "cloth_elf_gown", "cloth_elf_robe", "cloth_summer", "dress_snow", "hat_silver_circlet", "hat_flower", "hat_headband",
                         "dye_forest", "dye_sky", "dye_snow", "dye_rose", "elf_blade"],
               "buys": ["spider_silk", "armor"], "fact_gate": {"cloth_elf_robe": "q_elf_1_done", "hat_silver_circlet": "q_elf_1_done", "elf_blade": "q_elf_2_done"}},
    'marta': {"name": "소금곶 주막", "buy_markup": 1.0, "sell_markdown": 0.4, "stock": ["ale", "mead", "fish_dried", "stew", "bread", "crab_meat"], "buys": ["food", "meat", "crab_meat"], "room": 6},
    'torgeir': {"name": "토르게일의 대장간", "buy_markup": 1.0, "sell_markdown": 0.5,
                "stock": ["seax", "axe_bearded", "sword_viking", "armor_gambeson", "armor_shieldmaiden", "cloth_viking", "hat_horned"],
                "buys": ["weapon", "armor", "material"], "fact_gate": {"sword_viking": "q_isle_3_done"}},
    'aslaug': {"name": "아스라우그의 교역소", "buy_markup": 1.05, "sell_markdown": 0.6,
               "stock": ["mead", "fish_dried", "cloth_fur_coat", "cloth_viking", "cloth_skald", "cloth_sailor", "hat_fur", "hat_hood_fur", "hat_bandana",
                         "dye_crimson", "dye_char", "dye_gold", "amber", "rune_charm", "cloth_jarl", "hat_gold_crown"],
               "buys": ["material", "valuable", "food"], "fact_gate": {"cloth_jarl": "q_isle_4_done", "hat_gold_crown": "q_isle_4_done"}},
    'heid': {"name": "볼바의 오두막", "buy_markup": 1.0, "sell_markdown": 0.6, "stock": ["rune_charm", "potion_mp", "cloth_seer", "hat_hood_fur", "frostmoss"],
             "buys": ["frostmoss", "crystal", "draugr_ring", "venom_sac"]},
}
ELIN_MORE = ["cloth_doublet", "cloth_merchant", "cloth_noble_gown", "cloth_bard", "cloth_summer", "cloth_festival", "cloth_black_coat", "cloth_scholar", "cloth_monk",
             "cloth_tunic_ochre", "cloth_tunic_sky", "cloth_tunic_plum", "cloth_tunic_rust", "dress_plum", "dress_gold", "dress_snow", "cloth_captain",
             "hat_feather", "hat_beret", "hat_straw", "hat_wide", "hat_scholar", "hat_headband", "hat_bandana",
             "dye_crimson", "dye_sky", "dye_forest", "dye_gold", "dye_plum", "dye_snow", "dye_char", "dye_rose", "dye_wash", "furn_mirror"]

QUESTS = {
    # ---------------- the Ringholm saga
    'q_isle_1': {"name": "바다 건너온 손님", "giver": "halfdan", "region": "링홀름",
                 "offer": "할프단: \"본토 사람이군. 말로 증명할 생각은 마라. 해변의 집게게 넷을 잡아 와. 그 정도면 우리 식탁에 앉을 자격은 된다.\"",
                 "steps": [{"type": "kill", "mon": "giant_crab", "n": 4, "text": "거대 집게게 4마리 처치"}, {"type": "return", "text": "할프단 야를에게 돌아간다"}],
                 "done": "할프단: \"하! 집게에 물린 자국이 제법이군. 앉아라, 손님. 꿀술은 내가 산다.\"",
                 "reward": {"gold": 60, "items": [["mead", 2]], "rel": {"halfdan": 10}, "faction": {"norse": 10}, "xp": {"hunter": 4}}},
    'q_isle_2': {"name": "고분의 불빛", "giver": "halfdan", "region": "스케겐 섬", "requires": ["q_isle_1"],
                 "offer": "할프단: \"스케겐의 고분에서 밤마다 푸른 불이 켜진다. 드라우그 — 무덤에서 일어난 조상들이지. 여섯을 다시 눕히고, 놈들이 낀 반지 셋을 가져와. 반지가 있으면 다시 일어나지 못한다.\"",
                 "steps": [{"type": "kill", "mon": "draugr", "n": 6, "text": "스케겐 섬에서 드라우그 6 처치 (동쪽 부교를 건넌다)"},
                           {"type": "fetch", "item": "draugr_ring", "n": 3, "text": "드라우그의 반지 3개를 가져간다"}, {"type": "return", "text": "할프단 야를에게 돌아간다"}],
                 "done": "할프단: \"차갑군... 이 반지들은 바다에 던지겠다. 너는 이제 손님이 아니라 친구다.\"",
                 "reward": {"gold": 120, "items": [["amber", 2]], "rel": {"halfdan": 15}, "faction": {"norse": 15}, "fame": 3, "xp": {"hunter": 8}}},
    'q_isle_3': {"name": "부교 너머의 트롤", "giver": "halfdan", "region": "스케겐 섬", "requires": ["q_isle_2"],
                 "offer": "할프단: \"스케겐 동쪽 동굴의 바위 트롤이 양을 다 먹어 치웠다. 시그룬이 혼자 가겠다고 우기지만... 네가 가 줘. 놈의 가죽을 증거로.\"",
                 "steps": [{"type": "kill", "mon": "troll", "n": 1, "text": "트롤 동굴의 바위 트롤 처치"}, {"type": "fetch", "item": "troll_hide", "n": 1, "text": "트롤 가죽을 가져간다"},
                           {"type": "return", "text": "할프단 야를에게 돌아간다"}],
                 "done": "할프단: \"트롤 가죽이라니! 외른, 들었나? 새 노래가 필요하겠군. 받아라, 내 대장장이가 벼린 도끼다.\"",
                 "reward": {"gold": 200, "items": [["axe_bearded", 1]], "rel": {"halfdan": 15, "sigrun": 10}, "faction": {"norse": 15}, "fame": 5, "xp": {"hunter": 12}}},
    'q_isle_4': {"name": "까마귀바위의 군주", "giver": "halfdan", "region": "까마귀바위", "requires": ["q_isle_3"],
                 "offer": "할프단: \"모든 드라우그의 뿌리는 까마귀바위에 묻힌 옛 군주다. 볼바 헤이드를 먼저 찾아가. 그 노파는 망자를 다루는 법을 안다.\"",
                 "steps": [{"type": "talk", "npc": "heid", "text": "볼바 헤이드의 조언을 듣는다 (서쪽 오두막)",
                            "line": "헤이드: \"군주는 왕관을 벗기 전엔 죽지 않는다. 쓰러뜨리고, 관을 가져가라. 해가 진 뒤엔 가지 마라 — 그의 병사들이 깨어난다.\""},
                           {"type": "kill", "mon": "draugr_lord", "n": 1, "text": "까마귀바위의 군주 처치 (스케겐 남쪽 모래톱)"},
                           {"type": "fetch", "item": "draugr_crown", "n": 1, "text": "고분 군주의 관을 가져간다"}, {"type": "return", "text": "할프단 야를에게 돌아간다"}],
                 "done": "할프단: \"...끝났군. 백 년 만에 스케겐의 밤이 조용해지겠어. 링홀름의 친구여, 연회장의 자리는 언제나 네 것이다.\"",
                 "reward": {"gold": 400, "items": [["hat_horned", 1], ["sword_viking", 1]], "rel": {"halfdan": 25, "heid": 10, "orn": 10}, "faction": {"norse": 30}, "fame": 10,
                            "fact": "isle_friend", "title": "링홀름의 친구"}},
    'q_seer_moss': {"name": "서리이끼", "giver": "heid", "region": "링홀름 섬",
                    "offer": "헤이드: \"부적을 새기려면 서리이끼가 필요해. 바위 그늘에서 여섯 줌.\"",
                    "steps": [{"type": "fetch", "item": "frostmoss", "n": 6, "text": "서리이끼 6개"}, {"type": "return", "text": "볼바 헤이드에게"}],
                    "done": "헤이드: \"좋은 이끼다. 이 부적은 네 몫이야.\"", "reward": {"gold": 30, "items": [["rune_charm", 1]], "rel": {"heid": 10}, "faction": {"norse": 5}}},
    'q_skald_saga': {"name": "스칼드의 목", "giver": "orn", "region": "링홀름", "requires": ["q_isle_2"],
                     "offer": "외른: \"네 이야기로 노래를 짓고 있어! 그런데 목이 말라서... 꿀술 두 잔만?\"",
                     "steps": [{"type": "fetch", "item": "mead", "n": 2, "text": "꿀술 2잔"}, {"type": "return", "text": "외른에게"}],
                     "done": "외른: \"♪ 바다를 건너온 이름 없는 자, 고분의 불을 끄고... ♪ 이 노래는 본토까지 퍼질 거야.\"",
                     "reward": {"items": [["book_saga", 1]], "rel": {"orn": 15}, "fame": 6}},
    'q_aslaug_silk': {"name": "본토의 실", "giver": "aslaug", "region": "링홀름",
                      "offer": "아스라우그: \"본토 숲의 거미줄 실은 섬에서 금값이야. 넷만 구해 줘. 값은 섭섭지 않게.\"",
                      "steps": [{"type": "fetch", "item": "spider_silk", "n": 4, "text": "거미줄 실 4개 (본토 숲의 숲거미)"}, {"type": "return", "text": "아스라우그에게"}],
                      "done": "아스라우그: \"훌륭해. 이건 덤이야 — 섬에선 이게 없으면 귀가 얼어.\"", "reward": {"gold": 90, "items": [["hat_fur", 1]], "rel": {"aslaug": 10}, "faction": {"norse": 5}}},
    'q_sigrun_raiders': {"name": "남쪽 해안의 약탈자", "giver": "sigrun", "region": "스케겐 섬",
                         "offer": "시그룬: \"스케겐 남쪽에 약탈자들이 진을 쳤어. 넷만 쓰러뜨리면 나머지는 도망칠 거야. 같이 갈 배짱 있어?\"",
                         "steps": [{"type": "kill", "mon": "sea_raider", "n": 4, "text": "바다 약탈자 4명 처치"}, {"type": "return", "text": "시그룬에게"}],
                         "done": "시그룬: \"제법이네! 방패처녀의 옷을 입을 자격이 있어. 가져.\"",
                         "reward": {"gold": 50, "items": [["armor_shieldmaiden", 1]], "rel": {"sigrun": 15}, "faction": {"norse": 10}, "xp": {"soldier": 6}}},
    # ---------------- the elves
    'q_elf_1': {"name": "흐려진 달샘", "giver": "serendiel", "region": "엘프 야영지",
                "offer": "세렌디엘: \"달샘이 흐려졌어요. 숲거미들이 물을 더럽히고, 달꽃은 시들고 있지요. 거미 넷을 몰아내고, 달꽃잎 다섯을 모아 주세요.\"",
                "steps": [{"type": "kill", "mon": "spider", "n": 4, "text": "숲거미 4마리 처치 (서쪽·북쪽 숲)"}, {"type": "fetch", "item": "moonpetal", "n": 5, "text": "달꽃잎 5개 (야영지 주변)"},
                          {"type": "return", "text": "세렌디엘에게"}],
                "done": "세렌디엘: \"보세요, 물이 다시 달을 비추네요. 도시의 사람이 이걸 해 줄 줄은 몰랐어요. 엘로웬과 니므릴에게도 말해 둘게요.\"",
                "reward": {"gold": 50, "items": [["elf_tonic", 2]], "rel": {"serendiel": 15, "nimril": 10, "elowen": 10}, "faction": {"elves": 20}, "fact": "moonwell_clear"}},
    'q_elf_2': {"name": "잃어버린 노래", "giver": "serendiel", "region": "공공 도서관", "requires": ["q_elf_1"],
                "offer": "세렌디엘: \"오래전 우리 노래책 한 권이 룬하임으로 팔려 갔어요. 도서관에 사본이 남아 있을지도 몰라요.\"",
                "steps": [{"type": "fetch", "item": "book_elf_songs", "n": 1, "text": "도서관 '이야기·시' 서가에서 엘프 노래책을 필사해 온다"}, {"type": "return", "text": "세렌디엘에게"}],
                "done": "세렌디엘: \"...이 노래, 내 어머니가 부르던 거예요. 고마워요. 이건 우리 일족이 친구에게만 주는 칼이에요 — 엘로웬에게서 받아 가요.\"",
                "reward": {"items": [["hat_silver_circlet", 1]], "rel": {"serendiel": 20}, "faction": {"elves": 15}, "fame": 3, "xp": {"humanist": 6}}},
    'q_elf_ranger': {"name": "레인저의 시험", "giver": "taurien", "region": "엘프 야영지",
                     "offer": "타우리엔: \"숲에서 살아남는 법을 알고 싶어? 늑대 다섯. 혼자서. 그럼 인정해 주지.\"",
                     "steps": [{"type": "kill", "mon": "wolf", "n": 5, "text": "숲늑대 5마리 처치"}, {"type": "return", "text": "타우리엔에게"}],
                     "done": "타우리엔: \"...나쁘지 않아. 이 옷을 입어. 숲이 너를 덜 경계할 거야.\"",
                     "reward": {"gold": 40, "items": [["cloth_elf_ranger", 1]], "rel": {"taurien": 15}, "faction": {"elves": 10}, "xp": {"hunter": 10}}},
    # ---------------- campus and city
    'q_campus_mut': {"name": "변이 표본", "giver": "margret", "region": "룬하임 대학",
                     "offer": "마르그레트: \"에이나르 교수와 내가 변이의 원인을 놓고 내기를 했어요. 변이 젤 두 개만 구해 주면 이길 수 있어요!\"",
                     "steps": [{"type": "fetch", "item": "gel_mut", "n": 2, "text": "변이 젤 2개"}, {"type": "return", "text": "마르그레트 교수에게"}],
                     "done": "마르그레트: \"이 결정 구조 좀 봐요... 이건 오염이 아니라 적응이에요! 연구비 일부는 당신 몫이에요.\"",
                     "reward": {"gold": 60, "rel": {"margret": 15}, "faction": {"university": 8}, "xp": {"scholar": 10}}},
    'q_campus_star': {"name": "떠돌이별", "giver": "soli", "region": "남쪽 해안",
                      "offer": "솔리: \"서리바다 위에 떠돌이별이 뜬다는 기록이 있어요. 밤에 소금곶 등대 앞에서 남쪽 하늘을 봐 주실래요? 저는 강의가 있어서...\"",
                      "steps": [{"type": "visit", "anchor": "harbor_pier", "r": 80, "night": True, "text": "밤(21~4시)에 소금곶 부두에서 하늘을 관측한다",
                                 "line": "남쪽 수평선 위, 다른 별들 사이를 천천히 미끄러지는 붉은 빛이 있다. 위치를 적어 두었다."}, {"type": "return", "text": "솔리 교수에게"}],
                      "done": "솔리: \"붉은빛, 동남쪽에서 서쪽으로... 정확해요! 이걸로 논문을 쓸 수 있겠어요. 이 별자리표를 가져가세요.\"",
                      "reward": {"gold": 50, "items": [["book_stars", 1]], "rel": {"soli": 15}, "faction": {"university": 6}, "xp": {"scholar": 8}}},
    'q_campus_clinic': {"name": "빈민가 왕진", "giver": "dorothea", "region": "까마귀 골목",
                        "offer": "도로테아: \"빈민가에 열병이 돌아요. 대학은 약값을 대 주지 않아요. 치유 물약 셋만 기부해 줄 수 있나요?\"",
                        "steps": [{"type": "fetch", "item": "potion_hp", "n": 3, "text": "치유 물약 3개"}, {"type": "return", "text": "도로테아 교수에게"}],
                        "done": "도로테아: \"이걸로 아이 셋은 살릴 수 있어요. 당신 이름은 빈민가에서 오래 기억될 거예요.\"",
                        "reward": {"gold": 30, "rel": {"dorothea": 20}, "faction": {"citizens": 10, "university": 4}, "fame": 4, "xp": {"scholar": 6}}},
    'q_parl_gallery': {"name": "의회 방청", "giver": "egil", "region": "룬하임 의사당",
                       "offer": "에길 의장: \"시민이 의회를 지켜봐야 의원들이 정신을 차리지. 회기 중에 방청석에 한 번 앉아 보게. (회기: 사흘마다, 10~13시)\"",
                       "steps": [{"type": "visit", "anchor": "parl_gallery", "r": 40, "session": True, "text": "회기 중에 의사당 방청석에 앉는다",
                                  "line": "의원들이 세율을 두고 고성을 주고받는다. 의장이 망치를 두드린다. 시민 몇이 당신 옆에서 혀를 찬다."},
                                 {"type": "return", "text": "에길 의장에게"}],
                       "done": "에길: \"어땠나? 시끄럽지? 그래도 칼보다는 낫지. 정치에 뜻이 있다면 오딜을 찾아가 보게.\"",
                       "reward": {"gold": 20, "rel": {"egil": 10}, "faction": {"council": 6}, "xp": {"politician": 5}}},
    'q_harbor_crabs': {"name": "부두의 집게발", "giver": "ulf", "region": "소금곶 항구",
                       "offer": "울프: \"해안의 집게게들이 그물을 다 끊어 놓는다. 셋만 잡아 주면 바다까마귀호 뱃삯은 평생 공짜로 해 주지.\"",
                       "steps": [{"type": "kill", "mon": "giant_crab", "n": 3, "text": "거대 집게게 3마리 처치 (남쪽 해안)"}, {"type": "return", "text": "항만 관리인 울프에게"}],
                       "done": "울프: \"약속은 약속이지. 브란드에게 말해 두겠다. 이제 배는 공짜다.\"",
                       "reward": {"gold": 30, "rel": {"ulf": 10, "brand": 5}, "fact": "free_passage", "xp": {"hunter": 3}}},
    'q_brand_amber': {"name": "선장의 호박", "giver": "brand", "region": "헤임스카르",
                      "offer": "브란드: \"마누라 생일이야. 호박 셋으로 목걸이를 만들어 주고 싶은데... 섬 해변에서 줍거나 아스라우그에게 사 와 줘.\"",
                      "steps": [{"type": "fetch", "item": "amber", "n": 3, "text": "호박 3개"}, {"type": "return", "text": "브란드 선장에게"}],
                      "done": "브란드: \"고맙네! 이 모자 가져가. 선장 모자는 아니지만 바닷바람엔 그만이지.\"",
                      "reward": {"gold": 60, "items": [["hat_wide", 1]], "rel": {"brand": 15}}},
}

def main():
    m = J('monsters.json'); m.update(MONSTERS); W('monsters.json', m)
    d = J('items.json')
    items = d.get('items', d)
    items.update(ITEMS)
    W('items.json', d)
    s = J('shops.json'); s.update(SHOPS)
    for x in ELIN_MORE:
        if x not in s['elin']['stock']: s['elin']['stock'].append(x)
    for k in ('hat', 'dye'):
        if k not in s['elin']['buys']: s['elin']['buys'].append(k)
    s['elin']['name'] = '엘린의 재단소 (옷·모자·염료·이발)'
    W('shops.json', s)
    b = J('balance.json')
    b['factions'].update({'elves': '엘프 일족', 'norse': '헤임스카르 섬사람'})
    W('balance.json', b)
    W('quests.json', QUESTS)
    import expansion_books, expansion_style
    W('books.json', expansion_books.BOOKS)
    W('style.json', expansion_style.STYLE)

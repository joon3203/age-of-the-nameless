"""v0.15 content: interiors, NPCs, monsters, items, shops, factions for the expansion
(elf camp, parliament, campus & colleges, bigger magic school & library, harbour, Heimskar Isles).
Idempotent: run from the repo root with  python3 tools/data/add_expansion.py
Quests, books and cosmetics live in their own files written by expansion_quests.py / expansion_books.py / expansion_style.py.
"""
import json, os, random
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def J(name): return json.load(open(os.path.join(ROOT, 'data', name)))
def W(name, d): json.dump(d, open(os.path.join(ROOT, 'data', name), 'w'), ensure_ascii=False, indent=1)

# ======================================================================= interiors
def lecture_hall(color_wall=1, floor=(5, 0), alt=(4, 0), extra_props=(), w=22, h=15):
    """A lecture hall: blackboard and podium at the top, desks in two blocks with a centre aisle, ~20 seats."""
    props = [["blackboard", 9, 0], ["podium", 10, 3], ["bookshelf", 0, 0], ["bookshelf", 19, 0], ["torch", 6, 0], ["torch", 15, 0],
             ["wall_banner", 3, 0], ["wall_banner", 17, 0], ["desk", 18, 3], ["chair", 19, 4]]
    seated = []
    rows = [6, 8, 10, 12]
    for ry in rows:
        for sx in (2, 4, 6, 8, 13, 15, 17, 19):
            if ry == 12 and sx in (8, 13): continue
            props.append(["chair", sx, ry])
            seated.append([sx, ry, "student", 1, "day"])
    props += list(extra_props)
    return {"w": w, "h": h, "floor": list(floor), "floor_alt": list(alt), "wall": color_wall, "light": [0.96, 0.93, 0.88],
            "props": props, "seated": seated[:22]}

COLLEGES = {
    # id: (name, wall, extra props, departments [(dept_id, dept_name)])
    'col_humanities': ('인문대학', 1, [["scroll_rack", 1, 4], ["tapestry", 12, 0]], [('philosophy', '철학과'), ('history', '역사학과'), ('literature', '문학과')]),
    'col_science': ('자연과학대학', 4, [["globe", 1, 4], ["telescope", 20, 6]], [('mathematics', '수학과'), ('physics', '자연철학과'), ('astronomy', '천문학과')]),
    'col_theology': ('신학대학', 2, [["altar", 1, 3], ["scroll_rack", 20, 6]], [('theology', '신학과'), ('runes', '룬학과')]),
    'col_life': ('생명과학대학', 1, [["plant_pot", 1, 4], ["plant_pot", 20, 6], ["cauldron", 1, 7]], [('biology', '생물학과'), ('herbalism', '약초학과')]),
    'col_medicine': ('의과대학', 4, [["skeleton", 1, 4], ["potion_shelf", 20, 6], ["bed_plain", 1, 8]], [('medicine', '의학과'), ('pharmacy', '약학과')]),
    'col_law': ('법과대학', 3, [["tapestry", 12, 0], ["scroll_rack", 1, 4]], [('law', '법학과'), ('politics', '정치학과')]),
}

def interiors():
    d = J('interiors.json')
    for cid, (nm, wall, extra, depts) in COLLEGES.items():
        it = lecture_hall(wall, extra_props=extra)
        it['anchors'] = {cid + '_podium': [11, 3], cid + '_office': [19, 5]}   # behind the podium (not inside it)
        it['use'] = [{"kind": "college_lecture", "x": 11, "y": 5, "college": cid, "label": "강의 듣기"},
                     {"kind": "college_board", "x": 4, "y": 4, "college": cid, "label": "%s 시간표" % nm}]
        d[cid] = it
    # parliament: speaker's bench, a horseshoe of benches, a public gallery at the back
    props = [["throne", 11, 1], ["podium", 10, 4], ["tapestry", 4, 0], ["tapestry", 17, 0], ["wall_banner", 8, 0], ["wall_banner", 15, 0],
             ["torch", 2, 0], ["torch", 21, 0], ["rug_red", 9, 6], ["rug_red", 12, 6]]
    seated = []
    for (x, y) in ((3, 4), (5, 4), (17, 4), (19, 4), (3, 6), (5, 6), (17, 6), (19, 6), (3, 8), (5, 8), (17, 8), (19, 8)):
        props.append(["pew", x - 1, y]); seated.append([x, y, "mp", 2 if x < 11 else 3, "session"])
    for x in range(4, 20, 3):
        props.append(["pew", x, 12]); seated.append([x + 1, 12, "reader", 1, "session"])
    d['parliament'] = {"w": 24, "h": 15, "floor": [4, 0], "floor_alt": [5, 0], "wall": 4, "light": [1.0, 0.92, 0.82], "props": props, "seated": seated[:20],
                       "anchors": {"parl_speaker": [12, 4], "parl_floor": [12, 7], "parl_gallery": [12, 13], "parl_clerk": [20, 10],
                                   **{"parl_seat_%d" % i: p for i, p in enumerate(([7, 5], [7, 7], [15, 5], [15, 7], [7, 9], [15, 9], [11, 9]))}},
                       "use": [{"kind": "parliament", "x": 12, "y": 6, "label": "발언대 (법안 상정)"}, {"kind": "gallery", "x": 12, "y": 12, "label": "방청석 (의회 소식)"}]}
    # magic school: much bigger — classroom, rune circle, alchemy corner, duelling yard, dormitory
    props = [["blackboard", 2, 0], ["lectern", 4, 3], ["runecircle", 12, 4], ["desk", 22, 2], ["bookshelf", 8, 0], ["bookshelf", 18, 0], ["bookshelf", 26, 4],
             ["cauldron", 20, 8], ["cauldron", 23, 8], ["potion_shelf", 26, 7], ["target", 25, 12], ["target", 21, 13], ["torch", 6, 0], ["torch", 14, 0], ["torch", 22, 0],
             ["rug_purple", 11, 9], ["bed_blue", 1, 11], ["bed_blue", 3, 11], ["bed_blue", 5, 11], ["bed_blue", 7, 11], ["tapestry", 11, 0], ["globe", 16, 2], ["telescope", 26, 1]]
    seated = []
    for ry in (5, 7):
        for sx in (1, 3, 5, 7):
            props.append(["chair", sx, ry]); seated.append([sx, ry, "pupil", 1, "day"])
    for sx in (13, 15, 17):
        seated.append([sx, 12, "pupil", 1, "day"])
    d['mage'] = {"w": 28, "h": 16, "floor": [5, 0], "floor_alt": [5, 0], "wall": 3, "light": [0.85, 0.8, 1.0], "props": props, "seated": seated,
                 "anchors": {"mage_lectern": [4, 2], "mage_office": [22, 4], "mage_circle": [14, 7], "mage_quarters": [4, 13], "mage_alchemy": [21, 10]},
                 "use": [{"kind": "runes", "x": 13, "y": 6}, {"kind": "exam_hall", "x": 23, "y": 13}, {"kind": "study", "x": 9, "y": 2, "label": "마법서 서가"}]}
    # library: rows of stacks, reading tables, a copying room
    props = [["counter", 10, 3], ["torch", 6, 0], ["torch", 17, 0], ["rug_blue", 10, 6], ["plant_pot", 23, 13], ["desk", 20, 11], ["scroll_rack", 22, 5]]
    for x in range(0, 24, 2):
        if 9 <= x <= 14: continue
        props.append(["bookshelf", x, 0])
    for x in (0, 2, 4, 6):
        props.append(["bookshelf", x, 4]); props.append(["bookshelf", x, 7])
    for x in (17, 19):
        props.append(["bookshelf", x, 4]); props.append(["bookshelf", x, 7])
    seated = []
    for (tx, ty) in ((9, 9), (13, 9), (9, 12), (13, 12)):
        props += [["table", tx, ty], ["chair", tx - 1, ty], ["chair", tx + 2, ty]]
        seated += [[tx - 1, ty, "reader", 2, "open"], [tx + 2, ty, "reader", 3, "open"]]
    d['library'] = {"w": 24, "h": 15, "floor": [0, 0], "floor_alt": [1, 0], "wall": 1, "light": [1.0, 0.9, 0.75], "props": props, "seated": seated[:7],
                    "anchors": {"library_counter": [11, 2], "library_seat": [10, 11], "library_desk": [21, 13]},
                    "use": [{"kind": "study", "x": 10, "y": 10}, {"kind": "study", "x": 14, "y": 13}, {"kind": "research", "x": 21, "y": 12},
                            {"kind": "steal", "x": 1, "y": 9, "owner": "astrid", "loot": [["book_fire", 1]]},
                            {"kind": "bookshelf", "x": 3, "y": 2, "shelf": "history", "label": "서가: 역사·지리"},
                            {"kind": "bookshelf", "x": 5, "y": 6, "shelf": "nature", "label": "서가: 자연·박물"},
                            {"kind": "bookshelf", "x": 1, "y": 6, "shelf": "craft", "label": "서가: 기술·생활"},
                            {"kind": "bookshelf", "x": 18, "y": 6, "shelf": "arcane", "label": "서가: 마법·룬"},
                            {"kind": "bookshelf", "x": 20, "y": 2, "shelf": "tales", "label": "서가: 이야기·시"},
                            {"kind": "bookshelf", "x": 18, "y": 9, "shelf": "law", "label": "서가: 법·정치·신앙"}]}
    # university main hall: einar's lecture hall gets its students
    u = d['university']
    u['seated'] = [[x, y, "student", 1, "day"] for (x, y) in ((3, 6), (5, 6), (7, 6), (9, 6), (11, 6), (3, 8), (5, 8), (9, 8), (11, 8))]
    # elf hall inside the great tree
    d['elf_hall'] = {"w": 18, "h": 12, "floor": [1, 0], "floor_alt": [1, 0], "wall": 0, "light": [0.78, 0.95, 0.85],
                     "props": [["throne", 8, 1], ["plant_pot", 1, 2], ["plant_pot", 16, 2], ["rug_blue", 7, 5], ["bookshelf", 2, 0], ["bookshelf", 13, 0],
                               ["moonwell", 13, 7], ["bench", 2, 7], ["bench", 2, 9], ["drying_rack", 15, 4], ["torch", 6, 0], ["torch", 11, 0]],
                     "seated": [[3, 7, "elf", 2, "always"], [4, 9, "elf", 2, "always"], [3, 9, "elf", 0, "evening"]],
                     "anchors": {"elf_elder_seat": [9, 4], "elf_hall_floor": [9, 7]},
                     "use": [{"kind": "elf_lore", "x": 14, "y": 9, "label": "달샘의 물을 들여다본다"}, {"kind": "bed", "x": 1, "y": 10, "fee": 0, "owner": "serendiel", "label": "이끼 침상"}]}
    # the jarl's mead hall
    props = [["throne", 12, 1], ["fire_pit", 11, 6], ["long_table", 2, 4], ["long_table", 2, 9], ["long_table", 18, 4], ["long_table", 18, 9],
             ["tapestry", 4, 0], ["tapestry", 20, 0], ["wall_banner", 9, 0], ["wall_banner", 17, 0], ["shield_rack", 1, 1], ["shield_rack", 23, 1],
             ["barrel", 24, 12], ["barrel", 25, 12], ["torch", 7, 0], ["torch", 19, 0]]
    seated = []
    for tx in (2, 18):
        for k in range(4):
            seated.append([tx + k * 1 + k, 4, "norse", 0, "always" if k % 2 == 0 else "evening"])
            seated.append([tx + k * 1 + k, 10, "norse", 1, "evening" if k % 2 == 0 else "always"])
    d['mead_hall'] = {"w": 26, "h": 14, "floor": [0, 0], "floor_alt": [1, 0], "wall": 0, "light": [1.0, 0.78, 0.55], "props": props, "seated": seated,
                      "anchors": {"jarl_throne": [13, 4], "mead_floor": [13, 11], "mead_bench": [6, 7], "skald_spot": [20, 7]},
                      "use": [{"kind": "mead", "x": 24, "y": 11, "label": "꿀술통 (꿀술 3G)"}, {"kind": "stone_table", "x": 6, "y": 7},
                              {"kind": "bed", "x": 1, "y": 12, "fee": 4, "owner": "halfdan", "label": "벤치에서 잔다 (4G)"}]}
    d['seer_hut'] = {"w": 10, "h": 8, "floor": [1, 0], "floor_alt": [1, 0], "wall": 0, "light": [0.75, 0.7, 1.0],
                     "props": [["cauldron", 4, 2], ["scroll_rack", 0, 0], ["plant_pot", 8, 1], ["rug_purple", 3, 4], ["drying_rack", 7, 3]],
                     "anchors": {"seer_seat": [5, 4]}, "use": []}
    props = [["counter", 2, 3], ["fireplace", 9, 0], ["barrel", 0, 2], ["barrel", 0, 3], ["torch", 5, 0], ["torch", 13, 0], ["net_rack", 14, 2], ["rug_red", 8, 6]]
    seated = []
    for (tx, ty) in ((6, 6), (11, 6), (6, 8), (11, 8)):
        props += [["table", tx, ty], ["chair", tx - 1, ty], ["chair", tx + 2, ty]]
        seated += [[tx - 1, ty, "patron", 2, "evening"], [tx + 2, ty, "patron", 3, "always" if tx == 6 else "evening"]]
    d['harbor_tavern'] = {"w": 16, "h": 10, "floor": [0, 0], "floor_alt": [1, 0], "wall": 0, "light": [1.0, 0.84, 0.66], "props": props, "seated": seated,
                          "anchors": {"marta_counter": [3, 2], "harbor_tavern_floor": [9, 5]},
                          "use": [{"kind": "bed", "x": 14, "y": 8, "fee": 6, "owner": "marta"}, {"kind": "stone_table", "x": 8, "y": 7}]}
    W('interiors.json', d)

# ======================================================================= NPCs
def P(fr, to, at): return {"from": fr, "to": to, "at": at}

PROFESSORS = [
    # id, name, race, body, hair, color, college, dept, slot(0..3), personality, gender-ish look
    ('arne', '아르네 교수', 'human', 'human', 'bald_beard', 'gray', 'col_humanities', 'philosophy', 0, 'pedantic'),
    ('signa', '시그나 교수', 'human', 'human2', 'bun', 'black', 'col_humanities', 'history', 1, 'kind'),
    ('eskil', '에스킬 교수', 'elf', 'elf', 'long', 'silver', 'col_humanities', 'literature', 2, 'aloof'),
    ('ragnar', '라그나르 교수', 'dwarf', 'dwarf', 'long_beard', 'red', 'col_science', 'mathematics', 0, 'gruff'),
    ('ida', '이다 강사', 'human', 'human', 'ponytail', 'blond', 'col_science', 'mathematics', 3, 'curious'),
    ('svein', '스바인 교수', 'human', 'human2', 'curly', 'brown', 'col_science', 'physics', 1, 'competitive'),
    ('soli', '솔리 교수', 'elf', 'elf', 'braid', 'white', 'col_science', 'astronomy', 2, 'quiet'),
    ('benedikta', '베네딕타 교수', 'human', 'human', 'bun', 'gray', 'col_theology', 'theology', 0, 'devout'),
    ('ulfhild', '울프힐드 교수', 'elf', 'elf', 'long', 'purple', 'col_theology', 'runes', 2, 'shrewd'),
    ('margret', '마르그레트 교수', 'human', 'human', 'bob', 'red', 'col_life', 'biology', 1, 'curious'),
    ('niels', '닐스 교수', 'elf', 'elf', 'ponytail', 'blond', 'col_life', 'herbalism', 3, 'kind'),
    ('dorothea', '도로테아 교수', 'human', 'human2', 'bun', 'black', 'col_medicine', 'medicine', 0, 'stern'),
    ('karl', '칼 강사', 'human', 'human', 'short', 'brown', 'col_medicine', 'medicine', 2, 'weary'),
    ('per', '페르 교수', 'dwarf', 'dwarf', 'beard', 'gray', 'col_medicine', 'pharmacy', 1, 'jovial'),
    ('gertrud', '게르트루드 교수', 'human', 'human', 'bun', 'white', 'col_law', 'law', 0, 'stern'),
    ('lars', '라스 강사', 'human', 'human2', 'short', 'black', 'col_law', 'law', 3, 'ambitious'),
    ('halvor', '할보르 교수', 'human', 'human', 'beard', 'brown', 'col_law', 'politics', 1, 'sly'),
]
DEPT_NAMES = {d: n for (_, (_, _, _, ds)) in COLLEGES.items() for (d, n) in ds}
SLOTS = [(9, 11), (11, 13), (13, 15), (15, 17)]
COLLEGE_HAT = {'col_humanities': 'red', 'col_science': 'blue', 'col_theology': 'purple', 'col_life': 'green', 'col_medicine': 'teal', 'col_law': 'black'}

def npcs():
    d = J('npcs.json')
    for (pid, nm, race, body, hair, col, cid, dept, slot, pers) in PROFESSORS:
        a, b = SLOTS[slot]
        sch = []
        if a > 8: sch.append(P(8, a, cid + '_office'))
        sch.append(P(a, b, cid + '_podium'))
        if b < 18: sch.append(P(b, 18, cid + '_office' if slot % 2 == 0 else 'campus_quad'))
        sch.append(P(18, 21, 'campus_quad' if slot % 2 else 'library_seat'))
        sch.append(P(21, 8, 'home'))
        d[pid] = {"name": nm, "race": race, "job": "%s %s" % (DEPT_NAMES[dept], '강사' if '강사' in nm else '교수'), "role": "lecturer", "faction": "university",
                  "look": {"body": body, "outfit": "gown_scholar", "hair": hair, "hair_color": col, "hat": "scholar_cap" if slot % 2 == 0 else ""},
                  "home": "dormitory", "personality": pers, "likes": ["book_method", "ale"] if slot % 2 else ["flower", "book_bestiary"], "dislikes": ["gel"],
                  "wealth": 220, "schedule": sch, "college": cid, "dept": dept, "lecture": [a, b],
                  "desire": {"philosophy": "왜 사람이 이름을 원하는지 증명하는 것", "history": "룬하임 건국 연대기를 바로잡는 것", "literature": "엘프 서사시를 인간의 말로 옮기는 것",
                             "mathematics": "돌림판 문제의 해를 찾는 것", "physics": "물레의 힘을 숫자로 적는 것", "astronomy": "서리바다 위의 떠돌이별을 기록하는 것",
                             "theology": "세계수 신앙의 가장 오래된 기도를 찾는 것", "runes": "섬사람들의 룬과 마법학교의 룬이 같은 뿌리임을 밝히는 것",
                             "biology": "변이의 원인을 밝히는 것", "herbalism": "달꽃잎을 도시에서 기르는 것", "medicine": "빈민가에 무료 진료소를 여는 것",
                             "pharmacy": "누구나 살 수 있는 값싼 해열제를 만드는 것", "law": "귀족도 같은 법정에 세우는 것", "politics": "의회가 시민의 목소리를 듣게 만드는 것"}[dept],
                  "values": "배움, 정직", "activity": "강의"}
    elves = {
        'serendiel': {"name": "세렌디엘", "race": "elf", "job": "엘프 장로", "role": "elf_elder", "faction": "elves",
                      "look": {"body": "elf", "outfit": "elf_robe", "hair": "long", "hair_color": "white", "hat": "silver_circlet"}, "home": "elf_tree", "personality": "quiet",
                      "likes": ["moonpetal", "flower", "book_elf_songs"], "dislikes": ["axe", "pelt_wolf"], "wealth": 150,
                      "schedule": [P(6, 9, "elf_well"), P(9, 19, "elf_elder_seat"), P(19, 23, "elf_fire"), P(23, 6, "elf_elder_seat")],
                      "desire": "숲과 도시가 서로를 잊지 않는 것", "core": False},
        'taurien': {"name": "타우리엔", "race": "elf", "job": "엘프 레인저", "role": "elf_ranger", "faction": "elves",
                    "look": {"body": "elf", "outfit": "elf_ranger", "hair": "ponytail", "hair_color": "blond", "hat": ""}, "home": "elf_tree", "personality": "competitive",
                    "likes": ["fang", "pelt_wolf", "meat_cooked"], "dislikes": ["gel_mut"], "wealth": 80,
                    "schedule": [P(6, 12, "elf_range"), P(12, 14, "elf_fire"), P(14, 20, "elf_gate"), P(20, 6, "home")], "desire": "북쪽 숲의 거미 둥지를 모두 불태우는 것", "romance": True},
        'nimril': {"name": "니므릴", "race": "elf", "job": "약초사", "role": "merchant", "faction": "elves",
                   "look": {"body": "elf", "outfit": "elf_gown", "hair": "braid", "hair_color": "red", "hat": "flower_crown"}, "home": "elf_tree", "personality": "kind",
                   "likes": ["herb", "glowcap", "moonpetal"], "dislikes": ["ale"], "wealth": 120,
                   "schedule": [P(7, 21, "elf_well"), P(21, 7, "home")], "desire": "약초 지식을 도시 의사들과 나누는 것"},
        'elowen': {"name": "엘로웬", "race": "elf", "job": "직조공", "role": "merchant", "faction": "elves",
                   "look": {"body": "elf", "outfit": "elf_gown", "hair": "long", "hair_color": "black", "hat": "silver_circlet"}, "home": "elf_tree", "personality": "vain",
                   "likes": ["spider_silk", "flower", "amber"], "dislikes": ["pelt_boar"], "wealth": 200,
                   "schedule": [P(8, 20, "elf_tent"), P(20, 8, "home")], "desire": "룬하임 귀족들이 엘프 옷을 입게 만드는 것", "romance": True},
    }
    harbor = {
        'ulf': {"name": "울프", "race": "human", "job": "항만 관리인", "role": "harbor_master", "faction": "citizens",
                "look": {"body": "human", "outfit": "captain_coat", "hair": "beard", "hair_color": "gray", "hat": "wide_hat"}, "home": "harbor_office", "personality": "dutiful",
                "likes": ["ale", "fish_dried"], "dislikes": ["junk_boot"], "wealth": 260,
                "schedule": [P(6, 18, "harbor_pier"), P(18, 22, "harbor_tavern_floor"), P(22, 6, "home")], "desire": "소금곶을 왕국 최고의 항구로 만드는 것"},
        'brand': {"name": "브란드 선장", "race": "human", "job": "바다까마귀호 선장", "role": "skipper", "faction": "citizens",
                  "look": {"body": "human2", "outfit": "sailor", "hair": "long_beard", "hair_color": "black", "hat": "bandana"}, "home": "boathouse", "personality": "jovial",
                  "likes": ["mead", "ale", "amber"], "dislikes": ["gel"], "wealth": 300,
                  "schedule": [P(6, 19, "harbor_quay"), P(19, 23, "harbor_tavern_floor"), P(23, 6, "home")], "desire": "언젠가 서리바다 끝까지 항해하는 것"},
        'marta': {"name": "마르타", "race": "human", "job": "소금곶 주막 주인", "role": "merchant", "faction": "citizens",
                  "look": {"body": "human", "outfit": "apron", "hair": "curly", "hair_color": "red", "hat": "bandana"}, "home": "harbor_tavern", "personality": "jovial",
                  "likes": ["flower", "fish_trout"], "dislikes": ["brawl"], "wealth": 180,
                  "schedule": [P(6, 24, "marta_counter"), P(0, 6, "marta_counter")], "desire": "주막에 2층을 올리는 것"},
    }
    norse = {
        'halfdan': {"name": "할프단 야를", "race": "human", "job": "링홀름의 야를", "role": "jarl", "faction": "norse",
                    "look": {"body": "human", "outfit": "jarl", "hair": "long_beard", "hair_color": "blond", "hat": "gold_crown"}, "home": "mead_hall", "personality": "proud",
                    "likes": ["mead", "axe_bearded", "draugr_crown"], "dislikes": ["book_method"], "wealth": 900,
                    "schedule": [P(8, 22, "jarl_throne"), P(22, 8, "home")], "desire": "고분의 망자들을 바다 밑으로 돌려보내는 것"},
        'sigrun': {"name": "시그룬", "race": "human", "job": "방패처녀", "role": "shieldmaiden", "faction": "norse",
                   "look": {"body": "human", "outfit": "shieldmaiden", "hair": "braid", "hair_color": "red", "hat": "headband"}, "home": "longhouse_4", "personality": "competitive",
                   "likes": ["sword_viking", "meat_cooked", "mead"], "dislikes": ["flower"], "wealth": 90,
                   "schedule": [P(6, 13, "shield_yard"), P(13, 15, "mead_floor"), P(15, 20, "shield_yard"), P(20, 6, "home")], "desire": "트롤을 혼자 쓰러뜨려 노래에 남는 것", "romance": True},
        'orn': {"name": "외른", "race": "human", "job": "스칼드 (시인)", "role": "skald", "faction": "norse",
                "look": {"body": "human2", "outfit": "skald", "hair": "long", "hair_color": "brown", "hat": "feather_cap"}, "home": "longhouse_2", "personality": "jovial",
                "likes": ["mead", "book_saga", "amber"], "dislikes": ["junk_boot"], "wealth": 40,
                "schedule": [P(9, 14, "ringholm_green"), P(14, 24, "skald_spot"), P(0, 9, "home")], "desire": "당신의 이야기를 노래로 만드는 것"},
        'torgeir': {"name": "토르게일", "race": "dwarf", "job": "섬의 대장장이", "role": "merchant", "faction": "norse",
                    "look": {"body": "dwarf", "outfit": "smith", "hair": "long_beard", "hair_color": "black", "hat": ""}, "home": "longhouse_0", "personality": "gruff",
                    "likes": ["iron_ore", "mead", "troll_hide"], "dislikes": ["flower"], "wealth": 380,
                    "schedule": [P(6, 20, "isle_smithy"), P(20, 23, "mead_floor"), P(23, 6, "home")], "desire": "룬하임의 브룬보다 좋은 도끼를 만드는 것"},
        'aslaug': {"name": "아스라우그", "race": "human", "job": "교역상", "role": "merchant", "faction": "norse",
                   "look": {"body": "human", "outfit": "fur_coat", "hair": "braid", "hair_color": "blond", "hat": "fur_hat"}, "home": "longhouse_1", "personality": "shrewd",
                   "likes": ["amber", "spider_silk", "potion_hp"], "dislikes": ["junk_boot"], "wealth": 600,
                   "schedule": [P(7, 20, "isle_trade"), P(20, 23, "mead_floor"), P(23, 7, "home")], "desire": "섬과 본토를 잇는 정기 교역로를 여는 것"},
        'heid': {"name": "볼바 헤이드", "race": "human", "job": "룬 예언자", "role": "seer", "faction": "norse",
                 "look": {"body": "human2", "outfit": "seer_robe", "hair": "long", "hair_color": "white", "hat": "hood_fur"}, "home": "seer_hut", "personality": "aloof",
                 "likes": ["frostmoss", "crystal", "draugr_ring"], "dislikes": ["ale"], "wealth": 120,
                 "schedule": [P(0, 24, "seer_seat")], "desire": "까마귀바위의 군주가 다시 눈뜨지 않게 하는 것"},
    }
    other = {
        'egil': {"name": "에길 의장", "race": "human", "job": "의회 의장", "role": "speaker", "faction": "council",
                 "look": {"body": "human", "outfit": "noble", "hair": "bald_beard", "hair_color": "white", "hat": ""}, "home": "manor_0", "personality": "dutiful",
                 "likes": ["book_law", "ale"], "dislikes": ["junk_boot"], "wealth": 700,
                 "schedule": [P(8, 17, "parl_speaker"), P(17, 20, "noble_row"), P(20, 8, "home")], "desire": "의회가 싸움터가 아니라 대화의 장이 되는 것"},
        'brenna': {"name": "브렌나", "race": "human", "job": "연금술 교사", "role": "teacher_alchemy", "faction": "mages",
                   "look": {"body": "human2", "outfit": "robe_mage", "hair": "curly", "hair_color": "black", "hat": ""}, "home": "mage", "personality": "curious",
                   "likes": ["glowcap", "crystal", "gel_mut"], "dislikes": ["junk_boot"], "wealth": 160,
                   "schedule": [P(7, 20, "mage_alchemy"), P(20, 7, "home")], "desire": "변이 젤로 상처를 낫게 하는 약을 만드는 것"},
    }
    for grp in (elves, harbor, norse, other):
        for k, v in grp.items():
            v.setdefault("values", "")
            d[k] = v
    W('npcs.json', d)

if __name__ == '__main__':
    interiors(); npcs()
    import expansion_content
    expansion_content.main()
    import story; os.system('python3 ' + os.path.join(os.path.dirname(os.path.abspath(__file__)), 'story.py'))
    print('expansion data written')

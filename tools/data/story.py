"""The main story "이름을 얻는 길" (The Road to a Name): six chapters that start on their own, one after another,
each a short list of concrete steps with a place to go. Merged into data/quests.json (story quests have "story": true).
Step types: meet (talk to npc), visit (anchor / zone / area), kill, have (item in bag, not taken), count (counter grows by n
after the step starts), prof (any profession registered), fame (reach n), quest (another quest finished).
Every step has a "where" the guide arrow can point at: an anchor, an npc, a zone, or nothing (then the text explains)."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

STORY = {
    'st_1': {"name": "1장 · 이름 없는 아침", "story": True, "chapter": 1, "giver": "",
             "intro": "룬하임 광장. 아무도 당신의 이름을 모른다. 주머니엔 동전 몇 닢뿐.\n\n살아남으려면 먼저 이 도시를 알아야 한다. 여관 주인 하랄드는 떠돌이에게도 말을 걸어 준다고 한다.",
             "steps": [
                 {"type": "meet", "npc": "harald", "text": "붉은 사슴 여관의 하랄드에게 말을 건다", "tip": "건물 문 앞에서 E로 들어가고, 사람 앞에서 E로 말을 건다."},
                 {"type": "visit", "anchor": "well", "r": 40, "text": "광장 우물에서 목을 축인다", "tip": "배고픔·목마름·잠은 왼쪽 위에 표시된다. 우물에서 E로 물을 마신다.", "line": "차가운 우물물. 하랄드 말로는 도시 밖의 강물도 마실 수 있다고 한다."},
                 {"type": "visit", "anchor": "guild_front", "r": 48, "text": "헌터 길드 앞 게시판을 본다", "tip": "게시판(E)에서 의뢰를 받으면 돈과 경험을 얻는다."},
                 {"type": "kill", "mon": "slime", "n": 2, "text": "성 밖 들판에서 슬라임 2마리 처치", "tip": "클릭(또는 J)으로 공격, Space로 구르기. 남문 밖 들판과 북쪽 숲에 슬라임이 있다."},
                 {"type": "meet", "npc": "harald", "text": "하랄드에게 돌아가 이야기한다", "tip": "여관은 광장 남서쪽."}],
             "outro": "하랄드: \"슬라임 젤 냄새가 나는군! 이 도시에서 살아남을 사람이야. 오늘 밤 방값은 내가 내지. 이름이 없다고 기죽지 마. 이름은 사람들이 불러 주는 거니까.\"",
             "reward": {"gold": 25, "items": [["bread", 2], ["potion_hp", 1]], "rel": {"harald": 8}, "fact": "inn_free_tonight"}},
    'st_2': {"name": "2장 · 도시의 얼굴들", "story": True, "chapter": 2, "giver": "", "requires": ["st_1"],
             "intro": "하랄드가 말했다. \"이 도시에서 뭐라도 되고 싶으면, 사람들을 알아야 해. 장사꾼, 사제, 그리고 책을 아는 사람.\"",
             "steps": [
                 {"type": "meet", "npc": "solveig", "text": "광장 잡화점의 솔베이그에게 말을 건다", "tip": "잡화점에서는 음식·물약·낚싯대를 사고, 전리품을 판다."},
                 {"type": "visit", "area": "temple", "text": "세계수 신전에 들어가 본다", "tip": "다치면 신전에서 치료받을 수 있다. 죽음 직전에 신전이 목숨을 붙잡아 주기도 한다."},
                 {"type": "count", "key": "library_reads", "n": 1, "where": {"area": "library", "kind": "bookshelf"}, "text": "공공 도서관에서 책 한 권을 읽는다", "tip": "도서관 안에서 화살표가 가리키는 서가 앞에 서서 E → 읽고 싶은 책을 고른다. (책상의 '자료 열람'도 된다)"},
                 {"type": "meet", "npc": "astrid", "text": "사서 아스트리드에게 말을 건다"}],
             "outro": "아스트리드: \"책을 끝까지 읽는 떠돌이는 드물어요. 무엇이 될지 정했나요? 길드, 대학, 마법학교, 신전, 경비대... 이 도시엔 길이 많아요.\"",
             "reward": {"gold": 20, "items": [["book_bestiary", 1]], "rel": {"astrid": 6, "solveig": 4}}},
    'st_3': {"name": "3장 · 나의 길", "story": True, "chapter": 3, "giver": "", "requires": ["st_2"],
             "intro": "이름은 하는 일에서 나온다. 사냥꾼, 학자, 마법사, 농부, 사제, 군인, 도적, 정치인, 문필가 — 무엇이든 하나를 골라 등록하자. 나중에 바꿀 수도, 하나 더 할 수도 있다.",
             "steps": [
                 {"type": "prof", "where": {"npc": "torbjorn"}, "text": "직업 하나에 등록한다",
                  "tip": "헌터: 길드장 토르비에른 · 학자: 대학 본관 에이나르 교수(북문 밖 캠퍼스) · 마법사: 마법학교 일리아넬 · 종교인: 신전 헬가 · 군인: 경비대장 베른 · 농부: 농장 · 정치인: 시청 오딜 · 인문학자: 사서 아스트리드. 대화 > 일·거래·용무에서 등록."},
                 {"type": "fame", "n": 5, "text": "명성 5를 얻는다 (의뢰·강의·선행)", "tip": "의뢰를 끝내거나 사람들의 부탁(★)을 들어주면 명성이 오른다."}],
             "outro": "광장을 지나는데 누군가 당신을 가리키며 수군댄다. \"저 사람이야, 요즘 소문난...\" 아직 이름은 아니지만, 사람들이 당신을 알아보기 시작했다.",
             "reward": {"gold": 40, "fame": 2}},
    'st_4': {"name": "4장 · 성벽 밖의 세계", "story": True, "chapter": 4, "giver": "", "requires": ["st_3"],
             "intro": "룬하임은 성벽 안이 전부가 아니다. 서북쪽 숲의 엘프, 북문 밖의 대학, 남쪽 길 끝의 바다. 세상을 보러 가자.",
             "steps": [
                 {"type": "meet", "npc": "serendiel", "text": "서북쪽 숲의 엘프 장로 세렌디엘을 만난다", "tip": "서문으로 나가 서쪽 길을 따라가다 북쪽 숲길로. 장로는 큰 나무 안에 있다."},
                 {"type": "visit", "anchor": "campus_quad", "r": 60, "text": "북문 밖 대학 캠퍼스의 안뜰에 가 본다", "tip": "북문을 나와 길을 따라 북쪽, 동쪽 정문으로 들어간다. 단과대학 강의실에서 강의를 들을 수 있다."},
                 {"type": "visit", "zone": "saltness", "where": {"anchor": "harbor_square"}, "text": "남쪽 길 끝 소금곶 항구에 닿는다", "tip": "남문으로 나가 황야를 지나 곧장 남쪽. 밤의 황야는 위험하다."}],
             "outro": "부두 끝에서 줄무늬 돛의 배가 흔들린다. 항만 관리인 울프가 남쪽 수평선을 가리킨다. \"저 너머가 헤임스카르 군도야. 섬사람들은 이름 없는 자를 반기지 않지만... 이름을 얻기엔 좋은 곳이지.\"",
             "reward": {"gold": 30, "items": [["fish_dried", 2]], "rel": {"ulf": 5}}},
    'st_5': {"name": "5장 · 바다 건너", "story": True, "chapter": 5, "giver": "", "requires": ["st_4"],
             "intro": "바다까마귀호를 타고 헤임스카르 군도로. 링홀름의 야를 할프단은 손님을 시험한다고 한다.",
             "steps": [
                 {"type": "count", "key": "voyages", "n": 1, "where": {"anchor": "harbor_pier"}, "text": "소금곶 부두 끝에서 바다까마귀호에 오른다 (15G)", "tip": "부두 끝에서 E. 돈이 모자라면 울프의 부탁(집게게)을 들어주면 평생 공짜다."},
                 {"type": "meet", "npc": "halfdan", "text": "링홀름 연회장의 할프단 야를을 만난다", "tip": "부두에서 남쪽으로 곧장. 큰 풀지붕 연회장."},
                 {"type": "quest", "id": "q_isle_1", "where": {"npc": "halfdan"}, "text": "야를의 시험 「바다 건너온 손님」을 끝낸다", "tip": "야를에게 말을 걸어 ★ 부탁을 받자. 해변의 거대 집게게 4마리."}],
             "outro": "연회장에 꿀술 잔이 부딪친다. 할프단이 잔을 들어 올린다. \"바다 건너온 손님에게!\" 처음으로, 낯선 사람들이 당신을 위해 건배한다.",
             "reward": {"gold": 50, "items": [["mead", 2]], "rel": {"halfdan": 5}, "faction": {"norse": 5}}},
    'st_6': {"name": "6장 · 이름이 불리는 날", "story": True, "chapter": 6, "giver": "", "requires": ["st_5"],
             "intro": "섬과 숲과 도시에서 당신의 이야기가 돌기 시작했다. 사람들의 부탁을 더 들어주고, 이름을 널리 알리자. 그러면 광장의 사람들이 당신을 부를 것이다.",
             "steps": [
                 {"type": "count", "key": "quests_done", "n": 3, "text": "사람들의 부탁(★ 의뢰) 3개를 더 끝낸다",
                  "tip": "엘프 세렌디엘·타우리엔, 섬의 할프단·헤이드·시그룬·아스라우그, 캠퍼스의 교수들, 항구의 울프·브란드가 부탁을 한다. Tab > 일지에서 진행 중인 의뢰를 고를 수 있다."},
                 {"type": "fame", "n": 25, "text": "명성 25에 이른다"},
                 {"type": "visit", "anchor": "plaza", "r": 60, "day": True, "text": "낮에 룬하임 광장으로 돌아간다",
                  "line": "광장이 술렁인다. 하랄드가, 솔베이그가, 스텐이, 아이 피아가 당신을 보고 손을 흔든다. 누군가 당신의 이름을 부른다 — 처음으로, 크게.\n\n당신은 더 이상 이름 없는 자가 아니다."}],
             "outro": "주 이야기 끝. 이제 룬하임은 당신의 이름을 안다. 이 다음은 당신이 정한다: 대마법사, 의회 의장, 링홀름의 친구, 도둑 길드의 그림자, 혹은 강가에서 가족과 늙어 가는 어부. (Tab > 일지의 목표와 사람들의 부탁이 길을 안내한다)",
             "reward": {"gold": 100, "fame": 5, "fact": "named_one", "title": "이름이 불리는 자"}},
}

if __name__ == '__main__':
    p = os.path.join(ROOT, 'data/quests.json')
    q = json.load(open(p)); q.update(STORY)
    json.dump(q, open(p, 'w'), ensure_ascii=False, indent=1)
    # the goal hints still pointed at the old university lot
    gp = os.path.join(ROOT, 'data/goals.json'); g = json.load(open(gp))
    g['goals']['g_study']['hint'] = '공공 도서관(광장 북쪽 거리)의 서가나 책상에서 E'
    g['goals']['g_lecture']['hint'] = '북문 밖 대학 캠퍼스 — 본관이나 단과대학 강의실에서 E (낮 9~17시)'
    json.dump(g, open(gp, 'w'), ensure_ascii=False, indent=1)
    print('story written:', len(STORY))

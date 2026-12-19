"""v0.24 the main story's second act, 「혜성의 꼬리」 (chapters 7-12): from Runheim across the continent to the Eternal
City, following the returning comet, the rising number of the Nameless, the purple ash and the empty throne.
Chapters come on their own in story mode (after chapter 6); in free mode they wait. Nothing in them locks the world.
Idempotent. Run after add_aurelium.py.

Run:  python3 tools/data/add_story.py
"""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
q = json.load(open(os.path.join(D, 'quests.json')))

def ch(n, name, req, intro, steps, outro, reward):
    q['st_%d' % n] = {"name": "%d장 · %s" % (n, name), "story": True, "chapter": n, "giver": "", "requires": [req], "intro": intro, "steps": steps, "outro": outro, "reward": reward}

ch(7, "하늘의 흉터", "st_6",
   "새벽, 동쪽 하늘에 보랏빛 실금 같은 줄이 걸려 있다. 광장 사람들이 손가락으로 가리키며 수군댄다.\n\n이름을 얻은 지 얼마 되지 않았는데, 하늘이 먼저 이름을 부르는 것 같다.",
   [{"type": "meet", "npc": "einar", "text": "대학의 에이나르에게 하늘의 줄에 대해 묻는다", "tip": "대학 실험실. 학자들은 별을 기록한다."},
    {"type": "meet", "npc": "helga", "text": "신전의 헬가 고위사제에게 이름의 의식에 대해 묻는다", "tip": "세계수 신전. 요즘 룬이 스며들지 않는 아이가 많다고 한다."},
    {"type": "have", "item": "rune_shard", "n": 1, "text": "옛 룬 조각을 하나 구한다", "tip": "갈라진 땅을 삽으로 파면 옛 물건이 나온다. 삽은 잡화점에서 판다."},
    {"type": "meet", "npc": "einar", "text": "룬 조각을 에이나르에게 보인다"}],
   "에이나르: \"이 조각의 룬, 보랏빛으로 흐려져 있어. 삼백 년 전 '재의 혜성' 기록과 똑같은 흐림이야.\"\n\"혜성이 돌아오고 있어. 그리고 이름을 흐리게 하는 게 바로 그 재일지도 몰라. 남쪽 바다, 들판, 숲 — 혜성을 기억하는 곳마다 실마리가 있을 거야.\"\n[color=#9a90a0](이제 바다 건너, 가도 너머로 갈 수 있다. 서두를 필요는 없다.)[/color]",
   {"gold": 40, "fame": 2})
ch(8, "바다의 소문", "st_7",
   "소금곶의 뱃사람들이 남쪽 내해에서 보랏빛 재가 파도에 떠다닌다고 말한다. 베스페라의 열병도 그 무렵 시작됐다고.",
   [{"type": "meet", "npc": "ves_orso", "region": "vespera", "text": "베스페라의 오르소 선장에게 바다의 재에 대해 묻는다", "tip": "소금곶 동쪽 부두의 흰갈매기호, 또는 아우렐리아를 거치는 가도로 간다."},
    {"type": "meet", "npc": "ves_alma", "region": "vespera", "text": "의사 알마에게 열병과 재의 관계를 묻는다"},
    {"type": "visit", "anchor": "ves_light", "region": "vespera", "r": 48, "night": True, "text": "밤에 초승달 등대 곶에 올라 동쪽 하늘을 본다",
     "line": "등대 불빛 너머, 동쪽 수평선 위로 보랏빛 꼬리가 또렷하다. 바다 위에 그 빛이 길게 비친다.\n파도가 밀려올 때마다 모래 위에 보랏빛 가루가 남는다. 재다. 내해 깊은 곳 어딘가에서 올라오고 있다."}],
   "알마의 말: 열병에 걸린 아이들은 모두 이마에 룬이 없었다. 재는 이름 없는 자에게 먼저 닿는다.\n오르소의 말: 재는 동쪽에서, 제국 가도를 따라 흘러온다. 수레에 실려서.",
   {"gold": 50, "fame": 2})
ch(9, "빵과 재", "st_8",
   "재가 수레에 실려 온다면, 그 수레는 제국 가도를 지난다. 가도가 모이는 곳은 아우렐리아의 베르나 나루다.",
   [{"type": "meet", "npc": "au_julia", "region": "aurelia", "text": "베르나 나루의 측량사 율리아에게 가도의 수레에 대해 묻는다"},
    {"type": "meet", "npc": "au_cassius", "region": "aurelia", "text": "집정관 카시우스에게 수도에서 오는 수레에 대해 묻는다"},
    {"type": "count", "key": "holes_dug", "n": 3, "text": "들판의 갈라진 땅을 세 군데 파 본다", "tip": "재가 섞인 흙이 있는지 본다. 삽이 필요하다."}],
   "율리아: \"밤에 동쪽에서 오는 수레가 있어요. 바퀴 자국이 깊어요 — 무거운 걸 실었다는 뜻이죠. 인장은 바로 가문.\"\n카시우스: \"수도의 일이오. 영원의 도시 아우렐리움. 다리 건너 동쪽 가도로 하루.\"\n파낸 흙 속에 보랏빛 알갱이가 섞여 있다. 수레에서 흘린 것이다.",
   {"gold": 60, "fame": 2})
ch(10, "숲의 기억", "st_9",
   "삼백 년 전을 직접 기억하는 이들이 있다. 서쪽 큰 숲, 실바렌의 장로들.",
   [{"type": "meet", "npc": "syl_elowen", "region": "sylvaren", "text": "은잎골의 장로 엘로웬에게 혜성이 떨어지던 날을 묻는다"},
    {"type": "visit", "anchor": "syl_well", "region": "sylvaren", "r": 30, "night": True, "text": "밤에 달샘의 물을 들여다본다",
     "line": "물에 비친 달이 흔들리더니, 다른 밤이 보인다. 삼백 년 전, 보랏빛 불덩이가 동쪽 산 너머로 떨어지고, 재가 눈처럼 내린다.\n궁의 테라스에 선 마지막 황제가 재를 손바닥에 받는다. 그리고 그의 이마에서 룬이 지워진다 — 황제가 무명인이 된다.\n물이 고요해진다."},
    {"type": "meet", "npc": "syl_thalion", "region": "sylvaren", "text": "장로 탈리온에게 본 것을 말한다"}],
   "엘로웬: \"그래요. 마지막 황제는 사라진 게 아니에요. 이름을 잃었을 뿐. 재는 이름을 지워요 — 그리고 이름이 지워진 자는 신의 운명에서 풀려나죠.\"\n탈리온: \"그 재를 모으는 자가 있다면, 그는 남의 운명을 지울 수 있다고 믿는 거다. 옥좌를 원하는 자라면 더더욱.\"",
   {"gold": 60, "fame": 3})
ch(11, "영원의 도시", "st_10",
   "모든 실마리가 한 도시를 가리킨다. 비어 있는 옥좌의 도시, 아우렐리움.",
   [{"type": "visit", "anchor": "au_forum", "region": "aurelium", "r": 60, "text": "아우렐리움의 포럼에 선다", "tip": "베르나 나루 동쪽 표석에서 제국 동쪽 가도로 간다."},
    {"type": "meet", "npc": "au_c_ptolema", "region": "aurelium", "text": "별지기 프톨레마에게 혜성의 길을 묻는다"},
    {"type": "count", "key": "arena_wins", "n": 1, "text": "대경기장에서 한 번 이긴다", "tip": "경기장 조련사 크라수스. 바로 가문이 대는 짐승을 직접 볼 수 있다."},
    {"type": "meet", "npc": "au_c_severus", "region": "aurelium", "text": "야경대장 세베루스에게 밤의 수레에 대해 묻는다"}],
   "프톨레마: \"내년 가을, 혜성이 같은 자리에 떨어져요.\"\n경기장의 짐승은 보랏빛 눈이었다. 바로 가문이 재를 먹여 키운 것이다.\n세베루스: \"증거만 있으면 원로원에 올리겠소.\" 원로원의 세 가문 — 바로, 셀레네, 카스크 — 이 옥좌를 두고 다툰다. 이제 그들을 만날 차례다.",
   {"gold": 80, "fame": 3})
ch(12, "비어 있는 옥좌", "st_11",
   "세 가문의 수장은 낮에는 원로원 의사당에, 밤에는 언덕 위 저택에 있다. 누구의 손을 잡을지, 아니면 아무의 손도 잡지 않을지는 당신이 정한다.",
   [{"type": "meet", "npc": "au_c_varro", "region": "aurelium", "text": "바로 가문의 마르쿠스 바로를 만난다"},
    {"type": "meet", "npc": "au_c_selene", "region": "aurelium", "text": "셀레네 가문의 옥타비아 셀레네를 만난다"},
    {"type": "meet", "npc": "au_c_cask", "region": "aurelium", "text": "카스크 가문의 루키아 카스크를 만난다"},
    {"type": "fact", "key": "throne_decided", "text": "선택한다 — 한 가문을 지지하거나, 재를 폭로하거나", "tip": "세 수장과의 대화(일·용무)에서 지지할 수 있다. 프톨레마의 혜성 이야기를 듣고 황혼 시합까지 이겼다면 폭로할 수도 있다."}],
   "옥좌 앞의 선택은 끝났다. 하지만 하늘의 꼬리는 매일 밤 조금씩 길어진다.\n혜성은 동쪽, 카르둔 산맥 너머에서 온다. 제국의 동쪽 관문은 아직 닫혀 있다 — 언젠가 그 너머로 가야 할 것이다.\n[color=#9a90a0](2막 끝. 이야기는 이어진다. 세상은 당신이 무엇을 하든 계속 돌아간다.)[/color]",
   {"gold": 150, "fame": 5})

json.dump(q, open(os.path.join(D, 'quests.json'), 'w'), ensure_ascii=False, indent=1)
print('story: chapters 7-12')

"""Street encounters (data/encounters.json): small choice scenes that happen while walking around.
zones: where they can happen ('town' = any safe district). Effects: gold, fame, infamy, item, stat, faction, xp, rel (with a named npc),
cost (gold that must be paid), crime (a crime type to commit)."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
E = {
 'lost_child': {"title": "길 잃은 아이", "zones": ["town"], "text": "골목에서 대여섯 살쯤 된 아이가 울고 있다. \"엄마가... 시장에 있었는데...\"",
   "options": [
     {"label": "손을 잡고 서문 시장까지 데려다준다 (30분)", "time": 30, "result": "시장 한가운데서 아이 엄마가 달려와 아이를 끌어안는다. 연신 고개를 숙이며 동전 몇 닢을 쥐여 준다.", "eff": {"gold": 6, "fame": 2, "faction": {"citizens": 2}}},
     {"label": "경비병에게 맡기라고 말해 준다", "result": "아이는 훌쩍이며 경비 초소 쪽으로 걸어간다.", "eff": {}},
     {"label": "모른 척 지나간다", "result": "뒤에서 울음소리가 한참 들린다.", "eff": {}}]},
 'pickpocket_chase': {"title": "도둑이야!", "zones": ["town"], "text": "\"도둑이야!\" 누군가 비명을 지르고, 후드 쓴 남자가 당신 옆을 스쳐 달린다. 손에 지갑이 들려 있다.",
   "options": [
     {"label": "다리를 걸어 넘어뜨린다 (민첩)", "check": {"stat": "dex", "dc": 7}, "result": "남자가 고꾸라지고 지갑이 굴러떨어진다. 주인이 달려와 고맙다며 사례한다.", "fail": "남자는 당신의 발을 가볍게 뛰어넘어 골목으로 사라진다.", "eff": {"gold": 12, "fame": 3, "faction": {"guards": 2}}},
     {"label": "쫓아가서 지갑을 가로챈다 (내가 갖는다)", "check": {"stat": "dex", "dc": 8}, "result": "골목 끝에서 지갑을 낚아챘다. 아무도 보지 못했다... 아마도.", "fail": "놓쳤다. 숨만 찬다.", "eff": {"gold": 25, "infamy": 2}},
     {"label": "구경만 한다", "result": "남자는 사라지고, 지갑 주인은 주저앉는다.", "eff": {}}]},
 'quack': {"title": "떠돌이 약장수", "zones": ["town", "saltness", "ringholm"], "text": "수레 위의 남자가 외친다. \"만병통치! 대머리도, 상사병도, 늑대에 물린 상처도! 한 병에 단돈 10G!\"",
   "options": [
     {"label": "한 병 산다 (10G)", "cost": 10, "result": "쓰다. 그래도 몸이 조금 따뜻해진 것 같다. (치유 물약 1개)", "eff": {"item": "potion_hp"}},
     {"label": "성분을 따져 묻는다 (지능)", "check": {"stat": "int", "dc": 7}, "result": "\"그, 그건... 달빛풀이랑 꿀이랑...\" 남자는 얼굴이 빨개져 수레를 끌고 도망간다. 구경꾼들이 웃는다.", "fail": "남자의 말솜씨에 오히려 당신이 말려들었다.", "eff": {"fame": 2}},
     {"label": "지나간다", "result": "", "eff": {}}]},
 'busker': {"title": "거리의 음유시인", "zones": ["town", "saltness", "ringholm"], "text": "광장 구석에서 음유시인이 류트를 뜯는다. 모자 안에 동전이 몇 개 없다.",
   "options": [
     {"label": "3G를 모자에 넣는다", "cost": 3, "result": "음유시인이 윙크하며 당신을 위한 짧은 노래를 붙인다. 지나가던 사람들이 웃는다.", "eff": {"fame": 1, "stat": "cha"}},
     {"label": "같이 노래를 부른다 (매력)", "check": {"stat": "cha", "dc": 6}, "result": "목소리가 의외로 괜찮다! 모자에 동전이 쏟아지고, 음유시인이 반을 나눠 준다.", "fail": "음정이 영 아니다. 사람들이 킥킥거린다.", "eff": {"gold": 8, "fame": 2}},
     {"label": "그냥 듣다 간다 (10분)", "time": 10, "result": "마음이 조금 가벼워졌다.", "eff": {"stat": "wil"}}]},
 'cart_stuck': {"title": "진흙에 빠진 수레", "zones": ["town", "coast", "farmland", "saltness"], "text": "짐수레 바퀴가 진흙에 빠졌다. 노인이 혼자 끙끙대며 밀고 있다.",
   "options": [
     {"label": "같이 민다 (힘)", "check": {"stat": "str", "dc": 6}, "result": "바퀴가 쑥 빠져나온다. 노인이 사과 몇 알을 건넨다.", "fail": "둘이 밀어도 꿈쩍 않는다. 결국 지나가던 짐꾼이 도와줬다.", "eff": {"item": "apple", "stat": "str", "fame": 1}},
     {"label": "지나간다", "result": "", "eff": {}}]},
 'rumor_seller': {"title": "소문 장사꾼", "zones": ["town"], "text": "깡마른 사내가 소매를 끈다. \"5G면 쓸 만한 소문 하나 팔지. 돈 냄새 나는 걸로.\"",
   "options": [
     {"label": "5G를 준다", "cost": 5, "result": "\"스케겐의 고분에서 나오는 반지가 섬에선 비싸게 팔려. 남쪽 해안에선 호박도 줍고.\" 사내는 동전을 깨물어 보고 사라진다.", "eff": {"xp": {"thief": 1}}},
     {"label": "협박해서 공짜로 듣는다 (힘)", "check": {"stat": "str", "dc": 7}, "result": "\"아, 알았어! 마법학교 연금술 교사가 변이 젤을 비싸게 산대!\"", "fail": "사내가 침을 뱉고 군중 속으로 사라진다.", "eff": {"infamy": 1}},
     {"label": "무시한다", "result": "", "eff": {}}]},
 'drunk_brawl': {"title": "취객의 시비", "zones": ["town", "saltness", "ringholm"], "text": "술 냄새 풍기는 사내가 어깨를 들이민다. \"뭘 봐? 한 판 붙을래?\"",
   "options": [
     {"label": "말로 달랜다 (매력)", "check": {"stat": "cha", "dc": 6}, "result": "\"...그래, 네 말이 맞다. 내가 좀 취했지.\" 사내가 비틀거리며 사라진다.", "fail": "사내가 더 화를 내다가 경비병을 보고 투덜대며 물러난다.", "eff": {"stat": "cha"}},
     {"label": "팔을 비틀어 제압한다 (힘)", "check": {"stat": "str", "dc": 6}, "result": "사내가 비명을 지르며 항복한다. 구경꾼들이 휘파람을 분다.", "fail": "사내의 주먹이 먼저 들어왔다. 얼얼하다.", "eff": {"fame": 1, "stat": "str"}, "fail_eff": {"hp": -8}},
     {"label": "피해서 간다", "result": "", "eff": {}}]},
 'fisher_tip': {"title": "늙은 어부의 한마디", "zones": ["town", "saltness", "dock"], "text": "그물을 손질하던 노인이 고개를 든다. \"젊은이, 비 오는 날 새벽에 강에 가 봐. 장어가 문다고.\"",
   "options": [
     {"label": "고맙다고 하고 지렁이를 얻는다", "result": "노인이 지렁이 몇 마리를 나눠 준다.", "eff": {"item": "worm"}},
     {"label": "옛날 이야기를 청한다 (20분)", "time": 20, "result": "노인은 물레목 부두가 생기기 전의 강 이야기를 한참 한다.", "eff": {"stat": "wil", "xp": {"humanist": 1}}}]},
 'island_wrestle': {"title": "섬사람의 팔씨름", "zones": ["ringholm"], "text": "통나무 위에서 덩치 큰 섬사람이 팔꿈치를 세운다. \"본토 사람! 팔씨름 한 판? 지면 꿀술 한 잔 사.\"",
   "options": [
     {"label": "받아들인다 (힘)", "check": {"stat": "str", "dc": 8}, "result": "이겼다! 섬사람들이 탁자를 두드리며 환호한다. 그가 꿀술을 산다.", "fail": "손등이 통나무에 닿았다. 꿀술값 4G.", "eff": {"item": "mead", "fame": 2, "faction": {"norse": 3}}, "fail_eff": {"gold": -4, "faction": {"norse": 1}}},
     {"label": "웃으며 사양한다", "result": "\"겁쟁이 본토 사람!\" 다들 웃지만 악의는 없다.", "eff": {}}]},
 'elf_song': {"title": "숲의 노래", "zones": ["elf_camp"], "text": "모닥불가에서 엘프 몇이 낮게 노래한다. 한 엘프가 당신에게 자리를 내어 준다.",
   "options": [
     {"label": "앉아서 듣는다 (30분)", "time": 30, "result": "가사는 모르지만 마음이 고요해진다. 엘프들이 당신을 조금 덜 낯설게 본다.", "eff": {"stat": "wil", "faction": {"elves": 2}}},
     {"label": "도시의 노래로 답가를 부른다 (매력)", "check": {"stat": "cha", "dc": 7}, "result": "엘프들이 웃음을 터뜨리고 손뼉을 친다. \"도시의 노래도 나쁘지 않네!\"", "fail": "엘프들이 정중하게, 아주 정중하게 박수를 친다.", "eff": {"faction": {"elves": 4}, "fame": 1}}]},
 'student_debate': {"title": "학생들의 논쟁", "zones": ["campus"], "text": "안뜰에서 학생 둘이 언성을 높인다. \"변이는 오염이야!\" \"아니, 적응이라니까!\" 둘이 동시에 당신을 본다. \"당신 생각은요?\"",
   "options": [
     {"label": "\"오염이다\" (에이나르 편)", "result": "한 학생이 의기양양해한다.", "eff": {"rel": {"einar": 2}, "xp": {"scholar": 1}}},
     {"label": "\"적응이다\" (마르그레트 편)", "result": "다른 학생이 손뼉을 친다.", "eff": {"rel": {"margret": 2}, "xp": {"scholar": 1}}},
     {"label": "\"둘 다 증거부터 가져와\" (지능)", "check": {"stat": "int", "dc": 7}, "result": "둘이 입을 다물고 공책을 꺼낸다. 지나가던 교수가 웃는다.", "fail": "둘 다 당신을 노려본다.", "eff": {"xp": {"scholar": 2}, "fame": 1}}]},
}
if __name__ == '__main__':
    json.dump(E, open(os.path.join(ROOT, 'data/encounters.json'), 'w'), ensure_ascii=False, indent=1)
    print('encounters', len(E))

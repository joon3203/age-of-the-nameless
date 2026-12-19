extends RefCounted
class_name TalkExtra
## Conversations for the v0.15 people: professors, elves, the harbour, the islanders, the speaker of parliament —
## plus story-quest offers and turn-ins for anyone who gives quests.
const ROLES := ["lecturer", "elf_elder", "elf_ranger", "merchant", "harbor_master", "skipper", "jarl", "shieldmaiden", "skald", "seer", "speaker", "teacher_alchemy"]

const CHAT := {
	"lecturer": ["\"강의실 뒷자리에서 조는 학생도 사실 다 듣고 있어요. 시험에서 티가 나죠.\"", "\"본관의 에이나르 교수와는... 학문적 견해 차이가 좀 있지요.\"", "\"기숙사 식당 수프는 연구 대상이에요. 매일 맛이 같은데 재료가 달라요.\""],
	"elf_elder": ["\"나무는 서두르지 않아요. 그래도 늦지도 않지요.\"", "\"당신 같은 도시 사람이 숲길을 걸어 여기까지 오다니. 반가워요.\""],
	"elf_ranger": ["\"숲거미는 불을 싫어해. 그리고 시끄러운 도시 사람도.\"", "\"화살은 바람보다 먼저 생각해야 해.\""],
	"merchant": ["\"구경은 공짜예요. 사는 건 아니고요.\"", "\"좋은 물건은 오래 기다리지 않아요.\""],
	"harbor_master": ["\"바다까마귀호는 매일 뜬다. 날씨가 허락하는 한.\"", "\"소금곶 사람들은 강 사람들을 촌뜨기라 불러. 강 사람들은 우리를 비린내라 부르고.\""],
	"skipper": ["\"서리바다는 변덕스러워. 그래도 정직하지 — 화나면 화났다고 말해 주거든.\"", "\"섬사람들은 무뚝뚝하지만, 한 번 친구가 되면 평생 가.\""],
	"jarl": ["\"본토의 왕들은 성에 숨는다. 야를은 연회장에서 모두와 함께 먹지.\"", "\"스케겐의 고분에서 또 불이 켜졌다. 조상들이 편히 쉬지 못하는군.\""],
	"shieldmaiden": ["\"방패는 숨는 게 아니라 버티는 거야.\"", "\"트롤? 혼자서도 할 수 있어. ...아마.\""],
	"skald": ["\"♪ 노래가 없으면 영웅도 없지~ 그러니 시인이 제일 중요해!\"", "\"이야기는 사람보다 오래 살아. 그래서 나는 이야기를 모아.\""],
	"seer": ["\"...네 이름 위에 아직 아무것도 쓰여 있지 않구나. 좋은 일이다.\"", "\"까마귀가 세 번 울면 손님이 온다. 오늘은 두 번 울었지.\""],
	"speaker": ["\"의회는 사흘마다 열리네. 시끄럽지만, 칼보다는 낫지.\"", "\"방청석은 시민 누구에게나 열려 있다네. 앉는 사람이 드물 뿐이지.\""],
	"teacher_alchemy": ["\"폭발은 실패가 아니라 데이터예요.\"", "\"변이 젤은 위험하지만, 아름다워요.\""],
}

const FORTUNES := [
	"룬이 말한다: 물가를 조심하라. 그러나 물가에서 친구를 얻으리라.",
	"까마귀 둘, 늑대 하나. 오늘 사냥은 운이 따른다.",
	"얼음의 룬이 거꾸로 나왔다. 서두르지 마라.",
	"나무의 룬. 집으로 돌아가는 길이 열린다.",
	"빈 룬이 나왔다. 너는 아직 이름이 없다. 그러니 무엇이든 될 수 있다.",
]

static func handles(role: String) -> bool: return role in ROLES

static func chat_line(id: String) -> String:
	var n := DB.npc(id)
	var lines: Array = CHAT.get(n.get("role", ""), [])
	if lines.is_empty(): return ""
	return lines[randi() % lines.size()]

## Quest offers, "talk" steps and hand-ins shown on the first page of a conversation.
static func quest_options(m: Modal, npc: Node) -> void:
	var id: String = npc.id
	for qid in Quests.can_return_to(id):
		var qq: String = qid
		m.option("★ 「%s」 결과를 보고한다" % Quests.q(qq).name, func():
			var line := Quests.complete(qq)
			await m.clear_body(false)
			m.text(line); m.option("돌아가기", func(): Talk._main(m, npc)))
	var ts := Quests.talk_step_for(id)
	if ts != "":
		m.option("★ 「%s」 이야기를 꺼낸다" % Quests.q(ts).name, func():
			var line := Quests.do_talk(ts)
			await m.clear_body(false)
			m.text(line); m.option("돌아가기", func(): Talk._main(m, npc)))
	for qid in Quests.offers_from(id):
		var qq: String = qid
		m.option("★ 부탁이 있는 것 같다: 「%s」" % Quests.q(qq).name, func():
			await m.clear_body(false)
			m.text(Quests.q(qq).offer)
			m.text("[color=#8a8078]%s[/color]" % "\n".join(Quests.q(qq).steps.map(func(s): return "· " + str(s.text))))
			m.option("맡겠다", func(): Quests.start(qq); Talk._main(m, npc))
			m.option("지금은 어렵다", func(): Talk._main(m, npc)))

static func _once(key: String) -> bool:
	if WS.fact(key): return false
	WS.set_fact(key); return true

static func role_options(m: Modal, npc: Node) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	if DB.d.shops.has(id):
		m.option("물건을 본다", func(): m.close(); ShopUI.open(id))
	match n.role:
		"lecturer":
			var lec: Array = n.get("lecture", [9, 11])
			m.option("강의 시간을 묻는다", func():
				await m.clear_body(false)
				m.text("%s: \"%s 강의는 매일 %d시부터 %d시까지, %s 강의실에서 해요. 청강도 환영이에요.\"" % [n.name, n.job, int(lec[0]), int(lec[1]), G.world.buildings.get(n.college, {}).get("name", "단과대학")])
				m.option("돌아가기", func(): Talk._group(m, npc, "work")))
			m.option("학문에 대해 묻는다 (30분)", func():
				await m.clear_body(false)
				if _once("asked_%s_%d" % [id, Clock.day()]):
					Clock.advance(30); P.train_stat("int", 1.5); Research.add_notes(0.3)
					Social.change(id, {"respect": 1, "trust": 1}, "", "")
					m.text("%s은(는) 눈을 빛내며 오래 이야기한다. 머리가 맑아지는 기분이다. (지능 단련, 연구 자료 +0.3)" % n.name)
				else:
					m.text("%s: \"오늘은 여기까지. 내일 또 와요.\"" % n.name)
				m.option("돌아가기", func(): Talk._group(m, npc, "work")))
			if Prof.rank("scholar") < 0:
				m.option("입학에 대해 묻는다", func():
					await m.clear_body(false)
					m.text("%s: \"입학 신청은 본관의 에이나르 교수가 받아요. 학생이 되면 모든 단과대학 강의를 제대로 들을 수 있어요.\"" % n.name)
					m.option("돌아가기", func(): Talk._group(m, npc, "work")))
		"elf_elder":
			m.option("달샘 이야기를 청한다", func():
				await m.clear_body(false)
				m.text("세렌디엘: \"달샘은 우리 일족의 기억이에요. 물이 맑으면 떠난 이들의 얼굴이 비친다고들 하지요.\"" + ("" if WS.fact("moonwell_clear") else "\n\"...요즘은 흐려서 아무것도 보이지 않아요.\""))
				m.option("돌아가기", func(): Talk._group(m, npc, "work")))
		"elf_ranger":
			m.option("활쏘기와 추적을 배운다 (2시간, 10G)", func():
				if Inv.gold < 10: Bus.say("10G가 필요하다.", "bad"); return
				if not _once("archery_%d" % Clock.day()): Bus.say("타우리엔: \"오늘은 충분해. 팔이 떨리잖아.\"", "info"); return
				Inv.add_gold(-10); m.close()
				G.hud.fade_out_in(func():
					Clock.advance(120); Prof.add_xp("hunter", 5.0, "dex"); P.train_stat("dex", 3.0)
					Social.change(id, {"respect": 2}, "", ""); Bus.say("과녁 앞에서 두 시간을 보냈다. (헌터 경험, 민첩 단련)", "good")), Inv.gold < 10)
		"harbor_master", "skipper":
			m.option("헤임스카르 군도로 가는 배를 묻는다", func():
				await m.clear_body(false)
				m.text("%s: \"바다까마귀호가 부두 끝에 매여 있다. 뱃삯 %s, 세 시간쯤 걸리지. 섬의 링홀름 부두에 내려 준다.\"" % [n.name, "공짜 (울프와의 약속)" if WS.fact("free_passage") else "15G"])
				if G.player.area == "outside" and G.world.zone_at(G.player.global_position).get("id", "") == "saltness":
					m.option("지금 출항한다", func(): m.close(); Interact.sail("ringholm"), not WS.fact("free_passage") and Inv.gold < 15)
				m.option("돌아가기", func(): Talk._group(m, npc, "work")))
		"jarl":
			m.option("섬의 사정을 묻는다", func():
				await m.clear_body(false)
				m.text("할프단: \"링홀름은 셋 중 가장 큰 섬이다. 동쪽 부교를 건너면 스케겐 — 고분과 트롤과 약탈자의 땅. 그 남쪽 모래톱 끝이 까마귀바위다. 해가 지면 망자들이 깬다.\"")
				m.option("돌아가기", func(): Talk._group(m, npc, "work")))
		"shieldmaiden":
			m.option("대련한다 (1시간)", func():
				if not _once("spar_%d" % Clock.day()): Bus.say("시그룬: \"오늘은 이미 한 판 했잖아. 내일!\"", "info"); return
				m.close()
				G.hud.fade_out_in(func():
					Clock.advance(60); P.stamina = max(0.0, P.stamina - 30.0)
					Prof.add_xp("soldier", 3.0, "str"); P.train_stat("str", 2.0); P.train_stat("dex", 1.5)
					Social.change(id, {"respect": 3, "aff": 1}, "", "")
					Bus.say("방패에 몇 번 얻어맞았지만, 몸이 기억한다. (힘·민첩 단련)", "good")))
		"skald":
			m.option("노래를 청한다 (3G)", func():
				if Inv.gold < 3: return
				Inv.add_gold(-3)
				await m.clear_body(false)
				var heroic := Quests.is_done("q_isle_2")
				m.text("외른이 하프를 뜯는다. " + ("\"♪ 바다를 건너온 이름 없는 자, 고분의 불을 끄고 반지를 바다에 던졌네~ ♪\" 연회장 사람들이 당신을 돌아본다." if heroic else "\"♪ 서리바다의 늑대들이 달을 삼키던 밤~ ♪\" 오래된 노래다."))
				if heroic and _once("skald_song_%d" % Clock.day()): Social.add_fame(1, "hero")
				P.train_stat("wil", 1.0)
				m.option("돌아가기", func(): Talk._group(m, npc, "work")), Inv.gold < 3)
		"seer":
			m.option("룬으로 운을 봐 달라 (10G)", func():
				if Inv.gold < 10: return
				if not _once("fortune_%d" % Clock.day()): Bus.say("헤이드: \"룬은 하루에 한 번만 말한다.\"", "info"); return
				Inv.add_gold(-10)
				await m.clear_body(false)
				m.text("헤이드가 뼈와 룬 조각을 던진다.\n\"%s\"" % FORTUNES[(Clock.day() + int(P.stat("wil"))) % FORTUNES.size()])
				P.mana = P.max_mana(); Bus.stats_changed.emit()
				m.text("[color=#a8a0ff](마력이 가득 찼다)[/color]")
				m.option("돌아가기", func(): Talk._group(m, npc, "work")), Inv.gold < 10)
		"speaker":
			m.option("의회 일정을 묻는다", func():
				await m.clear_body(false)
				var nd := Clock.day() + ((1 - Clock.day() % 3) + 3) % 3
				m.text("에길: \"의회는 사흘마다 10시에서 13시까지 열리네. %s 회기는 %d일차일세. 의원이라면 발언대에서 법안을 상정할 수 있고, 시민은 방청석에 앉을 수 있지.\"" % ["오늘이" if Politics.in_session() else "다음", nd if not Politics.in_session() else Clock.day()])
				m.option("돌아가기", func(): Talk._group(m, npc, "work")))
		"teacher_alchemy":
			m.option("연금술 수업을 듣는다 (2시간, 15G)", func():
				if Inv.gold < 15: return
				if not _once("alchemy_%d" % Clock.day()): Bus.say("브렌나: \"오늘 실험실은 문 닫았어요. 연기가 아직 안 빠졌거든요.\"", "info"); return
				Inv.add_gold(-15); m.close()
				G.hud.fade_out_in(func():
					Clock.advance(120); Prof.add_xp("mage", 3.0, "int"); Research.add_notes(1.0)
					Bus.say("솥이 두 번 넘쳤지만 원리는 알 것 같다. (마법사 경험, 연구 자료 +1)", "good")), Inv.gold < 15)

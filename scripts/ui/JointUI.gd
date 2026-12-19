extends RefCounted
class_name JointUI
## Shared activities with a person: short scenes with a real choice whose outcome depends on context.

static func fish_together(id: String) -> void:
	var n := DB.npc(id)
	var m := Modal.new("%s와(과) 낚시" % n.name, Vector2(310, 0)); G.hud.open_modal(m)
	m.text("새벽 강가. %s이(가) 말없이 자리를 내어 준다. 나란히 앉아 낚싯줄을 드리웠다." % n.name)
	Clock.advance(60)
	var got := []
	for i in 2:
		var f := Fishing.roll("river", "worm")
		if f != "" and f != "blackscale" or (f == "blackscale" and i == 0):
			Fishing.land(f); got.append(Fishing.cfg().fish[f].name)
	Fishing.add_hobby("fishing", 4.0)
	m.text("잡은 것: %s" % (", ".join(got) if not got.is_empty() else "없음 — 그래도 강바람이 좋았다"))
	if "검은비늘 잉어" in got: m.text("[color=#c08070]%s이(가) 검은 비늘을 보고 얼굴을 찌푸린다.[/color]" % n.name)
	m.text("무슨 이야기를 할까?")
	m.option("강이 왜 이렇게 됐는지 묻는다", func():
		await m.clear_body()
		if Incidents.active():
			m.text("\"상류 쪽, 북쪽 숲 강변에서 썩은 냄새가 나. 검은 게 꿈틀대는 걸 봤어. 혼자 가진 마. 아니면 대학 교수 양반한테 강물을 떠다 보여 주든가.\"")
			Incidents.learn_cause("스텐의 이야기")
		elif Incidents.resolved():
			m.text("\"요즘은 물이 맑아. 이맘때면 송어가 올라오지.\"")
		else:
			m.text("\"강은 기분이 있어. 비 오는 날엔 무지개 송어, 밤엔… 빛버섯 냄새를 좋아하는 놈이 있지.\"")
		Social.change(id, {"trust":3}, "", "")
		m.option("확인", m.close))
	m.option("그의 옛날 이야기를 청한다", func():
		await m.clear_body()
		m.text("\"아버지가 이 강에서 날 키웠어. 배 한 척, 그물 하나. …그 배는 지금 브룬네 대장간 뒤에서 썩고 있지.\"")
		Social.change(id, {"aff":6}, "자기 아버지 이야기를 들려줬다", "story")
		m.option("확인", m.close))
	m.option("조용히 찌만 바라본다", func():
		await m.clear_body()
		m.text("한참 말이 없다. 그게 편했다. %s이(가) 작게 웃는다. \"너 낚시할 줄 아는구나.\"" % n.name)
		Social.change(id, {"trust":5}, "말없이 함께 낚시했다", "")
		m.option("확인", m.close))
	m.closed.connect(func(): _maybe_introduce(id))

## A friend who trusts you introduces you to their friend — a door you could not open alone.
static func _maybe_introduce(id: String) -> void:
	if int(Social.rel(id).trust) < 25: return
	for f in DB.npc(id).get("friends", []):
		if Social.remembers(f, "introduced"): continue
		Social.change(f, {"trust":10,"aff":6}, "%s의 소개로 알게 되었다" % DB.npc(id).name, "introduced")
		Social.rel(f).met = true
		Bus.say("%s이(가) 당신을 %s에게 소개해 주었다." % [DB.npc(id).name, DB.npc(f).name], "good")
		return

## Shared meal scene: eat, then one short exchange shaped by who it is and what you've been through.
static func meal(npc: Node, dish: String) -> void:
	var id: String = npc.id
	var r := Cooking.share(id, dish)
	var m := Modal.new("%s와(과) 식사" % npc.def.name, Vector2(300, 0)); G.hud.open_modal(m)
	if dish == "@inn": m.text("여관 구석 자리에서 하랄드의 스튜를 나눠 먹었다.")
	elif dish == "@free": m.text("%s이(가) 한 상 차려 두었다. 초대받은 저녁이다." % npc.def.name)
	else: m.text("%s을(를) 나눠 먹었다.%s" % [DB.item_name(dish), " %s이(가) 한 입 먹고 눈을 동그랗게 뜬다." % npc.def.name if r.homemade else ""])
	var lines := []
	if Social.remembers(id, "river_hero"): lines.append("\"강 일은 정말 고마웠어. 이 밥은 내가 사야 했는데.\"")
	if Social.remembers(id, "promise_kept"): lines.append("\"넌 약속은 지키더라. 요즘 그런 사람 드물어.\"")
	if Social.remembers(id, "promise_broken"): lines.append("\"…지난번엔 왜 안 왔어? 기다렸는데.\"")
	if lines.is_empty(): lines.append("\"%s\"" % npc.def.get("desire", "그냥 이렇게 사는 거지.").replace("것", "게 꿈이야") if int(Social.rel(id).trust) >= 15 else "\"맛있네. 다음엔 내가 살게.\"")
	m.text(lines[0])
	m.text("[color=#8a8078]호감 %+d%s[/color]" % [int(r.aff), " · 좋아하는 음식이었다" if r.liked else ""])
	m.option("확인", m.close)

## Farm morning with Geir: real work (turnips for you), and his worries spill out.
static func farm_together(id: String) -> void:
	var n := DB.npc(id)
	var m := Modal.new("%s와(과) 밭일" % n.name, Vector2(300, 0)); G.hud.open_modal(m)
	Clock.advance(180); P.since_food += 60
	Inv.add("turnip", 3); Prof.add_xp("farmer", 2.0, "con")
	m.text("해가 뜨기 전부터 순무를 뽑았다. 허리가 뻐근하다. (순무 ×3)")
	if Cases.active("debt"): m.text("\"…빚 때문에 잠이 안 와. 솔베이그는 사정 같은 거 안 봐.\"")
	elif Cases.done("debt") and Cases.s.debt.by in ["work", "negotiate", "paid"]: m.text("\"자네 덕에 이 밭이 아직 내 거야. 딸애한테도 얘기했지.\"")
	else: m.text("\"땅은 거짓말을 안 해. 사람이 문제지.\"")
	m.option("확인", m.close)

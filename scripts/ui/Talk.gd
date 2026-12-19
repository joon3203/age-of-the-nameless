extends RefCounted
class_name Talk
## NPC conversations. Options are generated from the NPC's role, the relationship, and world state,
## so the same person offers different actions as the player's status changes.

static func _greet(id: String) -> String:
	var n := DB.npc(id); var dlg: Dictionary = DB.d.dialog
	var att := Social.attitude(id)
	if n.get("role", "") == "child":
		var k := Children.kid(id)
		if not k.is_empty():
			if Children.stage_idx(k) == 0: return "(옹알옹알... 당신을 보고 방긋 웃는다)"
			if int(k.bond) < 25: return "\"...왜요.\" (눈을 피한다)"
			return ["\"왔어요! 오늘은 뭐 해요?\"", "\"같이 놀아요!\"", "\"오늘 광장에서 경비병 아저씨 봤어요!\""][Clock.day() % 3]
	var lines: Array = dlg.greet[att]
	if Life.dirt() >= 65 and att in ["neutral", "wary"]: return ["\"...윽, 무슨 냄새야. 좀 씻고 다녀요.\"", "(상대가 코를 찡그리며 한 걸음 물러선다)", "\"목욕탕이 어디 있는지 알려 줄까요?\""][randi() % 3]
	if att in ["neutral", "friend", "admire"] and n.has("greet"): lines = n.greet      # people with a voice of their own
	var t: String = lines[randi() % lines.size()]
	var tag := Social.top_fame_tag()
	if att in ["admire", "friend", "neutral"] and Social.fame >= 15 and dlg.fame_lines.has(tag):
		t += " " + dlg.fame_lines[tag][randi() % dlg.fame_lines[tag].size()]
	if P.race != "human" and n.get("xenophobe", false) and att != "friend":
		var rr: Array = dlg.race_remarks.get(P.race, [])
		if not rr.is_empty(): t += " " + rr[randi() % rr.size()]
	var ml := Succession.remembered_line(id)
	if ml != "" and randf() < 0.5: t += "\n[color=#c8b8a0]%s[/color]" % ml
	for m in Social.rel(id).mem:
		if m.tag in ["crime", "heretic", "mutant", "rookie", "neighbor"] and randf() < 0.6:
			t += "\n[color=#a89888](%s의 기억: %s)[/color]" % [n.name, m.text]
			break
	return t

static func _header(id: String) -> String:
	var n := DB.npc(id); var r := Social.rel(id)
	var st := Romance.stage_name(id)
	if st != "": st = " [color=#ff8fa8]♥ %s[/color]" % st
	return "[b][color=#f6d070]%s[/color][/b]%s\n[color=#9a90a0]%s · %s[/color]\n%s" % [n.name, st, n.job, DB.d.races.get(n.race, {"name":"인간"}).name if DB.d.races.has(n.race) else "인간", stat_line(r)]

## Feelings toward the player as coloured marks; zero values are dimmed and fear is shown only when there is some.
static func stat_line(r: Dictionary) -> String:
	var stats := ""
	for e in [["♥", "호감", int(r.aff), "#ff8fa8"], ["◆", "신뢰", int(r.trust), "#8cc0ff"], ["★", "존경", int(r.respect), "#f0c860"], ["▲", "공포", int(r.fear), "#ff7a6a"]]:
		if e[1] == "공포" and e[2] == 0: continue
		var live: bool = e[2] != 0
		stats += "[color=%s]%s[/color][color=%s] %s %d[/color]   " % [e[3] if live else "#5a5262", e[0], "#d8cfc0" if live else "#7a7280", e[1], e[2]]
	return stats.strip_edges()

static func open(npc: Node) -> void:
	var id: String = npc.id
	var n := DB.npc(id)
	npc.mode = "talk"
	var first = not Social.rel(id).met
	Social.rel(id).met = true
	Quests.on_talk(id)
	var m := Modal.new("", Vector2(300, 0))
	m.set_portrait(npc.def.get("look", {}) if "def" in npc else n.get("look", {}), id)
	G.hud.open_modal(m)
	m.closed.connect(func(): if is_instance_valid(npc) and npc.mode == "talk": npc.mode = "schedule")
	_main(m, npc, first)

static func _main(m: Modal, npc: Node, first := false) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	await m.clear_body(false)
	if m.portrait: m.set_portrait(npc.def.get("look", {}) if "def" in npc else n.get("look", {}), id)
	m.text(_header(id))
	var att := Social.attitude(id)
	m.text(_greet(id))
	if att == "hostile" or att == "afraid":
		if att == "afraid" and Crime.is_wanted():
			m.option("(겁에 질린 표정이다) 떠난다", m.close)
			return
	m.option("이야기를 나눈다", func(): _chat(m, npc))
	TalkExtra.quest_options(m, npc)
	var news := CaseTalk.has_news(id)
	var kid_news := Children.news(Children.kid(id)) if Children.is_child(id) else ""
	if kid_news in ["fish", "future"]:
		m.option("★ %s이(가) 할 말이 있다" % n.name, func(): _child_moment(m, npc, kid_news))
	if news or n.get("core", false):
		m.option(("★ " if news else "") + "요즘 고민을 묻는다", func(): CaseTalk.menu(m, npc))
	if not npc.crime_info.is_empty():
		m.option("★ 목격한 걸 잊으라고 협박한다 (힘·명성)", func(): _intimidate(m, npc))
		m.option("★ 입막음 돈을 준다 (30G)", func(): _bribe(m, npc), Inv.gold < 30)
	m.option("일·거래·용무 ▸", func(): _group(m, npc, "work"))
	if not (n.get("guard", false) or n.get("role", "") in ["child", "elder"]):
		m.option("함께하기 ▸", func(): _group(m, npc, "together"))
	m.option("관계 ▸", func(): _group(m, npc, "relation"))
	m.option("작별", m.close)

## Grouped submenus keep the first screen short; the group is rebuilt from current state each time.
static func _group(m: Modal, npc: Node, which: String) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	var att := Social.attitude(id)
	await m.clear_body(false)
	m.text(_header(id))
	var before := m._all_buttons(m).size()
	match which:
		"work":
			PowerTalk.options(m, npc)
			_role_options(m, npc)
		"together":
			_together_options(m, npc)
			if Romance.is_candidate(id): _romance_options(m, npc)
		"relation": _relation_options(m, npc, att)
	if m._all_buttons(m).size() == before: m.text("[color=#8a8078](지금은 할 수 있는 게 없다)[/color]")
	m.option("돌아가기", func(): _main(m, npc))

static func _relation_options(m: Modal, npc: Node, att: String) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	m.option("선물을 준다", func(): _gift(m, npc))
	if Politics.can_canvass(id) and att != "hostile":
		var sc := Politics.support_score(id)
		m.option("지지를 부탁한다 (지지도 %d/%d)" % [sc, int(Politics.cfg().pledge_threshold)], func():
			Politics.canvass(id); _main(m, npc), WS.fact("canvass_%s_%d" % [id, Clock.day()]))
	if Politics.rank() >= 1 and id in Politics.councilors():
		m.option("법안 지지를 부탁한다", func(): _lobby(m, npc))
	if Court.can_testify(id):
		m.option("재판에서 내 편으로 증언해 달라고 한다", func():
			Court.ask_testify(id); Bus.say("%s이(가) 증언해 주기로 했다. (무죄 가능성 %d%%)" % [n.name, int(Court.acquit_chance() * 100)], "good"); _main(m, npc))
	if Prof.rank("thief") >= 0 and n.role not in ["fence", "child"] and att != "hostile":
		var ch := Duty.pickpocket_chance(npc)
		m.option("소매치기한다 (성공 %d%%)" % int(ch * 100), func(): m.close(); Duty.pickpocket(npc),
			WS.fact("pp_%s_%d" % [id, Clock.day()]))

## Doing things together: share a meal, walk somewhere, keep/move a promise.
static func _together_options(m: Modal, npc: Node) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	if n.get("guard", false) or n.get("role", "") in ["child", "elder"]: return
	if int(Social.rel(id).aff) >= 10:
		var dishes := Cooking.dishes_owned()
		var at_inn: bool = G.player.area == "inn"
		var can: bool = Cooking.can_share(id) and (not dishes.is_empty() or (at_inn and Inv.gold >= 12))
		var why := ""
		if WS.fact("meal_%s_%d" % [id, Clock.day()]): why = " — 오늘은 이미 함께 먹었다"
		elif dishes.is_empty() and not at_inn: why = " — 나눌 요리가 없다 (여관에서는 12G)"
		m.option("함께 먹자고 한다" + why, func(): _meal_menu(m, npc), not can)
	if Bonds.companion == id:
		m.option("이제 돌아가도 된다고 한다", func(): Bonds.dismiss(); m.close())
	elif int(Social.rel(id).aff) >= 20 and not Clock.is_night() and Bonds.companion == "":
		m.option("같이 다니자고 한다 (3시간)", func(): Bonds.ask_follow(id); m.close())
	if Housing.owned and int(Social.rel(id).aff) >= 20 and Bonds.pending_with(id).is_empty():
		m.option("내일 저녁 우리 집에 초대한다", func():
			Bonds.make_promise(id, Clock.day() + 1, 18, 21, "house_inside", "home_meal")
			Bus.say("%s: \"정말? 꼭 갈게.\" (내일 18~21시, 우리 집)" % npc.def.name, "good"); _main(m, npc))
	if RavenGameUI.cfg().opponents.has(id) and int(Social.rel(id).aff) >= 0:
		m.option("까마귀 길 한 판 하자고 한다 (주사위 놀이)", func(): m.close(); RavenGameUI.open_with(id))
	var pr := Bonds.pending_with(id)
	if not pr.is_empty():
		m.text("[color=#a0c8ff](약속: %d일 %d~%d시, %s)[/color]" % [int(pr.day) + 1, int(pr.from), int(pr.to), {"riverside":"강변"}.get(pr.anchor, pr.anchor)])
		m.option("약속을 미룬다", func(): Bonds.cancel(id); _main(m, npc))

static func _meal_menu(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("무엇을 같이 먹을까?")
	for d in Cooking.dishes_owned():
		var dd: String = d
		m.option("%s ×%d" % [DB.item_name(dd), Inv.count(dd)], func(): m.close(); JointUI.meal(npc, dd))
	if G.player.area == "inn":
		m.option("여관 스튜를 산다 (12G)", func(): m.close(); JointUI.meal(npc, "@inn"), Inv.gold < 12)
	m.option("돌아가기", func(): _main(m, npc))

static func _chat(m: Modal, npc: Node) -> void:
	var id: String = npc.id; var n := DB.npc(id); var dlg: Dictionary = DB.d.dialog
	await m.clear_body(false)
	m.text(_header(id))
	var lines: Array = n.get("lines", dlg.personality.get(n.personality, ["..."]))
	var rumors: Array = dlg.get("rumors_" + Regions.current, dlg.rumors)
	var t: String = lines[randi() % lines.size()]
	var own := TalkExtra.chat_line(id)
	if own != "" and randf() < 0.6: t = own
	var r := Social.rel(id)
	if int(r.aff) >= 0:
		t += "\n\n[color=#c8b8a0]\"%s\"[/color]" % rumors[randi() % rumors.size()]
	if int(r.trust) >= 20:
		t += "\n[color=#a89888](%s은(는) 조용히 털어놓는다: \"내 소원은 %s.\")[/color]" % [n.name, n.get("desire", "...")]
	m.text(t)
	var key := "chat_%d" % Clock.day()
	if not Social.remembers(id, key):
		var cha := P.stat("cha")
		Social.change(id, {"aff": 1 + cha / 5, "trust": 1}, "", key)
		P.train_stat("cha", 1.5)
		Social.remember(id, "대화를 나눴다", key)
	Clock.advance(10)
	m.option("다른 이야기", func(): _main(m, npc))
	m.option("작별", m.close)

static func _intimidate(m: Modal, npc: Node) -> void:
	var id: String = npc.id
	var power := P.stat("str") * 3 + Social.infamy + (20 if Inv.weapon().size() > 0 else 0)
	var resist := 20 + int(Social.rel(id).trust) + (40 if npc.def.get("guard", false) else 0)
	await m.clear_body(false)
	if power >= resist:
		m.text("%s의 얼굴이 하얗게 질린다. \"아, 아무것도 못 봤어요...\"" % npc.def.name)
		Crime.witness_silenced(id); npc.crime_info = {}
		Social.change(id, {"fear":30,"aff":-20}, "협박당했다", "threat")
		Social.add_infamy(2)
	else:
		m.text("\"감히 날 협박해?\" %s이(가) 경비병을 부르러 달려간다!" % npc.def.name)
		Social.change(id, {"aff":-15}, "협박하려 했다", "threat")
		npc.mode = "report"
	m.option("확인", m.close)

static func _bribe(m: Modal, npc: Node) -> void:
	var id: String = npc.id
	await m.clear_body(false)
	var greedy: bool = npc.def.personality in ["shrewd", "sly", "ambitious", "weary"] or int(Social.rel(id).aff) > 0
	Inv.add_gold(-30)
	if greedy and not npc.def.get("guard", false):
		m.text("%s이(가) 돈을 챙긴다. \"...난 아무것도 못 봤수.\"" % npc.def.name)
		Crime.witness_silenced(id); npc.crime_info = {}
		Social.change(id, {"trust":-5}, "입막음 돈을 받았다", "bribe")
	else:
		m.text("\"이런 걸로 날 매수하려고?\" 돈은 사라졌고, 그는 여전히 신고할 생각이다.")
		Social.change(id, {"aff":-10}, "매수하려 했다", "bribe")
	m.option("확인", m.close)

static func _gift(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("무엇을 줄까?")
	var any := false
	var sc := UIKit.scroll(Vector2(280, 120)); var v := UIKit.vbox(2); sc.add_child(v); m.add(sc)
	for id in Inv.items:
		var it := DB.item(id)
		if it.type in ["weapon", "armor"] and (Inv.equip.weapon == id or Inv.equip.armor == id) and Inv.count(id) <= 1: continue
		any = true
		var mark := " ♥" if id in npc.def.get("likes", []) and Social.rel(npc.id).met and int(Social.rel(npc.id).trust) >= 10 else ""
		v.add_child(UIKit.button("%s ×%d%s" % [it.name, Inv.count(id), mark], func():
			Social.gift(npc.id, id)
			var liked: bool = id in npc.def.get("likes", [])
			var hate: bool = id in npc.def.get("dislikes", [])
			var gift_t := str(DB.item(id).get("type", "")) == "gift"
			Bus.say("%s: %s" % [npc.def.name, "정말 좋아요!" if liked else ("...이런 걸 왜." if hate else ("어머, 이걸 저한테요?" if gift_t else "고마워요."))], "good" if not hate else "bad")
			if hate: Life.pop(npc.global_position, "...", Color(0.6, 0.6, 0.7))
			else: Life.hearts(npc.global_position, 5 if liked else (3 if gift_t else 1))
			_main(m, npc)))
	if not any: m.text("줄 만한 게 없다.")
	m.option("돌아가기", func(): _main(m, npc))

static func _romance_options(m: Modal, npc: Node) -> void:
	var id: String = npc.id
	var st := Romance.stage_of(id)
	if int(Social.rel(id).aff) >= int(Romance.cfg().date_min_aff):
		var warn := ""
		var others := Romance.partners_except(id)
		if not others.is_empty(): warn = " — %s이(가) 알게 된다!" % DB.npc(others[0]).name
		m.option("데이트를 신청한다%s" % warn, func(): _date(m, npc), not Romance.can_date(id))
	if st == Romance.DATING:
		m.option("마음을 고백한다", func(): _confess(m, npc))
	elif st == Romance.LOVER:
		m.option("청혼한다", func(): _propose(m, npc))
	elif st == Romance.ENGAGED:
		m.text("[color=#ff8fa8](약혼 중 — 결혼식은 %s에게)[/color]" % str(Regions.kinfo("priest", "신전의 사제")))
	elif st == Romance.MARRIED:
		m.text("[color=#ff8fa8](배우자 — 밤엔 우리 집에서 지낸다. 집에서 자면 도시락을 챙겨 준다)[/color]")
		var cm := Children.conceive_missing()
		if Children.expecting >= 0:
			m.text("[color=#ff8fa8](새 식구가 %d일 뒤 찾아온다)[/color]" % (Children.expecting - Clock.day()))
		elif Children.kids.size() < int(Children.cfg().max):
			m.option("아이를 갖자고 한다%s" % ((" — " + ", ".join(cm)) if not cm.is_empty() else ""), func():
				Children.conceive(); Bus.say("%s이(가) 수줍게 웃었다. %d일 뒤 새 식구가 생긴다." % [npc.def.name, int(Children.cfg().expect_days)], "good"); _main(m, npc), not cm.is_empty())

static func _date(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("어디로 갈까?")
	var dd: Dictionary = Romance.cfg().dates
	for k in Romance.dates_here():
		var kind: String = k
		var why := Romance.date_block(kind)
		m.option("%s%s%s" % [dd[kind].name, (" (%dG)" % int(dd[kind].cost)) if int(dd[kind].get("cost", 0)) > 0 else "", (" — " + why) if why != "" else ""], func(): _date_topic(m, npc, kind), why != "")
	m.option("돌아가기", func(): _main(m, npc))

static func _date_topic(m: Modal, npc: Node, kind: String) -> void:
	await m.clear_body(false)
	var id: String = npc.id
	m.text("%s. 어떤 이야기를 꺼낼까?" % Romance.cfg().dates[kind].name)
	for t in Romance.topics_for(id):
		var tp: String = t
		m.option(Romance.cfg().topics[tp] + Romance.known_mark(id, tp), func():
			var holder := [0]
			G.hud.fade_out_in(func(): holder[0] = Romance.do_date(id, kind, tp))
			await m.get_tree().create_timer(0.35, true, false, true).timeout
			await m.clear_body(false)
			var r: int = holder[0]
			m.text(["%s의 표정이 굳었다. 이 이야기는 싫어하는 것 같다.", "%s은(는) 예의 바르게 들어 주었다.", "%s의 눈이 반짝인다! 이야기가 끝없이 이어졌다."][r + 1] % npc.def.name)
			m.option("확인", func(): _main(m, npc)))

static func _child_options(m: Modal, npc: Node) -> void:
	var k := Children.kid(npc.id)
	if k.is_empty(): return
	if k.career != "" and Children.news(k) == "ask":
		m.text("\"%s\"" % Children.ask_text(k))
		var amt := Children.ask_amount(k)
		m.option("도와준다%s" % (" (%dG)" % amt if amt > 0 else ""), func(): Children.answer_ask(npc.id, true); _group(m, npc, "work"), Inv.gold < amt)
		m.option("이번엔 어렵다", func(): Children.answer_ask(npc.id, false); _group(m, npc, "work"))
	m.text("[color=#ffd8a0]%s · %d살 · 유대 %d[/color]" % [Children.stage_name(k), Children.age(k), int(k.bond)])
	var edu := []
	for s in k.edu: edu.append("%s %d" % [Children.cfg().subjects[s].name, int(k.edu[s])])
	if not edu.is_empty(): m.text("[color=#8a8078]배운 것: %s[/color]" % ", ".join(edu))
	if k.career != "":
		m.text("[color=#8a8078]지금은 %s(으)로 살고 있다.[/color]" % Children.career_label(k.career))
		if not k.left and Children.age(k) >= int(Succession.cfg().heir_age):
			m.option("가업을 물려주고 은퇴한다", func(): _retire(m, npc))
		return
	m.text("[color=#8a8078]이대로 자라면: %s (성인 18살)[/color]" % Children.career_label(Children.predicted_career(k)))
	if Children.age(k) >= 5:
		m.option("같이 낚시 가자 (1시간 반)", func():
			m.close(); G.hud.fade_out_in(func():
				var r := Children.fish_with_child(npc.id)
				Bus.say("%s와(과) 강가에서 낚시했다.%s" % [k.name, " %s을(를) 낚았다!" % Fishing.cfg().fish[r.fish].name if r.get("fish", "") not in ["", "blackscale"] else ""], "good")), not Inv.has("rod") or Clock.is_night())
	if Children.age(k) >= 7:
		m.option("까마귀 길 한 판", func(): m.close(); RavenGameUI.open_with(npc.id, "family"))
	m.option("함께 놀아 준다 (1시간)", func():
		Children.play(npc.id); Bus.say("%s이(가) 까르르 웃는다." % k.name, "good"); _main(m, npc), not Children.can_play(k))
	m.option("무언가 가르친다 (2시간)", func(): _teach(m, npc), Children.is_adult(k) or WS.fact("teach_%s_%d" % [k.id, Clock.day()]) or Children.age(k) < 3)
	m.option("용돈을 준다 (10G)", func():
		Children.allowance(npc.id); _main(m, npc), Inv.gold < 10)

static func _retire(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	var k := Children.kid(npc.id)
	m.text("정말 %s에게 집안을 물려줄까? 이후 당신은 %s(으)로 플레이한다." % [k.name, k.name])
	m.text("[color=#8a8078]지금의 당신은 집에서 지내는 은퇴한 어른이 된다. 상속세 %d%%, 평판·관계 절반 계승, 직업·기술·범죄 기록은 이어지지 않는다.[/color]" % int(float(Succession.cfg().inheritance_tax) * 100))
	m.option("물려준다", func():
		m.close()
		G.hud.fade_out_in(func():
			Succession.succeed(k.id, "retire")
			Bus.say("%d대 %s의 이야기가 시작된다." % [Succession.generation, P.pname], "good")
			SaveGame.save("autosave"), 0.8))
	m.option("아직은 아니다", func(): _main(m, npc))

static func _child_moment(m: Modal, npc: Node, what: String) -> void:
	await m.clear_body(false)
	var k := Children.kid(npc.id)
	if what == "fish":
		m.text("\"나도 낚시 가르쳐 줘! 칼레는 벌써 피라미 잡았대.\"")
		m.option("지금 같이 가자", func():
			m.close(); G.hud.fade_out_in(func(): Children.fish_with_child(npc.id); Bus.say("%s의 첫 낚시. 찌를 노려보는 눈이 반짝인다." % k.name, "good")), not Inv.has("rod") or Clock.is_night())
		m.option("다음에", func(): _main(m, npc))
	else:
		m.text("\"나… 커서 뭐가 되면 좋을까?\"")
		for s in Children.cfg().subjects:
			var sj: String = s
			m.option("%s의 길을 권한다" % Children.cfg().subjects[sj].name, func(): Children.advise_future(npc.id, sj); Bus.say("%s이(가) 고개를 끄덕인다." % k.name, "good"); _main(m, npc))

static func _teach(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	var k := Children.kid(npc.id)
	m.text("무엇을 가르칠까? 당신의 능력치와 직업 숙련이 높을수록 잘 배운다.")
	var subs: Dictionary = Children.cfg().subjects
	for s in subs:
		var sj: String = s
		var ok := Children.can_teach(k, sj)
		m.option("%s (+%d)%s" % [subs[sj].name, Children.teach_gain(sj), "" if ok else " — %d살부터" % int(subs[sj].min_age)], func():
			var g := Children.teach(npc.id, sj)
			Bus.say("%s에게 %s을(를) 가르쳤다. (+%d)" % [k.name, subs[sj].name, g], "good"); _main(m, npc), not ok)
	m.option("돌아가기", func(): _main(m, npc))

static func _confess(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	var id: String = npc.id
	var miss := Romance.confess_missing(id)
	if miss.is_empty():
		Romance.confess(id)
		m.text("떨리는 목소리로 마음을 전했다.\n[color=#ff8fa8]%s[/color]" % Romance.cfg().npcs[id].confess_yes)
	else:
		m.text("아직은 이르다. (%s)" % ", ".join(miss))
	m.option("확인", func(): _main(m, npc))

static func _propose(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	var id: String = npc.id
	var miss := Romance.propose_missing(id)
	if miss.is_empty():
		Romance.propose(id)
		m.text("반지를 내밀었다.\n[color=#ff8fa8]%s[/color]\n[color=#8a8078](%s에게 결혼식을 부탁하자)[/color]" % [Romance.cfg().npcs[id].proposal_yes, str(Regions.kinfo("priest", "신전의 사제"))])
	else:
		m.text("청혼하기 전에 갖춰야 할 것: %s" % ", ".join(miss))
	m.option("확인", func(): _main(m, npc))

static func _role_options(m: Modal, npc: Node) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	var att := Social.attitude(id)
	var refuses: bool = att == "hostile" or (Social.infamy >= 40 and n.role not in ["fence", "guard", "captain"])
	if VesperaTalk.handles(n.role):
		VesperaTalk.options(m, npc); return
	if AureliaTalk.handles(n.role):
		AureliaTalk.options(m, npc); return
	if SylvarenTalk.handles(n.role):
		SylvarenTalk.options(m, npc); return
	if AureliumTalk.handles(n.role):
		AureliumTalk.options(m, npc); return
	if n.role == "stable":
		Stable.options(m, npc); return
	if n.role == "smith" or id in ["torgeir", "au_c_vulcan"]: AureliumTalk.repair_options(m, npc)
	VesperaTalk.guard_options(m, npc)
	if TalkExtra.handles(n.role):
		if refuses: m.text("%s은(는) 당신과 거래하고 싶지 않아 한다." % n.name)
		else: TalkExtra.role_options(m, npc)
		return
	match n.role:
		"ferry":
			m.option("강 건너편으로 태워 달라 (3G)", func(): m.close(); Interact._ferry(true), Inv.gold < 3)
			m.option("강 이야기를 청한다", func():
				await m.clear_body(false)
				m.text("\"이 강은 남쪽 왕국까지 가. 바르도 같은 장사꾼이 오가는 길이지. 통행세? 의회 놈들은 강을 돈으로만 봐.\"")
				Social.change(id, {"trust":1}, "", "")
				m.option("돌아가기", func(): _group(m, npc, "work")))
		"lawyer":
			if Crime.is_wanted():
				m.option("변호를 맡긴다 (%dG · 형량 −40%%, 무죄 가능성 +35%%)" % Court.lawyer_fee(), func():
					if Court.hire_lawyer(): Bus.say("마그누스가 사건을 맡았다. 자수하면 법정에 함께 선다. (무죄 가능성 %d%%)" % int(Court.acquit_chance() * 100), "good")
					_group(m, npc, "work"), Court.lawyer or Inv.gold < Court.lawyer_fee())
			if Court.can_sue_divorce():
				m.option("배우자의 외도를 이유로 이혼 소송을 낸다 (승산 %d%%)" % int(Court.suit_chance({"by":"player","lawyer":true}) * 100), func():
					Court.sue_divorce(true)
					Bus.say("소장이 접수되었다. %d일 뒤 재판." % int(Court.cfg().suit_days), "info"); _group(m, npc, "work"))
			if not Court.suit("divorce").is_empty() and Court.suit("divorce").by != "player":
				m.option("이혼 소송 변론을 맡긴다 (40G, 승산 +25%%)", func():
					Court.defend("divorce"); _group(m, npc, "work"), Court.suit("divorce").get("lawyer", false) or Inv.gold < 40)
			m.option("법에 대해 묻는다", func():
				await m.clear_body(false)
				m.text("\"판사는 증거와 평판으로 판결하지. 변호인이 있으면 형량을 깎고, 당신을 믿는 사람이 증언해 주면 무죄도 노려볼 만해. 소송? 이유가 있어야 해. 배우자의 외도 같은.\"")
				m.option("돌아가기", func(): _group(m, npc, "work")))
		"factory":
			var hiring := (hash(str(Clock.day()) + "torvald") % 100) < 40 and Clock.hour() >= 7 and Clock.hour() <= 14
			if WS.fact("shift_%d" % Clock.day()):
				m.text("[color=#8a8078]\"오늘 일은 끝났어. 내일 또 와 보든가.\"[/color]")
			elif hiring:
				m.option("일당 알바를 한다 (4시간, 11G · 힘·체력)", func():
					m.close()
					G.hud.fade_out_in(func():
						WS.set_fact("shift_%d" % Clock.day()); Clock.advance(240); Inv.add_gold(11)
						P.train_stat("con", 2.0); P.train_stat("str", 1.5); P.since_food += 60
						Merchants.supply("solveig", 4); Merchants.supply("elin", 3)
						Social.change("torvald", {"trust":2}, "공방에서 일했다", "shift")
						Bus.say("베틀과 양모 더미 사이에서 하루를 보냈다. +11G", "good")))
			else:
				m.text("[color=#8a8078]\"오늘은 손이 남아. 사람은 안 써.\" (일감이 있는 날이 따로 있다)[/color]")
		"tailor":
			m.option("옷을 본다 · 판다", func(): m.close(); ShopUI.open("elin"), refuses)
			m.option("머리를 손질한다 (이발 %dG)" % int(DB.d.style.barber_price), func(): m.close(); StyleUI.barber(), refuses)
			m.option("옷장을 연다 (겉모습·모자·염색)", func(): m.close(); StyleUI.wardrobe())
			m.option("요즘 유행을 묻는다", func():
				await m.clear_body(false)
				m.text("\"겨울엔 누구나 모피 깃을 찾지. 귀족 거리 사람들은 옷으로 사람을 재. 더블릿 하나면 문지기 눈빛이 달라질걸.\"")
				m.option("돌아가기", func(): _group(m, npc, "work")))
		"barkeep":
			m.option("싸구려 술과 음식 (거래)", func(): m.close(); ShopUI.open("grim"), refuses)
			m.option("다락 침상에서 잔다 (%dG, 효율 낮음)" % int(DB.d.shops.grim.room), func():
				Inv.add_gold(-int(DB.d.shops.grim.room)); m.close(); Interact._sleep_menu(0.72, "선술집 다락"), Inv.gold < int(DB.d.shops.grim.room))
			if Assassin.can_collect():
				m.option("★ 인장 반지를 내민다", func():
					var pay := Assassin.collect(); Bus.say("그림이 말없이 돈주머니를 밀었다. +%dG" % pay, "crime"); _group(m, npc, "work"))
			elif Assassin.eligible() and Assassin.job.is_empty():
				m.option("\"조용한 일거리는 없나\" (청부 · 보수 %dG)" % Assassin.fee(), func():
					await m.clear_body(false)
					if Assassin.take():
						m.text("\"%s. 밤에 %s 쪽을 지나간다. 경호원이 %d명. 이틀 안에. 반지를 가져와.\"" % [Assassin.job.name, DB.bal("zones", {}).get(G.world.zone_at(G.world.anchors.get(Assassin.job.spot, Vector2.ZERO)).get("id", ""), {}).get("name", "어딘가"), Assassin.guards_n()])
						m.text("[color=#ff9a80]도시 안의 살인이다. 누가 보면 현상금 300G짜리 살인범이 된다. 밤에, 멀리서, 복면을 쓰고.[/color]")
					else:
						m.text("\"지금은 손이 바빠 보이는군.\"")
					m.option("돌아가기", func(): _group(m, npc, "work")), not Assassin.can_take())
			m.option("뒷소문을 산다 (5G)", func():
				await m.clear_body(false)
				Inv.add_gold(-5)
				var tips := ["\"묘지기가 일을 그만뒀어. 밤에 무덤이 파헤쳐진대. 구울은 불빛보다 소리에 몰려.\"",
					"\"남쪽 강가에선 밤에 물에서 사람이 걸어 나온다더군. 느리지만 질겨.\"",
					"\"선돌 사이 고분엔 갑옷 입은 망자가 있어. 길드 놈들도 B급 아니면 안 가.\"",
					"\"성채 기사들은 시장보다 베른 말을 더 듣지. 이 도시가 누구 것인지는 칼이 정해.\"",
					"\"교수대 언덕에 까마귀가 늘었어. 곧 또 누가 매달리겠지.\""]
				m.text(tips[(Clock.day() + int(Clock.hour())) % tips.size()])
				Social.change(npc.id, {"trust":1}, "", "")
				m.option("돌아가기", func(): _group(m, npc, "work")), Inv.gold < 5)
		"fishmonger":
			m.option("생선을 판다 · 산다", func(): m.close(); ShopUI.open("gunhild"), refuses)
		"trader":
			m.option("외지 물건을 본다", func(): m.close(); ShopUI.open("bardo"), refuses)
			m.option("바깥 소식을 묻는다", func():
				await m.clear_body(false)
				m.text("\"남쪽 왕국엔 비단 길이 새로 났고, 동쪽 산맥 너머엔 용 소문이 돌아. 이 강이 막히지만 않으면 룬하임도 금방 커질 거야.\"")
				m.option("돌아가기", func(): _group(m, npc, "work")))
		"carpenter":
			m.option("널빤지를 산다 (%dG)" % int(Cases.c("boat").plank_price), func():
				Inv.add_gold(-int(Cases.c("boat").plank_price)); Inv.add("plank"); _group(m, npc, "work"), Inv.gold < int(Cases.c("boat").plank_price))
		"fisher":
			if not Inv.has("rod") and not Social.remembers(id, "lesson"):
				m.option("낚시를 배우고 싶다고 한다", func():
					await m.clear_body(false)
					Inv.add("rod"); Inv.add("worm", 3)
					Social.change(id, {"trust":5,"aff":4}, "낚시를 가르쳐 줬다", "lesson")
					m.text("\"낚싯대? 내 헌 거 줄게. 지렁이도 몇 마리.\"\n\"물가에서 [R]. 찌가 '!' 하면 바로 당기고, 버틸 땐 놈이 도는 쪽으로 따라가. 새벽·해질녘엔 송어, 비 오면 무지개 송어, 연못은 밤에 메기.\"")
					m.text("[color=#9fe870]낡은 낚싯대, 지렁이 ×3을 받았다.[/color]")
					m.option("고맙다", func(): _main(m, npc)))
			m.option("지렁이를 산다 (3마리 2G)", func():
				Inv.add_gold(-2); Inv.add("worm", 3); Social.change(id, {"aff":1}, "", ""); _main(m, npc), Inv.gold < 2)
			if Incidents.active():
				m.option("강이 왜 이런지 묻는다", func():
					await m.clear_body(false)
					if int(Social.rel(id).trust) >= 15:
						m.text("\"…북쪽 숲 쪽 상류야. 썩은 냄새가 거기서 내려와. 혼자 가진 마.\"")
						Incidents.learn_cause("스텐의 이야기")
					else:
						m.text("\"몰라. 고기가 없어. 그게 다야.\" (아직 당신을 잘 모른다)")
					m.option("돌아가기", func(): _main(m, npc)))
			if Bonds.pending_with(id).is_empty() and int(Social.rel(id).trust) >= 8:
				m.option("내일 새벽 같이 낚시하자고 한다", func():
					Bonds.make_promise(id, Clock.day() + 1, 5, 9, "riverside", "fish")
					Bus.say("약속: 내일 새벽 5~9시, 강변.", "info"); _main(m, npc))
		"inn":
			if Incidents.active() and not WS.fact("inn_supply_ok"):
				if not WS.fact("inn_supply_deal"):
					m.option("생선 공급 문제를 상의한다", func():
						await m.clear_body(false)
						m.text("\"강에서 고기가 안 올라오니 스튜를 못 끓여. 연못 고기라도 다섯 마리만 대 주면 마리당 7G 쳐 주지.\"")
						m.option("맡겠다", func(): WS.set_fact("inn_supply_deal"); Bus.say("하랄드에게 생선 5마리 납품 (연못 고기도 된다).", "info"); _main(m, npc))
						m.option("생각해 보겠다", func(): _main(m, npc)))
				else:
					m.option("생선을 납품한다 (%d/5)" % int(Incidents.river.supply), func():
						var k := Incidents.deliver_fish()
						Bus.say("생선 %d마리 납품. +%dG" % [k, k * 7] if k > 0 else "납품할 생선이 없다 (검은비늘 잉어는 안 받는다).", "good" if k > 0 else "info")
						_main(m, npc))
			m.option("방을 빌린다 (%dG, 오늘 밤)" % DB.d.shops.harald.room, func():
				if Inv.gold < int(DB.d.shops.harald.room): Bus.say("돈이 부족하다", "bad"); return
				Inv.add_gold(-int(DB.d.shops.harald.room)); WS.set_fact("inn_paid_%d" % Clock.day())
				Bus.say("방을 빌렸다. 여관 침대를 쓸 수 있다.", "good"); m.close(), refuses)
			m.option("먹고 마실 것 (거래)", func(): m.close(); ShopUI.open(id), refuses)
		"shop", "smith", "librarian":
			m.option("거래한다", func(): m.close(); ShopUI.open(id), refuses)
			if n.role == "librarian":
				_prof_options(m, npc, "humanist")
				if Prof.rank("humanist") >= 0: _letters_options(m, npc)
			if n.role == "smith":
				var free_nails: bool = int(Social.rel(id).trust) >= 10 and not Social.remembers(id, "nails_gift")
				m.option("쇠못 한 꾸러미를 부탁한다 (%s)" % ("신뢰로 공짜" if free_nails else "%dG" % int(Cases.c("boat").nails_price)), func():
					if free_nails: Social.remember(id, "못을 공짜로 줬다", "nails_gift")
					else: Inv.add_gold(-int(Cases.c("boat").nails_price))
					Inv.add("nails"); _group(m, npc, "work"), not free_nails and Inv.gold < int(Cases.c("boat").nails_price))
		"guild":
			m.option("의뢰 게시판", func(): m.close(); BoardUI.open())
			_prof_options(m, npc, "hunter")
			m.option("전리품 매각 (길드 매입가)", func(): m.close(); ShopUI.open(id), refuses)
		"hunter":
			m.option("사냥 요령을 묻는다", func():
				await m.clear_body(false)
				m.text("\"늑대는 덤비기 직전 몸을 낮추고 붉게 달아오르지. 그때 옆으로 굴러. 멧돼지는 나무 앞에서 피하면 지가 박고 기절해. 방패질(K)은 타이밍만 맞으면 패링이 된다.\"")
				Prof.add_xp("hunter", 1.0)
				m.option("고맙다", func(): _main(m, npc)))
		"professor":
			_prof_options(m, npc, "scholar")
			_science_options(m, npc)
			m.option("연구에 대해 묻는다", func():
				await m.clear_body(false)
				m.text("\"자료가 있어야 실험을 하지. 도서관에서 자료를 열람하거나, 숲에서 몬스터 사체를 '관찰'(E)하게. 그 다음 연구 책상에서 변인을 바꿔가며 실험하는 거야. 논문이 나오면 내 강의실 연단에서 발표하게.\"")
				m.option("알겠다", func(): _main(m, npc)))
			if Incidents.active() and (Inv.has("river_sample") or Inv.has("fish_blackscale")) and int(Incidents.river.purifier_day) < 0:
				m.option("검은 강물 시료를 보인다", func():
					await m.clear_body(false)
					Incidents.give_sample_to_einar()
					m.text("\"흠… 이건 변이 점액이야! 상류 어딘가에 둥지가 있겠군. 둥지를 부수든가, 내가 정화제를 만들든가. 이틀만 주게.\"")
					m.option("부탁드립니다", func(): _main(m, npc)))
			if Incidents.purifier_ready():
				m.option("정화제를 받는다", func():
					Incidents.take_purifier(); Bus.say("정화제를 받았다. 강가의 검은 물에 부으면 된다.", "good"); _main(m, npc))
			if Inv.has("pelt_mut") or Inv.has("gel_mut"):
				m.option("변이 표본을 판다 (연구용)", func(): m.close(); ShopUI.open("einar_buy"))
		"headmaster":
			_prof_options(m, npc, "mage")
			if Magic.can_take_title():
				m.option("★ 칭호를 받는다: 소서러", func(): Magic.take_title("소서러"); Bus.say("이제 당신은 소서러다. 마법의 힘 +15%", "good"); _group(m, npc, "work"))
				m.option("★ 칭호를 받는다: 소서리스", func(): Magic.take_title("소서리스"); Bus.say("이제 당신은 소서리스다. 마법의 힘 +15%", "good"); _group(m, npc, "work"))
			if Magic.can_teach():
				m.option("★ 마법학교 교사가 된다 (주급)", func(): Magic.become_teacher(); _group(m, npc, "work"))
			if Magic.can_lead():
				m.option("★ 교장직을 잇는다 (그랜드마스터)", func():
					Magic.become_headmaster(); Social.change("ilianel", {"respect":20}, "교장직을 물려받았다", "successor"); _group(m, npc, "work"))
			m.option("마법학교 매점", func(): m.close(); ShopUI.open("ilianel"), refuses)
		"teacher":
			if Prof.rank("mage") >= 0:
				m.option("수업을 받는다 (2시간)", func(): m.close(); LessonUI.open(npc), not (Clock.hour() >= 8 and Clock.hour() < 18))
				m.option("승급 시험을 치른다", func(): m.close(); Interact.mage_exam(), Prof.rank("mage") >= 2)
			else:
				m.text("[color=#8a8078]\"수업은 마법학교 학생만 들을 수 있어. 일리아넬 교장께 입학을 신청하렴.\"[/color]")
		"priest":
			_prof_options(m, npc, "priest")
			if Prof.rank("priest") >= 0:
				m.option("예배 봉사 (3시간)", func():
					m.close()
					G.hud.fade_out_in(func():
						Clock.advance(180); Prof.bump("temple_service"); Prof.add_xp("priest", 4.0, "wil")
						Social.add_faction("temple", 2); Social.change(npc.id, {"trust":3}, "성실히 봉사했다", "service")
						Bus.say("제단을 닦고 순례자를 맞았다. 신전 평판 +2", "good")))
			if Prof.rank("priest") >= 1:
				m.option("광장에서 설교한다", func(): m.close(); _sermon())
			m.option("상처를 치료받는다 (20G)", func():
				if Inv.gold < 20: Bus.say("돈이 부족하다", "bad"); return
				Inv.add_gold(-20); P.heal_injuries(); P.hp = P.max_hp(); Social.add_faction("temple", 1)
				Bus.say("헬가가 상처를 꿰매고 기도해 주었다.", "good"); m.close(), refuses or P.injuries.is_empty() and P.hp >= P.max_hp())
			var fiance := Romance.engaged_to()
			if fiance != "":
				m.option("%s와(과)의 결혼식을 올린다 (%dG, 3시간)" % [DB.npc(fiance).name, int(Romance.cfg().wedding_fee)], func():
					m.close(); G.hud.fade_out_in(func(): Romance.wedding()), Inv.gold < int(Romance.cfg().wedding_fee))
			var am := Children.adopt_missing()
			m.option("고아를 입양한다 (헌금 %dG)%s" % [int(Children.cfg().adopt_fee), (" — " + ", ".join(am)) if not am.is_empty() else ""], func():
				var k := Children.adopt()
				if not k.is_empty(): Bus.say("%s이(가) 쭈뼛거리며 당신의 손을 잡았다." % k.name, "good")
				m.close(), not am.is_empty())
			if Romance.spouse != "":
				m.option("%s와(과) 이혼한다" % DB.npc(Romance.spouse).name, func():
					Romance.break_up(Romance.spouse, "신전에서 이혼을 청했다"); m.close())
			m.option("헌금한다 (10G)", func():
				if Inv.gold < 10: return
				Inv.add_gold(-10); Social.add_faction("temple", 2, true); Social.change(id, {"aff":2,"trust":2}, "헌금했다", "donation"); m.close())
		"clerk":
			var due := Economy.tax_due + Economy.fines
			m.option("세금 납부 (%dG)" % due, func():
				if Economy.pay_tax(): Bus.say("세금을 냈다.", "good")
				else: Bus.say("돈이 부족하다", "bad")
				m.close(), due <= 0)
			m.option("현상금 정산 (%dG)" % int(Crime.bounty * 1.25), func():
				if Crime.pay_bounty(): Bus.say("현상금을 정산했다. 더 이상 수배되지 않는다.", "good")
				else: Bus.say("돈이 부족하다", "bad")
				m.close(), not Crime.is_wanted())
			if not Housing.owned:
				m.option("변두리 초가집 구입 (%dG)" % Housing.price(), func():
					if Housing.buy(): G.world.rebuild_house()
					else: Bus.say("돈이 부족하다", "bad")
					m.close(), refuses)
			_prof_options(m, npc, "politician")
			if Politics.rank() >= 0:
				m.option("선거·의회 현황", func(): _politics_status(m, npc))
				m.option("광장에서 유세한다 (2시간)", func(): m.close(); _speech())
			if Politics.rank() >= 1:
				m.option("의회에 법안을 상정한다", func(): _bills(m, npc), not Politics.can_hold_session())
			m.option("시정 현황을 묻는다", func():
				await m.clear_body(false)
				m.text("세율: %d%% · 숲 위험도: %.1f/10\n%s" % [int(WS.tax_rate() * 100), WS.danger(), "변이 연구 제한령 시행 중" if WS.fact("mutation_research_banned") else "특별한 규제 없음"])
				m.option("돌아가기", func(): _main(m, npc)))
		"captain", "guard":
			if Crime.is_wanted():
				m.option("자수한다", func(): m.close(); arrest(npc))
			if n.role == "captain":
				_prof_options(m, npc, "soldier")
				if Prof.rank("soldier") >= 0:
					m.option("순찰 근무를 받는다 (5시간)", func():
						Duty.start_patrol(); m.close(), Duty.has_job())
					m.option("야간 경계에 나선다 (밤)", func():
						Duty.start_watch(); m.close(), Duty.has_job() or not Clock.is_night())
					if Duty.has_job("patrol") or Duty.has_job("watch"):
						m.option("근무를 포기한다", func(): Duty._fail("근무를 포기했다."); m.close())
				if Duty.can_inform():
					m.option("뒷골목 도둑 길드를 고발한다", func(): _inform(m, npc))
		"fence":
			if Duty.npc_jailed(id):
				m.text("[color=#8a8078](철창 너머의 미라가 당신을 노려본다. 석방까지 %d일.)[/color]" % (WS.counter("jailed_mira_until") - Clock.day()))
				return
			m.option("장물을 거래한다", func(): m.close(); ShopUI.open(id))
			if Social.rel(id).trust > -40:
				_prof_options(m, npc, "thief")
			if Prof.rank("thief") >= 0:
				if Duty.has_job("heist") and Inv.has("heist_goods"):
					m.option("의뢰품을 넘긴다", func(): Duty.deliver_heist(); m.close())
				elif Duty.has_job("heist"):
					m.option("의뢰를 포기한다", func(): Duty._fail("미라의 일을 포기했다."); m.close())
				else:
					m.option("일거리를 받는다 (털이 의뢰)%s" % (" — 다른 임무 중" if Duty.has_job() else ""), func(): Duty.start_heist(); m.close(), Duty.has_job())
				m.option("도둑의 요령을 묻는다", func():
					await m.clear_body(false)
					m.text("\"밤에, 멀리서, 복면을 쓰고. 아는 얼굴 앞에선 아무것도 하지 마. 제복 입고 털면 그건 자살이고. 소매치기는 성공 확률을 늘 계산해.\"")
					Prof.add_xp("thief", 1.0)
					m.option("알겠다", func(): _main(m, npc)))
			m.option("경비대 동선을 산다 (25G)", func():
				if Inv.gold < 25: return
				Inv.add_gold(-25); Social.add_faction("underworld", 3)
				m.text("\"경비병 울프는 밤 10시 이후 광장에만 있어. 다그는 오후부터 남쪽 길을 돌지. 밤엔 멀리서 얼굴 알아보기 힘들고, 복면을 쓰면 더 그렇지.\"")
				, Inv.gold < 25)
		"farmer":
			_prof_options(m, npc, "farmer")
			if WS.fact("geir_lost_farm"):
				m.text("[color=#8a8078](밭은 이제 솔베이그의 것이다. 게이르는 일감을 줄 수 없다.)[/color]")
				return
			m.option("일손을 돕는다 (4시간, %dG)" % int(DB.bal("farm").labor_pay), func():
				m.close()
				G.hud.fade_out_in(func():
					Clock.advance(240); Inv.add_gold(int(DB.bal("farm").labor_pay)); Prof.bump("farm_shifts")
					Prof.add_xp("farmer", 3.0, "con"); P.since_food += 60; Social.change(npc.id, {"aff":2,"trust":3}, "밭일을 도왔다", "labor")
					Bus.say("땀 흘려 일했다. +%dG" % int(DB.bal("farm").labor_pay), "good")), Clock.hour() < 6 or Clock.hour() > 17)
		"child":
			_child_options(m, npc)
		"elder":
			m.option("옛이야기를 청한다", func():
				await m.clear_body(false)
				m.text("\"내가 젊었을 때 말이다...\"\n" + Succession.dynasty_text())
				if not WS.fact("elder_story_%d" % Clock.day()):
					WS.set_fact("elder_story_%d" % Clock.day()); P.train_stat("wil", 2.0); Clock.advance(60)
				m.option("고맙습니다", func(): _main(m, npc)))
		"patron":
			if WS.fact("patron"):
				m.text("[color=#8a8078](레기나는 당신의 후원자다. 매주 연구비가 들어온다.)[/color]")

static func _prof_options(m: Modal, npc: Node, pid: String) -> void:
	var pd := Prof.def(pid)
	if Prof.rank(pid) < 0:
		var fee := int(pd.fee)
		var can := Prof.free_slot() >= 0
		var miss := Prof.reg_missing(pid)
		if can and not miss.is_empty():
			m.text("[color=#8a8078]%s 입문 조건: %s[/color]" % [pd.name, ", ".join(miss)])
			can = false
		m.option("%s 등록 (%dG)%s" % [pd.name, fee, "" if Prof.free_slot() >= 0 else " — 전문 슬롯 없음"], func():
			if Inv.gold < fee: Bus.say("돈이 부족하다", "bad"); return
			Inv.add_gold(-fee)
			if Prof.register(pid):
				if pid == "scholar": Inv.add("armor_student")
				if pd.has("gift"): Inv.add(pd.gift); Bus.say("%s을(를) 받았다." % DB.item_name(pd.gift), "good")
				if pid == "mage" and not ("arcane" in Magic.runes): Magic.learn_rune("arcane"); Magic.learn_spell("arcane_bolt")
				Social.change(npc.id, {"trust":5,"respect":2}, "제자로 받아들였다", "student")
			m.close(), not can)
	else:
		m.option("승급 심사를 신청한다 (현재 %s)" % Prof.rank_name(pid), func(): _rankup(m, npc, pid))
		if Prof.rank(pid) >= 2:
			m.option(SENIOR.get(pid, ["후배를 가르친다", ""])[0] + " (2시간, 하루 1회)", func():
				var r := senior_duty(pid); Bus.say("%s +%dG" % [SENIOR.get(pid, ["", "후배들이 고개를 숙인다."])[1], r], "good"); _main(m, npc),
				WS.fact("senior_%s_%d" % [pid, Clock.day()]))

static func _science_options(m: Modal, npc: Node) -> void:
	if Science.can_choose():
		m.option("★ 전공을 정한다 ▸", func():
			await m.clear_body(false)
			m.text("\"학사가 되었으니 길을 정하게. 한 번 정하면 바꾸기 어렵네.\"")
			for d in Science.cfg().disciplines:
				var dd: String = d
				m.text("[color=#f0c860]%s[/color] — %s" % [Science.dname(dd), Science.cfg().disciplines[dd].desc])
				m.option("%s을(를) 택한다" % Science.dname(dd), func(): Science.choose(dd); _group(m, npc, "work"))
			m.option("돌아가기", func(): _group(m, npc, "work")))
	match Science.discipline:
		"medicine":
			m.option("진료소 당번을 선다 (3시간 · 치료 성공 %d%%)" % int(Science.cure_chance() * 100), func():
				var r := Science.clinic_shift()
				Bus.say("환자 %d명 중 %d명을 고쳤다. +%dG" % [r.patients, r.cured, r.pay], "good" if r.cured > 0 else "bad"); _group(m, npc, "work"), Science.did_today("clinic"))
			if Science.can_self_treat():
				m.option("약초로 내 상처를 처치한다", func(): Science.self_treat(); Bus.say("상처를 꿰매고 약초를 붙였다.", "good"); _group(m, npc, "work"))
		"natural":
			m.option("실험실: 발명 ▸", func():
				await m.clear_body(false)
				for v in Science.cfg().inventions:
					var vid: String = v.id
					var miss := Science.invent_missing(vid)
					m.text("[color=%s]%s[/color] — %s" % ["#9fe870" if Science.has_invention(vid) else "#f0c860", v.name, v.desc])
					if not Science.has_invention(vid):
						if not miss.is_empty(): m.text("  · " + ", ".join(miss), UIKit.C_BAD)
						m.option("%s을(를) 완성한다 (4시간)" % v.name, func(): Science.invent(vid); _group(m, npc, "work"), not miss.is_empty())
				m.option("돌아가기", func(): _group(m, npc, "work")))
		"biology":
			m.option("사육장의 크리처를 돌본다 (2시간 · 변이를 찾는다)", func():
				var r := Science.tend_pens()
				match r.get("found", ""):
					"legendary": Bus.say("전설급 변이 발견! 상금 %dG" % r.prize, "good")
					"mutation": Bus.say("돌연변이 개체 발견! 상금 %dG, 변이 점액 표본" % r.prize, "good")
					_: Bus.say("오늘은 평범한 개체들뿐이었다. 관찰 기록 +1", "info")
				_group(m, npc, "work"), Science.did_today("pens"))
		"mathematics":
			m.option("증명 문제를 받는다 (2시간)", func():
				await m.clear_body(false)
				var q := Science.new_proof()
				m.text("다음 수열의 빈칸을 증명하라:\n[color=#f0c860]%s, ?[/color]" % ", ".join(q.seq.map(func(x): return str(x))))
				for o in q.opts:
					var ov: int = o
					m.option(str(ov), func():
						var ok_ := Science.answer_proof(ov)
						Bus.say("증명이 통과되었다! 학회 상금" if ok_ else "증명에 허점이 있었다. (정답 %d)" % int(q.ans), "good" if ok_ else "bad")
						_group(m, npc, "work"))
				m.option("돌아가기", func(): _group(m, npc, "work")), Science.did_today("proof"))
	if Science.can_be_professor():
		m.option("★ 교수 임용을 청한다 (주급)", func(): Science.appoint(); Bus.say("교수로 임용되었다. 매주 급여가 나온다.", "good"); _group(m, npc, "work"))

static func _letters_options(m: Modal, npc: Node) -> void:
	if Letters.draft.is_empty():
		m.option("소설을 구상한다 ▸ (요즘 취향: %s)" % Letters.gname(Letters.taste), func(): _novel_genre(m, npc))
	elif not Letters.draft_ready():
		m.option("원고를 쓴다 (3시간, %d/%d)" % [int(Letters.draft.done), int(Letters.cfg().sessions)], func():
			Letters.write_session(); Bus.say("펜이 밤늦게까지 사각거렸다.", "info"); _group(m, npc, "work"), WS.fact("writing_%d" % Clock.day()))
	else:
		var risk := Letters.censor_risk(Letters.draft.genre)
		m.option("원고를 출간한다 (품질 %d%s)" % [Letters.quality(Letters.draft.genre, Letters.draft.insp), (" · 검열 위험 %d%%" % int(risk * 100)) if risk > 0 else ""], func():
			var r := Letters.publish()
			Bus.say("「%s」 출간! 품질 %d%s" % [r.title, r.quality, " — 금서 지정, 수배!" if r.arrested else ""], "bad" if r.arrested else "good")
			_group(m, npc, "work"))
	if Letters.thoughts.size() >= 3:
		m.option("논고를 펴낸다: 신앙 편 (신전↑ 대학↓)", func(): Letters.publish_treatise("faith"); _group(m, npc, "work"))
		m.option("논고를 펴낸다: 이성 편 (대학↑ 신전↓)", func(): Letters.publish_treatise("reason"); _group(m, npc, "work"))

static func _novel_genre(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("어떤 이야기를 쓸까? 갈래에 맞는 영감이 많을수록 좋은 책이 된다. 요즘 사람들은 [color=#f0c860]%s[/color]을(를) 찾는다." % Letters.gname(Letters.taste))
	for g in Letters.cfg().genres:
		var gg: String = g
		m.option(Letters.gname(gg) + (" (검열 위험 %d%%)" % int(Letters.censor_risk(gg) * 100) if Letters.censor_risk(gg) > 0 else ""), func(): _novel_insp(m, npc, gg, []))
	m.option("돌아가기", func(): _group(m, npc, "work"))

static func _novel_insp(m: Modal, npc: Node, genre: String, picked: Array) -> void:
	await m.clear_body(false)
	var ins := Letters.inspirations()
	m.text("[color=#f0c860]%s[/color] — 영감을 최대 3개 고른다 (지금 품질 %d)" % [Letters.gname(genre), Letters.quality(genre, picked)])
	if ins.is_empty(): m.text("[color=#8a8078]아직 쓸 거리가 없다. 살아 보라 — 사냥, 감옥, 축제, 교수대, 황야, 결혼...[/color]")
	for i in ins:
		var iid: String = i.id
		var fit: bool = genre in i.tags
		var on: bool = iid in picked
		m.option("%s %s%s" % ["☑" if on else "☐", i.name, " ★" if fit else ""], func():
			var p2: Array = picked.duplicate()
			if on: p2.erase(iid)
			elif p2.size() < 3: p2.append(iid)
			_novel_insp(m, npc, genre, p2))
	m.option("이대로 쓰기 시작한다", func(): Letters.start_draft(genre, picked); Bus.say("새 원고를 시작했다. 사서 앞에서 세 번 써야 한다.", "info"); _group(m, npc, "work"), picked.is_empty())
	m.option("돌아가기", func(): _novel_genre(m, npc))

## Senior ranks carry responsibility: you teach, take commissions, or decide for others — and it pays a little.
const SENIOR := {
	"hunter": ["신참 헌터들을 이끌고 숲을 돈다", "신참들이 무사히 돌아왔다."], "mage": ["견습생 수업을 맡는다", "견습생들의 룬이 조금 반듯해졌다."],
	"scholar": ["학생들의 논문을 지도한다", "로안의 논문이 한결 나아졌다."], "farmer": ["마을 농부들에게 돌려짓기를 가르친다", "밭마다 수확 이야기가 돈다."],
	"priest": ["수도승들의 봉사를 이끈다", "신전 마당이 깨끗해졌다."], "soldier": ["신병 훈련을 맡는다", "신병들의 창끝이 가지런해졌다."],
	"thief": ["어린 끄나풀들에게 요령을 가르친다", "뒷골목에 당신 이름이 돈다."], "politician": ["의회 소위원회를 주재한다", "작은 안건 몇 개가 정리됐다."], "humanist": ["필사생들의 글을 다듬는다", "도서관 필사실이 조용해졌다."]}
const PROF_FACTION := {"hunter":"guild","mage":"mages","scholar":"university","farmer":"citizens","priest":"temple","soldier":"guards","thief":"underworld","politician":"council","humanist":"university"}

static func senior_duty(pid: String) -> int:
	WS.set_fact("senior_%s_%d" % [pid, Clock.day()])
	Clock.advance(120)
	var pay := 6 * Prof.rank(pid)
	Inv.add_gold(pay)
	Prof.add_xp(pid, 3.0); Social.add_faction(PROF_FACTION.get(pid, "citizens"), 2); Social.add_fame(1, pid)
	WS.bump("senior_duties")
	return pay

static func _rankup(m: Modal, npc: Node, pid: String) -> void:
	await m.clear_body(false)
	var c := Prof.check_rankup(pid)
	if c.ok:
		Prof.apply_rankup(pid)
		m.text("[color=#9fe870]심사 통과![/color] 이제 당신은 [color=#f0c860]%s[/color]이다." % Prof.rank_name(pid))
		Social.change(npc.id, {"respect":8}, "승급을 인정했다", "rankup")
		if pid == "hunter": Contracts.reroll()
	else:
		var nx: Dictionary = c.next
		m.text("[color=#f0c860]%s[/color] 승급 조건 미달:" % nx.get("name", "?"))
		for s in c.missing: m.text("  · " + s, UIKit.C_BAD)
		if pid == "hunter" and Prof.rank("hunter") == 1 and Prof.count("exam_hunter_c") == 0:
			m.option("C급 실기 시험 의뢰를 받는다", func():
				Contracts.inject("c_exam_c"); Bus.say("게시판에 시험 의뢰가 붙었다.", "info"); m.close())
	m.option("돌아가기", func(): _main(m, npc))

static func _sermon() -> void:
	if G.player.area != "outside" or G.world.zone_at(G.player.global_position).get("id", "") != "town":
		pass
	var m := Modal.new("설교", Vector2(300, 0)); G.hud.open_modal(m)
	m.text("무엇을 설교할까? 청중의 반응은 매력·정신과 당신의 평판에 달렸다.")
	for s in DB.d.dialog.sermons:
		var ss: Dictionary = s
		m.option("%s — \"%s\"" % [s.title, s.text], func():
			m.close()
			G.hud.fade_out_in(func():
				Clock.advance(120)
				var power: float = 0.6 + (P.stat("cha") + P.stat("wil")) * 0.04 - Social.infamy * 0.01
				for f in ss.effects: Social.add_faction(f, int(round(float(ss.effects[f]) * power)), true)
				Prof.bump("sermons"); WS.bump("sermon_" + ss.tag); Prof.add_xp("priest", 6.0, "cha")
				Social.add_fame(1, "priest")
				if ss.tag == "mercy" and power > 0.8: Economy.price_mods["dwarf_bias"] = 0.5
				Bus.say("설교를 마쳤다. 청중이 %s." % ("깊이 감동했다" if power > 1.0 else ("고개를 끄덕였다" if power > 0.7 else "웅성거렸다")), "info")))
	m.option("그만둔다", m.close)

static func _politics_status(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	var p := Politics.projection()
	m.text("다음 선거: %d일 후 (저녁 6시)" % Politics.days_to_election())
	if Politics.is_candidate():
		m.text("예상 득표 — 당신 [color=#9fe870]%d[/color] : %s [color=#ff9a80]%d[/color]" % [p.you, DB.npc(Politics.cfg().rival).name, p.rival])
		m.text("[color=#8a8078]표 = 지지 약속 ×%d + 시민 평판/%d + 명성/%d. 유세로 공약을 정하면 그 공약을 좋아하는 세력이 지지하기 쉽다.[/color]" % [int(Politics.cfg().pledge_votes), int(Politics.cfg().citizens_div), int(Politics.cfg().fame_div)])
		if not Politics.pledges.is_empty():
			m.text("지지자: " + ", ".join(Politics.pledges.keys().map(func(k): return DB.npc(k).name)))
	else:
		m.text("당신은 %s이다. 법안 통과 %d건. 가결 필요 찬성 %d/6." % [Prof.rank_name("politician"), Prof.count("bills_passed"), Politics.needed_yes()])
	if Politics.platform != "": m.text("현재 공약: " + Politics.cfg().platforms[Politics.platform].name)
	m.text("세율 %d%% · 부패 %d/%d" % [int(WS.tax_rate() * 100), Politics.corruption, int(Politics.cfg().scandal_at)])
	m.option("돌아가기", func(): _main(m, npc))

static func _speech() -> void:
	var m := Modal.new("광장 유세", Vector2(310, 0)); G.hud.open_modal(m)
	m.text("어떤 공약을 내걸까? 효과는 매력·지능·명성에 비례하고, 이후 지지 호소에도 영향을 준다.")
	var pfs: Dictionary = Politics.cfg().platforms
	for pid in pfs:
		var k: String = pid
		m.option("%s — \"%s\"" % [pfs[k].name, pfs[k].text], func():
			m.close()
			G.hud.fade_out_in(func():
				var pw := Politics.speech(k)
				Bus.say("유세를 마쳤다. 군중이 %s." % ("환호했다" if pw > 1.0 else ("귀를 기울였다" if pw > 0.7 else "시큰둥했다")), "info")))
	m.option("그만둔다", m.close)

static func _bills(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("상정할 법안을 고르자. 하루 한 번, 3시간 회의. 찬성 %d표 이상이면 가결." % Politics.needed_yes())
	for b in Politics.available_bills():
		var bid: String = b
		var pr := Politics.predict(bid)
		m.option("%s [찬성 예상 %d]" % [Politics.bill(bid).name, pr.yes.size()], func(): _bill_detail(m, npc, bid))
	m.option("돌아가기", func(): _main(m, npc))

static func _bill_detail(m: Modal, npc: Node, bid: String) -> void:
	await m.clear_body(false)
	var b := Politics.bill(bid); var pr := Politics.predict(bid)
	m.text("[color=#f0c860]%s[/color]\n%s" % [b.name, b.desc])
	m.text("[color=#9fe870]찬성: %s[/color]" % ", ".join(pr.yes))
	m.text("[color=#ff9a80]반대: %s[/color]" % (", ".join(pr.no) if not pr.no.is_empty() else "없음"))
	m.text("[color=#8a8078]가결 조건: 찬성 %d표 — 현재 %s. 표결 전에 의원을 찾아가 로비할 수 있다.[/color]" % [Politics.needed_yes(), "가결 예상" if pr.pass else "부결 예상"])
	m.option("표결에 부친다", func():
		m.close()
		G.hud.fade_out_in(func(): Politics.propose(bid)))
	m.option("다른 법안", func(): _bills(m, npc))

static func _lobby(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	var id: String = npc.id
	m.text("어떤 법안에 대해 이야기할까?")
	for b in Politics.available_bills():
		var bid: String = b
		var sc := Politics.vote_score(id, bid)
		m.option("%s — %s (%d/%d)" % [Politics.bill(bid).name, "찬성" if Politics.votes_yes(id, bid) else "반대", sc, int(Politics.cfg().yes_threshold)], func(): _lobby_bill(m, npc, bid))
	m.option("돌아가기", func(): _main(m, npc))

static func _lobby_bill(m: Modal, npc: Node, bid: String) -> void:
	await m.clear_body(false)
	var id: String = npc.id; var c := Politics.cfg()
	m.text("%s: \"%s 말인가...\"" % [npc.def.name, Politics.bill(bid).name])
	var fk := bid + ":" + id
	m.option("호의를 부탁한다 (+%d, 신뢰 %d 필요, 신뢰 -5)" % [int(c.favor_bonus), int(c.favor_trust)], func():
		if Politics.ask_favor(id, bid): Bus.say("%s이(가) 고개를 끄덕였다." % npc.def.name, "good")
		_lobby(m, npc), Politics.favors.has(fk) or int(Social.rel(id).trust) < int(c.favor_trust))
	m.option("돈주머니를 건넨다 (%dG, +%d, 부패 +1)" % [int(c.bribe_cost), int(c.bribe_bonus)], func():
		Politics.bribe(id, bid); _lobby(m, npc), Inv.gold < int(c.bribe_cost))
	m.option("돌아가기", func(): _lobby(m, npc))

static func _inform(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("\"미라의 패거리를 안다고? 장소와 동선을 대면 포상금을 주지.\"")
	if Prof.rank("thief") >= 0:
		m.text("[color=#ff9a80]당신도 길드원이다. 고발하면 도적의 길을 잃고, 뒷골목은 배신자를 잊지 않는다.[/color]")
	m.option("모든 걸 말한다", func():
		Duty.inform_on_guild()
		await m.clear_body(false)
		m.text("경비대가 그날 밤 뒷골목을 급습했다.")
		m.option("확인", m.close))
	m.option("아니, 잘못 알았다", func(): _main(m, npc))

# ---------------------------------------------------------------- requests (NPC-initiated)
static func request(npc: Node, topic: String) -> void:
	var r: Dictionary = DB.d.dialog.requests.get(topic, {})
	var m := Modal.new(npc.def.name, Vector2(300, 0))
	m.set_portrait(npc.def.get("look", {}), npc.id)
	G.hud.open_modal(m)
	m.closed.connect(func(): if is_instance_valid(npc): npc.mode = "schedule"; npc.plan_to(npc.anchor_pos(npc.goal_anchor)))
	m.text(r.get("text", "..."))
	m.option(r.get("accept", "수락"), func():
		match topic:
			"debate": m.close(); _debate(npc)
			"patron":
				WS.set_fact("patron"); Social.change(npc.id, {"aff":10,"trust":10}, "후원 계약을 맺었다", "patron")
				P.log_history("귀부인 레기나의 후원을 받게 되었다."); Bus.say("후원 계약: 매주 40G", "good"); m.close()
			"plea":
				Contracts.inject("c_goblin_raid"); Social.change(npc.id, {"aff":10,"trust":5}, "도와주겠다고 했다", "plea")
				Bus.say("길드 게시판에 긴급 의뢰가 붙었다.", "info"); m.close()
			_:
				m.close()
	)
	m.option(r.get("decline", "거절"), func():
		Social.change(npc.id, {"aff":-3}, "부탁을 거절했다", "refused"); m.close())

static func _debate(npc: Node) -> void:
	var qs: Array = DB.d.dialog.debate.topics
	var m := Modal.new("공개 토론 — 로안", Vector2(320, 0))
	G.hud.open_modal(m)
	var score := [0]
	var step := [0]
	var ask := func(f):
		pass
	_debate_q(m, npc, qs, 0, 0)

static func _debate_q(m: Modal, npc: Node, qs: Array, i: int, score: int) -> void:
	await m.clear_body()
	if i >= qs.size():
		var win := score >= 2
		m.text("청중이 술렁인다... %s" % ("[color=#9fe870]당신의 승리![/color]" if win else "[color=#ff7060]로안의 승리.[/color]"))
		if win:
			Social.add_fame(4, "scholar"); Social.add_faction("university", 5, true); Prof.add_xp("scholar", 6, "cha")
			Social.change(npc.id, {"respect":15,"aff":-5}, "토론에서 졌다", "debate_lost")
			P.log_history("공개 토론에서 로안을 꺾었다.")
		else:
			Social.add_faction("university", -2, true); Social.change(npc.id, {"respect":-5}, "토론에서 이겼다", "debate_won")
		Clock.advance(60)
		m.option("마친다", m.close)
		return
	var q: Dictionary = qs[i]
	m.text(q.q)
	for k in q.a.size():
		var kk: int = k
		m.option(q.a[k], func():
			var good: bool = kk == int(q.best)
			var bonus: bool = P.stat(q.stat) >= 8 and randf() < 0.3
			_debate_q(m, npc, qs, i + 1, score + (1 if good or bonus else 0)))

# ---------------------------------------------------------------- arrest
static func arrest(npc: Node) -> void:
	var m := Modal.new(npc.def.name, Vector2(300, 0))
	m.set_portrait(npc.def.get("look", {}), npc.id)
	G.hud.open_modal(m)
	var v := Crime.trial()
	m.text("\"%s 법에 따라 너를 체포한다. 현상금 %dG.\"" % [Regions.kingdom_name(), Crime.bounty])
	m.text("[color=#8a8078]예상 판결: 징역 %d일, 벌금 %dG, 훔친 물건 몰수 · 무죄 가능성 %d%%%s[/color]" % [v.days, v.fine, int(v.acquit * 100), (" (변호인 %s, 증인 %d명)" % ["있음" if Court.lawyer else "없음", Court.witnesses.size()])])
	var fee := int(Crime.bounty * float(DB.bal("bounty_settle_mul", 1.25)))
	m.option("자수한다 (재판을 받는다)", func():
		m.close()
		G.hud.fade_out_in(func():
			var res := Crime.serve_sentence()
			if res.get("acquitted", false):
				G.player.global_position = G.world.anchors.get("door_townhall", G.world.anchors.plaza) + Vector2(0, 16)
				G.world.resync_npcs()
				Bus.say("무죄 방면! 법정을 걸어 나왔다.", "good")
				if is_instance_valid(npc): npc.mode = "schedule"
				return
			G.player.global_position = G.world.anchors.get("jail_cell", G.world.anchors.plaza)
			G.world.resync_npcs()
			Bus.say("%d일 형기를 마치고 풀려났다." % res.days, "bad")
			if is_instance_valid(npc): npc.mode = "schedule"), 0.6)
	m.option("현상금을 즉시 지불한다 (%dG)" % fee, func():
		Crime.pay_bounty(); m.close(); npc.mode = "schedule"; Bus.say("현상금을 지불했다.", "good"), Inv.gold < fee)
	m.option("저항한다!", func():
		m.close(); npc.start_fight()
		for g in G.world.npcs.values():
			if is_instance_valid(g) and g.def.get("guard", false) and g.global_position.distance_to(npc.global_position) < 200: g.start_fight()
		Crime.bounty += 40; Bus.wanted_changed.emit(Crime.wanted_level()))
	m.option("도망친다", func():
		m.close(); npc.mode = "chase"; npc.mode_t = -1.5
		G.player.iframes = 0.5)

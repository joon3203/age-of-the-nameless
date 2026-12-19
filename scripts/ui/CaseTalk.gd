extends RefCounted
class_name CaseTalk
## Conversation side of Cases: who talks about which problem, and every way in.

## True if this person has something case-related to say right now (shown with ★ in the main menu).
static func has_news(id: String) -> bool:
	match id:
		"farmer": return Cases.active("debt") or WS.fact("geir_lost_farm")
		"solveig": return Cases.active("debt")
		"harald", "brun": return Cases.active("dispute")
		"helga": return Cases.active("pendant")
		"kid": return Cases.active("pendant") and not Cases.s.pendant.clue
		"mira": return (Cases.active("pendant") and Inv.has("pendant")) or (Cases.active("thief") and Cases.s.thief.get("released", false))
		"sten": return Cases.active("boat") or (Cases.active("toll") and not ("sten" in Cases.s.toll.sigs))
		"orm": return Cases.active("boat") or (Cases.active("thief") and Cases.s.thief.get("released", false))
		"bern": return Cases.active("thief")
		"odil": return Cases.active("toll")
		"asbjorn", "gunhild": return Cases.active("toll") and not (id in Cases.s.toll.sigs)
	return false

static func menu(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text(Talk._header(npc.id))
	var id: String = npc.id; var n := DB.npc(id)
	var topic: String = {"farmer":"debt","solveig":"debt","harald":"dispute","brun":"dispute","helga":"pendant","kid":"pendant","sten":"boat","orm":"boat","bern":"thief","mira":"thief","odil":"toll","asbjorn":"toll","gunhild":"toll"}.get(id, "")
	if topic != "": Cases.mark_seen(topic)
	if not has_news(id):
		m.text("\"%s\"" % (n.get("problem", "별일 없어.") if int(Social.rel(id).trust) >= 5 else "별일 없어."))
	match id:
		"farmer": _farmer(m, npc)
		"solveig": _solveig(m, npc)
		"harald", "brun": _dispute(m, npc)
		"helga": _helga(m, npc)
		"kid": _kid(m, npc)
		"mira": _mira(m, npc)
		"sten": _sten(m, npc)
		"orm": _orm(m, npc)
		"bern": _bern(m, npc)
		"odil": _odil(m, npc)
	if Cases.active("toll") and id in Cases.c("toll").signatures:
		Cases.mark_seen("toll")
		m.option("통행세 반대 서명을 부탁한다%s" % (" (이미 서명함)" if id in Cases.s.toll.sigs else ""), func():
			if Cases.toll_sign(id): Bus.say("%s이(가) 서명했다. (%d/%d)" % [npc.def.name, Cases.s.toll.sigs.size(), Cases.c("toll").signatures.size()], "good")
			else: Bus.say("서명을 받지 못했다.", "info")
			menu(m, npc), id in Cases.s.toll.sigs)
	m.option("돌아가기", func(): Talk._main(m, npc))

static func _odil(m: Modal, npc: Node) -> void:
	if not Cases.active("toll"): return
	m.text("\"강을 쓰는 자가 강 값을 내야지. 부두 통행세는 시의 금고를 채울 거야.\"")
	m.option("통행세에 찬성한다", func(): Cases.toll_support(); Bus.say("오딜이 만족스럽게 웃는다.", "info"); Talk._main(m, npc))
	var need: int = Cases.c("toll").signatures.size()
	m.option("부두 사람들의 반대 서명을 전달한다 (%d/%d)" % [Cases.s.toll.sigs.size(), need], func():
		Cases.toll_petition(); Bus.say("오딜이 이를 악물고 안을 거둔다.", "good"); Talk._main(m, npc), Cases.s.toll.sigs.size() < need)
	m.option("외지 상인에게만 걷자고 타협한다 (의회 평판 %d/%d 또는 의원)" % [Social.faction("council"), int(Cases.c("toll").compromise_council)], func():
		Cases.toll_compromise(); Talk._main(m, npc), not Cases.can_compromise())

static func _farmer(m: Modal, npc: Node) -> void:
	if WS.fact("geir_lost_farm"):
		m.text("\"밭은 이제 솔베이그 거야. …한 잔 하겠나?\"")
		return
	if not Cases.active("debt"): return
	m.text("\"씨앗 값으로 솔베이그한테 120G를 빚졌어. 기한 안에 못 갚으면 밭을 넘겨야 해. 남은 건 %dG.\"" % Cases.debt_left())
	m.option("빚 갚을 돈을 함께 벌자 (4시간 밭일, 품삯은 빚으로)", func():
		m.close(); G.hud.fade_out_in(func(): Cases.debt_work(); Bus.say("땀 흘려 일했다. 게이르의 빚 %dG 남음" % Cases.debt_left(), "good")), Clock.hour() < 6 or Clock.hour() > 17)
	if Combos.has("farmer", "mage"):
		m.option("[농부+마법사] 마법으로 수확을 앞당겨 빚을 줄인다 (마력 20, 신전이 싫어한다)", func():
			Combos.ritual_for_geir(); Bus.say("게이르의 밭이 하룻밤 새 누렇게 익었다. 빚 %dG 남음" % Cases.debt_left(), "good"); menu(m, npc), WS.fact("geir_ritual") or P.mana < 20)
	m.option("내가 대신 갚겠다 (%dG)" % Cases.debt_left(), func():
		Cases.debt_pay(); Bus.say("게이르의 빚을 대신 갚았다.", "good"); Talk._main(m, npc), Inv.gold < Cases.debt_left())
	m.text("[color=#8a8078](솔베이그를 설득하거나… 잡화점 금고의 장부를 손볼 수도 있다)[/color]")

static func _solveig(m: Modal, npc: Node) -> void:
	if not Cases.active("debt"): return
	m.text("\"게이르? 빚은 빚이지. 장사는 자선이 아니야.\"")
	var why := "신뢰 %d/%d · 매력 %d/%d · 의회 평판 %d/20 · 의원 여부" % [int(Social.rel("solveig").trust), int(Cases.c("debt").negotiate_trust), P.stat("cha"), int(Cases.c("debt").negotiate_cha), Social.faction("council")]
	m.option("나눠 갚게 해 달라고 설득한다 [%s]" % ("가능" if Cases.can_negotiate() else "어려움"), func():
		await m.clear_body(false)
		if Cases.debt_negotiate(): m.text("\"…좋아, 매달 나눠 받지. 당신 얼굴 봐서야.\"")
		else: m.text("\"남의 빚에 왜 끼어들어?\" (조건: %s 중 하나)" % why)
		m.option("확인", func(): Talk._main(m, npc)), WS.fact("debt_nego_%d" % Clock.day()))

static func _dispute(m: Modal, npc: Node) -> void:
	if not Cases.active("dispute"): return
	var id: String = npc.id
	if id == "harald": m.text("\"브룬이 고친 화덕이 또 갈라졌어! 수리비를 돌려받아야겠어.\"")
	else: m.text("\"내 쇠는 멀쩡해. 하랄드가 불을 너무 세게 때고 청소도 안 한 거야.\"")
	if Cases.s.dispute.inspected:
		m.option("★ 화덕을 직접 봤다 — 굴뚝이 그을음으로 막혀 있었다고 알려 준다", func():
			Cases.dispute_truth(); Bus.say("하랄드와 브룬이 화해했다.", "good"); Talk._main(m, npc))
	else:
		m.text("[color=#8a8078](여관 화덕을 직접 살펴보면 진실을 알 수 있을지도)[/color]")
	var both := int(Social.rel("harald").trust) >= 10 and int(Social.rel("brun").trust) >= 10
	m.option("수리비를 반씩 내자고 제안한다%s" % ("" if both else " (내가 15G 보탠다)"), func():
		Cases.dispute_split(); Talk._main(m, npc), not both and Inv.gold < 15)
	m.option("%s의 편을 든다" % npc.def.name, func(): Cases.dispute_side(id); Talk._main(m, npc))

static func _helga(m: Modal, npc: Node) -> void:
	if Inv.has("pendant") and Cases.active("pendant"):
		m.option("★ 세계수 펜던트를 돌려준다", func():
			Cases.pendant_return(); Bus.say("헬가가 눈시울을 붉힌다. 신전의 축복을 받았다.", "good"); Talk._main(m, npc))
	elif Cases.active("pendant"):
		m.text("\"제단에 두었던 세계수 펜던트가 사라졌어요. 누가 훔쳤다고는 믿고 싶지 않은데…\"")

static func _kid(m: Modal, npc: Node) -> void:
	if not Cases.active("pendant"): return
	m.option("반짝이는 걸 본 적 있니?", func():
		await m.clear_body(false)
		m.text("\"응! 까마귀가 신전에서 반짝이는 걸 물고 북쪽 길 옆 큰 참나무로 날아갔어!\"")
		Cases.learn_pendant_clue()
		m.option("고마워", func(): Talk._main(m, npc)))

static func _mira(m: Modal, npc: Node) -> void:
	if Inv.has("pendant") and Cases.active("pendant"):
		m.option("세계수 펜던트를 판다 (%dG)" % int(Cases.c("pendant").mira_pays), func():
			Cases.pendant_sell(); Bus.say("미라가 펜던트를 슬쩍 집어넣는다.", "crime"); Talk._main(m, npc))
	if Cases.active("thief") and Cases.s.thief.get("released", false):
		var free: bool = Social.faction("underworld") >= 10 or Prof.rank("thief") >= 0
		m.option("오름의 노름빚을 정리하자고 한다 (%s)" % ("연줄로" if free else "%dG" % int(Cases.c("thief").orm_debt)), func():
			if Cases.thief_settle(): Bus.say("미라: \"좋아. 그 녀석 장부는 지우지.\"", "good")
			Talk._main(m, npc), not Cases.can_settle_with_mira())

static func _sten(m: Modal, npc: Node) -> void:
	if not Cases.active("boat"): return
	m.text("\"강가에 엎어 둔 배, 아버지 거야. 널빤지 %d장, 쇠못 한 꾸러미만 있으면 고칠 수 있을 텐데.\"" % int(Cases.c("boat").planks))
	m.option("널빤지를 보탠다 (%d/%d)" % [int(Cases.s.boat.planks), int(Cases.c("boat").planks)], func():
		var k := Cases.boat_add_planks(); Bus.say("널빤지 %d장을 보탰다." % k if k > 0 else "널빤지가 없다 (목수 오름).", "info"); menu(m, npc), not Inv.has("plank"))
	m.option("쇠못을 보탠다", func(): Cases.boat_add_nails(); menu(m, npc), Cases.s.boat.nails or not Inv.has("nails"))
	m.option("함께 배를 고친다 (3시간, %d/%d)" % [int(Cases.s.boat.work), int(Cases.c("boat").work)], func():
		m.close(); G.hud.fade_out_in(func(): Cases.boat_work(); Bus.say("망치질 소리가 강가에 울렸다.", "good")), not Cases.boat_ready_to_work())

static func _orm(m: Modal, npc: Node) -> void:
	if Cases.active("boat"):
		m.option("스텐의 배 수리를 통째로 맡긴다 (%dG)" % int(Cases.c("boat").orm_price), func():
			Cases.boat_pay_orm(); Bus.say("오름이 배를 고쳤다.", "good"); Talk._main(m, npc), Inv.gold < int(Cases.c("boat").orm_price))
	if Cases.active("thief") and Cases.s.thief.get("released", false):
		m.text("\"미라 누나한테 40G 빚이 있어서… 다시는 안 그럴게요.\"")

static func _bern(m: Modal, npc: Node) -> void:
	if not Cases.active("thief"): return
	if Cases.s.thief.caught and not Cases.s.thief.get("released", false):
		m.option("★ 범인이 오름이라고 알린다", func(): Cases.thief_to_guard(); Bus.say("베른이 오름을 잡아들였다. 포상금 +%dG" % int(Cases.c("thief").reward), "good"); Talk._main(m, npc))
	else:
		m.text("\"밤마다 시장 노점이 털려. 밤 10시부터 새벽 2시 사이 시장을 지켜봐 줄 사람이 있으면 좋겠군. 잡으면 30G.\"")

## The stakeout pays off: the thief is someone you know.
static func thief_scene() -> void:
	var m := Modal.new("한밤의 시장", Vector2(300, 0)); G.hud.open_modal(m)
	m.text("노점 천막 아래에서 누군가 자루에 사과를 쓸어 담고 있다. 달빛에 얼굴이 보인다 — 수습 목수 오름이다.")
	m.text("\"제, 제발요… 미라 누나한테 빚이 있어서…\"")
	m.option("경비대에 넘긴다 (포상금 30G)", func(): Cases.thief_to_guard(); m.close(); Bus.say("오름을 경비대에 넘겼다.", "info"))
	m.option("사정을 듣고 놓아준다", func(): Cases.thief_release(); m.close(); Bus.say("오름이 고개를 숙인다. 빚을 정리할 방법이 있을지도.", "info"))
	m.option("못 본 척한다", func(): m.close())

## Interact hooks
static func hearth() -> void:
	var m := Modal.new("여관 화덕", Vector2(270, 0)); G.hud.open_modal(m)
	if Cases.active("dispute"):
		m.option("갈라진 화덕을 살펴본다", func():
			await m.clear_body()
			Cases.inspect_hearth()
			m.text("쇠 받침은 멀쩡하다. 대신 굴뚝이 시커먼 그을음으로 꽉 막혀 있다. 열이 빠지지 못해 벽돌이 갈라진 것이다.")
			m.option("확인", m.close))
	m.option("요리한다", func(): m.close(); Cooking.open("여관 화덕"))
	m.option("그만둔다", m.close)

static func oak() -> void:
	var m := Modal.new("오래된 참나무", Vector2(260, 0)); G.hud.open_modal(m)
	if Cases.active("pendant") and not WS.fact("pendant_taken"):
		m.text("높은 가지에 까마귀 둥지가 보인다." + (" 피아가 말한 그 나무다." if Cases.s.pendant.clue else ""))
		m.option("둥지를 뒤진다", func():
			await m.clear_body()
			if Cases.search_oak(): m.text("나뭇가지와 깃털 사이에서 세계수 펜던트가 반짝인다!")
			m.option("확인", m.close))
	else:
		m.text("바람에 잎이 서걱인다.")
	m.option("떠난다", m.close)

static func boat() -> void:
	var m := Modal.new("강가의 낡은 배", Vector2(270, 0)); G.hud.open_modal(m)
	if WS.fact("boat_fixed"):
		m.text("스텐 아버지의 배. 이제 물에 뜬다.")
		m.option("배를 타고 깊은 물에서 낚시한다", func(): m.close(); FishingUI.open_deep(), not Inv.has("rod"))
	elif Cases.active("boat"):
		m.text("뒤집힌 나룻배. 판자가 썩고 못이 빠졌다. 널빤지 %d/%d, 쇠못 %s" % [int(Cases.s.boat.planks), int(Cases.c("boat").planks), "○" if Cases.s.boat.nails else "×"])
	else:
		m.text("풀숲에 엎어진 낡은 나룻배. 누구 것일까?")
	m.option("떠난다", m.close)

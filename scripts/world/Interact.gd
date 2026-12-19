extends RefCounted
class_name Interact
## What happens when the player presses E on something. Keeps gameplay rules out of the scene code.

static func run(e: Dictionary) -> void:
	match e.kind:
		"npc": Talk.open(e.npc)
		"door": _door(e)
		"exit":
			G.hud.fade_out_in(func(): G.world.exit_interior(e.area, G.player)); Sfx.play("door")
		"buy_house": _listing(e.building)
		"well":
			P.drink(24); Sfx.play("drink")
			var was := Life.dirt(); Life.wash(min(was, 30.0))
			Bus.say("시원한 물을 마시고 얼굴과 손을 씻었다." if was > 30.0 else "시원한 우물물을 마셨다.", "good")
		"bed": _bed(e)
		"campfire": _campfire()
		"cook": _cook()
		"steal": _steal(e)
		"board": BoardUI.open()
		"lecture": _lecture()
		"podium": _podium()
		"research": ResearchUI.open()
		"study": _study()
		"runes": RuneUI.open()
		"exam_hall": mage_exam()
		"pray": _pray()
		"practice": Bus.say("공격(J)으로 허수아비를 쳐서 연습하자.", "info")
		"gather":
			Inv.add(e.item); Research.observe(e.tag) if randf() < 0.5 else null
			Sfx.play("pick"); Bus.say("+ %s" % DB.item_name(e.item), "info")
			G.world.remove_interactable(e)
		"inspect": _inspect(e)
		"observe": _observe(e.mon)
		"stash": StashUI.open()
		"plot": _plot(e)
		"sludge": _sludge()
		"source": _source()
		"oak": CaseTalk.oak()
		"stone_table": RavenGameUI.open_with("")
		"ship": _ship(e)
		"border": _border(e)
		"shake": Life.shake(e.node)
		"dig": Life.dig(e)
		"sit": Life.sit(e)
		"bath": AureliumTalk.bath()
		"pet": Life.pet_menu(e)
		"horse": e.horse.menu()
		"house_ledger": _house_ledger()
		"house_room": G.hud.fade_out_in(func(): G.player.global_position = G.world.anchors.get(str(e.to), G.player.global_position); G.player.area = G.world.area_at(G.player.global_position); G.world.cam.set_area_rect(G.world.area_rect(G.player.area)); G.world.cam.reset_smoothing()); Sfx.play("door")
		"house_garden": _house_garden()
		"workbench": _workbench()
		"home_stable": _home_stable()
		"moonwell": _moonwell()
		"college_lecture": _college_lecture(e.college)
		"college_board": _college_board(e.college)
		"parliament": _parliament()
		"gallery": _gallery()
		"bookshelf": LibraryUI.open(e.shelf)
		"elf_lore": _elf_lore()
		"mead": _mead()
		"wardrobe": StyleUI.wardrobe()
		"fest": FestivalUI.open(e.act)
		"dock_work": _dock_work()
		"family_table": _family_table()
		"ferry_back": _ferry(false)
		"old_boat": CaseTalk.boat()
		"meditate":
			if Prof.rank("humanist") < 0: Bus.say("고요한 곳이다. (인문학자라면 이곳에서 사색할 수 있다)", "info")
			elif Letters.meditate(): Bus.say("오래 생각에 잠겼다. 사색 %d/3 — 사서 아스트리드에게서 논고로 펴낼 수 있다." % Letters.thoughts.size(), "good")
			else: Bus.say("오늘은 더 생각이 이어지지 않는다.", "info")
		"barracks_bed":
			if Prof.rank("soldier") >= 0 and not Crime.is_wanted():
				_sleep_menu(0.92, "병영 침상")
			else:
				Bus.say("\"병영은 군인만 쓴다. 입대하려면 베른 경비대장을 찾아가.\"", "info")

static func _door(e: Dictionary) -> void:
	var b: Dictionary = G.world.buildings[e.building]
	if Housing.owned and e.building == Housing.home:
		_enter(e.building); return
	if not Housing.listing(e.building).is_empty():
		_listing(e.building); return
	if b.interior == "":
		Bus.say("%s — 문이 잠겨 있다." % b.name, "info"); return
	if b.interior == "house_player":
		_listing("house_player"); return
	if b.interior == "ves_palace" and not VesperaTalk.palace_open(): return
	if str(b.interior).begins_with("home_"):
		_home_door(e.building); return
	var night_closed = (e.building in ["shop", "smithy", "guild", "university", "library", "townhall", "parliament", "harbor_office"] or e.building.begins_with("col_")) and (Clock.hour() >= 22 or Clock.hour() < 6)
	if night_closed:
		var m := Modal.new(b.name, Vector2(240, 0)); G.hud.open_modal(m)
		m.text("문이 잠겨 있다. (영업 시간 6시~22시)")
		m.option("자물쇠를 딴다 (무단 침입, 민첩)", func():
			m.close()
			if randf() < 0.25 + P.stat("dex") * 0.04:
				Crime.commit("trespass", "", G.player.global_position)
				_enter(e.building)
			else:
				Bus.say("자물쇠 따기에 실패했다.", "bad"); Clock.advance(10))
		m.option("돌아선다", m.close)
		return
	_enter(e.building)

## v0.24 extending your house: a carpenter's ledger by the door. Orders are ready the next morning.
static func _house_ledger() -> void:
	var m := Modal.new("증축 장부", Vector2(320, 0)); G.hud.open_modal(m)
	m.text("[color=#b8ad98]목수에게 맡기면 내일 아침까지 지어 둔다. 값과 자재는 미리 낸다.[/color]")
	for k in Housing.EXT:
		var kk: String = k
		var d: Dictionary = Housing.EXT[k]
		var why := Housing.ext_block(k)
		var mats := ", ".join(d.mats.keys().map(func(x): return "%s %d" % [DB.item_name(x), int(d.mats[x])]))
		var state := "✓ 있음" if Housing.has_ext(k) else ("짓는 중" if Housing.orders.has(k) else "%dG + %s" % [int(d.gold), mats])
		m.option("%s — %s%s" % [d.name, state, (" · " + why) if why != "" and not Housing.has_ext(k) and not Housing.orders.has(k) else ""], func():
			if Housing.order_ext(kk): m.close(), why != "")
		m.text("[color=#8a8480]   %s (편안함 %+d)[/color]" % [d.desc, int(d.comfort)])
	m.option("닫기", m.close)

static func _house_garden() -> void:
	if WS.counter("garden_day") == Clock.day() + 1: Bus.say("오늘은 이미 거뒀다. 내일 또 자란다.", "info"); return
	WS.set_counter("garden_day", Clock.day() + 1)
	var pool := ["carrot", "onion", "herb", "wildflower", "apple"] if Clock.season() != 3 else ["herb", "frostmoss"]
	for i in 2: Life.drop(G.player.global_position + Vector2(0, -20), pool[randi() % pool.size()])

static func _workbench() -> void:
	var m := Modal.new("모루와 작업대", Vector2(260, 0)); G.hud.open_modal(m)
	var any := false
	for slot in [["weapon", "무기"], ["armor", "옷·갑옷"]]:
		var id := str(Inv.equip.get(slot[0], ""))
		if id == "" or Inv.condition(id) >= 99.0: continue
		any = true
		var iid := id
		m.option("%s 손보기: %s (상태 %d%% · 1시간)" % [slot[1], DB.item_name(id), int(Inv.condition(id))], func():
			m.close(); G.hud.fade_out_in(func(): Clock.advance(60); Inv.repair(iid); P.train_stat("str", 0.5); Bus.say("%s을(를) 직접 손봤다." % DB.item_name(iid), "good")))
	if not any: m.text("손볼 장비가 없다. 모두 멀쩡하다.")
	m.option("닫기", m.close)

static func _home_stable() -> void:
	var m := Modal.new("집 마굿간", Vector2(260, 0)); G.hud.open_modal(m)
	if not Stable.has_horse(): m.text("빈 마굿간. 말을 사면 여기서 쉰다."); m.option("닫기", m.close); return
	m.text("[color=#9a90a0]%s[/color]" % Stable.status_line())
	m.option("빗질해 준다", func(): Stable.groom(); m.close())
	m.option("먹이를 준다", func(): if Stable.feed(): m.close())
	for i in Stable.horses.size():
		if i == Stable.active: continue
		var ii: int = i
		m.option("%s을(를) 데리고 나간다" % Stable.horses[i].name, func(): Stable.active = ii; Stable.stamina = Stable.max_stamina(); Stable.node = null; m.close())
	m.option("닫기", m.close)

## Somebody's home. By day a friend is let in and a stranger is turned away at the door; when nobody is in, or at
## night, it is locked. Families with no name in the story let any decent visitor in by day. A lock can be picked.
static func home_verdict(bid: String) -> Dictionary:
	var b: Dictionary = G.world.buildings[bid]
	var who: Array = DB.d.interiors.get(b.interior, {}).get("home_of", [])
	var night: bool = Clock.hour() >= 22 or Clock.hour() < 6
	var inside: Array = []
	for id in who:
		var n = G.world.npcs.get(id)
		if n and is_instance_valid(n) and n.alive and str(n.current_slot().get("at", "")) == "home": inside.append(id)
	if night: return {"open": false, "why": "night", "who": who, "inside": inside}
	if who.is_empty():
		var ok: bool = not Crime.is_wanted() and Social.infamy < 20
		return {"open": ok, "why": "family" if ok else "shunned", "who": who, "inside": inside}
	if inside.is_empty(): return {"open": false, "why": "away", "who": who, "inside": inside}
	for id in inside:
		var r := Social.rel(id)
		if int(r.aff) >= 15 or Social.attitude(id) in ["friend", "admire"] or Romance.stage_of(id) >= Romance.DATING or Social.fame >= 40:
			return {"open": true, "why": "friend", "host": id, "who": who, "inside": inside}
	return {"open": false, "why": "stranger", "host": inside[0], "who": who, "inside": inside}

static func _home_door(bid: String) -> void:
	var b: Dictionary = G.world.buildings[bid]
	var v := home_verdict(bid)
	if v.open:
		match str(v.why):
			"friend": Bus.say("%s: \"어서 들어와요.\"" % DB.npc(str(v.host)).name, "good")
			"family": Bus.say("문을 두드리자 집주인이 들여보내 준다.", "info")
		_enter(bid); return
	var m := Modal.new(str(b.name), Vector2(260, 0)); G.hud.open_modal(m)
	match str(v.why):
		"stranger":
			var host := str(v.host); var aff := int(Social.rel(host).aff)
			m.text("문을 두드리자 %s이(가) 빼꼼 내다본다.\n\"누구세요? ...볼일이 있으면 밖에서 얘기해요.\"" % DB.npc(host).name)
			m.text("[color=#9a90a0](친해지면 들여보내 준다 — 호감 %d/15)[/color]" % aff)
		"away": m.text("아무도 없다. 문이 잠겨 있다.")
		"night": m.text("밤이다. 덧문까지 굳게 닫혀 있다." + (" 안에서 코 고는 소리가 들린다." if not (v.inside as Array).is_empty() else ""))
		"shunned": m.text("문틈으로 누군가 당신 얼굴을 보더니 빗장을 건다.")
	if str(v.why) != "stranger" or true:
		m.option("자물쇠를 딴다 (무단 침입, 민첩)", func():
			m.close()
			if randf() < 0.25 + P.stat("dex") * 0.04:
				Crime.commit("trespass", str(v.get("host", (v.who as Array)[0] if not (v.who as Array).is_empty() else "")), G.player.global_position)
				_enter(bid)
			else:
				Bus.say("자물쇠 따기에 실패했다.", "bad"); Clock.advance(10))
	m.option("돌아선다", m.close)

static func _listing(bid: String) -> void:
	var L := Housing.listing(bid)
	var m := Modal.new("매물 안내문", Vector2(280, 0)); G.hud.open_modal(m)
	if Housing.owned and Housing.home == bid:
		m.text("당신의 집이다."); m.option("닫기", m.close); return
	m.text("[color=#f0c860]%s[/color] — %dG\n편안함 %+d · 재산세 ×%.1f" % [L.get("tier", "집"), int(L.price), int(L.get("comfort", 0)), float(L.get("tax", 1.0))])
	if Housing.owned: m.text("[color=#8a8078]지금 집(%s)은 %dG에 넘기고 이사한다. 가구와 보관함은 함께 옮긴다.[/color]" % [Housing.listing(Housing.home).get("tier", "집"), Housing.trade_in()])
	else: m.text("[color=#8a8078]집이 있으면 침대·가구·보관함을 두고, 결혼하고 아이를 키울 수 있다. 매주 재산세가 붙는다.[/color]")
	m.option("산다 (%dG)" % (int(L.price) - Housing.trade_in()), func():
		if Housing.buy(bid): G.world.rebuild_house()
		m.close(), not Housing.can_buy(bid))
	m.option("닫기", m.close)

static func _enter(bid: String) -> void:
	Sfx.play("door")
	G.hud.fade_out_in(func(): G.world.enter_building(bid, G.player))

static func _bed(e: Dictionary) -> void:
	var own: bool = e.get("own", false)
	if not own and str(e.get("owner", "harald")) != "harald":
		_paid_bed(e); return
	if not own and WS.fact("inn_free_tonight"):
		WS.facts.erase("inn_free_tonight"); WS.set_fact("inn_paid_%d" % Clock.day())
		Bus.say("하랄드: \"오늘 밤은 내가 낸다고 했잖아!\"", "good")
	var paid := own or WS.fact("inn_paid_%d" % Clock.day()) or WS.fact("inn_paid_%d" % (Clock.day() - 1)) and Clock.hour() < 10
	if not paid:
		Bus.say("하랄드에게 방값(%dG)을 먼저 내야 한다. (무단 사용은 범죄)" % int(e.get("fee", 8)), "info"); return
	_sleep_menu(Housing.sleep_quality() if own else 0.9, "침대", e.get("house", false))

static func _sleep_menu(quality: float, what: String, home := false) -> void:
	var m := Modal.new(what, Vector2(240, 0)); G.hud.open_modal(m)
	m.text("얼마나 잘까? (수면 효율 %d%%)" % int(quality * 100))
	for h in [2, 4, 8]:
		var hh: int = h
		m.option("%d시간" % h, func(): m.close(); _sleep(hh, quality, home))
	var until := fmod(30.0 - Clock.hour(), 24.0)
	m.option("아침 6시까지 (%.0f시간)" % until, func(): m.close(); _sleep(until, quality, home))
	m.option("그만두기", m.close)

static func _sleep(h: float, q: float, home := false) -> void:
	G.hud.fade_out_in(func():
		P.sleep(h, q)
		Romance.on_sleep(home)
		if home and Housing.has_ext("stable") and Stable.has_horse(): Stable.stamina = Stable.max_stamina(); Stable.add_bond(1)
		G.world.resync_npcs()
		G.world._respawn(false)
		SaveGame.save("autosave")
		Bus.say("%.0f시간 잤다. (자동 저장)" % h, "good"), 0.5)
	Sfx.play("sleep")

static func _campfire() -> void:
	var m := Modal.new("모닥불", Vector2(240, 0)); G.hud.open_modal(m)
	m.option("요리한다", func(): m.close(); Cooking.open("모닥불"))
	m.option("곁에서 쉰다 (야외 수면, 효율 낮음)", func(): m.close(); _sleep_menu(0.55, "모닥불 곁"))
	m.option("떠난다", m.close)

static func _cook() -> void:
	if G.player.area == "inn": CaseTalk.hearth(); return
	Cooking.open("화덕")

static func _steal(e: Dictionary) -> void:
	if WS.fact("stolen_%s_%d_%d" % [e.area, int(e.pos.x), Clock.day()]):
		Bus.say("이미 털었다. 비어 있다.", "info"); return
	var owner: String = e.get("owner", "")
	var m := Modal.new(e.label, Vector2(250, 0)); G.hud.open_modal(m)
	var seen = G.world.find_witnesses(G.player.global_position, owner).size()
	m.text("주인: %s\n%s" % [DB.npc(owner).get("name", "?"), "[color=#ff8070]지금 누군가 보고 있다! (%d명)[/color]" % seen if seen > 0 else "[color=#8a8078]보는 눈은 없어 보인다...[/color]"])
	m.option("훔친다 (절도)", func():
		m.close()
		WS.set_fact("stolen_%s_%d_%d" % [e.area, int(e.pos.x), Clock.day()])
		for l in e.get("loot", []): Inv.add(l[0], int(l[1]), true)
		var c := Crime.commit("theft", owner, G.player.global_position)
		Duty.on_steal(e.area, not c.witnesses.is_empty())
		Sfx.play("pick"))
	if e.area == "library" and Combos.has("thief", "scholar"):
		m.option("[도적+학자] 금서 서고의 자물쇠를 연다 (밤에만, 무단 침입)", func():
			if Combos.read_forbidden(G.player.global_position): Bus.say("금지된 룬의 기원을 밤새 베껴 적었다. (논문 완성)", "crime")
			m.close(), not Combos.can_read_forbidden())
	if e.area == "shop" and Cases.active("debt"):
		m.option("게이르의 빚 장부를 고친다 (범죄 — 목격되면 신고된다)", func():
			Cases.debt_forge(G.player.global_position); m.close(); Bus.say("장부의 숫자를 고쳐 적었다.", "crime"))
	m.option("그만둔다", m.close)

static func _family_table() -> void:
	var m := Modal.new("우리 집 식탁", Vector2(260, 0)); G.hud.open_modal(m)
	var fam: bool = not Children.living_home().is_empty() or Romance.spouse != "" or not Succession.household.is_empty()
	if not fam: m.text("혼자 먹는 밥상. 언젠가 누군가를 초대해도 좋겠다.")
	for d in Cooking.dishes_owned():
		var dd: String = d
		m.option("%s으로 %s" % [DB.item_name(dd), "가족 저녁을 차린다" if fam else "혼자 먹는다"], func():
			if fam:
				var n := Children.family_dinner(dd); Bus.say("%d명과 둘러앉아 저녁을 먹었다." % n, "good")
			else: Inv.use(dd)
			m.close(), fam and WS.fact("family_dinner_%d" % Clock.day()))
	if Cooking.dishes_owned().is_empty(): m.text("[color=#8a8078](차릴 요리가 없다)[/color]")
	m.option("떠난다", m.close)

static func _dock_work() -> void:
	var m := Modal.new("부두 하역", Vector2(260, 0)); G.hud.open_modal(m)
	var done_today := WS.fact("dock_work_%d" % Clock.day())
	m.text("배에서 내린 상자를 창고로 옮긴다. 3시간, 12G. 하루 한 번.")
	m.option("일한다", func():
		m.close()
		G.hud.fade_out_in(func():
			WS.set_fact("dock_work_%d" % Clock.day()); Clock.advance(180); Inv.add_gold(12); P.train_stat("con", 2.0); P.since_food += 60
			Social.change("asbjorn", {"trust":2}, "", ""); Bus.say("상자를 다 옮겼다. +12G", "good")), done_today or Clock.hour() < 6 or Clock.hour() > 17)
	m.option("그만둔다", m.close)

## Ferry across the river (dark-forest bank) and back. Asbjorn must be at his pier to take you over.
static func _ferry(over: bool) -> void:
	var target: Vector2 = G.world.anchors.get("far_bank" if over else "dock_pier", Vector2.ZERO)
	if over and not WS.fact("ferry_free"):
		if Inv.gold < 3: Bus.say("뱃삯이 모자란다 (3G).", "bad"); return
		Inv.add_gold(-3)
	G.hud.fade_out_in(func():
		Clock.advance(20); G.player.global_position = target + Vector2(0, 12); G.world.cam.reset_smoothing()
		Bus.say("아스비에른의 배로 강을 건넜다." if over else "나룻배를 타고 부두로 돌아왔다.", "info"))

static func _sludge() -> void:
	var m := Modal.new("검게 변한 강가", Vector2(260, 0)); G.hud.open_modal(m)
	m.text("물가에 검고 미끈한 점액이 엉겨 있다. 상류 쪽에서 떠내려온 것 같다.")
	m.option("병에 떠 간다 (학자에게 보일 시료)", func():
		if Incidents.take_sample(): Bus.say("검은 강물을 병에 담았다.", "info")
		else: Bus.say("오늘은 이미 떠 갔다.", "info")
		m.close(), not Incidents.active())
	m.option("정화제를 붓는다", func(): Incidents.pour_purifier(); m.close(), not Inv.has("purifier"))
	m.option("떠난다", m.close)

static func _source() -> void:
	var m := Modal.new("상류의 검은 웅덩이", Vector2(270, 0)); G.hud.open_modal(m)
	if not Incidents.active():
		m.text("물이 맑게 흐른다. 불탄 둥지의 흔적만 남아 있다."); m.option("떠난다", m.close); return
	Incidents.learn_cause("직접 조사")
	m.text("바위틈에 반투명한 알 덩어리가 붙어 있다. 변이 슬라임의 둥지다. 검은 점액이 여기서 강으로 흘러든다.")
	if Combos.has("hunter", "scholar"):
		m.option("[헌터+학자] 새벽의 휴면기를 노려 둥지를 봉인하고 표본을 남긴다" + ("" if Combos.ecology_ready() else " — 새벽 4~8시에만"), func():
			if Combos.ecology_seal(): Bus.say("싸우지 않고 둥지를 봉인했다. 논문 「상류 변이 둥지의 생태」 완성.", "good")
			m.close(), not Combos.ecology_ready())
	var ok := Incidents.can_destroy_nest()
	m.option("둥지를 부순다" + ("" if ok else " — 주변의 변이 슬라임부터 처치해야 한다"), func():
		if Incidents.destroy_nest(): Bus.say("둥지를 짓밟아 부쉈다. 점액이 말라붙는다.", "good")
		m.close(), not ok)
	m.option("물러난다", m.close)

static func _lecture() -> void:
	var prof = G.world.npcs.get("einar")
	if prof == null or not is_instance_valid(prof) or prof.goal_anchor != "uni_podium" or prof.global_position.distance_to(G.world.anchors.uni_podium) > 30:
		Bus.say("지금은 강의가 없다. (에이나르 교수 강의: 8~12시)", "info"); return
	var reg := Prof.rank("scholar") >= 0
	G.hud.fade_out_in(func():
		Clock.advance(120)
		Prof.add_xp("scholar", 4.0 if reg else 1.5, "int")
		Research.add_notes(1.0 if reg else 0.3)
		Social.change("einar", {"respect":1}, "", "")
		WS.bump("lectures")
		Bus.say("강의를 들었다." + ("" if reg else " (청강생: 효율이 낮다)"), "good"))

static func _podium() -> void:
	var m := Modal.new("학회 연단", Vector2(280, 0)); G.hud.open_modal(m)
	if Prof.rank("scholar") < 0:
		m.text("대학 소속 학생 이상만 발표할 수 있다. 에이나르 교수에게 입학을 신청하자."); m.option("닫기", m.close); return
	var any := false
	for i in Research.papers.size():
		var p: Dictionary = Research.papers[i]
		if p.presented: continue
		any = true
		var ii: int = i
		m.option("「%s」 발표 (품질 %d)" % [p.name, p.quality], func():
			var r := Research.present(ii)
			await m.clear_body()
			m.text("청중의 반응... [color=#f0c860]연구비 %dG[/color], 명성 상승." % r.grant)
			Sfx.play("level")
			m.option("내려온다", m.close))
	if not any: m.text("발표할 새 논문이 없다. 연구 책상에서 실험을 진행하자.")
	m.option("닫기", m.close)

static func _study() -> void:
	var m := Modal.new("자료 열람", Vector2(250, 0)); G.hud.open_modal(m)
	m.text("공공 도서관은 모든 시민에게 열려 있다.\n연구 자료: %.1f · 지능 %d" % [Research.notes, P.stat("int")])
	for h in [1, 2, 4]:
		var hh: int = h
		m.option("%d시간 공부" % h, func(): m.close(); G.hud.fade_out_in(func(): Research.study_at_library(hh); WS.bump("study_sessions"); WS.bump("library_reads")))
	if not ("arcane_bolt" in Magic.known):
		m.option("「기초 마법 입문」을 읽는다 (2시간)", func():
			m.close(); Inv.add("book_basic_magic"); Inv.use("book_basic_magic"); Inv.remove("book_basic_magic"))
	m.option("닫기", m.close)

static func _pray() -> void:
	if not Regions.at_home(): VesperaTalk.pray(); return      # each country's altar, named by kingdoms.temple
	var att := Social.attitude("helga")
	var m := Modal.new("세계수의 제단", Vector2(250, 0)); G.hud.open_modal(m)
	if WS.fact("temple_angry") and Social.faction("temple") < -5:
		m.text("사제들이 당신을 차갑게 노려본다. \"신성모독자는 제단에 다가오지 마라.\"")
		m.option("물러난다", m.close); return
	m.text("룬이 새겨진 제단 앞에 무릎을 꿇는다.")
	m.option("기도한다 (1시간, 정신 수련)", func():
		m.close(); Clock.advance(60); P.train_stat("wil", 3.0); P.mana = P.max_mana(); Social.add_faction("temple", 1)
		Bus.say("마음이 고요해졌다. 마력이 차올랐다.", "good"))
	m.option("떠난다", m.close)

static func _inspect(e: Dictionary) -> void:
	var texts := {
		"ruin":"이끼 낀 고대 석벽. 벽 틈에서 빛버섯이 자란다. 변이 개체들은 이 근처에서 자주 목격된다.",
		"nest":"거대한 둥지. 깃털 대신 보랏빛 털이 엉겨 있다. 무언가 큰 것이 여기서 잔다.",
		"runestone":"룬 문자가 새겨진 돌. '세계수의 뿌리는 아홉 세계를 잇는다'라고 읽힌다.",
		"barrow":"풀로 덮인 무덤 언덕. 돌문 틈으로 차가운 바람이 새어 나온다. 안쪽 어딘가에서 쇠가 끌리는 소리가 들린다.",
		"cave":"동굴 입구에 양의 뼈가 수북하다. 안에서 바위가 숨 쉬는 것 같은 소리가 난다. 트롤의 굴이다.",
		"idol":"세 얼굴이 새겨진 나무 기둥. 섬사람들은 지날 때마다 기둥을 손바닥으로 두드린다. 바다의 신에게 인사하는 것이라고 한다.",
		"elf_statue":"등불을 든 엘프 여인의 석상. 받침돌에 '먼저 간 이들이 길을 비춘다'라고 새겨져 있다.",
	}
	var key := "inspected_%s_%d" % [e.what, int(e.pos.x)]
	var m := Modal.new("살펴보기", Vector2(260, 0)); G.hud.open_modal(m)
	m.text(texts.get(e.what, "..."))
	if not WS.fact(key):
		WS.set_fact(key)
		if e.what in ["ruin", "nest"]: Research.observe("mutation" if e.what == "nest" else "flora")
		else: Research.add_notes(0.5); P.train_stat("int", 1.0)
	m.option("닫기", m.close)

static func _observe(mon: Node) -> void:
	if mon.observed:
		Bus.say("이미 관찰했다.", "info"); return
	mon.observed = true
	G.hud.fade_out_in(func():
		Clock.advance(20)
		Research.observe(mon.def.observe, 2 if mon.def.get("boss", false) else 1)
		Prof.add_xp("hunter", 0.5))

## Mage rank exam: destroy practice spirits in the hall before time runs out.
static func mage_exam() -> void:
	if Prof.rank("mage") < 0:
		Bus.say("마법학교 학생만 응시할 수 있다.", "info"); return
	var key := "exam_mage_%d" % (Prof.rank("mage") + 1)
	if Prof.count(key) > 0:
		Bus.say("이미 이번 단계 시험을 통과했다. 교장에게 승급 심사를 받자.", "info"); return
	var area := "mage"
	var r: Rect2i = G.world.interiors[area].rect
	if G.player.area != area:
		Bus.say("시험은 마법학교 안에서 치른다.", "info"); return
	var n := 4 + Prof.rank("mage") * 2
	var spawned := []
	for i in n:
		var p := Vector2((r.position.x + 2 + randi() % (r.size.x - 4)) * 16, (r.position.y + 3 + randi() % (r.size.y - 5)) * 16)
		spawned.append(G.world.spawn_monster("practice_wisp", p, "exam"))
	var t0 := 50.0
	Bus.say("시험 시작! %d초 안에 연습용 정령 %d개를 마법으로 모두 맞혀라." % [int(t0), n], "info")
	var timer := G.world.get_tree().create_timer(t0)
	var tick := func(): pass
	var check := Timer.new(); check.wait_time = 0.25; check.autostart = true
	G.world.add_child(check)
	var start := Time.get_ticks_msec()
	check.timeout.connect(func():
		var alive := spawned.filter(func(m): return is_instance_valid(m) and not m.dead)
		var left := t0 - (Time.get_ticks_msec() - start) / 1000.0
		G.hud.exam_lbl.text = "마법 시험: 남은 정령 %d · %d초" % [alive.size(), max(0, int(left))]
		if alive.is_empty():
			check.queue_free(); G.hud.exam_lbl.text = ""
			Prof.bump(key); Prof.add_xp("mage", 8, "wil")
			Bus.say("시험 통과! 교장에게 승급 심사를 신청하자.", "good"); Sfx.play("level")
		elif left <= 0:
			check.queue_free(); G.hud.exam_lbl.text = ""
			for m in alive: m._remove()
			Bus.say("시간 초과. 시험에 떨어졌다.", "bad"))

## Sleep anywhere outdoors. Poor rest, and in the wilds something may find you.
static func camp() -> void:
	if G.player.area != "outside":
		Bus.say("실내에서는 침대를 이용하자.", "info"); return
	var z: Dictionary = G.world.zone_at(G.player.global_position)
	var safe: bool = z.get("safe", false)
	var m := Modal.new("노숙", Vector2(250, 0)); G.hud.open_modal(m)
	m.text("맨땅에서 잔다. 수면 효율이 낮다.%s" % ("" if safe else "\n[color=#ff8070]야생 지역 — 습격당할 수 있다 (위험도 %.1f).[/color]" % WS.danger()))
	for h in [3, 6]:
		var hh: int = h
		m.option("%d시간 잔다" % h, func():
			m.close()
			var ambush := not safe and randf() < 0.06 * hh * (0.5 + WS.danger() / 5.0)
			if ambush:
				var slept := randf_range(0.5, hh * 0.7)
				G.hud.fade_out_in(func():
					P.sleep(slept, 0.45)
					G.world.resync_npcs()
					var mid := "wolf" if z.get("id", "") != "dark_forest" else "goblin"
					for i in 2: G.world.spawn_monster(mid, G.player.global_position + Vector2(randf_range(-60, 60), randf_range(-60, 60)), z.get("id", ""))
					Bus.say("무언가의 기척에 잠에서 깼다!", "bad"); Sfx.play("alert"), 0.4)
			else:
				_sleep(hh, 0.45))
	m.option("그만둔다", m.close)

static func _plot(e: Dictionary) -> void:
	var i: int = e.plot
	if not Farming.can_use(i):
		Bus.say("게이르의 밭이다. 소작 계약(농부 소작농 등급)이 있어야 쓸 수 있다.", "info"); return
	var p := Farming.plot(i)
	if p.is_empty():
		var m := Modal.new("빈 밭", Vector2(230, 0)); G.hud.open_modal(m)
		for sid in ["seed", "seed_wheat"]:
			var ss: String = sid
			m.option("%s 심기 (보유 %d)" % [DB.item_name(sid), Inv.count(sid)], func():
				if Farming.plant(i, ss): Sfx.play("place"); G.world.refresh_farm(); Clock.advance(15)
				m.close(), not Inv.has(sid))
		m.option("그만두기", m.close)
	elif p.ready:
		var n := Farming.harvest(i); Sfx.play("pick"); Clock.advance(20)
		Bus.say("수확! %s ×%d" % [DB.item_name(DB.bal("farm").crops[p.crop].item), n], "good")
		G.world.refresh_farm()
	elif Combos.has("farmer", "mage"):
		var m2 := Modal.new("자라는 밭", Vector2(260, 0)); G.hud.open_modal(m2)
		m2.option("물을 준다", func():
			Farming.water(i); Sfx.play("drink"); Clock.advance(10); m2.close())
		m2.option("[농부+마법사] 단비 의식 (마력 %d, 하루 1회 · 일주일에 3번 넘으면 땅이 지친다)" % int(Combos.ritual_cost()), func():
			var r := Combos.rain_ritual(); m2.close()
			FX.burst(G.player.global_position + Vector2(0, -20), "frost", 1.2)
			Bus.say("밭 위로만 가는 비가 내린다. 모든 밭이 하루만큼 자랐다." + (" 땅이 지쳐 보인다…" if r.get("tired", false) else ""), "good"), not Combos.can_ritual())
		m2.option("그만둔다", m2.close)
	else:
		Farming.water(i); Sfx.play("drink"); Clock.advance(10)
		Bus.say("물을 줬다. (%.0f/%d일)%s" % [p.grown, DB.bal("farm").crops[p.crop].days, " — 겨울엔 자라지 않는다" if Clock.season() == 3 else ""], "info")


# ---------------------------------------------------------------- v0.15: the sea, the elves, the campus, parliament
static func _paid_bed(e: Dictionary) -> void:
	var fee := int(e.get("fee", 0))
	var key := "bed_paid_%s_%d" % [str(e.get("owner", "")), Clock.day()]
	if fee > 0 and not WS.fact(key):
		var m := Modal.new(str(e.get("label", "잠자리")), Vector2(240, 0)); G.hud.open_modal(m)
		m.text("하룻밤 %dG. (%s에게 낸다)" % [fee, DB.npc(str(e.owner)).get("name", "주인")])
		m.option("값을 치르고 눕는다", func():
			Inv.add_gold(-fee); WS.set_fact(key); m.close(); _sleep_menu(0.85, str(e.get("label", "잠자리"))), Inv.gold < fee)
		m.option("그만둔다", m.close)
		return
	_sleep_menu(0.85 if fee > 0 else 0.95, str(e.get("label", "잠자리")))

## A border stone where more than one road leaves: pick the way first.
static func _border(e: Dictionary) -> void:
	var rs: Array = e.get("routes", [e.route])
	if rs.size() <= 1:
		_road(str(rs[0] if rs.size() == 1 else e.route)); return
	var m := Modal.new(str(e.label), Vector2(280, 0)); G.hud.open_modal(m)
	m.text("길이 갈라진다.")
	for rid in rs:
		var r := Regions.route(str(rid))
		if r.is_empty(): continue
		var rr := str(rid)
		var visited: bool = Regions.visited.get(str(r.to), false)
		m.option("%s — %s  (도보 약 %d일 / 수레 %dG)%s" % [str(r.ship), str(r.dest), int(ceil(float(r.hours) / 24.0)), int(r.coach_fee), "" if visited else "  · 처음 가는 곳"], func(): m.close(); _road(rr))
	m.option("그만둔다", m.close)

## A road that leaves the country: on foot it is free and slow and you arrive worn; the coach costs and is kinder.
static func _road(route_id: String) -> void:
	var r := Regions.route(route_id)
	if r.is_empty(): return
	var m := Modal.new(str(r.ship), Vector2(300, 0)); G.hud.open_modal(m)
	m.text(str(r.pitch))
	m.text("[color=#d8b868]목적지[/color]  %s\n[color=#9a9490]%s[/color]" % [str(r.dest), str(Regions.def(str(r.to)).get("blurb", ""))])
	if Crime.is_wanted():
		m.text("[color=#d08070]%s의 수배령은 국경을 넘지 못한다. 돌아오면 그대로 기다리고 있겠지만.[/color]" % Regions.kingdom_name())
	var owed := Regions.bounty_in(Regions.kingdom(str(r.to)))
	if owed > 0: m.text("[color=#d08070]그쪽에는 당신 앞으로 걸린 현상금 %dG가 남아 있다.[/color]" % owed)
	var days := int(ceil(float(r.hours) / 24.0))
	m.option("걸어서 간다 (무료, 약 %d일 — 지치고 굶주린 채 닿는다)" % days, func(): m.close(); Regions.take_road(route_id, false), Regions.road_block(route_id, false) != "")
	var cb := Regions.road_block(route_id, true)
	m.option("역마차를 탄다 (%dG, 약 %d시간)%s" % [int(r.coach_fee), int(r.coach_hours), (" — " + cb) if cb != "" else ""], func(): m.close(); Regions.take_road(route_id, true), cb != "")
	m.option("그만둔다", m.close)

## A ship that leaves the country: show where it goes, what it costs and how long it takes before anything is paid.
static func _voyage(route_id: String) -> void:
	var r := Regions.route(route_id)
	if r.is_empty(): return
	var m := Modal.new(str(r.ship), Vector2(290, 0)); G.hud.open_modal(m)
	m.text(str(r.pitch))
	m.text("[color=#f0c860]목적지[/color]  %s\n[color=#f0c860]뱃삯[/color]  %dG      [color=#f0c860]소요[/color]  약 %d시간\n[color=#9a90a0]%s[/color]" % [str(r.dest), Regions.fee(route_id), int(r.hours), str(Regions.def(str(r.to)).get("blurb", ""))])
	if Crime.is_wanted():
		m.text("[color=#d08070]%s의 수배령은 바다를 건너오지 못한다. 돌아오면 그대로 기다리고 있겠지만.[/color]" % Regions.kingdom_name())
	var owed := Regions.bounty_in(Regions.kingdom(str(r.to)))
	if owed > 0: m.text("[color=#d08070]그쪽 항구에는 당신 앞으로 걸린 현상금 %dG가 남아 있다.[/color]" % owed)
	m.option("배에 오른다 (%dG, 약 %d시간)" % [Regions.fee(route_id), int(r.hours)], func(): m.close(); Regions.sail(route_id), Regions.sail_block(route_id) != "")
	m.option("그만둔다", m.close)

static func _ship(e: Dictionary) -> void:
	if str(e.get("route", "")) != "":
		_voyage(str(e.route)); return
	var to: String = e.to
	var fee := 0 if WS.fact("free_passage") else 15
	var m := Modal.new("바다까마귀호", Vector2(270, 0)); G.hud.open_modal(m)
	if to == "ringholm":
		m.text("줄무늬 돛을 단 화물선. 선원들이 짐을 싣고 있다.\n\"헤임스카르 군도, 링홀름행! 세 시간이면 닿는다.\"")
	else:
		m.text("링홀름 부두. 바다까마귀호가 본토로 돌아갈 채비를 한다.\n\"소금곶 항구행! 세 시간이면 닿는다.\"")
	if Crime.is_wanted() and to == "ringholm":
		m.text("[color=#d08070]선원 하나가 당신 얼굴을 힐끔 본다. 수배자도 배는 탈 수 있다 — 바다엔 경비대가 없으니까.[/color]")
	m.option("배에 오른다 (%s, 약 3시간)" % ("뱃삯 면제" if fee == 0 else "%dG" % fee), func():
		Inv.add_gold(-fee); m.close(); sail(to), Inv.gold < fee)
	m.option("그만둔다", m.close)

static func sail(to: String) -> void:
	var target := "pier_sea_crow_isle" if to == "ringholm" else "pier_sea_crow"
	Sfx.play("door")
	G.hud.fade_out_in(func():
		Clock.advance(180)
		G.player.global_position = G.world.anchors.get(target, G.player.global_position) + Vector2(0, -20)
		G.world.cam.reset_smoothing()
		WS.bump("voyages")
		Bus.say("파도와 갈매기 소리. 세 시간 뒤, %s에 닿았다." % ("헤임스카르 군도 링홀름" if to == "ringholm" else "소금곶 항구"), "info"))

static func _moonwell() -> void:
	var m := Modal.new("달샘", Vector2(250, 0)); G.hud.open_modal(m)
	if not WS.fact("moonwell_clear"):
		m.text("돌 테두리 안의 물이 탁하다. 거미줄 찌꺼기가 떠 있다. 엘프 장로 세렌디엘이 걱정하던 그 샘이다.")
		m.option("떠난다", m.close); return
	m.text("물이 거울처럼 맑다. 밤하늘이 그대로 비친다. 손을 담그자 피로가 씻겨 나간다.")
	m.option("물을 마신다", func():
		m.close()
		if WS.fact("moonwell_%d" % Clock.day()): Bus.say("샘물은 하루에 한 번만 힘을 준다.", "info"); P.drink(20); return
		WS.set_fact("moonwell_%d" % Clock.day())
		P.drink(30); P.mana = P.max_mana(); P.hp = min(P.max_hp(), P.hp + 25); P.train_stat("wil", 1.0)
		Bus.stats_changed.emit(); Sfx.play("potion"); Bus.say("마력이 가득 차고 상처가 조금 아문다.", "good"))
	m.option("떠난다", m.close)

static func _elf_lore() -> void:
	var m := Modal.new("달샘의 물그릇", Vector2(260, 0)); G.hud.open_modal(m)
	m.text("나무 속 둥근 방, 달빛이 천장 틈으로 떨어져 물그릇에 고인다. 물 위에 낯선 글자들이 떠올랐다 사라진다.")
	if not WS.fact("elf_lore_seen"):
		WS.set_fact("elf_lore_seen"); Prof.add_xp("mage", 2.0, "wil"); Research.add_notes(0.5)
		m.text("[color=#9ac888](엘프의 기억을 엿보았다 — 마법사 경험, 연구 자료 +0.5)[/color]")
	m.option("물러난다", m.close)

static func _mead() -> void:
	if Inv.gold < 3: Bus.say("꿀술 한 잔에 3G.", "info"); return
	Inv.add_gold(-3); P.drink(8); P.stamina = min(P.max_stamina(), P.stamina + 18.0); Bus.stats_changed.emit()
	Sfx.play("drink")
	if not WS.fact("mead_%d" % Clock.day()):
		WS.set_fact("mead_%d" % Clock.day()); Social.add_faction("norse", 1)
	Bus.say("달고 독한 꿀술. 옆자리 섬사람이 잔을 부딪친다.", "good")

const DEPT_PROF := {"philosophy": ["humanist", "wil"], "history": ["humanist", "int"], "literature": ["humanist", "cha"], "mathematics": ["scholar", "int"],
	"physics": ["scholar", "int"], "astronomy": ["scholar", "int"], "theology": ["priest", "wil"], "runes": ["mage", "int"], "biology": ["scholar", "int"],
	"herbalism": ["farmer", "con"], "medicine": ["scholar", "con"], "pharmacy": ["scholar", "int"], "law": ["politician", "cha"], "politics": ["politician", "cha"]}

static func college_lecturer(cid: String) -> Node:
	for n in G.world.npcs.values():
		if not is_instance_valid(n) or n.def.get("college", "") != cid or not n.alive: continue
		var pod: Vector2 = G.world.anchors.get(cid + "_podium", Vector2.ZERO)
		if n.goal_anchor == cid + "_podium" and n.global_position.distance_to(pod) < 40: return n
	return null

static func _college_board(cid: String) -> void:
	var m := Modal.new("%s 강의 시간표" % G.world.buildings.get(cid, {}).get("name", ""), Vector2(260, 0)); G.hud.open_modal(m)
	var rows := []
	for id in DB.d.npcs:
		var n: Dictionary = DB.d.npcs[id]
		if n.get("college", "") == cid:
			rows.append([int(n.lecture[0]), "%02d~%02d시  %s — %s" % [int(n.lecture[0]), int(n.lecture[1]), n.job, n.name]])
	rows.sort_custom(func(a, b): return a[0] < b[0])
	m.text("\n".join(rows.map(func(r): return r[1])))
	m.text("[color=#8a8078]대학생(학자 등록)은 모든 강의를 제대로 듣는다. 청강생은 효율이 낮다.[/color]")
	m.option("닫기", m.close)

## A lecture in a college hall: whoever is at the podium now teaches their subject.
static func _college_lecture(cid: String) -> void:
	var prof = college_lecturer(cid)
	if prof == null:
		Bus.say("지금은 강의가 없다. 강의실 시간표를 확인하자.", "info"); return
	var dept: String = prof.def.get("dept", "")
	var pm: Array = DEPT_PROF.get(dept, ["scholar", "int"])
	var reg := Prof.rank("scholar") >= 0 or Prof.rank(pm[0]) >= 0
	var key := "lecture_%s_%d" % [prof.id, Clock.day()]
	if WS.fact(key):
		Bus.say("오늘 %s의 강의는 이미 들었다." % prof.def.name, "info"); return
	WS.set_fact(key)
	G.hud.fade_out_in(func():
		Clock.advance(90)
		Prof.add_xp(pm[0], 3.5 if reg else 1.2, pm[1])
		P.train_stat(pm[1], 1.5 if reg else 0.6)
		Research.add_notes(0.8 if reg else 0.25)
		Social.change(prof.id, {"respect": 1}, "", "")
		WS.bump("lectures")
		Bus.say("%s의 %s 강의를 들었다.%s" % [prof.def.name, prof.def.job.get_slice(" ", 0), "" if reg else " (청강생: 효율이 낮다)"], "good"))

static func _parliament() -> void:
	var m := Modal.new("의사당 발언대", Vector2(270, 0)); G.hud.open_modal(m)
	if Politics.rank() < 1:
		m.text("의원만 이 발언대에 설 수 있다. %s" % ("지금은 회기 중이다 — 의원들이 자리에 앉아 있다." if Politics.in_session() else "의회는 사흘마다 10~13시에 열린다."))
		m.option("닫기", m.close); return
	var odil = G.world.npcs.get("odil")
	if odil == null or not is_instance_valid(odil):
		m.text("의사 진행을 맡을 세무관이 없다."); m.option("닫기", m.close); return
	m.close()
	var tm := Modal.new("", Vector2(300, 0)); G.hud.open_modal(tm)
	Talk._bills(tm, odil)

static func _gallery() -> void:
	var m := Modal.new("방청석", Vector2(260, 0)); G.hud.open_modal(m)
	if not Politics.in_session():
		m.text("텅 빈 의석. 다음 회기는 사흘마다 10시에 열린다. 벽에 지난 회기의 의결 목록이 붙어 있다.")
		var passed := []
		for b in Politics.cfg().bills:
			if WS.fact("bill_" + b): passed.append("· " + str(Politics.bill(b).name))
		m.text("\n".join(passed) if not passed.is_empty() else "(아직 통과된 법안이 없다)")
		m.option("닫기", m.close); return
	m.text("의원들이 세율과 성벽 보수비를 놓고 언성을 높인다. 의장 에길이 망치를 두드린다.")
	m.option("한동안 지켜본다 (1시간)", func():
		m.close()
		G.hud.fade_out_in(func():
			Clock.advance(60)
			if not WS.fact("gallery_%d" % Clock.day()):
				WS.set_fact("gallery_%d" % Clock.day()); Prof.add_xp("politician", 1.5, "cha"); Social.add_faction("council", 1)
			Bus.say("의회 방청을 마쳤다. 누가 누구 편인지 조금 알 것 같다.", "info")))
	m.option("닫기", m.close)

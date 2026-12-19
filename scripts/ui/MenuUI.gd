extends RefCounted
class_name MenuUI
## Tabbed game menu: inventory, character, professions, magic, relations, journal, system.

static func open(tab := 0) -> void:
	var m := Modal.new("", Vector2(440, 236))
	G.hud.open_modal(m)
	var tabs := TabContainer.new(); tabs.custom_minimum_size = Vector2(430, 226)
	tabs.add_theme_font_override("font", UIKit.font_small()); tabs.add_theme_font_size_override("font_size", 10)
	m.add(tabs)
	var builders := [["소지품", _inv], ["캐릭터", _char], ["직업", _prof], ["마법", _magic], ["관계", _rel], ["일지", _journal], ["시스템", _system]]
	for b in builders:
		var sc := UIKit.scroll(Vector2(420, 196)); sc.name = b[0]
		var v := UIKit.vbox(3); v.custom_minimum_size = Vector2(410, 0); sc.add_child(v)
		tabs.add_child(sc)
		b[1].call(v, m)
		# long lines wrap inside the window instead of pushing it past the screen edge
		_wrap_labels(v)
	tabs.current_tab = tab
	tabs.tab_changed.connect(func(_t): Sfx.play("click", 0.05, -8))

static func _wrap_labels(n: Node) -> void:
	for c in n.get_children():
		if c is Label and not (n is HBoxContainer):
			c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.custom_minimum_size.x = 400
		elif c is Container: _wrap_labels(c)

static func _refresh(m: Modal, tab: int) -> void:
	m.close()
	open(tab)

static func _inv(v: VBoxContainer, m: Modal) -> void:
	# the full bag has its own window (I); this tab only summarises and opens it
	v.add_child(UIKit.label("소지금 %dG · 무게 %.1f/%.0f%s" % [Inv.gold, Inv.weight(), Inv.max_weight(), " (과적!)" if Inv.encumbrance_mul() < 1 else ""], 12, UIKit.C_GOLD))
	var w := Inv.weapon(); var a := Inv.armor_item()
	v.add_child(UIKit.label("무기: %s · 옷: %s (방어 %.1f) · 가진 것 %d가지" % [w.get("name", "맨손"), a.get("name", "없음"), P.armor(), Inv.items.size()], 10, UIKit.C_TEXT, true))
	v.add_child(UIKit.button("가방 열기 (I)", func(): m.close(); BagUI.open()))
	v.add_child(UIKit.button("수집 도감 (%d/%d)" % [Inv.found.size(), BagUI.book_entries().size()], func(): m.close(); BagUI.book()))
	v.add_child(UIKit.label("단축 슬롯: " + ", ".join(Inv.quick.map(func(q): return DB.item_name(q) if q != "" else "-")), 10, UIKit.C_DIM, true))

static func _char(v: VBoxContainer, m: Modal) -> void:
	v.add_child(UIKit.rich("[color=#f0c860]%s[/color] · %s · %d대 · 투옥 %d회" % [P.pname, P.race_label(), Succession.generation, Crime.times_jailed], 400))
	v.add_child(UIKit.rich("나이 %d / 수명 %d%s · 신전이 붙잡아 줄 목숨 %d · 성인 자녀 %d명" % [int(Succession.age()), Succession.lifespan(), " (노년)" if Succession.is_elder() else "", Succession.falls_left(), Succession.heirs().size()], 400))
	var s := ""
	for k in ["str", "dex", "con", "int", "wil", "cha"]:
		s += "%s %d   " % [P.stat_label(k), P.stat(k)]
	v.add_child(UIKit.rich(s, 400))
	v.add_child(UIKit.button("옷장 (겉모습·모자·염색)", func(): m.close(); StyleUI.wardrobe()))
	v.add_child(UIKit.rich("체력 %d/%d · 스태미나 %d/%d · 마력 %d/%d\n근접 위력 %.1f · 마법 위력 ×%.2f · 방어 %.1f" % [P.hp, P.max_hp(), P.stamina, P.max_stamina(), P.mana, P.max_mana(), P.melee_power(), P.spell_power(), P.armor()], 400))
	var fs := "마지막 식사 %.1f시간 전 · 마지막 물 %.1f시간 전 · 깨어 있은 지 %.1f시간" % [max(0, P.since_food) / 60.0, max(0, P.since_water) / 60.0, P.since_sleep / 60.0]
	v.add_child(UIKit.rich("[color=#c8b8a0]%s[/color]\n[color=#8a8078]물 없이 %d일, 음식 없이 %d일이면 죽는다. 그 전에 단계적으로 약해진다.[/color]" % [fs, DB.bal("death_no_water_days"), DB.bal("death_no_food_days")], 400))
	var rep := "명성 %d · 악명 %d · 현상금 %dG\n" % [Social.fame, Social.infamy, Crime.bounty]
	for f in Social.factions: rep += "%s %+d   " % [Social.faction_label(f), Social.faction(f)]
	v.add_child(UIKit.rich(rep, 400))
	v.add_child(UIKit.button("이 자리에서 노숙한다", func(): m.close(); Interact.camp(), G.player.area != "outside"))
	if Economy.tax_due > 0: v.add_child(UIKit.label("미납 세금 %dG (체납 %d일)" % [Economy.tax_due, Economy.tax_overdue_days], 10, UIKit.C_BAD, true))
	v.add_child(UIKit.label("면세 대상" if Prof.is_tax_exempt() else "세금: 매주 기본 %dG + 소득의 %d%%" % [DB.bal("tax_base"), int(WS.tax_rate() * 100)], 10, UIKit.C_DIM, true))

static func _prof(v: VBoxContainer, m: Modal) -> void:
	v.add_child(UIKit.rich("전문 슬롯: [color=#f0c860]%s[/color] / [color=#f0c860]%s[/color]\n[color=#8a8078]비전공 분야는 숙련도 %d에서 멈춘다. 숙련도 %d을 넘으면 슬롯이 고정되고, 바꾸려면 그 직업의 숙련·등급을 초기화해야 한다 (업적·관계·연대기는 남는다).[/color]" % [Prof.def(Prof.slots[0]).get("name", "비어 있음"), Prof.def(Prof.slots[1]).get("name", "비어 있음"), DB.bal("unspec_cap"), DB.bal("lock_at")], 400))
	for pid in DB.d.professions:
		var d := Prof.def(pid)
		var lv := Prof.level(pid)
		var row := UIKit.vbox(1)
		row.add_child(UIKit.rich("[color=#f0c860]%s[/color] — %s · 숙련 %.1f/%d %s" % [d.name, Prof.rank_name(pid), lv, Prof.cap(pid), "[고정]" if Prof.locked.get(pid, false) else ""], 400))
		var bar := UIKit.bar(200, lv / max(1.0, Prof.cap(pid)), "xp"); row.add_child(bar)
		row.add_child(UIKit.label(d.desc, 10, UIKit.C_DIM, true))
		var c := Prof.check_rankup(pid)
		if Prof.rank(pid) >= 0 and not c.next.is_empty():
			row.add_child(UIKit.label("다음 등급 %s: %s" % [c.next.name, "조건 충족 — 심사 가능" if c.ok else ", ".join(c.missing)], 10, UIKit.C_GOOD if c.ok else UIKit.C_TEXT, true))
		if Prof.in_slot(pid):
			var pp: String = pid
			row.add_child(UIKit.button("이 길을 포기한다 (숙련·등급 초기화)", func():
				var cm := Modal.new("정말 포기할까?", Vector2(260, 0)); G.hud.open_modal(cm)
				cm.text("%s의 숙련도와 등급이 0이 된다. 고급 능력도 잃는다. 되돌릴 수 없다." % d.name)
				cm.option("포기한다", func(): Prof.abandon(pp); cm.close(); _refresh(m, 2))
				cm.option("취소", cm.close)))
		v.add_child(row)
	if not Prof.titles_past.is_empty():
		v.add_child(UIKit.label("과거의 직함: " + ", ".join(Prof.titles_past.map(func(t): return "%s %s" % [Prof.def(t.pid).name, t.rank])), 10, UIKit.C_DIM, true))
	v.add_child(UIKit.label("(군인·정치인·종교인·농부·범죄 조직은 다음 콘텐츠 단계에서 열린다)", 10, UIKit.C_DIM, true))

static func _magic(v: VBoxContainer, m: Modal) -> void:
	v.add_child(UIKit.rich("룬: %s\n[color=#8a8078]Q 시전 · R 주문 교체. 누구나 기초 마법은 배울 수 있지만 고급 주문은 마법사 전공이 유리하다.[/color]" % ", ".join(Magic.runes.map(func(r): return DB.d.spells.runes[r].name)), 400))
	for id in Magic.known:
		var s := Magic.spell(id)
		var row := UIKit.hbox(4)
		var sid: String = id
		row.add_child(UIKit.button(("▶ " if Magic.active == id else "") + s.name, func(): Magic.active = sid; _refresh(m, 3)))
		row.add_child(UIKit.label("마력 %d · %s" % [s.cost, s.desc], 10, UIKit.C_DIM, true))
		v.add_child(row)
	if Magic.known.is_empty(): v.add_child(UIKit.label("아는 주문이 없다. 도서관에서 「기초 마법 입문」을 읽어 보자.", 10, UIKit.C_DIM, true))

static func _rel(v: VBoxContainer, m: Modal) -> void:
	for id in DB.d.npcs:
		var r := Social.rel(id)
		if not r.met: continue
		var n := DB.npc(id)
		var dead := Social.dead_npcs.get(id, false)
		var t := "[color=#f0c860]%s[/color] [color=#8a8078]%s[/color] · [color=#c8bfd0]%s[/color]%s%s\n%s" % [n.name, n.job, {"hostile":"적대","afraid":"두려워함","wary":"경계","neutral":"보통","friend":"친구","admire":"존경"}[Social.attitude(id)], (" [color=#ff8fa8]♥ %s[/color]" % Romance.stage_name(id)) if Romance.stage_name(id) != "" else "", " [color=#ff7060](사망)[/color]" if dead else "", Talk.stat_line(r)]
		if not r.mem.is_empty():
			t += "\n[color=#a89888]기억: %s[/color]" % r.mem[r.mem.size() - 1].text
		v.add_child(UIKit.rich(t, 400))
	if v.get_child_count() == 0: v.add_child(UIKit.label("아직 아무도 당신을 모른다.", 12, UIKit.C_DIM))

static func _journal(v: VBoxContainer, m: Modal) -> void:
	v.add_child(UIKit.button("세계 연대기 (%d)" % DB.d.get("lore", []).filter(func(e): return LoreUI.unlocked(e)).size(), func(): m.close(); LoreUI.open()))
	var ql := Quests.journal_lines()
	if not ql.is_empty():
		v.add_child(UIKit.label("주 이야기와 의뢰 (◆ = 화살표가 가리키는 일)", 12, UIKit.C_GOLD))
		var ids: Array = Quests.active.keys()
		for i in ql.size():
			if i < ids.size():
				var qid: String = ids[i]
				var row := UIKit.hbox(4)
				var rt := UIKit.rich(ql[i], 330); row.add_child(rt)
				if qid != Quests.tracked: row.add_child(UIKit.button("따라가기", func(): Quests.track(qid); _refresh(m, 5)))
				v.add_child(row)
			else:
				v.add_child(UIKit.rich(ql[i], 400))
	v.add_child(UIKit.label("나의 목표 (최대 3개 고정)", 12, UIKit.C_GOLD))
	for id in Goals.cfg().goals:
		if Goals.done.has(id): continue
		var g: Dictionary = Goals.goal(id)
		var row := UIKit.hbox(3)
		var pinned: bool = id in Goals.pinned
		var gid: String = id
		var lb := UIKit.label(("● " if pinned else "○ ") + g.name, 10, UIKit.C_GOLD if pinned else UIKit.C_TEXT, true); lb.custom_minimum_size = Vector2(200, 0); lb.tooltip_text = g.hint; lb.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(lb)
		row.add_child(UIKit.button("해제" if pinned else "고정", func():
			if pinned: Goals.unpin(gid)
			else: Goals.pin(gid)
			_refresh(m, 5), not pinned and Goals.pinned.size() >= 3))
		v.add_child(row)
	if not Goals.done.is_empty():
		v.add_child(UIKit.label("이룬 것: " + ", ".join(Goals.done.keys().map(func(k): return Goals.goal(k).get("name", k))), 10, UIKit.C_DIM, true))
	v.add_child(UIKit.label("물고기 일지 (낚시 Lv %d · 요리 Lv %d)" % [Fishing.level("fishing"), Fishing.level("cooking")], 12, UIKit.C_GOLD))
	for l in Fishing.journal_lines(): v.add_child(UIKit.rich(l, 400))
	v.add_child(UIKit.label("진행 중인 의뢰", 12, UIKit.C_GOLD))
	for c in Contracts.active: v.add_child(UIKit.label("◆ " + Contracts.track_hint(c) + "  · " + c.name, 10, UIKit.C_TEXT, true))
	v.add_child(UIKit.label("논문", 12, UIKit.C_GOLD))
	for p in Research.papers: v.add_child(UIKit.label("「%s」 품질 %d %s" % [p.name, p.quality, "(발표함)" if p.presented else "(미발표)"], 10, UIKit.C_TEXT, true))
	v.add_child(UIKit.label("룬하임 소식", 12, UIKit.C_GOLD))
	for n in WS.news_log.slice(0, 8): v.add_child(UIKit.rich("[color=#8a8078]%s[/color] %s" % [n.date, n.text], 400))
	if not Succession.dynasty.is_empty():
		v.add_child(UIKit.label("가문", 12, UIKit.C_GOLD))
		v.add_child(UIKit.rich(Succession.dynasty_text(), 400))
	v.add_child(UIKit.label("연대기 (당신의 역사)", 12, UIKit.C_GOLD))
	var h := P.history.duplicate(); h.reverse()
	for e in h.slice(0, 14): v.add_child(UIKit.rich("[color=#8a8078]%s[/color] %s" % [e.date, e.text], 400))

static func _system(v: VBoxContainer, m: Modal) -> void:
	v.add_child(UIKit.button("저장하기 (슬롯 1)", func():
		if SaveGame.save("slot1"): Bus.say("저장했다.", "good")
		m.close()))
	v.add_child(UIKit.button("불러오기 (슬롯 1)", func(): m.close(); G.main.load_game("slot1"), not SaveGame.has_save("slot1")))
	v.add_child(UIKit.button("자동 저장 불러오기", func(): m.close(); G.main.load_game("autosave"), not SaveGame.has_save("autosave")))
	v.add_child(UIKit.button("타이틀로", func(): m.close(); G.main.to_title()))
	v.add_child(UIKit.button("게임 종료", func(): m.get_tree().quit()))
	v.add_child(UIKit.label("F5 빠른 저장 · F9 빠른 불러오기 · F11 전체 화면", 10, UIKit.C_DIM, true))
	# the screen: window or full screen, vsync, frame cap, light graphics, background saver
	v.add_child(UIKit.label("화면", 10, UIKit.C_GOLD, true))
	var gs := UIKit.hbox(3); v.add_child(gs)
	gs.add_child(UIKit.button("전체 화면: %s" % ("켬" if GameSettings.fullscreen else "끔"), func(): GameSettings.toggle_fullscreen(); _refresh(m, 6)))
	gs.add_child(UIKit.button("수직 동기화: %s" % ("켬" if GameSettings.vsync else "끔"), func(): GameSettings.vsync = not GameSettings.vsync; GameSettings.apply(); GameSettings.save(); _refresh(m, 6)))
	var gs2 := UIKit.hbox(3); v.add_child(gs2)
	gs2.add_child(UIKit.button("프레임 제한: %s" % GameSettings.fps_label(GameSettings.fps_cap), func():
		var ch: Array = GameSettings.FPS_CHOICES
		GameSettings.fps_cap = ch[(ch.find(GameSettings.fps_cap) + 1) % ch.size()]; GameSettings.apply(); GameSettings.save(); _refresh(m, 6)))
	gs2.add_child(UIKit.button("가벼운 그래픽: %s" % ("켬" if GameSettings.light else "끔"), func(): GameSettings.light = not GameSettings.light; GameSettings.apply(); GameSettings.save(); _refresh(m, 6)))
	v.add_child(UIKit.button("창이 뒤에 있을 때 절전: %s" % ("켬" if GameSettings.bg_saver else "끔"), func(): GameSettings.bg_saver = not GameSettings.bg_saver; GameSettings.save(); _refresh(m, 6)))
	v.add_child(UIKit.label("가벼운 그래픽: 등불은 화면 안의 것만, 연기·날림·그림자 없음. 노트북 내장 그래픽이면 처음부터 켜진다.", 9, UIKit.C_DIM, true))
	# story mode or free play — changeable at any time; the world goes on either way
	var free := WS.fact("free_mode")
	v.add_child(UIKit.label("지금: %s" % ("자유 모드 — 주 이야기가 스스로 찾아오지 않는다" if free else "이야기 모드 — 주 이야기의 장(章)이 차례로 찾아온다"), 10, UIKit.C_GOLD, true))
	v.add_child(UIKit.button("이야기 모드로 바꾸기" if free else "자유 모드로 바꾸기", func():
		if free: WS.facts.erase("free_mode")
		else: WS.set_fact("free_mode")
		_refresh(m, 6)))

class_name PowerTalk
extends RefCounted
## Dialog options for the power structure: city affairs, ruler decrees, knighthood, coup plotting,
## revolt pledges and excommunication. Called from Talk's "work" group.

static func options(m: Modal, npc: Node) -> void:
	var id: String = npc.id
	var role: String = DB.npc(id).get("role", "")
	if role == "clerk":
		m.option("도시 정세 (정체·민심·침공)", func(): status(m, npc))
		if Power.player_rules():
			m.option("★ 통치 집무 ▸", func(): rule(m, npc), not Power.can_decree())
	if id == "bern" and Prof.rank("soldier") >= 0:
		var nx := "최고 작위" if Power.peerage >= Power.cfg().peerage.size() else str(Power.cfg().peerage[Power.peerage].name)
		m.option("서임을 청한다 (%s)" % nx, func(): _dub(m, npc), Power.peerage >= Power.cfg().peerage.size())
	if id in Power.cfg().conspirators:
		if Power.can_plot() and not Power.plot.has(id):
			m.option("거사에 끌어들인다 (신뢰 %d · 가담 %d 이상, %d 미만이면 밀고)" % [int(Social.rel(id).trust), int(Power.cfg().conspire_join_trust), int(Power.cfg().conspire_report_trust)], func(): _recruit(m, npc))
		if Power.plot.get(id, "") == "in":
			m.option("★ 오늘 밤 거사를 일으킨다 (동지 %d/%d, 밤에만)" % [Power.conspirator_count(), int(Power.cfg().coup_need)], func(): _coup(m, npc), not Power.coup_ready())
	if (id == "bern" or role == "guard") and (WS.fact("rebel_cell") or WS.fact("revolt_tonight")) and Power.side == "" and not Power.player_rules():
		m.option("봉기가 일어나면 진압에 나서겠다", func(): Power.pledge("gov"); Bus.say("봉기가 일어나면 광장의 반란군과 싸운다.", "info"); Talk._main(m, npc))
	if id == Power.cfg().rebel_leader and (WS.fact("rebel_cell") or WS.fact("revolt_tonight")) and not Power.player_rules():
		if Power.side != "rebel":
			m.option("★ 봉기에 가담한다", func(): _join(m, npc))
		elif not WS.fact("revolt_tonight") and not Power.in_battle():
			m.option("★ 오늘 밤 봉기를 일으키자고 한다", func(): Power.call_revolt_now(); Talk._main(m, npc))
	if role == "priest" and Power.can_excommunicate():
		m.option("★ 파문을 청구한다 (주교)", func(): _excomm(m, npc))

static func status(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	for l in Power.status_lines(): m.text(l)
	m.text("[color=#8a8078]%s[/color]" % Power.reg().desc)
	m.option("돌아가기", func(): Talk._main(m, npc))

static func rule(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("[color=#f0c860]%s[/color] · 칙령은 하루에 하나." % Power.ruler_label())
	for l in Power.status_lines().slice(0, 3): m.text(l)
	m.option("세율 칙령 ▸", func(): _tax(m, npc))
	m.option("정체를 바꾼다 ▸", func(): _regime(m, npc))
	m.option("구휼 (%dG · 불만 −12)" % int(Power.cfg().relief_cost), func(): Power.decree_relief(); Talk._main(m, npc), Inv.gold < int(Power.cfg().relief_cost))
	m.option("공포 칙령 (오늘 불만 −20, 이후 매일 +%.1f · 악명 +10)" % float(Power.cfg().unrest_terror_daily), func(): Power.decree_terror(); Talk._main(m, npc))
	m.option("돌아가기", func(): Talk._main(m, npc))

static func _tax(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("세율이 높으면 부자와 상인이 손해를 보고(물가 상승, 부유층 가산), 농민과 서민은 구휼금을 받는다. 성직자·학생은 면세.")
	for r in Power.cfg().tax_choices:
		var rate: float = r
		if rate > float(Power.reg().tax_max) + 0.0001: continue
		m.option("%d%%%s" % [int(rate * 100), " (현재)" if is_equal_approx(rate, WS.tax_rate()) else ""], func(): Power.decree_tax(rate); Talk._main(m, npc), is_equal_approx(rate, WS.tax_rate()))
	m.option("돌아가기", func(): rule(m, npc))

static func _regime(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	for rid in Power.cfg().regime_change:
		var k: String = rid
		var miss := Power.regime_missing(k)
		m.text("[color=#f0c860]%s[/color] — %s" % [Power.regime_name(k), Power.reg(k).desc])
		if not miss.is_empty(): m.text("  · " + ", ".join(miss), UIKit.C_BAD)
		m.option("%s을(를) 선포한다" % Power.regime_name(k), func(): Power.decree_regime(k); Talk._main(m, npc), not miss.is_empty() or k == Power.regime)
	m.option("돌아가기", func(): rule(m, npc))

static func _dub(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	var miss := Power.peerage_missing()
	if miss.is_empty():
		Power.dub()
		m.text("\"무릎을 꿇어라.\" 검의 옆면이 어깨에 닿는다. 이제 당신은 [color=#f0c860]%s[/color]이다." % Power.peerage_name())
		if Power.peerage >= 2: m.text("[color=#8a8078](기사단장 이상은 동지를 모아 거사를 일으킬 수도 있다. 실패하면 처형이다.)[/color]")
		Social.change("bern", {"respect":6}, "서임했다", "dub")
	else:
		m.text("서임 조건 미달:")
		for s in miss: m.text("  · " + s, UIKit.C_BAD)
	m.option("돌아가기", func(): Talk._main(m, npc))

static func _recruit(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	match Power.recruit(npc.id):
		"in": m.text("\"…언젠가 누군가는 해야 할 일이었지. 함께하겠다.\" [color=#9fe870](동지 %d)[/color]" % Power.conspirator_count())
		"no": m.text("\"못 들은 걸로 하지. 다시는 그런 말 마.\"")
		"reported": m.text("[color=#ff9a80]그는 대답 대신 호루라기를 불었다. 모의가 발각됐다![/color]")
		_: m.text("(지금은 말을 꺼낼 수 없다)")
	m.option("돌아가기", func(): Talk._main(m, npc))

static func _coup(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("광장의 정부군을 쓰러뜨리면 정권은 당신의 것. 시간 안에 못 쓰러뜨리면 양쪽 세력을 비교한다. [color=#ff9a80]실패하면 반역죄로 처형된다(최종 사망).[/color]")
	m.option("거사를 일으킨다", func(): m.close(); Power.launch_coup())
	m.option("아직은 아니다", func(): Talk._main(m, npc))

static func _join(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("\"이 도시는 우리 것이야. 봉기가 시작되면 광장의 정부군을 쓰러뜨려. 지면… 반역자로 수배될 거야.\"")
	m.option("함께하겠다", func(): Power.pledge("rebel"); Talk._main(m, npc))
	m.option("생각해 보겠다", func(): Talk._main(m, npc))

static func _excomm(m: Modal, npc: Node) -> void:
	await m.clear_body(false)
	m.text("파문 청구 — 영향력(신전 평판 + 명성/2 + 사제 숙련도×0.3, 통치자에겐 민심 불만/4)이 상대의 방어를 넘은 만큼 결과가 무거워진다. 차이 0↑ 좌천, %d↑ 파문, %d↑ 사망. 미달이면 기각되고 신전 평판이 깎인다." % [int(Power.cfg().excommunication.excommunicate_margin), int(Power.cfg().excommunication.kill_margin)])
	for t in Power.excomm_targets():
		var k: String = t
		var nm: String = Power.ruler_label() if k == "ruler" else DB.npc(k).name
		m.option("%s — 영향력 %d : 방어 %d" % [nm, Power.influence(k), Power.excomm_defense(k)], func():
			var r := Power.excommunicate(k)
			Bus.say("파문 청구 결과: %s" % {"death":"사망","excommunicated":"파문","demoted":"좌천","failed":"기각"}.get(r, "?"), "news")
			Talk._main(m, npc))
	m.option("돌아가기", func(): Talk._main(m, npc))

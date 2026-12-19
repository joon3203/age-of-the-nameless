extends CanvasLayer
class_name HUD
## In-game overlay: vitals, needs, clock, gold, wanted/fame, quickbar, prompt, toasts, contract tracker.
var root: Control
var hp_bar: Control; var st_bar: Control; var mp_bar: Control
var hp_lbl: Label
var needs_lbl: RichTextLabel
var clock_lbl: Label; var date_lbl: Label; var gold_lbl: Label; var area_lbl: Label
var wanted_box: HBoxContainer; var wanted_lbl: Label
var fame_lbl: Label
var prompt: Label
var toasts: VBoxContainer
var prompt_box: PanelContainer
var tracker: RichTextLabel
var tracker_box: PanelContainer
var guide: GuideArrow
var _tip_shown := ""
var _tip_until := 0
var _hint: Control
var quick: Array = []
var spell_lbl: Label
var modal_layer: Control
var fade: ColorRect
var exam_lbl: Label
var screen_fx: ColorRect
var rain: CPUParticles2D
var _vals: Array = []
var prompt_row: HBoxContainer
var _prompt_shown := ""

var _storm_t := 8.0
var _flash: ColorRect
func _lightning() -> void:
	if _flash == null:
		_flash = ColorRect.new(); _flash.set_anchors_preset(Control.PRESET_FULL_RECT); _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.color = Color(0.85, 0.88, 1.0, 0.0); screen_fx.get_parent().add_child(_flash)
	var tw := _flash.create_tween()
	tw.tween_property(_flash, "color:a", 0.55, 0.04); tw.tween_property(_flash, "color:a", 0.08, 0.08)
	tw.tween_property(_flash, "color:a", 0.4, 0.04); tw.tween_property(_flash, "color:a", 0.0, 0.5)
	get_tree().create_timer(randf_range(0.6, 2.2)).timeout.connect(func(): Sfx.play("thunder", 0.15, -4.0))

## Trailer / screenshot mode: hide the vitals, tracker, hints and quickbar but keep dialogs, menus and fades.
func cinematic(on: bool) -> void:
	for c in root.get_children():
		if c == modal_layer or c == fade: continue
		(c as CanvasItem).modulate.a = 0.0 if on else 1.0

func _ready() -> void:
	G.hud = self
	layer = 10
	scale = Vector2.ONE * G.UI_SCALE
	process_mode = Node.PROCESS_MODE_ALWAYS
	# screen grade under the HUD
	var grade_layer := CanvasLayer.new(); grade_layer.layer = 5; add_sibling.call_deferred(grade_layer)
	screen_fx = ColorRect.new(); screen_fx.set_anchors_preset(Control.PRESET_FULL_RECT); screen_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new(); sm.shader = preload("res://assets/shaders/screen.gdshader"); screen_fx.material = sm; sm.set_shader_parameter("gloom", 0.0); sm.set_shader_parameter("overcast", 0.0); sm.set_shader_parameter("shafts", 0.0)
	grade_layer.add_child(screen_fx)
	rain = CPUParticles2D.new(); rain.position = Vector2(360, -10); rain.amount = 160; rain.lifetime = 0.7
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; rain.emission_rect_extents = Vector2(450, 2)
	rain.direction = Vector2(-0.25, 1); rain.spread = 3; rain.initial_velocity_min = 380; rain.initial_velocity_max = 430; rain.gravity = Vector2.ZERO
	rain.texture = G.tex("fx/rain"); rain.emitting = false
	grade_layer.add_child(rain)

	root = Control.new(); G.fit_ui(root); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.theme()
	add_child(root)
	# vitals
	var vit := UIKit.panel(Vector2(126, 0)); vit.position = Vector2(4, 4); root.add_child(vit)
	vit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := UIKit.vbox(2); vit.add_child(vb)
	hp_lbl = UIKit.label("", 12, UIKit.C_GOLD); vb.add_child(hp_lbl)
	var rows := []
	for k in ["hp", "st", "mp"]:
		var row := UIKit.hbox(3); row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := TextureRect.new(); ic.texture = G.tex("ui/s_" + k); ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; ic.custom_minimum_size = Vector2(9, 9)
		row.add_child(ic)
		var b := UIKit.bar(70, 1, k); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; row.add_child(b)
		var v := UIKit.label("", 10, UIKit.C_DIM, true); v.custom_minimum_size = Vector2(28, 0); v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_theme_constant_override("line_spacing", -2); row.add_child(v)
		vb.add_child(row); rows.append([b, v])
	hp_bar = rows[0][0]; st_bar = rows[1][0]; mp_bar = rows[2][0]
	_vals = [rows[0][1], rows[1][1], rows[2][1]]
	needs_lbl = UIKit.rich("", 110); needs_lbl.add_theme_font_override("normal_font", UIKit.font_small()); needs_lbl.add_theme_font_size_override("normal_font_size", 10)
	needs_lbl.visible = false
	vb.add_child(needs_lbl)
	# clock panel
	var cp := UIKit.panel(Vector2(112, 0)); cp.position = Vector2(364, 4); root.add_child(cp)
	var cv := UIKit.vbox(0); cp.add_child(cv)
	clock_lbl = UIKit.label("", 12, UIKit.C_GOLD); cv.add_child(clock_lbl)
	date_lbl = UIKit.label("", 10, UIKit.C_TEXT, true); cv.add_child(date_lbl)
	var gh := UIKit.hbox(2); cv.add_child(gh)
	var gi := TextureRect.new(); gi.texture = G.tex("ui/ic_gold"); gh.add_child(gi)
	gold_lbl = UIKit.label("", 10, UIKit.C_GOLD, true); gh.add_child(gold_lbl)
	wanted_box = UIKit.hbox(2); cv.add_child(wanted_box)
	var wi := TextureRect.new(); wi.texture = G.tex("ui/ic_wanted"); wanted_box.add_child(wi)
	wanted_lbl = UIKit.label("", 10, UIKit.C_BAD, true); wanted_box.add_child(wanted_lbl)
	fame_lbl = UIKit.label("", 10, UIKit.C_DIM, true); fame_lbl.clip_text = true; fame_lbl.custom_minimum_size = Vector2(100, 0); cv.add_child(fame_lbl)
	area_lbl = UIKit.outlined(UIKit.label("", 12, UIKit.C_TEXT)); area_lbl.position = Vector2(0, 6); area_lbl.size = Vector2(480, 14)
	area_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; area_lbl.modulate.a = 0; root.add_child(area_lbl)
	tracker = UIKit.rich("", 160); tracker.position = Vector2(316, 70); tracker.custom_minimum_size = Vector2(160, 0)
	tracker.add_theme_font_override("normal_font", UIKit.font_small()); tracker.add_theme_font_size_override("normal_font_size", 10)
	tracker.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08)); tracker.add_theme_constant_override("outline_size", 3)
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tracker_box = UIKit.backing(tracker, 0.5); tracker_box.position = Vector2(306, 70); root.add_child(tracker_box)
	guide = GuideArrow.new(); root.add_child(guide)
	# quickbar
	var qb := UIKit.hbox(2)
	var qplate := UIKit.backing(qb, 0.5); qplate.position = Vector2(184, 242); root.add_child(qplate)
	for i in 4:
		var s := Panel.new(); s.custom_minimum_size = Vector2(22, 22); s.add_theme_stylebox_override("panel", UIKit.box("slot", 2))
		var ic := TextureRect.new(); ic.position = Vector2(3, 3); ic.size = Vector2(16, 16); s.add_child(ic)
		var n := UIKit.label(str(i + 1), 10, UIKit.C_DIM, true); n.position = Vector2(2, -2); s.add_child(n)
		var cnt := UIKit.outlined(UIKit.label("", 10, UIKit.C_TEXT, true)); cnt.position = Vector2(12, 10); s.add_child(cnt)
		qb.add_child(s); quick.append({"icon":ic,"count":cnt})
	spell_lbl = UIKit.outlined(UIKit.label("", 10, Color(0.75, 0.7, 1.0), true)); spell_lbl.position = Vector2(290, 252); root.add_child(spell_lbl)
	prompt = UIKit.outlined(UIKit.label("", 12, UIKit.C_TEXT)); prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.visible = false
	prompt_row = UIKit.hbox(3); prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pin := UIKit.hbox(0); pin.add_child(prompt); pin.add_child(prompt_row)
	prompt_box = UIKit.backing(pin, 0.7); prompt_box.add_theme_stylebox_override("panel", _pill_gold())
	prompt_box.position = Vector2(180, 212); root.add_child(prompt_box)
	exam_lbl = UIKit.outlined(UIKit.label("", 12, UIKit.C_GOLD)); exam_lbl.position = Vector2(0, 30); exam_lbl.size = Vector2(480, 14)
	exam_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(exam_lbl)
	toasts = UIKit.vbox(2); toasts.position = Vector2(4, 120); toasts.custom_minimum_size = Vector2(184, 0); root.add_child(toasts)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hint := UIKit.backing(UIKit.key_row([["WASD", "이동"], ["E", "상호작용"], ["클릭", "공격"], ["Space", "회피"], ["I", "가방"], ["H", "말"], ["V", "감각"], ["Tab", "메뉴"], ["M", "지도"]], 10, UIKit.C_DIM), 0.45)
	_hint = hint
	get_tree().create_timer(240.0).timeout.connect(func():
		if is_instance_valid(_hint): _hint.create_tween().tween_property(_hint, "modulate:a", 0.0, 1.5))
	hint.position = Vector2(4, 226); hint.name = "hint"; root.add_child(hint)
	hint.reset_size(); hint.position.x = 240 - hint.get_combined_minimum_size().x / 2.0
	var ht := Timer.new(); ht.wait_time = 40.0; ht.one_shot = true; ht.autostart = true; ht.timeout.connect(hint.queue_free); hint.add_child(ht)
	modal_layer = Control.new(); modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT); modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(modal_layer)
	fade = ColorRect.new(); fade.color = Color(0.03, 0.02, 0.05, 0); fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	Bus.toast.connect(_toast)
	Bus.area_changed.connect(_on_area)
	Bus.player_died.connect(_on_died)

func _process(_d: float) -> void:
	if not G.in_game: return
	UIKit.set_bar(hp_bar, P.hp / max(1.0, P.max_hp()))
	UIKit.set_bar(st_bar, P.stamina / max(1.0, P.max_stamina()))
	UIKit.set_bar(mp_bar, P.mana / max(1.0, P.max_mana()))
	hp_lbl.text = P.pname
	_vals[0].text = "%d/%d" % [P.hp, P.max_hp()]; _vals[1].text = "%d" % P.stamina; _vals[2].text = "%d" % P.mana
	_vals[0].add_theme_color_override("font_color", UIKit.C_BAD if P.hp < P.max_hp() * 0.3 else UIKit.C_DIM)
	var nd := []
	for st in [P.hunger_stage(), P.thirst_stage(), P.sleep_stage()]:
		if not st.is_empty(): nd.append("[color=#ffb070]%s[/color]" % st.name)
	for inj in P.injury_list(): nd.append("[color=#ff7070]%s[/color]" % inj.get("name", ""))
	if Inv.encumbrance_mul() < 1.0: nd.append("[color=#ffb070]과적[/color]")
	var dl := Life.dirt_label()
	if dl != "": nd.append("[color=#a08a6a]%s[/color]" % dl)
	needs_lbl.text = " · ".join(nd)
	needs_lbl.visible = not nd.is_empty()
	clock_lbl.text = "%s %s" % [Clock.time_str(), {"clear":"☀" if not Clock.is_night() else "☾","rain":"비","snow":"눈","fog":"안개"}[Clock.weather]]
	date_lbl.text = "%d일차 · %s" % [Clock.day() + 1, Clock.date_str()]
	gold_lbl.text = "%d G" % Inv.gold
	wanted_box.visible = Crime.is_wanted()
	wanted_lbl.text = "수배 %d · %dG" % [Crime.wanted_level(), Crime.bounty]
	var kind := Social.reputation_kind()
	fame_lbl.text = ("유명인사" if Social.is_celebrity() and kind == "famous" else {"nobody":"무명","known":"알려진 자","famous":"유명인","shady":"수상한 자","notorious":"악명 높은 자"}[kind]) + (" · 명성 %d" % Social.fame if Social.fame > 0 else "") + (" · 악명 %d" % Social.infamy if Social.infamy > 0 else "")
	for i in 4:
		var id: String = Inv.quick[i]
		quick[i].icon.texture = G.icon(DB.item(id).get("icon", id)) if id != "" and Inv.has(id) else null
		quick[i].count.text = str(Inv.count(id)) if id != "" and Inv.count(id) > 1 else ""
	spell_lbl.text = ("Q: " + Magic.spell(Magic.active).name + " (%d)" % Magic.spell(Magic.active).cost) if Magic.active != "" else ""
	# prompt
	prompt.text = ""
	if G.player and P.alive and not G.modal_open():
		var e: Dictionary = G.player.nearest_interactable()
		if not e.is_empty(): prompt.text = "[E] " + e.label
		elif G.world.is_water_near(G.player.global_position, 22): prompt.text = "[F] 물 마시기" + ("  ·  [R] 낚시" if Inv.has("rod") and G.player.area == "outside" else "")
	prompt_box.visible = prompt.text != ""
	if is_instance_valid(_hint): _hint.visible = not G.modal_open()
	if prompt.text != _prompt_shown:
		_prompt_shown = prompt.text
		for c in prompt_row.get_children(): c.free()
		# "[E] 말 걸기  ·  [R] 낚시" -> key caps with labels
		var pairs := []
		for part in prompt.text.split("  ·  ", false):
			var close := part.find("]")
			if part.begins_with("[") and close > 0: pairs.append([part.substr(1, close - 1), part.substr(close + 1).strip_edges()])
			else: pairs.append(["·", part])
		if not pairs.is_empty():
			var kr := UIKit.key_row(pairs, 12)
			for c in kr.get_children(): c.reparent(prompt_row)
			kr.free()
	if prompt_box.visible:
		prompt_box.reset_size(); prompt_box.position = Vector2(240 - prompt_box.size.x / 2.0, 202)
	# tracker: compact by default (just the tracked step); T expands everything or hides it
	var t := ""
	var full := G.tracker_mode == 1
	if G.tracker_mode == 2:
		t = "[color=#8a8078][T] 목표 보기[/color]"
	else:
		if Quests.active.has(Quests.tracked):
			var qid: String = Quests.tracked
			var tp: Variant = Quests.target_pos(qid)
			var dist := "" if tp == null else "  [color=#c8b070]%dm[/color]" % int(G.player.global_position.distance_to(tp) / 16.0)
			var sreg := str(Quests.step(qid).get("region", ""))
			if tp == null and sreg != "" and sreg != Regions.current: dist = "  [color=#c8b070](%s에서)[/color]" % Regions.label(sreg)
			elif tp == null and not Regions.at_home(): dist = "  [color=#c8b070](룬하임에서)[/color]"
			t += "[color=#f0c860]◆ %s[/color]\n[color=#fff4dc]▶ %s[/color]%s\n" % [Quests.q(qid).name, Quests.step_line(qid), dist]
			var stp: Dictionary = Quests.step(qid)
			var tkey: String = qid + str(Quests.active[qid].step)
			if _tip_shown != tkey: _tip_shown = tkey; _tip_until = Time.get_ticks_msec() + 20000
			if stp.has("tip") and (full or Time.get_ticks_msec() < _tip_until): t += "[color=#a89c8a]  %s[/color]\n" % stp.tip
		var more := ""
		for c in Contracts.active:
			var done := Contracts.is_done(c)
			more += "[color=%s]◆ %s %d/%d[/color]\n" % ["#9fe870" if done else "#f0e0b0", c.name, c.have, c.need]
		more += Goals.tracker_text()
		more += Duty.tracker_text()
		more += Politics.tracker_text()
		more += Power.tracker_text()
		more += Court.tracker_text()
		more += Assassin.tracker_text()
		if Research.notes > 0.0: more += "[color=#a0c8ff]연구 자료 %.1f[/color]\n" % Research.notes
		if full:
			if Quests.active.size() > 1: t += "[color=#8a8078](다른 일 %d개 · Tab > 일지)[/color]\n" % (Quests.active.size() - 1)
			t += "\n" + more
			var tip := _advice()
			if tip != "": t += "[color=#9a8f86]· %s[/color]\n" % tip
			t += "[color=#6a6058][T] 접기[/color]"
		else:
			var n_more := more.count("\n")
			if n_more > 0 or t != "": t += "[color=#8a8078][T] %s[/color]" % ("자세히 (+%d)" % n_more if n_more > 0 else "자세히")
	tracker.text = t
	tracker_box.visible = t != ""
	# atmosphere
	var sm: ShaderMaterial = screen_fx.material
	var outside: bool = G.player != null and G.player.area == "outside"
	sm.set_shader_parameter("clouds", 1.0 if outside and Clock.weather != "fog" else 0.0)
	sm.set_shader_parameter("fog", 0.6 if outside and Clock.weather == "fog" else 0.0)
	if G.world and G.world.cam: sm.set_shader_parameter("cam", G.world.cam.get_screen_center_position())
	sm.set_shader_parameter("warmth", 1.0 if not outside else 0.0)
	sm.set_shader_parameter("hour", Clock.hour())
	sm.set_shader_parameter("night", Clock.night_factor() if outside else 0.0)
	sm.set_shader_parameter("overcast", lerp(float(sm.get_shader_parameter("overcast")), 1.0 if outside and Clock.weather in ["rain", "snow", "fog"] else 0.0, 0.03))
	# the dark forest and storms press in; low mist hangs over it at night
	var zid: String = G.world.zone_at(G.player.global_position).get("id", "") if outside and G.world else ""
	var gl := 0.0
	if zid in ["dark_forest", "barrow_moor", "gallows_hill"]: gl = 0.6
	if Clock.weather == "rain": gl += 0.25
	sm.set_shader_parameter("gloom", lerp(float(sm.get_shader_parameter("gloom")), gl, 0.05))
	var woods: bool = outside and zid in ["north_woods", "west_woods", "dark_forest", "south_woods", "elf_camp", "ringholm_isle", "skeggen"]
	sm.set_shader_parameter("shafts", lerp(float(sm.get_shader_parameter("shafts")), 1.0 if woods else (0.25 if outside else 0.0), 0.04))
	var mist := 0.6 if Clock.weather == "fog" else (0.32 if zid in ["dark_forest", "barrow_moor"] and Clock.is_night() else 0.0)
	if outside: sm.set_shader_parameter("fog", mist)
	rain.emitting = outside and Clock.weather in ["rain", "snow"]
	# storms: on rainy evenings and nights, lightning whitens the sky and thunder follows
	if outside and Clock.weather == "rain" and (Clock.hour() >= 18 or Clock.hour() < 6) and not get_tree().paused:
		_storm_t -= get_process_delta_time()
		if _storm_t <= 0.0:
			_storm_t = randf_range(9.0, 26.0)
			_lightning()
	if Clock.weather == "snow":
		rain.texture = G.tex("fx/px"); rain.initial_velocity_min = 30; rain.initial_velocity_max = 50; rain.direction = Vector2(-0.3, 1); rain.spread = 25; rain.lifetime = 5
	else:
		rain.texture = G.tex("fx/rain"); rain.initial_velocity_min = 380; rain.initial_velocity_max = 430; rain.direction = Vector2(-0.25, 1); rain.spread = 3; rain.lifetime = 0.7

func _pill_gold() -> StyleBoxTexture:
	var sb := UIKit.box("pill_gold", 4)
	sb.content_margin_left = 6; sb.content_margin_right = 6; sb.content_margin_top = 3; sb.content_margin_bottom = 3
	return sb

func _toast(text: String, kind: String) -> void:
	var col := {"info":UIKit.C_TEXT,"good":UIKit.C_GOOD,"bad":UIKit.C_BAD,"crime":Color(1, 0.35, 0.35),"news":UIKit.C_INFO}.get(kind, UIKit.C_TEXT)
	var lb := UIKit.label(("📜 " if kind == "news" else "") + text, 10, col, true)
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lb.custom_minimum_size = Vector2(176, 0)
	var l := UIKit.backing(lb, 0.6)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.07, 0.05, 0.11, 0.84); sb.border_color = Color(col.r, col.g, col.b, 0.95) if kind != "info" else Color(0.79, 0.65, 0.35)
	sb.border_width_left = 2; sb.content_margin_left = 6; sb.content_margin_right = 5; sb.content_margin_top = 2; sb.content_margin_bottom = 3
	l.add_theme_stylebox_override("panel", sb)
	toasts.add_child(l)
	l.modulate.a = 0.0; l.create_tween().tween_property(l, "modulate:a", 1.0, 0.18)
	while toasts.get_child_count() > 3: toasts.get_child(0).free()
	var tw := l.create_tween(); tw.tween_interval(3.7 if kind != "news" else 5.7); tw.tween_property(l, "modulate:a", 0.0, 0.6); tw.tween_callback(l.queue_free)

func _on_area(a: String) -> void:
	var name_ := ""
	if a == "outside":
		name_ = DB.bal("zones", {}).get(G.world.zone_at(G.player.global_position).get("id", ""), {}).get("name", "룬하임 근교" if Regions.at_home() else Regions.label())
	else:
		var b: String = G.world.interiors[a].building
		name_ = G.world.buildings[b].name if b != "" else ""
	area_lbl.text = name_
	var tw := area_lbl.create_tween(); tw.tween_property(area_lbl, "modulate:a", 1.0, 0.3); tw.tween_interval(1.8); tw.tween_property(area_lbl, "modulate:a", 0.0, 0.6)
	if G.world.cam: G.world.cam.set_area_rect(G.world.area_rect(a))
	G.world.cam.reset_smoothing()
	Sfx.ambient("amb_indoor" if a != "outside" else ("amb_night" if Clock.is_night() else "amb_day"))

func fade_out_in(cb: Callable, dur := 0.25) -> void:
	var tw := fade.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade, "color:a", 1.0, dur)
	tw.tween_callback(cb)
	tw.tween_property(fade, "color:a", 0.0, dur)

func open_modal(m: Control) -> Control:
	modal_layer.add_child(m)
	return m

func open_request(npc: Node, topic: String) -> void: Talk.request(npc, topic)
func open_arrest(npc: Node) -> void: Talk.arrest(npc)

func _on_died() -> void:
	var tw := create_tween(); tw.tween_interval(2.0)
	tw.tween_callback(func():
		if Succession.is_final(Succession.last_cause): _final_death(Succession.last_cause)
		else: _revive_modal())

func _revive_modal() -> void:
	var m := Modal.new("쓰러졌다...", Vector2(260, 0))
	m.closable = false
	m.text("의식이 멀어진다. 누군가 당신을 신전으로 옮긴다...\n[color=#ff9a80]골드 일부를 잃고, 부상을 입은 채 깨어난다.[/color]")
	m.text("[color=#ff9a80]신전이 붙잡아 줄 수 있는 남은 목숨: %d[/color]" % Succession.falls_left())
	m.option("눈을 뜬다", func():
		m.close()
		fade_out_in(func():
			P.revive()
			Clock.advance(360)
			G.player.state = "move"; G.player.vis.play("idle", true)
			G.player.global_position = G.world.anchors.get("temple_rest", G.world.anchors.plaza)
			G.world.resync_npcs()))
	open_modal(m)

func _final_death(cause: String) -> void:
	var m := Modal.new("생이 다했다", Vector2(300, 0))
	m.closable = false
	m.text("%s은(는) %s. (%d세)" % [P.pname, "노환으로 숨을 거두었다" if cause == "노환" else cause, int(Succession.age())])
	var hs := Succession.heirs()
	if hs.is_empty():
		m.text("[color=#ff9a80]뒤를 이을 성인 자녀가 없다. 가문의 이야기는 여기서 끝난다.[/color]")
		m.option("연대기를 본다", func():
			Succession.end_line(cause)
			await m.clear_body(false)
			m.text(Succession.dynasty_text())
			var h := P.history.duplicate(); h.reverse()
			for e in h.slice(0, 8): m.text("[color=#8a8078]%s[/color] %s" % [e.date, e.text])
			m.option("타이틀로", func(): m.close(); G.main.to_title()))
		open_modal(m); return
	m.text("누가 집안을 이을까? [color=#8a8078](집·땅·보관함·소지품은 이어지고, 재산의 %d%%는 상속세. 평판·관계는 절반, 기술과 범죄 기록은 남지 않는다)[/color]" % int(float(Succession.cfg().inheritance_tax) * 100))
	for k in hs:
		var kk: Dictionary = k
		m.option("%s (%s, %d세, 유대 %d)" % [kk.name, Children.career_label(kk.career) if kk.career != "" else "무직", Children.age(kk), int(kk.bond)], func():
			m.close()
			fade_out_in(func():
				Succession.succeed(kk.id, cause)
				G.player.state = "move"; G.player.vis.play("idle", true)
				Bus.say("%d대 %s의 이야기가 시작된다." % [Succession.generation, P.pname], "good")
				SaveGame.save("autosave"), 0.8))
	open_modal(m)

## Soft guidance only: suggests, never forces. Picks the most pressing need.
func _advice() -> String:
	if Crime.is_wanted(): return "수배 중: 시청에서 현상금 정산 또는 숨기"
	# survival warnings only once they actually bite; otherwise the player's own goals lead
	if not Goals.pinned.is_empty() and P.thirst_stage().is_empty() and P.hunger_stage().is_empty(): return ""
	if P.thirst_stage().size() > 0: return "목마르다: 우물·강에서 F"
	if P.hunger_stage().size() > 0: return "배고프다: 음식 먹기 / 여관"
	if not P.sleep_stage().is_empty(): return "피곤하다: 여관 방(8G) 또는 노숙"
	if not P.injuries.is_empty(): return "부상: 신전 치료 또는 붕대"
	if Economy.tax_due > 0: return "세금 %dG 미납: 시청" % Economy.tax_due
	if Duty.has_job("heist") and Duty.job.got: return "꾸러미를 뒷골목 미라에게 (경비병 주의)"
	if Prof.slots == ["", ""] and Clock.day() >= 1: return "길을 정하자: 길드·대학·마법학교"
	if Contracts.active.is_empty() and Inv.gold < 30: return "돈벌이: 길드 게시판 의뢰"
	return ""

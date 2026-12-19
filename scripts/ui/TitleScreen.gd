extends Control
class_name TitleScreen
## Title + character creation (race, name, look).
var race := "human"
var hair := "short"
var hair_color := "brown"
var skin := 0
var sex := "f"
var eye_color := "brown"
var face: Portrait
var preview: CharVisual
var name_edit: LineEdit
var desc: RichTextLabel
var panel_box: VBoxContainer

var play_mode := "story"
func _ready() -> void:
	G.fit_ui(self)
	theme = UIKit.theme()
	var bg := TextureRect.new(); bg.texture = G.tex("ui/title_bg"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	Sfx.music("music_title")
	_title()

func _clear() -> void:
	for c in get_children():
		if c is TextureRect and c.texture == G.tex("ui/title_bg"): continue
		c.queue_free()

func _title() -> void:
	_clear()
	var t := UIKit.outlined(UIKit.label("무명인의 시대", 14, UIKit.C_GOLD))
	t.add_theme_font_override("font", UIKit.font_bold()); t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color(1.0, 0.93, 0.76))
	t.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.2))
	t.position = Vector2(0, 46); t.size = Vector2(480, 30); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", 6)
	add_child(t)
	var s := UIKit.outlined(UIKit.label("AGE OF THE NAMELESS", 10, UIKit.C_TEXT, true))
	s.position = Vector2(0, 80); s.size = Vector2(480, 12); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(s)
	var v := UIKit.vbox(4); v.position = Vector2(190, 118); v.custom_minimum_size = Vector2(100, 0); add_child(v)
	v.add_child(UIKit.button("새로운 삶", _create))
	var cont := UIKit.button("이어하기", func(): G.main.load_game("slot1" if SaveGame.has_save("slot1") else "autosave"), not (SaveGame.has_save("slot1") or SaveGame.has_save("autosave")))
	v.add_child(cont)
	v.add_child(UIKit.button("종료", func(): get_tree().quit()))
	for b in v.get_children(): b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	(v.get_child(0) as Button).grab_focus()
	var ver := UIKit.label("v%s · Godot %s" % [ProjectSettings.get_setting("application/config/version", "?"), Engine.get_version_info().string], 10, UIKit.C_DIM, true)
	ver.position = Vector2(4, 256); add_child(ver)

func _create() -> void:
	_clear()
	var p := UIKit.panel(Vector2(310, 0)); p.position = Vector2(158, 6); add_child(p)
	panel_box = UIKit.vbox(2); p.add_child(panel_box)
	var stage := UIKit.panel(Vector2(120, 220)); stage.position = Vector2(24, 24); add_child(stage)
	var holder := Control.new(); holder.custom_minimum_size = Vector2(100, 200); stage.add_child(holder)
	var glow := ColorRect.new(); glow.color = Color(0.5, 0.18, 0.12, 0.16); glow.position = Vector2(16, 100); glow.size = Vector2(72, 96); holder.add_child(glow)
	face = Portrait.new(); face.position = Vector2(16, 2); holder.add_child(face)
	preview = CharVisual.new(); preview.position = Vector2(52, 192); preview.scale = Vector2(2, 2); holder.add_child(preview)
	_render_form()

func _render_form() -> void:
	for c in panel_box.get_children(): c.queue_free()
	panel_box.add_child(UIKit.label("새로운 삶", 12, UIKit.C_GOLD))
	var rr := UIKit.hbox(3); panel_box.add_child(rr)
	for r in ["human", "elf", "dwarf"]:
		var rid: String = r
		var b := UIKit.button(DB.d.races[r].name, func(): race = rid; _render_form())
		if race == r: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
		rr.add_child(b)
	var rd: Dictionary = DB.d.races[race]
	var st := ""
	for k in ["str","dex","con","int","wil","cha"]: st += "%s %d  " % [P.stat_label(k), rd.stats[k]]
	var rt := UIKit.rich("%s\n[color=#a89888]%s[/color]\n[color=#8a8078]시작: %s[/color]" % [rd.desc, st, {"town":"룬하임 광장","elf_camp":"서북쪽 숲의 엘프 야영지","gate":"룬하임 서쪽 길","random":"무작위 (광장·빈민가·부두·서문 밖 길)"}[rd.start]], 290); rt.add_theme_font_override("normal_font", UIKit.font_small()); rt.add_theme_font_size_override("normal_font_size", 10); panel_box.add_child(rt)
	var hr := UIKit.hbox(3); panel_box.add_child(hr)
	hr.add_child(UIKit.label("머리", 12, UIKit.C_DIM))
	var styles: Array = DB.d.style.hair_styles.filter(func(e): return e[0] != "none")
	var si := 0
	for i in styles.size():
		if styles[i][0] == hair: si = i
	hair = styles[si][0]
	hr.add_child(UIKit.button("◀", func(): hair = styles[(si - 1 + styles.size()) % styles.size()][0]; _render_form()))
	var hl := UIKit.label(styles[si][1], 12, UIKit.C_TEXT); hl.custom_minimum_size = Vector2(110, 0); hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hr.add_child(hl)
	hr.add_child(UIKit.button("▶", func(): hair = styles[(si + 1) % styles.size()][0]; _render_form()))
	var cr := UIKit.hbox(3); panel_box.add_child(cr)
	cr.add_child(UIKit.label("색", 12, UIKit.C_DIM))
	for c in ["brown", "black", "blond", "red", "gray", "silver", "white", "purple"]:
		var cc: String = c
		var b := UIKit.button({"brown":"갈","black":"흑","blond":"금","red":"적","gray":"회","silver":"청","white":"백","purple":"자"}[c], func(): hair_color = cc; _render_form())
		if hair_color == c: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
		cr.add_child(b)
	if race == "human":
		var sk := UIKit.hbox(3); panel_box.add_child(sk)
		sk.add_child(UIKit.label("피부", 12, UIKit.C_DIM))
		for i in 2:
			var ii: int = i
			var b := UIKit.button(["밝은", "짙은"][i], func(): skin = ii; _render_form())
			if skin == i: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
			sk.add_child(b)
	var sx := UIKit.hbox(3); panel_box.add_child(sx)
	sx.add_child(UIKit.label("성별", 12, UIKit.C_DIM))
	for s in ["f", "m"]:
		var ss: String = s
		var b := UIKit.button({"f":"여", "m":"남"}[s], func(): sex = ss; _render_form())
		if sex == s: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
		sx.add_child(b)
	sx.add_child(UIKit.label(" 눈", 12, UIKit.C_DIM))
	for c in ["brown", "blue", "green", "amber", "violet", "gray"]:
		var ec: String = c
		var b := UIKit.button({"brown":"갈","blue":"청","green":"녹","amber":"금","violet":"자","gray":"회"}[c], func(): eye_color = ec; _render_form())
		if eye_color == c: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
		sx.add_child(b)
	var nr := UIKit.hbox(3); panel_box.add_child(nr)
	nr.add_child(UIKit.label("이름", 12, UIKit.C_DIM))
	var old := name_edit.text if name_edit and is_instance_valid(name_edit) else "무명인"
	name_edit = LineEdit.new(); name_edit.text = old; name_edit.custom_minimum_size = Vector2(150, 0); name_edit.max_length = 10
	nr.add_child(name_edit)
	var mr := UIKit.hbox(3); panel_box.add_child(mr)
	mr.add_child(UIKit.label("방식", 12, UIKit.C_DIM))
	for md in [["story", "이야기 모드"], ["free", "자유 모드"]]:
		var mid: String = md[0]
		var mb := UIKit.button(md[1], func(): play_mode = mid; _render_form())
		if play_mode == mid: mb.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
		mr.add_child(mb)
	panel_box.add_child(UIKit.rich("[color=#8a8480]%s[/color]" % ("주 이야기가 장마다 찾아와 길을 알려 준다." if play_mode == "story" else "아무것도 강요하지 않는다. 주 이야기는 기다린다.") + " [color=#6a6460](시스템 메뉴에서 언제든 바꿀 수 있다)[/color]", 290))
	var go := UIKit.button("이 삶을 시작한다", func():
		var nm := name_edit.text.strip_edges()
		if nm == "": nm = "무명인"
		G.main.new_game(race, nm, {"hair":hair,"hair_color":hair_color,"skin":skin,"sex":sex,"eye_color":eye_color})
		if play_mode == "free": WS.set_fact("free_mode"))
	go.alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_box.add_child(go)
	var back := UIKit.button("뒤로", _title); panel_box.add_child(back)
	var body := race if not (race == "human" and skin == 1) else "human2"
	preview.setup({"body":body,"outfit":"rags","hair":hair,"hair_color":hair_color})
	face.show_look({"body":body,"outfit":"rags","hair":hair,"hair_color":hair_color,"sex":sex,"eye_color":eye_color}, "", "smile")
	preview.play("walk")

extends RefCounted
class_name UIKit
## Pixel UI toolkit: fonts, 9-slice theme and tiny widget builders so screens stay short.
static var _font: FontFile
static var _small: FontFile
static var _bold: FontFile
static var _theme: Theme
const C_TEXT := Color(0.87, 0.84, 0.77)      # bone
const C_DIM := Color(0.54, 0.52, 0.50)
const C_GOLD := Color(0.84, 0.70, 0.40)      # tarnished
const C_GOOD := Color(0.62, 0.80, 0.52)
const C_BAD := Color(0.86, 0.34, 0.30)
const C_INFO := Color(0.58, 0.72, 0.84)

static func _load_font(p: String) -> FontFile:
	var f: FontFile = load(p)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return f

static func font() -> FontFile:
	if _font == null: _font = _load_font("res://assets/fonts/Galmuri11.ttf")
	return _font
static func font_small() -> FontFile:
	if _small == null: _small = _load_font("res://assets/fonts/Galmuri9.ttf")
	return _small
static func font_bold() -> FontFile:
	if _bold == null: _bold = _load_font("res://assets/fonts/Galmuri11-Bold.ttf")
	return _bold

static func box(name_: String, margin := 6) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = G.tex("ui/" + name_)
	var tm := 9 if name_ in ["panel", "dialog", "panel_light"] else (4 if name_ in ["pill", "pill_gold", "bubble", "key"] else 5)
	s.texture_margin_left = tm; s.texture_margin_right = tm; s.texture_margin_top = tm; s.texture_margin_bottom = tm
	if tm == 9:
		margin = max(margin, 8)
		# a soft shadow lifts windows off the world
		s.expand_margin_left = 0; s.expand_margin_right = 0
	s.content_margin_left = margin; s.content_margin_right = margin; s.content_margin_top = margin - 1; s.content_margin_bottom = margin - 1
	if name_ == "key":
		s.texture_margin_bottom = 5
		s.content_margin_left = 3; s.content_margin_right = 3; s.content_margin_top = 0; s.content_margin_bottom = 3
	return s

static func theme() -> Theme:
	if _theme: return _theme
	var t := Theme.new()
	t.default_font = font(); t.default_font_size = 12
	t.set_stylebox("panel", "Panel", box("panel"))
	t.set_stylebox("panel", "PanelContainer", box("panel"))
	var bn := box("button", 4); bn.content_margin_left = 7; bn.content_margin_right = 7
	var bh := box("button_hi", 4); bh.content_margin_left = 7; bh.content_margin_right = 7
	var bp := box("button_press", 4); bp.content_margin_left = 7; bp.content_margin_right = 7
	t.set_stylebox("normal", "Button", bn)
	t.set_stylebox("disabled", "Button", bp)
	t.set_stylebox("hover", "Button", bh)
	t.set_stylebox("pressed", "Button", bp)
	t.set_stylebox("focus", "Button", bh)
	t.set_color("font_pressed_color", "Button", C_GOLD)
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", C_GOLD)
	t.set_color("font_focus_color", "Button", C_GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.40, 0.39, 0.40))
	t.set_color("font_color", "Label", C_TEXT)
	t.set_color("default_color", "RichTextLabel", C_TEXT)
	t.set_font("normal_font", "RichTextLabel", font())
	t.set_font("bold_font", "RichTextLabel", font_bold())
	t.set_font_size("normal_font_size", "RichTextLabel", 12)
	t.set_font_size("bold_font_size", "RichTextLabel", 12)
	t.set_stylebox("normal", "LineEdit", box("slot", 4))
	t.set_stylebox("focus", "LineEdit", box("slot_hi", 4))
	t.set_color("font_color", "LineEdit", C_TEXT)
	t.set_stylebox("panel", "TabContainer", box("panel"))
	for cls in ["TabBar", "TabContainer"]:
		var ton := box("tab_on", 3); ton.content_margin_left = 8; ton.content_margin_right = 8
		var tof := box("tab", 3); tof.content_margin_left = 8; tof.content_margin_right = 8
		t.set_stylebox("tab_selected", cls, ton)
		t.set_stylebox("tab_unselected", cls, tof)
		t.set_stylebox("tab_hovered", cls, ton)
		t.set_stylebox("tab_focus", cls, StyleBoxEmpty.new())
		t.set_color("font_selected_color", cls, C_GOLD)
		t.set_color("font_hovered_color", cls, C_TEXT)
		t.set_color("font_unselected_color", cls, C_DIM)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.05, 0.05, 0.06); sb.content_margin_left = 1; sb.content_margin_right = 2
	t.set_stylebox("scroll", "VScrollBar", sb)
	var gr := StyleBoxFlat.new(); gr.bg_color = Color(0.46, 0.39, 0.26)
	t.set_stylebox("grabber", "VScrollBar", gr); t.set_stylebox("grabber_highlight", "VScrollBar", gr); t.set_stylebox("grabber_pressed", "VScrollBar", gr)
	var tt := box("panel", 4)
	t.set_stylebox("panel", "TooltipPanel", tt)
	t.set_color("font_color", "TooltipLabel", C_TEXT)
	t.set_font("font", "TooltipLabel", font_small()); t.set_font_size("font_size", "TooltipLabel", 10)
	_theme = t
	return t

static func label(text: String, size := 12, color := C_TEXT, small := false) -> Label:
	var l := Label.new(); l.text = text
	if small: l.add_theme_font_override("font", font_small())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func outlined(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08))
	l.add_theme_constant_override("outline_size", 3)
	return l

static func rich(text: String, min_w := 200) -> RichTextLabel:
	var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true
	r.text = text; r.custom_minimum_size = Vector2(min_w, 0); r.scroll_active = false
	return r

static func button(text: String, cb: Callable, disabled := false) -> Button:
	var b := Button.new(); b.text = text; b.disabled = disabled
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func():
		Sfx.play("click", 0.05, -6)
		cb.call())
	return b

static func vbox(sep := 3) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func hbox(sep := 4) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep); return h

static func icon(id: String, sz := 16) -> TextureRect:
	var t := TextureRect.new(); t.texture = G.icon(id)
	t.custom_minimum_size = Vector2(sz, sz); t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return t

## Soft dark backing for text drawn over the world (toasts, tracker, prompts).
static func backing(c: Control, alpha := 0.62) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box("pill", 4)
	sb.content_margin_left = 5; sb.content_margin_right = 5; sb.content_margin_top = 2; sb.content_margin_bottom = 3
	sb.modulate_color = Color(1, 1, 1, clamp(alpha + 0.3, 0.0, 1.0))
	p.add_theme_stylebox_override("panel", sb); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	return p

## A raised key cap ("E", "Tab") for control hints.
static func keycap(key: String) -> PanelContainer:
	var p := PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box("key", 3))
	var l := label(key, 10, Color(0.07, 0.06, 0.07), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size = Vector2(6, 0)
	p.add_child(l); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p

## A row of key caps with what they do: [["E", "말 걸기"], ["Tab", "메뉴"]].
static func key_row(pairs: Array, size := 10, color := C_TEXT) -> HBoxContainer:
	var h := hbox(3); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in pairs.size():
		h.add_child(keycap(str(pairs[i][0])))
		var l := outlined(label(str(pairs[i][1]), size, color, size <= 10)); h.add_child(l)
		if i < pairs.size() - 1:
			var gap := Control.new(); gap.custom_minimum_size = Vector2(3, 0); h.add_child(gap)
	return h

static func panel(min_size := Vector2.ZERO, style := "panel") -> PanelContainer:
	var p := PanelContainer.new(); p.custom_minimum_size = min_size
	p.add_theme_stylebox_override("panel", box(style, 7))
	return p

static func scroll(min_size: Vector2) -> ScrollContainer:
	var s := ScrollContainer.new(); s.custom_minimum_size = min_size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return s

static func bar(w: int, frac: float, kind: String) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(w, 8)
	var bg := NinePatchRect.new(); bg.texture = G.tex("ui/bar_bg"); bg.size = Vector2(w, 8)
	bg.patch_margin_left = 1; bg.patch_margin_right = 1; bg.patch_margin_top = 1; bg.patch_margin_bottom = 1
	c.add_child(bg)
	var f := TextureRect.new(); f.texture = G.tex("ui/bar_" + kind); f.stretch_mode = TextureRect.STRETCH_SCALE
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.position = Vector2(1, 1); f.size = Vector2(max(0, (w - 2) * clamp(frac, 0, 1)), 6)
	f.name = "fill"
	c.add_child(f)
	return c

static func set_bar(c: Control, frac: float) -> void:
	var f: TextureRect = c.get_node("fill")
	f.size.x = max(0, (c.custom_minimum_size.x - 2) * clamp(frac, 0, 1))

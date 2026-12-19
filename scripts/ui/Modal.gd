extends Control
class_name Modal
## Base for pop-up windows: pauses the world, centres a panel, Esc closes, digit keys pick buttons.
signal closed
var panel: PanelContainer
var body: VBoxContainer
var title_lbl: Label
var _buttons: Array = []
var closable := true
var close_on_i := false        # the satchel closes with the key that opens it

func _init(title := "", min_size := Vector2(300, 0)) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UIKit.theme()
	var dim := ColorRect.new(); dim.color = Color(0.01, 0.01, 0.02, 0.72); dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	panel = UIKit.panel(min_size)
	cc.add_child(panel)
	body = UIKit.vbox(4)
	panel.add_child(body)
	if title != "":
		title_lbl = UIKit.label(title, 12, UIKit.C_GOLD)
		title_lbl.add_theme_font_override("font", UIKit.font_bold())
		body.add_child(title_lbl)
		# a gilt rule that fades out at both ends
		var sep := TextureRect.new(); var gt := GradientTexture1D.new(); var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 0.88, 1.0])
		gr.colors = PackedColorArray([Color(0.8, 0.65, 0.35, 0.0), Color(0.8, 0.65, 0.35, 0.8), Color(1.0, 0.9, 0.6, 1.0), Color(0.8, 0.65, 0.35, 0.8), Color(0.8, 0.65, 0.35, 0.0)])
		gt.gradient = gr; gt.width = 64; sep.texture = gt
		sep.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sep.stretch_mode = TextureRect.STRETCH_SCALE; sep.custom_minimum_size = Vector2(0, 1)
		body.add_child(sep)

func _ready() -> void:
	G.refresh_pause()
	Sfx.play("open", 0.05, -8)
	modulate.a = 0.0
	var tw := create_tween(); tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 1.0, 0.12)
	await get_tree().process_frame
	_focus_first()

func _focus_first() -> void:
	for b in _all_buttons(self):
		if not b.disabled and b.is_visible_in_tree():
			b.grab_focus(); return

func _all_buttons(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is Button: out.append(c)
		out.append_array(_all_buttons(c))
	return out

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if (e.physical_keycode == KEY_ESCAPE or e.physical_keycode == KEY_TAB or (e.physical_keycode == KEY_I and close_on_i)) and closable:
			get_viewport().set_input_as_handled(); close()
		elif e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
			var bs := _all_buttons(body).filter(func(b): return b.is_visible_in_tree())
			var i: int = e.physical_keycode - KEY_1
			if i < bs.size() and not bs[i].disabled:
				get_viewport().set_input_as_handled()
				bs[i].emit_signal("pressed")

func close() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	G.refresh_pause()
	closed.emit()

func _exit_tree() -> void:
	# freed some other way (scene cleared, parent freed): never leave the game paused behind
	G.refresh_pause.call_deferred()

## A framed bust of the speaker, drawn from their real character layers (idle breathing included).
var portrait: Portrait
func set_portrait(look: Dictionary, id := "", mood := "", full_body := false) -> void:
	if look.is_empty(): return
	if portrait and is_instance_valid(portrait):
		portrait.show_look(look, id, mood if mood != "" else Portrait.mood_for(id)); return
	if body.get_parent() != panel: return
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8)
	panel.remove_child(body)
	panel.add_child(row)
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.10, 0.08, 0.15); sb.border_color = Color(0.79, 0.65, 0.35)
	sb.set_border_width_all(1); sb.set_corner_radius_all(1)
	sb.set_content_margin_all(1)
	frame.add_theme_stylebox_override("panel", sb)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if Portrait.supported(look) and not full_body:
		portrait = Portrait.new(); frame.add_child(portrait)
		portrait.show_look(look, id, mood if mood != "" else Portrait.mood_for(id))
		row.add_child(frame); row.add_child(body)
		return
	var clip := Control.new(); clip.custom_minimum_size = Vector2(58, 68); clip.clip_contents = true
	frame.add_child(clip)
	var glow := ColorRect.new(); glow.color = Color(0.55, 0.38, 0.2, 0.4); glow.position = Vector2(0, 40); glow.size = Vector2(58, 28)
	clip.add_child(glow)
	var cv := CharVisual.new(); clip.add_child(cv)
	cv.setup(look); cv.dir = 0; cv.play("idle")
	cv.shadow.visible = false
	var drop := {"dwarf": 21.0, "goblin": 28.0, "elf": -6.0}.get(str(look.get("body", "human")), 0.0)
	cv.scale = Vector2(3, 3); cv.position = Vector2(29, 124 + drop)
	row.add_child(frame)
	row.add_child(body)

func add(c: Control) -> Control:
	body.add_child(c); return c

func text(t: String, color := UIKit.C_TEXT) -> RichTextLabel:
	var r := UIKit.rich(t, int(panel.custom_minimum_size.x) - 16)
	if color != UIKit.C_TEXT: r.add_theme_color_override("default_color", color)
	body.add_child(r)
	return r

func option(t: String, cb: Callable, disabled := false) -> Button:
	var idx := _all_buttons(body).size() + 1
	var b := UIKit.button("%d. %s" % [idx, t] if idx <= 9 else t, cb, disabled)
	body.add_child(b)
	return b

func clear_body(keep_title := true) -> void:
	var skip := 2 if keep_title and title_lbl else 0
	var i := 0
	for c in body.get_children():
		if i >= skip: c.queue_free()
		i += 1
	await get_tree().process_frame
	_focus_first()

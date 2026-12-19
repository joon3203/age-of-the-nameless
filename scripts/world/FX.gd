extends RefCounted
class_name FX
## Fire-and-forget visual effects. All spawn into the world's entity layer.

static func _layer() -> Node:
	return G.world.fx_layer if G.world else null

static func slash(pos: Vector2, angle: float, big := false) -> void:
	var l := _layer(); if l == null: return
	var s := Sprite2D.new()
	s.texture = G.tex("fx/slash"); s.hframes = 5; s.frame = 0
	s.position = pos; s.rotation = angle
	s.scale = Vector2.ONE * (1.25 if big else 1.0)
	s.z_index = 5
	l.add_child(s)
	var tw := s.create_tween()
	tw.tween_method(func(f): s.frame = int(f), 0.0, 4.99, 0.16)
	tw.tween_callback(s.queue_free)

static func burst(pos: Vector2, element := "magic", scale := 1.0) -> void:
	var l := _layer(); if l == null: return
	var s := Sprite2D.new()
	s.texture = G.tex("fx/burst_" + element); s.hframes = 5
	s.position = pos; s.scale = Vector2.ONE * scale; s.z_index = 6
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; s.material = m
	l.add_child(s)
	var tw := s.create_tween()
	tw.tween_method(func(f): s.frame = int(f), 0.0, 4.99, 0.3)
	tw.tween_callback(s.queue_free)

static func particles(pos: Vector2, color: Color, n := 8, spd := 60.0, life := 0.5) -> void:
	var l := _layer(); if l == null: return
	var p := CPUParticles2D.new()
	p.position = pos; p.emitting = true; p.one_shot = true; p.amount = n; p.lifetime = life
	p.explosiveness = 1.0; p.spread = 180; p.initial_velocity_min = spd * 0.4; p.initial_velocity_max = spd
	p.gravity = Vector2(0, 120); p.scale_amount_min = 1; p.scale_amount_max = 2
	p.color = color; p.z_index = 6
	p.texture = G.tex("fx/px")
	l.add_child(p)
	p.finished.connect(p.queue_free)

static func number(pos: Vector2, text: String, color := Color(1, 0.9, 0.6)) -> void:
	var l := _layer(); if l == null: return
	var lb := Label.new()
	lb.text = text; lb.z_index = 20
	lb.add_theme_font_override("font", UIKit.font_small())
	lb.add_theme_font_size_override("font_size", 10)
	lb.add_theme_color_override("font_color", color)
	lb.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.1))
	lb.add_theme_constant_override("outline_size", 3)
	lb.position = pos + Vector2(-8, -30)
	l.add_child(lb)
	var tw := lb.create_tween()
	tw.tween_property(lb, "position:y", lb.position.y - 14, 0.6).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lb, "modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.tween_callback(lb.queue_free)

static func shake(amount := 3.0, dur := 0.15) -> void:
	if G.world and G.world.cam: G.world.cam.shake(amount, dur)

## Blood on the ground that stays a while: the wilds remember a fight.
static var _decals: Array = []
static func blood(pos: Vector2, big := false, green := false) -> void:
	if G.world == null: return
	var s := Sprite2D.new()
	s.texture = G.tex("fx/blood"); s.hframes = 4; s.frame = randi() % 4
	s.position = pos + Vector2(randf_range(-4, 4), randf_range(-2, 3))
	s.rotation = randf_range(-0.5, 0.5); s.scale = Vector2.ONE * (1.6 if big else 1.0) * randf_range(0.8, 1.15)
	s.flip_h = randf() < 0.5
	if green: s.modulate = Color(0.45, 1.6, 0.6)
	G.world.flat.add_child(s)
	_decals.append(s)
	while _decals.size() > 70:
		var o: Node = _decals.pop_front()
		if is_instance_valid(o): o.queue_free()
	var tw := s.create_tween(); tw.tween_interval(80.0); tw.tween_property(s, "modulate:a", 0.0, 20.0); tw.tween_callback(s.queue_free)

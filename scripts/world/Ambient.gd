extends Node2D
class_name Ambient
## Ambient life so the world never feels frozen: chimney smoke, passing birds, daytime butterflies,
## night-time fireflies. Purely visual; nothing here affects gameplay.
var _bird_tex: Array = []
var _bird_t := 6.0
var _flocks: Array = []
var _butterflies: CPUParticles2D
var _fireflies: CPUParticles2D
var _motes: CPUParticles2D      # pollen and dust drifting in daylight
var _leaves: CPUParticles2D     # autumn leaves on the wind

func _ready() -> void:
	z_index = 40
	_bird_tex = [_make_bird(0), _make_bird(1)]
	_butterflies = _swarm(Color(1, 0.9, 0.95), 14, 2.0, 18.0)
	_butterflies.color_ramp = _ramp([Color(1, 0.85, 0.95, 0), Color(1, 0.8, 0.9, 1), Color(0.95, 0.95, 0.6, 1), Color(1, 1, 1, 0)])
	_fireflies = _swarm(Color(0.85, 1, 0.5), 26, 1.5, 10.0)
	_fireflies.color_ramp = _ramp([Color(0.8, 1, 0.4, 0), Color(0.9, 1, 0.5, 1), Color(0.8, 1, 0.4, 0)])

	_fireflies.amount = 34; _fireflies.lifetime = 7.0
	var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fireflies.material = add
	_motes = _swarm(Color(1, 0.96, 0.8), 46, 1.0, 7.0)
	_motes.lifetime = 9.0; _motes.gravity = Vector2(3, -1.5); _motes.material = add
	_motes.color_ramp = _ramp([Color(1, 0.95, 0.75, 0), Color(1, 0.95, 0.75, 0.55), Color(1, 0.98, 0.85, 0.35), Color(1, 1, 1, 0)])
	_leaves = _swarm(Color(0.95, 0.6, 0.25), 22, 1.0, 26.0)
	_leaves.texture = G.tex("fx/leaf"); _leaves.lifetime = 8.0
	_leaves.direction = Vector2(1, 0.45); _leaves.spread = 25; _leaves.gravity = Vector2(6, 9)
	_leaves.angular_velocity_min = -160; _leaves.angular_velocity_max = 160
	_leaves.color_ramp = _ramp([Color(1, 0.75, 0.3, 0), Color(0.95, 0.6, 0.22, 1), Color(0.8, 0.35, 0.18, 1), Color(0.7, 0.3, 0.15, 0)])

## One smoke plume per chimney, added by World once buildings exist.
func add_smoke(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos; p.amount = 10; p.lifetime = 3.2; p.preprocess = 3.0
	p.direction = Vector2(0.3, -1); p.spread = 12; p.initial_velocity_min = 6; p.initial_velocity_max = 10
	p.gravity = Vector2(4, -2); p.scale_amount_min = 2.0; p.scale_amount_max = 4.0
	p.scale_amount_curve = _curve(0.6, 1.6)
	p.color_ramp = _ramp([Color(0.8, 0.78, 0.8, 0.0), Color(0.78, 0.76, 0.8, 0.55), Color(0.7, 0.7, 0.76, 0.0)])
	p.z_index = 30
	add_child(p)
	smokes.append(p)

var smokes: Array = []      # chimney plumes; World.cull_far() lets only those near the camera emit

func _swarm(col: Color, n: int, sz: float, vel: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = n; p.lifetime = 5.0; p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(360, 200); p.direction = Vector2(1, 0); p.spread = 180
	p.initial_velocity_min = vel * 0.4; p.initial_velocity_max = vel; p.gravity = Vector2.ZERO
	p.scale_amount_min = sz; p.scale_amount_max = sz; p.color = col
	p.local_coords = false; p.emitting = false
	add_child(p)
	return p

func _make_bird(frame: int) -> ImageTexture:
	var img := Image.create(7, 4, false, Image.FORMAT_RGBA8)
	var c := Color(0.12, 0.1, 0.16)
	var pts := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(2, 1), Vector2i(3, 2), Vector2i(4, 1), Vector2i(5, 0), Vector2i(6, 1)] if frame == 0 \
		else [Vector2i(0, 3), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 3)]
	for q in pts: img.set_pixelv(q, c)
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or G.player == null: return
	var center := cam.get_screen_center_position()
	var outside: bool = G.player.area == "outside"
	var night := Clock.is_night()
	var raining := Clock.weather in ["rain", "snow"]
	_butterflies.global_position = center; _fireflies.global_position = center
	_butterflies.emitting = outside and not night and not raining and Clock.season() < 3
	_fireflies.emitting = outside and night and not raining and Clock.season() < 3
	_motes.global_position = center; _leaves.global_position = center + Vector2(-120, -60)
	_motes.emitting = outside and not night and not raining
	_leaves.emitting = outside and Clock.season() == 2 and not raining
	# birds
	_bird_t -= delta
	if _bird_t <= 0.0 and outside and not night:
		_bird_t = randf_range(14.0, 30.0)
		_spawn_flock(center)
	for f in _flocks.duplicate():
		f.t += delta
		var root: Node2D = f.node
		root.position += f.vel * delta
		for i in root.get_child_count():
			var s: Sprite2D = root.get_child(i)
			s.texture = _bird_tex[int(f.t * 6.0 + i) % 2]
		if f.t > 14.0:
			root.queue_free(); _flocks.erase(f)

func _spawn_flock(center: Vector2) -> void:
	var dir := 1.0 if randf() < 0.5 else -1.0
	var root := Node2D.new()
	root.position = center + Vector2(-420 * dir, randf_range(-170, -40))
	add_child(root)
	var n := randi_range(3, 7)
	for i in n:
		var s := Sprite2D.new()
		s.position = Vector2(-i * 9 * dir, (i % 2) * 6 + i * 2)
		s.flip_h = dir < 0
		root.add_child(s)
	_flocks.append({"node":root,"vel":Vector2(randf_range(55, 75) * dir, randf_range(-6, 4)),"t":0.0})

func _ramp(cols: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(range(cols.size()).map(func(i): return float(i) / (cols.size() - 1)))
	g.colors = PackedColorArray(cols)
	return g

func _curve(a: float, b: float) -> Curve:
	var c := Curve.new(); c.max_value = 2.0
	c.add_point(Vector2(0, a)); c.add_point(Vector2(1, b))
	return c

extends Node2D
class_name Crow
## A crow perched on a gallows, gibbet or dead tree. Pecks and hops; bursts into flight when someone comes near,
## and comes back to its perch a while later. Purely atmospheric.
static var _tex: Array = []
var spr: Sprite2D
var home: Vector2
var state := "perch"
var t := 0.0
var vel := Vector2.ZERO
var back_t := 0.0

static func _make() -> void:
	if not _tex.is_empty(): return
	var c := Color(0.07, 0.06, 0.08); var e := Color(0.55, 0.5, 0.45)
	var frames := [
		[Vector2i(1,2),Vector2i(2,2),Vector2i(3,2),Vector2i(4,2),Vector2i(2,1),Vector2i(3,1),Vector2i(4,1),Vector2i(5,1),Vector2i(5,0),Vector2i(6,1),Vector2i(2,3),Vector2i(4,3),Vector2i(0,2)],   # perched
		[Vector2i(1,3),Vector2i(2,3),Vector2i(3,3),Vector2i(4,3),Vector2i(2,2),Vector2i(3,2),Vector2i(4,2),Vector2i(5,2),Vector2i(5,3),Vector2i(6,4),Vector2i(2,4),Vector2i(4,4),Vector2i(0,3)],   # pecking
		[Vector2i(0,0),Vector2i(1,1),Vector2i(2,2),Vector2i(3,2),Vector2i(4,2),Vector2i(5,1),Vector2i(6,0),Vector2i(3,3)],   # wings up
		[Vector2i(0,3),Vector2i(1,3),Vector2i(2,2),Vector2i(3,2),Vector2i(4,2),Vector2i(5,3),Vector2i(6,3),Vector2i(3,3)],   # wings down
	]
	for fr in frames:
		var img := Image.create(7, 5, false, Image.FORMAT_RGBA8)
		for q in fr: img.set_pixelv(q, c)
		if fr.size() > 9: img.set_pixelv(fr[8], e)
		_tex.append(ImageTexture.create_from_image(img))

func _ready() -> void:
	_make()
	spr = Sprite2D.new(); spr.texture = _tex[0]; spr.centered = true; spr.flip_h = randf() < 0.5
	add_child(spr)
	home = position
	t = randf() * 3.0

func _process(delta: float) -> void:
	t += delta
	match state:
		"perch":
			spr.texture = _tex[1] if fmod(t, 3.4) > 3.0 else _tex[0]
			if fmod(t, 5.0) < delta: spr.flip_h = not spr.flip_h
			if G.player and G.player.area == "outside" and G.player.global_position.distance_squared_to(global_position + Vector2(0, 30)) < 80.0 * 80.0:
				state = "fly"; t = 0.0
				vel = Vector2(randf_range(40, 70) * (-1.0 if spr.flip_h else 1.0), randf_range(-60, -40))
				if randf() < 0.6: Sfx.play("crow", 0.15, -10.0)
		"fly":
			spr.texture = _tex[2 + int(t * 10.0) % 2]
			position += vel * delta
			vel.y -= 10.0 * delta
			modulate.a = clamp(1.0 - (t - 2.0) / 1.5, 0.0, 1.0)
			if t > 3.6:
				state = "gone"; back_t = randf_range(40.0, 90.0); visible = false
		"gone":
			back_t -= delta
			if back_t <= 0.0:
				position = home; modulate.a = 1.0; visible = true; state = "perch"; t = 0.0

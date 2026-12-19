extends Node2D
class_name Pet
## A town animal: wanders near its spot, sits, naps at night, perks up when you come near, and follows you a while
## after you feed it. Its sheet is four frames (walk, walk, sit, asleep), facing right.
var pet_name := ""
var key := ""
var kind := ""
var home := Vector2.ZERO
var sprite: Sprite2D
var e: Dictionary
var _target := Vector2.ZERO
var _t := 0.0
var _anim := 0.0
var _mode := "sit"
var _follow_until := -1.0
var _w: Node

func setup(w: Node, kind_: String, name_: String, key_: String, at: Vector2) -> void:
	_w = w; kind = kind_; pet_name = name_; key = key_; home = at + Vector2(randf_range(-20, 20), randf_range(-10, 14))
	position = home
	sprite = Sprite2D.new(); sprite.texture = G.tex("env/pet_" + kind); sprite.hframes = 4; sprite.frame = 2; sprite.offset = Vector2(0, -7)
	var sh := Sprite2D.new(); sh.texture = G.tex("fx/shadow"); sh.position = Vector2(0, -1); sh.scale = Vector2(0.7, 0.6); sh.modulate.a = 0.5
	add_child(sh); move_child(sh, 0)
	add_child(sprite)
	e = {"kind": "pet", "pos": position, "area": "outside", "label": pet_name, "pet": self, "r": 16}
	w.entities.add_child(self)
	w.interactables.append(e)
	_target = position

func purr() -> String:
	if kind.begins_with("cat"): return ["골골골...", "냐아.", "꼬리를 세우고 다리에 몸을 비빈다."][randi() % 3]
	if kind.begins_with("dog"): return ["꼬리를 마구 흔든다!", "멍!", "배를 보이고 드러눕는다."][randi() % 3]
	return ["귀를 쫑긋 세운다.", "코를 손바닥에 댄다. 차갑다.", "꼬리로 손목을 감는다."][randi() % 3]

func react() -> void:
	var tw := sprite.create_tween()
	tw.tween_property(sprite, "position:y", -4.0, 0.08); tw.tween_property(sprite, "position:y", 0.0, 0.1)
	_mode = "sit"; _t = 2.0

func follow(minutes: float) -> void:
	_follow_until = Clock.total_minutes + minutes; _mode = "follow"

func _process(delta: float) -> void:
	if not is_instance_valid(_w) or G.player == null: return
	var pl: Vector2 = G.player.global_position
	_t -= delta
	if _mode == "follow":
		if Clock.total_minutes > _follow_until or G.player.area != "outside": _mode = "walk"; _target = home
		else:
			var d := pl - position
			if d.length() > 22: _move(pl - d.normalized() * 16, delta, 70.0)
			else: sprite.frame = 2; sprite.position.y = 0.0
	elif Clock.is_night() and position.distance_to(home) < 6:
		sprite.frame = 3
	else:
		if _t <= 0.0:
			_t = randf_range(2.5, 6.0)
			if Clock.is_night(): _target = home; _mode = "walk"
			elif randf() < 0.55: _target = home + Vector2(randf_range(-40, 40), randf_range(-24, 24)); _mode = "walk"
			else: _mode = "sit"
		if _mode == "walk":
			if position.distance_to(_target) < 2.0: _mode = "sit"
			else: _move(_target, delta, 22.0)
		if _mode == "sit": sprite.frame = 2; sprite.position.y = 0.0
	e.pos = position

func _move(to: Vector2, delta: float, speed: float) -> void:
	var d := to - position
	if d.length() < 1.0: return
	var step: Vector2 = d.normalized() * min(d.length(), speed * delta)
	var nxt: Vector2 = position + step
	var cell := Vector2i(int(nxt.x / 16), int(nxt.y / 16))
	if _w._blocked.has(cell) and _mode != "follow": _target = home; return
	position = nxt
	sprite.flip_h = d.x < 0
	_anim += delta * clampf(speed / 22.0 * 5.0, 4.0, 11.0)
	sprite.frame = int(_anim) % 2
	sprite.position.y = -absf(sin(_anim * PI)) * (1.5 if speed > 30 else 0.8)   # a little hop in the step

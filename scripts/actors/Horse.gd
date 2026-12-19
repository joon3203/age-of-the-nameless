extends Node2D
class_name Horse
## Your horse when you are not on it: it waits, grazes, walks over when you whistle nearby and gallops when you are far,
## and can be brushed, fed or mounted (E). Sheet (tools/art/gen_horse.py): 56x40 cells, row 0 side (stand, graze,
## walk0-3, gallop0-3), row 1 front (stand, walk0-3), row 2 back (stand, walk0-3); a matching _fg sheet holds what
## covers the rider's legs. Pose and bob come from pose() so the ridden horse and this one move the same way.
const CW := 56
const CH := 40
const BOB_WALK := [0, 1, 0, 1]
const BOB_GALLOP := [1, 0, -1, 0]
var sprite: Sprite2D
var shadow: Sprite2D
var e: Dictionary
var data: Dictionary
var _coming := false
var _anim := 0.0
var _idle_t := 3.0
var _grazing := false
var _vel := Vector2.ZERO
var _blocked_t := 0.0
var _w: Node

## Which cell to show and how far the saddle bobs. heading: last direction of travel; gait: "stand" | "graze" | "walk"
## | "gallop"; t: animation clock in frames.
static func pose(heading: Vector2, gait: String, t: float) -> Dictionary:
	var f := int(t) % 4
	var side := absf(heading.x) >= absf(heading.y) * 0.9
	if side:
		match gait:
			"walk": return {"cell": Vector2i(2 + f, 0), "bob": BOB_WALK[f], "flip": heading.x < 0, "side": true}
			"gallop": return {"cell": Vector2i(6 + f, 0), "bob": BOB_GALLOP[f], "flip": heading.x < 0, "side": true}
			"graze": return {"cell": Vector2i(1, 0), "bob": 0, "flip": heading.x < 0, "side": true}
		return {"cell": Vector2i(0, 0), "bob": 0, "flip": heading.x < 0, "side": true}
	var row := 1 if heading.y > 0 else 2
	if gait == "walk" or gait == "gallop": return {"cell": Vector2i(1 + f, row), "bob": BOB_WALK[f], "flip": false, "side": false}
	return {"cell": Vector2i(0, row), "bob": 0, "flip": false, "side": false}

static func atlas(coat: String, cell: Vector2i, fg := false) -> AtlasTexture:
	var at := AtlasTexture.new(); at.atlas = G.tex("env/horse_" + coat + ("_fg" if fg else ""))
	at.region = Rect2(cell.x * CW, cell.y * CH, CW, CH)
	return at

static func coat_of(h: Dictionary) -> String: return str(Stable.BREEDS.get(str(h.get("breed", "")), {}).get("sprite", "bay"))

func setup(w: Node, h: Dictionary) -> void:
	_w = w; data = h
	shadow = Sprite2D.new(); shadow.texture = G.tex("fx/shadow_big"); shadow.position = Vector2(0, -1); shadow.scale = Vector2(1.1, 0.8); shadow.modulate.a = 0.55
	add_child(shadow)
	sprite = Sprite2D.new(); sprite.offset = Vector2(0, -20)
	add_child(sprite)
	_show("stand", Vector2.RIGHT)
	var pl: Vector2 = G.player.global_position
	global_position = pl + Vector2(-200 if randf() < 0.5 else 200, randf_range(-60, 60))
	e = {"kind": "horse", "pos": global_position, "area": "outside", "label": str(h.get("name", "말")), "horse": self, "r": 22}
	w.entities.add_child(self)
	w.interactables.append(e)

var _heading := Vector2.RIGHT
func _show(gait: String, heading: Vector2) -> void:
	if heading != Vector2.ZERO: _heading = heading
	var p := pose(_heading, gait, _anim)
	sprite.texture = atlas(coat_of(data), p.cell); sprite.flip_h = p.flip
	sprite.position.y = 0

func call_to(_p: Vector2) -> void:
	_coming = true; _grazing = false

func _exit_tree() -> void:
	if is_instance_valid(_w): _w.interactables.erase(e)

func _process(delta: float) -> void:
	if not is_instance_valid(_w) or G.player == null: return
	if _coming:
		var to: Vector2 = G.player.global_position + Vector2(30 if global_position.x >= G.player.global_position.x else -30, 4)
		var d := to - global_position
		var dist := d.length()
		if dist < 4.0:
			_coming = false; _vel = Vector2.ZERO
			# turn to stand beside you, facing the way you face
			var f: Vector2 = G.player.facing if "facing" in G.player else Vector2.RIGHT
			_show("stand", Vector2(1 if f.x >= 0 else -1, 0))
		else:
			var gallop := dist > 70.0
			var want: Vector2 = d.normalized() * (150.0 if gallop else 46.0)
			if dist < 24.0: want *= dist / 24.0 + 0.3
			_vel = _vel.move_toward(want, (260.0 if gallop else 180.0) * delta)
			var nxt: Vector2 = global_position + _vel * delta
			if _w._blocked.has(Vector2i(int(nxt.x / 16), int(nxt.y / 16))):
				# a house in the way: it goes round out of sight and comes trotting up from behind you
				_blocked_t += delta
				if _blocked_t > 0.6: _reappear(); return
			else:
				_blocked_t = 0.0; global_position = nxt
			var spd := _vel.length()
			_anim += delta * (spd / 150.0 * 13.0 if gallop else spd / 46.0 * 7.0)
			_show("gallop" if spd > 80.0 else "walk", _vel)
	else:
		_idle_t -= delta
		if _idle_t <= 0.0:
			_grazing = not _grazing and randf() < 0.6
			_idle_t = randf_range(3.0, 7.0)
			_show("graze" if _grazing else "stand", Vector2.ZERO)
	e.pos = global_position

func _reappear() -> void:
	_blocked_t = 0.0
	var pl: Vector2 = G.player.global_position
	var back: Vector2 = -(G.player.facing as Vector2) if "facing" in G.player else Vector2.LEFT
	for k in 8:
		var p: Vector2 = pl + back.rotated(k * 0.6 * (1 if k % 2 == 0 else -1)) * 70.0
		if not _w._blocked.has(Vector2i(int(p.x / 16), int(p.y / 16))):
			global_position = p; _vel = (pl - p).normalized() * 40.0
			modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
			return
	global_position = pl + Vector2(30, 4)

func menu() -> void:
	var m := Modal.new(str(data.get("name", "말")), Vector2(240, 0)); G.hud.open_modal(m)
	m.text("[color=#b8ad98]%s[/color]\n[color=#9a90a0]%s[/color]" % [Stable.breed().get("desc", ""), Stable.status_line()])
	m.option("올라탄다 (H)", func(): m.close(); Stable.mount())
	m.option("빗질해 준다", func(): Stable.groom(); m.close())
	m.option("먹이를 준다 (당근·사과·밀)", func(): if Stable.feed(): m.close())
	m.option("그만둔다", m.close)

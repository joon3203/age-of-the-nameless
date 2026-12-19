extends Node2D
class_name Pickup
## Dropped loot; magnetises to the player when close.
var item := ""
var count := 1
var _t := 0.0
var spr: Sprite2D
var vel := Vector2.ZERO

func setup(id: String, n := 1) -> void:
	item = id; count = n

func _ready() -> void:
	spr = Sprite2D.new(); spr.texture = G.icon(DB.item(item).get("icon", item)); spr.position = Vector2(0, -6)
	add_child(spr)
	var sh := Sprite2D.new(); sh.texture = G.tex("fx/shadow"); sh.scale = Vector2(0.6, 0.6); sh.z_index = -1
	add_child(sh)
	vel = Vector2(randf_range(-40, 40), randf_range(-20, 20))

func _physics_process(delta: float) -> void:
	_t += delta
	position += vel * delta; vel = vel.move_toward(Vector2.ZERO, 120 * delta)
	spr.position.y = -6 - abs(sin(_t * 3.0)) * 2.0
	var p := G.player
	if p == null or not P.alive: return
	var d := global_position.distance_to(p.global_position)
	if d < 34 and _t > 0.4:
		global_position = global_position.move_toward(p.global_position, (120 + (34 - d) * 6) * delta)
	if d < 7:
		Inv.add(item, count)
		Bus.say("+ %s ×%d" % [DB.item_name(item), count], "info")
		Sfx.play("pick")
		queue_free()
	if _t > 300: queue_free()

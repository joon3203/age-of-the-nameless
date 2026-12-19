extends Node2D
class_name Projectile
## Bolt for players (hits monsters) or enemies (hits player). Dodgeable, blocked by walls.
var friendly := true
var dir := Vector2.RIGHT
var speed := 200.0
var dmg := 5.0
var element := "magic"
var spell := {}
var life := 1.4
var spr: Sprite2D
var _t := 0.0
var light: PointLight2D

func setup(f: bool, d: Vector2, s: float, dm: float, el: String, sp := {}) -> void:
	friendly = f; dir = d.normalized(); speed = s; dmg = dm; element = el if el != "arcane" else "magic"; spell = sp

func _ready() -> void:
	spr = Sprite2D.new(); spr.texture = G.tex("fx/bolt_" + element); spr.hframes = 4
	spr.rotation = dir.angle()
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; spr.material = m
	add_child(spr)
	light = PointLight2D.new(); light.texture = G.tex("fx/light"); light.texture_scale = 0.3; light.energy = 0.8
	light.color = {"magic":Color(0.6,0.5,1),"fire":Color(1,0.5,0.2),"frost":Color(0.5,0.8,1),"wind":Color(0.6,1,0.7)}.get(element, Color.WHITE)
	add_child(light)
	z_index = 4

func _physics_process(delta: float) -> void:
	_t += delta
	spr.frame = int(_t * 12) % 4
	var step := dir * speed * delta
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1)
	if not space.intersect_ray(q).is_empty():
		_explode(); return
	global_position += step
	life -= delta
	if life <= 0.0: _explode(); return
	if friendly:
		for m in G.world.monsters:
			if is_instance_valid(m) and not m.dead and (m.global_position + Vector2(0, -6)).distance_to(global_position) < 8 + m.radius:
				m.take_hit(dmg, dir, float(spell.get("knock", 70)), spell)
				_explode(); return
		for n in G.world.npcs.values():
			if is_instance_valid(n) and n.alive and not n.away and (n.global_position + Vector2(0, -8)).distance_to(global_position) < 9:
				n.take_hit(dmg, dir); _explode(); return
	else:
		var p := G.player
		if p and (p.global_position + Vector2(0, -8)).distance_to(global_position) < 9:
			p.receive_hit(dmg, dir, null)
			_explode(); return

func _explode() -> void:
	FX.burst(global_position, element, 0.5)
	queue_free()

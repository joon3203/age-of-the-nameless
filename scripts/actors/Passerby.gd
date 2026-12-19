extends Node2D
class_name Passerby
## A nameless townsperson: walks between random spots of its district by day, mostly goes home at night.
## No physics, no dialog — just life on the streets. Sleeps when far from the player.
const LOOKS := {
	"commoner": [["rags","short"],["tunic_green","beard"],["tunic_blue","bob"],["tunic_red","long"],["tunic_gray","short"],["apron","bun"],["dress_green","bun"],["dress_blue","long"],["leather","beard"],["dress_red","bob"]],
	"poor": [["rags","spiky"],["rags","short"],["rags","hood"],["tunic_gray","beard"],["apron","bun"],["leather","short"]],
	"noble": [["noble","short"],["noble","long"],["dress_red","bun"],["dress_blue","long"],["robe_master","bald_beard"]],
	"guard": [["guard","short"],["guard","short"],["chain","bald_beard"]],
	"student": [["robe_student","short"],["robe_student","bob"],["robe_student","long"],["gown_scholar","short"],["robe_student","ponytail"],["tunic_sky","curly"],["dress_snow","braid"],["robe_student","bun"]],
	"sailor": [["sailor","short"],["sailor","beard"],["sailor","curly"],["captain_coat","long_beard"],["apron","bun"],["tunic_rust","ponytail"]],
	"norse": [["viking","viking"],["viking","braid"],["fur_coat","long_beard"],["shieldmaiden","braid"],["viking","long"],["fur_coat","ponytail"],["skald","long"]],
	"elf": [["elf_ranger","long"],["elf_gown","braid"],["elf_robe","long"],["elf_ranger","ponytail"]],
}
const COLORS := ["brown","black","blond","red","gray","brown","black"]
var world: World
var area: Rect2
var kind := "commoner"
var vis: CharVisual
var path: PackedVector2Array
var pi_ := 0
var wait := 0.0
var speed := 30.0
var rng := RandomNumberGenerator.new()
var _sleep_t := 0.0
var torch: PointLight2D

func setup(w: World, a: Rect2, k: String, seed_: int) -> void:
	world = w; area = a; kind = k; rng.seed = seed_
	vis = CharVisual.new(); add_child(vis)
	var pool: Array = LOOKS.get(k, LOOKS.commoner)
	var lk: Array = pool[rng.randi() % pool.size()]
	var body: String = ["human","human","human2","human","elf","dwarf"][rng.randi() % 6]
	if k == "elf": body = "elf"
	elif k == "norse": body = ["human","human","human2","dwarf"][rng.randi() % 4]
	var hat := ""
	if rng.randf() < 0.3: hat = {"student":"scholar_cap","sailor":"bandana","norse":"fur_hat","elf":"flower_crown","noble":"beret","commoner":"straw_hat","poor":"headband"}.get(k, "")
	vis.setup({"body":body,"outfit":lk[0],"hair":lk[1],"hair_color":COLORS[rng.randi() % COLORS.size()],"hat":hat})
	speed = (42.0 if k == "guard" else 26.0) + rng.randf() * 10.0
	if k == "guard":
		torch = PointLight2D.new(); torch.texture = G.tex("fx/light"); torch.texture_scale = 0.9
		torch.color = Color(1.0, 0.62, 0.32); torch.energy = 0.0; torch.position = Vector2(6, -16); add_child(torch)
	position = _spot()
	wait = rng.randf() * 4.0

func _spot() -> Vector2:
	for _i in 12:
		var c := Vector2i(int(area.position.x + rng.randf() * area.size.x), int(area.position.y + rng.randf() * area.size.y))
		if world.astar.is_in_boundsv(c) and not world.astar.is_point_solid(c): return Vector2(c) * World.T + Vector2(8, 8)
	return area.get_center() * World.T

func _process(delta: float) -> void:
	if G.player == null: return
	var far: bool = G.player.area != "outside" or global_position.distance_squared_to(G.player.global_position) > 520.0 * 520.0
	vis.visible = not far and _awake_hours()
	if far:
		_sleep_t += delta
		if _sleep_t < 1.0: return
		delta = _sleep_t; _sleep_t = 0.0
		vis.set_process(false)
	else:
		vis.set_process(true)
	if torch:
		var nf := Clock.night_factor()
		torch.enabled = not far and nf > 0.05
		torch.energy = nf * (0.95 + sin(Time.get_ticks_msec() * 0.013 + position.x) * 0.08)
	if not _awake_hours():
		return
	if wait > 0.0:
		wait -= delta
		vis.play("idle")
		return
	if pi_ >= path.size():
		path = world.find_path(global_position, _spot()); pi_ = 0
		wait = 1.5 + rng.randf() * (6.0 if kind != "guard" else 2.0)
		return
	var tgt := path[pi_]
	var v := tgt - global_position
	var step := speed * delta
	if v.length() <= step:
		global_position = tgt; pi_ += 1
	else:
		global_position += v.normalized() * step
		vis.set_dir_vec(v); vis.play("walk"); vis.speed_scale = speed / 45.0

func _awake_hours() -> bool:
	var h := Clock.hour()
	if kind == "guard": return true
	if kind == "poor": return h >= 5 or h < 1      # the slums never quite sleep
	return h >= 6 and h < 22

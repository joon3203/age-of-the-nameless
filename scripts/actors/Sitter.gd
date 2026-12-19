extends Node2D
class_name Sitter
## A nameless extra who fills an interior: students at their desks, members on the benches, pupils, readers,
## drinkers in a hall. Purely visual: shown only while the player is in the same room and during its hours.
const LOOKS := {
	"student": [["robe_student","short"],["robe_student","bob"],["robe_student","long"],["robe_student","bun"],["gown_scholar","short"],["tunic_blue","short"],["dress_blue","long"],["robe_student","spiky"],["gown_scholar","braid"],["tunic_green","ponytail"]],
	"mp": [["noble","short"],["noble","bald_beard"],["robe_master","beard"],["dress_red","bun"],["doublet","short"],["merchant_coat","beard"],["noble_gown","long"]],
	"pupil": [["robe_mage","short"],["robe_mage","long"],["robe_student","bob"],["robe_mage","ponytail"],["robe_mage","bun"]],
	"reader": [["tunic_gray","short"],["robe_student","bob"],["dress_green","bun"],["robe_master","bald_beard"],["gown_scholar","long"]],
	"norse": [["viking","viking"],["viking","braid"],["fur_coat","beard"],["shieldmaiden","braid"],["viking","long_beard"],["fur_coat","ponytail"]],
	"elf": [["elf_ranger","long"],["elf_robe","long"],["elf_gown","braid"],["elf_ranger","ponytail"]],
	"patron": [["tunic_red","beard"],["sailor","short"],["apron","bun"],["sailor","bandana_hair"],["leather","long_beard"]],
}
const COLORS := ["brown","black","blond","red","gray","brown","black","white","blond"]
var area := ""
var kind := "student"
var hours := "day"
var vis: CharVisual
var _t := 0.0

func setup(area_id: String, pos: Vector2, k: String, facing: int, hrs: String, seed_: int) -> void:
	area = area_id; kind = k; hours = hrs; position = pos
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	vis = CharVisual.new(); add_child(vis)
	var pool: Array = LOOKS.get(k, LOOKS.student)
	var lk: Array = pool[rng.randi() % pool.size()]
	var body: String = ["human","human2","human","elf","dwarf","human"][rng.randi() % 6]
	if k == "elf": body = "elf"
	if k == "norse": body = ["human","human","human2","dwarf"][rng.randi() % 4]
	vis.setup({"body":body,"outfit":lk[0],"hair":lk[1],"hair_color":COLORS[rng.randi() % COLORS.size()]})
	vis.dir = facing
	vis.play("sit" if k != "patron" or rng.randf() < 0.6 else "idle")
	vis.t = rng.randf() * 3.0
	visible = false
	set_process(true)

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0: return
	_t = 0.5
	var show: bool = G.player != null and G.player.area == area and _on_hours()
	visible = show
	vis.set_process(show)

func _on_hours() -> bool:
	var h := Clock.hour()
	match hours:
		"day": return h >= 9 and h < 17
		"evening": return h >= 17 or h < 1
		"session": return Politics.in_session()
		"always": return true
	return h >= 8 and h < 20

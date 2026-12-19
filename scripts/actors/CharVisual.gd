extends Node2D
class_name CharVisual
## Layered humanoid sprite (body/outfit/hair) sharing one 12x3 sheet layout. Swap any layer to change looks.
const FW := 32
const FH := 48
const COLS := 16
const ANIMS := {
	"idle": {"f":[0,1], "fps":1.6, "loop":true},
	"walk": {"f":[2,3,4,5,6,7,8,9], "fps":12.0, "loop":true},
	"attack": {"f":[10,11,12], "fps":14.0, "loop":false},
	"hurt": {"f":[13], "fps":4.0, "loop":false},
	"dead": {"f":[14], "fps":1.0, "loop":false},
	"sit": {"f":[15], "fps":1.0, "loop":false},
}
## Outfits with a helmet hide the hair layer.
const HELM_OUTFITS := ["guard"]
var layers := {}
var dir := 0          # 0 down 1 up 2 right 3 left
var anim := "idle"
var t := 0.0
var speed_scale := 1.0
var shadow: Sprite2D
var casts := {}
var weapon_pivot: Node2D
var weapon: Sprite2D
var mat: ShaderMaterial
var body_type := "human"

var cast_on := false
static var casts_enabled := true    # off in light graphics (GameSettings.light)
func _ready() -> void:
	# only people standing in the world cast shadows (not portraits, previews or line-ups)
	var par := get_parent()
	cast_on = par is CharacterBody2D or par is Passerby or par is Sitter
	if not Bus.season_changed.is_connected(_on_season): Bus.season_changed.connect(_on_season)

func _on_season(_s: int) -> void:
	if outfit_id != "": set_outfit(outfit_id)

func _init() -> void:
	mat = ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/flash.gdshader")
	material = mat
	shadow = Sprite2D.new(); shadow.texture = G.tex("fx/shadow"); shadow.position = Vector2(0, -1)
	shadow.use_parent_material = false; shadow.modulate.a = 0.6
	add_child(shadow)
	# cast shadows: the body's and the clothes' silhouettes, leaning with the sun (shared material from the world)
	for k in ["body", "outfit"]:
		var cs := Sprite2D.new(); cs.hframes = COLS; cs.vframes = 3; cs.offset = Vector2(0, -20)
		cs.visible = false
		add_child(cs); casts[k] = cs
	for k in ["body", "outfit", "hair", "hat"]:
		var s := Sprite2D.new()
		s.hframes = COLS; s.vframes = 3
		s.offset = Vector2(0, -20)
		s.use_parent_material = true
		add_child(s); layers[k] = s
	weapon_pivot = Node2D.new(); weapon_pivot.position = Vector2(0, -14); add_child(weapon_pivot)
	weapon = Sprite2D.new(); weapon.centered = false; weapon.offset = Vector2(-2, -4); weapon.visible = false
	weapon.use_parent_material = true
	weapon_pivot.add_child(weapon)

func setup(look: Dictionary) -> void:
	body_type = look.get("body", "human")
	set_layer("body", "chars/body_%s" % body_type)
	set_outfit(look.get("outfit", "rags"))
	set_hair(look.get("hair", ""), look.get("hair_color", "brown"))
	set_hat(str(look.get("hat", "")))
	set_dye(look.get("dye", []))

func _suffix() -> String:
	if body_type in ["dwarf", "elf", "goblin", "human2", "ghoul", "drowned", "wight", "draugr", "troll"]: return "_" + body_type
	return ""

## Hair is shaped per head geometry; human2 shares the human head.
func _hair_suffix() -> String:
	if body_type in ["dwarf", "elf", "goblin"]: return "_" + body_type
	return ""

func set_layer(k: String, path: String) -> void:
	var s: Sprite2D = layers[k]
	if path == "":
		s.texture = null; return
	var tx := G.tex(path)
	s.texture = tx
	if casts.has(k):
		casts[k].texture = tx
		if casts[k].material == null and G.world and G.world.shadow_mat: casts[k].material = G.world.shadow_mat

var outfit_id := ""
var _hair := ["", "brown"]

func set_outfit(o: String) -> void:
	outfit_id = o
	if layers.has("hair") and _hair[0] != "": set_hair(_hair[0], _hair[1])
	var p := "chars/outfit_%s%s" % [o, _suffix()]
	# winter: everyone wraps up in fur-trimmed cloaks
	if Clock.season() == 3 and ResourceLoader.exists("res://assets/gen/chars/outfit_%s_w%s.png" % [o, _suffix()]): p = "chars/outfit_%s_w%s" % [o, _suffix()]
	if not ResourceLoader.exists("res://assets/gen/%s.png" % p): p = "chars/outfit_%s" % o
	set_layer("outfit", p)

func set_hair(style: String, color: String) -> void:
	_hair = [style, color]
	if style == "" or style == "none" or outfit_id in HELM_OUTFITS:
		set_layer("hair", ""); return
	var p := "chars/hair_%s_%s%s" % [style, color, _hair_suffix()]
	if not ResourceLoader.exists("res://assets/gen/%s.png" % p): p = "chars/hair_%s_%s" % [style, color]
	if not ResourceLoader.exists("res://assets/gen/%s.png" % p): p = "chars/hair_short_brown"
	set_layer("hair", p)

var hat_id := ""
## Hats are their own layer over the hair, shaped per head (elf / dwarf / goblin heads differ).
func set_hat(h: String) -> void:
	hat_id = h
	if h == "" or outfit_id in HELM_OUTFITS:
		set_layer("hat", ""); return
	var p := "chars/hat_%s%s" % [h, _hair_suffix()]
	if not ResourceLoader.exists("res://assets/gen/%s.png" % p): p = "chars/hat_%s" % h
	if not ResourceLoader.exists("res://assets/gen/%s.png" % p):
		set_layer("hat", ""); return
	set_layer("hat", p)

## Dyed clothes: the outfit layer is tinted (an [r, g, b] multiplier; empty = undyed).
func set_dye(rgb) -> void:
	var s: Sprite2D = layers.outfit
	if rgb is Array and rgb.size() >= 3: s.self_modulate = Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
	else: s.self_modulate = Color.WHITE

func set_weapon(sprite_name: String) -> void:
	if sprite_name == "":
		weapon.texture = null; return
	weapon.texture = G.tex("fx/" + sprite_name)

func play(a: String, restart := false) -> void:
	if a == anim and not restart: return
	anim = a; t = 0.0
	if a != "walk": speed_scale = 1.0     # a gait's pace must not leak into breathing or sitting
	_apply()

func set_dir_vec(v: Vector2) -> void:
	if v.length_squared() < 0.01: return
	if abs(v.x) > abs(v.y) * 1.1: dir = 2 if v.x > 0 else 3
	else: dir = 0 if v.y > 0 else 1
	_apply()

func done() -> bool:
	var a: Dictionary = ANIMS[anim]
	return not a.loop and t * a.fps * speed_scale >= a.f.size()

func _process(delta: float) -> void:
	t += delta
	_apply()

func _apply() -> void:
	var a: Dictionary = ANIMS[anim]
	var fs: Array = a.f
	var i := int(t * a.fps * speed_scale)
	i = i % fs.size() if a.loop else min(i, fs.size() - 1)
	var row := 2 if dir >= 2 else dir
	for k in layers:
		var s: Sprite2D = layers[k]
		if s.texture == null: continue
		s.frame = row * COLS + int(fs[i])
		s.flip_h = dir == 3
	shadow.visible = anim != "dead"
	for k in casts:
		var cs: Sprite2D = casts[k]; var src: Sprite2D = layers[k]
		cs.visible = cast_on and casts_enabled and src.texture != null and cs.material != null and anim != "dead"
		cs.frame = src.frame; cs.flip_h = src.flip_h
	# weapon draws behind the body when facing up
	weapon_pivot.z_index = -1 if dir == 1 else 0

func swing(angle_from: float, angle_to: float, dur: float) -> void:
	if weapon.texture == null: return
	weapon.visible = true
	weapon_pivot.rotation = angle_from
	var tw := create_tween()
	tw.tween_property(weapon_pivot, "rotation", angle_to, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.06)
	tw.tween_callback(func(): weapon.visible = false)

func flash(color := Color.WHITE, dur := 0.12) -> void:
	mat.set_shader_parameter("flash_color", color)
	mat.set_shader_parameter("flash", 0.85)
	var tw := create_tween()
	tw.tween_method(func(v): mat.set_shader_parameter("flash", v), 0.85, 0.0, dur)

func tint(v: float, color := Color(1, 0.2, 0.2)) -> void:
	mat.set_shader_parameter("flash_color", color)
	mat.set_shader_parameter("flash", v)

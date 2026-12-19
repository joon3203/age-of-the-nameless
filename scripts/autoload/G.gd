extends Node
## UI is authored on a 480x270 canvas and scaled up; the world renders at the full 720x405.
const UI_SCALE := 1.5
const UI_SIZE := Vector2(480, 270)

## Size a full-screen UI root to the authored UI canvas inside a scaled CanvasLayer.
func fit_ui(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2.ZERO
	c.size = UI_SIZE

## Live scene references + small shared helpers.
const TILE := 16
var main: Node
var world: Node2D
var player: CharacterBody2D
var hud: CanvasLayer
var in_game := false
var paused_ui := 0            # >0 while a modal UI is open
var rng := RandomNumberGenerator.new()
var test_mode := false
var tracker_mode := 0   # HUD objective panel: 0 compact, 1 full, 2 hidden (T cycles)
var _hitstop_t := 0.0
var _tex_cache := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	_setup_input()

func _setup_input() -> void:
	var map := {
		"up":[KEY_W,KEY_UP], "down":[KEY_S,KEY_DOWN], "left":[KEY_A,KEY_LEFT], "right":[KEY_D,KEY_RIGHT],
		"interact":[KEY_E], "dodge":[KEY_SPACE], "run":[KEY_SHIFT], "cast":[KEY_Q], "next_spell":[KEY_X], "fish":[KEY_R],
		"attack":[KEY_J], "block":[KEY_K], "menu":[KEY_TAB], "inventory":[KEY_I], "horse":[KEY_H], "senses":[KEY_V], "map":[KEY_M], "build":[KEY_B],
		"pause":[KEY_ESCAPE], "q1":[KEY_1], "q2":[KEY_2], "q3":[KEY_3], "q4":[KEY_4], "drink":[KEY_F],
		"quicksave":[KEY_F5], "quickload":[KEY_F9], "tracker":[KEY_T],
	}
	for a in map:
		if not InputMap.has_action(a): InputMap.add_action(a)
		for k in map[a]:
			var e := InputEventKey.new(); e.physical_keycode = k
			InputMap.action_add_event(a, e)
	var lmb := InputEventMouseButton.new(); lmb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", lmb)
	var rmb := InputEventMouseButton.new(); rmb.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("block", rmb)

func tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		var full := "res://assets/gen/%s.png" % path
		if ResourceLoader.exists(full):
			_tex_cache[path] = load(full)
		else:
			push_warning("missing texture " + full)
			_tex_cache[path] = null
	return _tex_cache[path]

func icon(id: String) -> AtlasTexture:
	var icons: Dictionary = DB.d.get("_icons", {})
	var idx: int = int(icons.get(id, -1))
	if idx < 0:
		# an item id: its own icon, else the picture for its kind of thing
		var it: Dictionary = DB.d.get("items", {}).get(id, {})
		idx = int(icons.get(str(it.get("icon", "")), -1))
		if idx < 0: idx = int(icons.get(str({"armor": "cloth", "food": "bread", "drink": "ale", "valuable": "gem", "material": "herb", "furniture": "furniture", "hat": "hat",
			"book": "book", "potion": "potion_hp", "gift": "bouquet", "curio": "old_coin", "critter": "beetle_stag", "tool": "shovel", "seed": "seed", "dye": "dye"}.get(str(it.get("type", "")), "")), -1))
	var at := AtlasTexture.new()
	at.atlas = tex("icons")
	if idx < 0: idx = 0
	at.region = Rect2((idx % 16) * 16, (idx / 16) * 16, 16, 16)
	return at

## A window is open if one is actually on screen — counted from the live windows, so a window that vanished without
## closing properly can never leave the game paused or "busy" forever.
func modal_open() -> bool:
	return open_modal_count() > 0

func open_modal_count() -> int:
	if hud == null or not is_instance_valid(hud): return 0
	var ml = hud.get("modal_layer")
	if ml == null or not is_instance_valid(ml): return 0
	var n := 0
	for c in ml.get_children():
		if c is Modal and not c.is_queued_for_deletion(): n += 1
	return n

func refresh_pause() -> void:
	paused_ui = open_modal_count()
	if is_inside_tree(): get_tree().paused = paused_ui > 0

func hitstop(sec: float) -> void:
	if G.test_mode: return
	Engine.time_scale = 0.05
	_hitstop_t = sec

func _process(delta: float) -> void:
	if _hitstop_t > 0.0:
		_hitstop_t -= delta / max(Engine.time_scale, 0.01)
		if _hitstop_t <= 0.0:
			Engine.time_scale = 1.0

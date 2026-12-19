extends Node2D
class_name BuildMode
## Furniture placement inside the player's house. Mouse/arrow keys move the ghost, E/click place, X/right-click remove.
static var active: BuildMode
var item_id := ""
var cell := Vector2i(2, 3)
var ghost: Sprite2D
var room: Rect2i

static func start(item := "") -> void:
	if G.player.area != "house_player":
		Bus.say("자기 집 안에서만 가구를 배치할 수 있다.", "info"); return
	if active and is_instance_valid(active): active.queue_free()
	var b := BuildMode.new(); b.item_id = item
	G.world.add_child(b); active = b

func _ready() -> void:
	z_index = 40
	room = G.world.interiors.house_player.rect
	ghost = Sprite2D.new(); ghost.centered = false; ghost.modulate = Color(1, 1, 1, 0.6); add_child(ghost)
	if item_id == "": _next_item()
	_update_ghost()
	Bus.say("가구 배치: 방향키/마우스 이동 · E/클릭 배치 · X/우클릭 회수 · Tab 다음 가구 · Esc 종료", "info")

func _furn_items() -> Array:
	return Inv.items.keys().filter(func(i): return DB.item(i).type == "furniture")

func _next_item() -> void:
	var l := _furn_items()
	if l.is_empty(): item_id = ""; return
	var i := l.find(item_id)
	item_id = l[(i + 1) % l.size()]

func _def() -> Dictionary:
	return DB.d.furniture.items.get(DB.d.furniture.by_item.get(item_id, ""), {})

func _update_ghost() -> void:
	var d := _def()
	ghost.texture = G.tex("env/" + d.prop) if not d.is_empty() else null
	var m: Dictionary = G.world.meta.props.get(d.get("prop", ""), {"h":16})
	ghost.position = Vector2((room.position.x + cell.x) * 16, (room.position.y + cell.y) * 16)
	queue_redraw()

func _draw() -> void:
	var p := Vector2((room.position.x + cell.x) * 16, (room.position.y + cell.y) * 16)
	draw_rect(Rect2(p, Vector2(16, 16)), Color(1, 0.85, 0.3, 0.8), false, 1.0)

func _unhandled_input(e: InputEvent) -> void:
	if G.modal_open(): return
	var moved := false
	if e is InputEventMouseMotion:
		var mp := get_global_mouse_position()
		var c := Vector2i(int(mp.x / 16) - room.position.x, int(mp.y / 16) - room.position.y)
		if c != cell: cell = c; moved = true
	if e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_LEFT: cell.x -= 1; moved = true
			KEY_RIGHT: cell.x += 1; moved = true
			KEY_UP: cell.y -= 1; moved = true
			KEY_DOWN: cell.y += 1; moved = true
			KEY_E, KEY_ENTER: _place()
			KEY_X: _remove()
			KEY_TAB: _next_item(); _update_ghost()
			KEY_ESCAPE, KEY_B: _exit()
		get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT: _place()
		elif e.button_index == MOUSE_BUTTON_RIGHT: _remove()
		get_viewport().set_input_as_handled()
	if moved:
		cell.x = clamp(cell.x, 0, room.size.x - 1); cell.y = clamp(cell.y, 2, room.size.y - 2)
		_update_ghost()

func _place() -> void:
	if item_id == "" or not Inv.has(item_id):
		Bus.say("배치할 가구가 없다. 잡화점에서 살 수 있다.", "info"); return
	for f in Housing.furniture:
		if int(f.x) == cell.x and int(f.y) == cell.y:
			Bus.say("이미 가구가 있다.", "bad"); return
	if Housing.place(DB.d.furniture.by_item[item_id], cell.x, cell.y):
		Sfx.play("place"); G.world.rebuild_house()
		Bus.say("배치 완료. 편안함 %d" % Housing.comfort(), "good")
		if not Inv.has(item_id): _next_item(); _update_ghost()

func _remove() -> void:
	if Housing.remove_at(cell.x, cell.y):
		Sfx.play("place"); G.world.rebuild_house()

func _exit() -> void:
	active = null; queue_free()

extends Control
class_name GuideArrow
## Points at where the tracked quest step happens: a bobbing marker over the target when it is on screen,
## an arrow on the screen edge when it is not, with the distance in metres (1 tile = 1 m).
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(d: float) -> void:
	_t += d
	queue_redraw()

func _draw() -> void:
	if G.player == null or G.world == null or G.modal_open() or not P.alive: return
	var tp: Variant = Quests.target_pos()
	if tp == null: return
	var ct := G.world.get_viewport().get_canvas_transform()
	var sp: Vector2 = (ct * (tp as Vector2)) / G.UI_SCALE
	var dist := int(G.player.global_position.distance_to(tp as Vector2) / 16.0)
	var col := Color(1.0, 0.82, 0.35)
	var f := UIKit.font_small()
	var area := Rect2(18, 34, 480 - 36, 270 - 96)
	if dist < 2: return
	if area.has_point(sp):
		var y := sp.y - 34.0 + sin(_t * 4.0) * 2.5
		var pts := PackedVector2Array([Vector2(sp.x - 5, y - 7), Vector2(sp.x + 5, y - 7), Vector2(sp.x, y)])
		draw_colored_polygon(pts, Color(0.06, 0.04, 0.08)); draw_colored_polygon(PackedVector2Array([pts[0] + Vector2(1.5, 1), pts[1] + Vector2(-1.5, 1), pts[2] + Vector2(0, -1.8)]), col)
		_text(f, Vector2(sp.x, y - 10), "%dm" % dist, col)
		return
	var c := Vector2(240, 135)
	var dir := (sp - c).normalized()
	# where the ray from the centre leaves the guide area
	var tx: float = (area.end.x - c.x) / dir.x if dir.x > 0.001 else ((area.position.x - c.x) / dir.x if dir.x < -0.001 else INF)
	var ty: float = (area.end.y - c.y) / dir.y if dir.y > 0.001 else ((area.position.y - c.y) / dir.y if dir.y < -0.001 else INF)
	var e: Vector2 = c + dir * minf(tx, ty)
	var a := dir.angle()
	var pulse := 1.0 + sin(_t * 5.0) * 0.12
	var tip: Vector2 = e + dir * 2.0
	var p1: Vector2 = e - dir * 11.0 * pulse + dir.orthogonal() * 7.0 * pulse
	var p2: Vector2 = e - dir * 11.0 * pulse - dir.orthogonal() * 7.0 * pulse
	draw_colored_polygon(PackedVector2Array([tip + dir * 1.5, p1 + (p1 - e).normalized() * 1.5, p2 + (p2 - e).normalized() * 1.5]), Color(0.06, 0.04, 0.08))
	draw_colored_polygon(PackedVector2Array([tip, p1, p2]), col)
	_text(f, e - dir * 22.0, "%dm" % dist, col)

func _text(f: Font, at: Vector2, s: String, col: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var p := at + Vector2(-w / 2.0, 4)
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(f, p + o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.05, 0.03, 0.07))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)

extends Control
class_name RavenBoard
## Draws the "까마귀 길" board: a dark wooden board with a carved border, a loop of 26 parchment squares,
## World Tree and Raven squares, the start and home nooks, pawns, and the die (with a tumble animation).
## Clicking a glowing pawn moves it.
var ui: RavenGameUI
var _tumble := 0.0
var _face := 1
var _pulse := 0.0
const SQ := 17.0

## Square centres around the loop: top row left->right, right column down, bottom row right->left, left column up.
func square_pos(i: int) -> Vector2:
	var x0 := 22.0; var y0 := 16.0
	var cols := 9; var rows := 4
	if i < cols: return Vector2(x0 + i * (SQ + 2), y0)
	i -= cols
	if i < rows: return Vector2(x0 + (cols - 1) * (SQ + 2) + (SQ + 2), y0 + (i + 1) * (SQ + 2) - 2)
	i -= rows
	if i < cols: return Vector2(x0 + (cols - 1 - i) * (SQ + 2) + (SQ + 2), y0 + (rows + 1) * (SQ + 2) - 4)
	i -= cols
	return Vector2(x0, y0 + (rows - i) * (SQ + 2) - 2)

func _process(delta: float) -> void:
	_pulse += delta
	if _tumble > 0.0:
		_tumble -= delta
		if int(_tumble * 20.0) % 2 == 0: _face = randi_range(1, 6)
	queue_redraw()

func tumble() -> void:
	_tumble = 0.45
	Sfx.play("click", 0.3, -6)
	await get_tree().create_timer(0.45).timeout

func _pawn_pos(side: int, k: int) -> Vector2:
	var g := ui.g
	var v: int = g.pos[side][k]
	if v < 0: return Vector2(70 + k * 14 + side * 70, 70) + Vector2(0, 26 if side == 0 else 0)
	if v >= RavenGame.HOME: return Vector2(170 + k * 14 + side * 50, 70) + Vector2(0, 26 if side == 0 else 0)
	var p := square_pos(v)
	var other: int = g.pos[side][1 - k]
	var off := Vector2(-3, -2) if side == 0 else Vector2(3, 2)
	if other == v: off += Vector2(0, -3 if k == 0 else 3)
	return p + off

func _draw() -> void:
	if ui == null or ui.g == null: return
	var g := ui.g
	# the board: dark walnut with a carved border and lamplight in the middle
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.16, 0.1, 0.07))
	draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(0.27, 0.17, 0.1))
	for i in range(0, int(size.x), 9): draw_line(Vector2(i, 4), Vector2(i + 6, size.y - 4), Color(0.3, 0.19, 0.11, 0.35), 1)
	draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(0.55, 0.42, 0.24), false, 1)
	draw_circle(Vector2(size.x / 2, size.y / 2), 70, Color(1, 0.75, 0.4, 0.05))
	# centre: title glyph, start and home nooks
	var f := UIKit.font_small()
	draw_string(f, Vector2(48, 60), "출발", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.8, 0.72, 0.58))
	draw_string(f, Vector2(166, 60), "집", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.8, 0.72, 0.58))
	draw_rect(Rect2(62, 62, 132, 44), Color(0.2, 0.13, 0.08), true)
	draw_rect(Rect2(62, 62, 132, 44), Color(0.5, 0.38, 0.22), false, 1)
	draw_line(Vector2(156, 62), Vector2(156, 106), Color(0.5, 0.38, 0.22), 1)
	# squares
	for i in RavenGame.TRACK:
		var c := square_pos(i)
		var r := Rect2(c - Vector2(SQ / 2, SQ / 2), Vector2(SQ, SQ))
		var col := Color(0.78, 0.68, 0.5)
		match g.kind(i):
			"tree": col = Color(0.42, 0.55, 0.36)
			"raven": col = Color(0.36, 0.3, 0.34)
		draw_rect(r, col.darkened(0.45))
		draw_rect(r.grow(-1), col)
		draw_line(r.position + Vector2(1, 1), r.position + Vector2(SQ - 2, 1), col.lightened(0.25), 1)
		if g.kind(i) == "tree":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 3), c + Vector2(-5, 3)]), Color(0.16, 0.3, 0.16))
			draw_rect(Rect2(c + Vector2(-1, 3), Vector2(2, 3)), Color(0.3, 0.2, 0.1))
		elif g.kind(i) == "raven":
			draw_polyline(PackedVector2Array([c + Vector2(-6, -2), c + Vector2(-2, 1), c + Vector2(0, -1), c + Vector2(2, 1), c + Vector2(6, -2)]), Color(0.05, 0.04, 0.06), 2)
		else:
			draw_string(f, c + Vector2(-5, 4), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.45, 0.36, 0.25))
	# arrow from start to square 1
	draw_line(Vector2(22, 34), square_pos(0) + Vector2(0, 8), Color(0.6, 0.5, 0.3), 1)
	# legal targets glow
	var legal := g.legal() if (g.turn == 0 and g.roll > 0 and not g.over) else []
	for k in legal:
		var t := g.target(k)
		if t < RavenGame.HOME:
			var tc := square_pos(t)
			draw_rect(Rect2(tc - Vector2(SQ / 2 + 1, SQ / 2 + 1), Vector2(SQ + 2, SQ + 2)), Color(1, 0.85, 0.4, 0.5 + 0.3 * sin(_pulse * 6.0)), false, 2)
	# pawns
	for side in 2:
		for k in 2:
			var p := _pawn_pos(side, k)
			var base := Color(0.92, 0.88, 0.78) if side == 0 else Color(0.62, 0.12, 0.12)
			draw_circle(p + Vector2(0, 2), 5.0, Color(0, 0, 0, 0.4))
			draw_circle(p, 5.0, base.darkened(0.5))
			draw_circle(p, 4.0, base)
			draw_circle(p + Vector2(-1.5, -1.5), 1.5, base.lightened(0.4))
			if side == 0 and k in legal:
				draw_arc(p, 7.5 + sin(_pulse * 6.0), 0, TAU, 20, Color(1, 0.85, 0.4), 1.5)
	# the die
	var dp := Vector2(size.x - 40, size.y - 40)
	var face := _face if _tumble > 0.0 else (g.roll if g.roll > 0 else _face)
	var rot := sin(_pulse * 30.0) * 0.3 if _tumble > 0.0 else 0.0
	draw_set_transform(dp + Vector2(12, 12), rot, Vector2.ONE)
	draw_rect(Rect2(Vector2(-12, -10), Vector2(24, 24)), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(Vector2(-12, -12), Vector2(24, 24)), Color(0.88, 0.84, 0.74))
	draw_rect(Rect2(Vector2(-12, -12), Vector2(24, 24)), Color(0.35, 0.28, 0.2), false, 1)
	var pips := {1: [Vector2.ZERO], 2: [Vector2(-5, -5), Vector2(5, 5)], 3: [Vector2(-5, -5), Vector2.ZERO, Vector2(5, 5)],
		4: [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, 5), Vector2(5, 5)], 5: [Vector2(-5, -5), Vector2(5, -5), Vector2.ZERO, Vector2(-5, 5), Vector2(5, 5)],
		6: [Vector2(-5, -6), Vector2(5, -6), Vector2(-5, 0), Vector2(5, 0), Vector2(-5, 6), Vector2(5, 6)]}
	for pp in pips[clampi(face, 1, 6)]: draw_circle(pp, 2.0, Color(0.5, 0.08, 0.08) if face == 6 else Color(0.12, 0.08, 0.06))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_string(f, dp + Vector2(-26, -4), "내 말" if g.turn == 0 else "상대", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.92, 0.88, 0.78) if g.turn == 0 else Color(0.9, 0.4, 0.4))

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and ui and ui.g:
		var g := ui.g
		if g.turn != 0 or g.roll == 0:
			if g.turn == 0 and g.roll == 0 and not g.over: ui._player_roll()
			return
		for k in g.legal():
			if _pawn_pos(0, k).distance_to(e.position) < 9.0:
				ui._player_move(k); accept_event(); return

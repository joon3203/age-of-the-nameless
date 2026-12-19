extends Camera2D
class_name Cam
## Follow camera with light smoothing, screen-shake, and per-area limits.
var target: Node2D
var _shake := 0.0
var _shake_t := 0.0

func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 7.0

func shake(a: float, d: float) -> void:
	_shake = max(_shake, a); _shake_t = max(_shake_t, d)

func set_area_rect(r: Rect2) -> void:
	limit_left = int(r.position.x); limit_top = int(r.position.y)
	limit_right = int(r.end.x); limit_bottom = int(r.end.y)
	# small interiors: centre them instead of pinning to a corner
	# interiors were laid out for a smaller view: zoom in so a room fills the screen
	var small := r.size.x < 600 and r.size.y < 400
	zoom = Vector2.ONE * (1.5 if small else 1.0)
	var vs := get_viewport_rect().size / zoom
	if r.size.x < vs.x:
		var pad := int((vs.x - r.size.x) / 2)
		limit_left -= pad; limit_right += pad
	if r.size.y < vs.y:
		var pad2 := int((vs.y - r.size.y) / 2)
		limit_top -= pad2; limit_bottom += pad2

func _process(delta: float) -> void:
	if target: global_position = target.global_position + Vector2(0, -8)
	if _shake_t > 0.0:
		_shake_t -= delta
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
		if _shake_t <= 0.0:
			offset = Vector2.ZERO; _shake = 0.0

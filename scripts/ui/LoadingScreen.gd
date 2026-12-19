extends CanvasLayer
class_name LoadingScreen
## Shown while the world is built (new game, loading a save): the title, a line of what is happening, a random tip.
## The build is synchronous, so the screen is drawn once before it starts and fades away after.
const TIPS := [
	"남문 길을 끝까지 따라가면 소금곶 항구가 나온다. 바다까마귀호를 타면 섬으로 갈 수 있다.",
	"엘린의 재단소에서 머리를 바꾸고, 캐릭터 메뉴의 옷장에서 겉모습·모자·염색을 고를 수 있다.",
	"의회는 사흘마다 10시에 열린다. 의사당 방청석은 누구에게나 열려 있다.",
	"단과대학 강의실의 시간표를 보면 어느 교수가 언제 강의하는지 알 수 있다.",
	"도서관의 책은 처음 읽을 때만 배움이 된다. 서가는 여섯 개다.",
	"까마귀 길: 혼자 선 상대 말에 딱 멈추면 잡는다. 세계수 칸은 안전하다.",
	"해가 지면 망자들이 깨어난다. 스케겐의 고분은 밤에 특히 위험하다.",
	"엘프 야영지는 서쪽 길에서 북쪽으로 난 숲길 끝에 있다.",
	"★ 표시가 붙은 대화는 의뢰나 사건이다. 일지(Tab)에서 진행을 확인할 수 있다.",
	"불곰은 먼저 건드리지 않으면 덤비지 않는다.",
]
var root: Control

func _init(what: String) -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var bg := ColorRect.new(); bg.color = Color(0.05, 0.035, 0.06); bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var moon := Panel.new(); moon.size = Vector2(44, 44); moon.position = Vector2(398, 24)
	var ms := StyleBoxFlat.new(); ms.bg_color = Color(0.6, 0.16, 0.14, 0.55); ms.set_corner_radius_all(22); ms.shadow_color = Color(0.7, 0.15, 0.1, 0.25); ms.shadow_size = 10
	moon.add_theme_stylebox_override("panel", ms); root.add_child(moon)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = Vector2(40, 70); v.size = Vector2(400, 130); v.add_theme_constant_override("separation", 10)
	root.add_child(v)
	var t := UIKit.label("무명인의 시대", 24, UIKit.C_GOLD); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", UIKit.font_bold())
	v.add_child(t)
	var w := UIKit.label(what + " …", 13, UIKit.C_TEXT); w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(w)
	var bar := ColorRect.new(); bar.color = Color(0.55, 0.42, 0.24); bar.custom_minimum_size = Vector2(400, 1)
	v.add_child(bar)
	var tip := UIKit.label("도움말: " + TIPS[randi() % TIPS.size()], 11, UIKit.C_DIM)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(400, 0)
	v.add_child(tip)
	root.scale = Vector2.ONE * G.UI_SCALE

## Draw the screen before the (blocking) build starts.
func shown() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

func finish() -> void:
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)

extends Modal
class_name FishingUI
## Fishing minigame: pick bait → wait for the bob → strike in time → keep the hook inside the fish zone.
## Short (≤ ~12 s), readable, and a miss only costs a little time (bait is kept on an early strike).
var phase := "setup"      # setup, wait, bite, reel, done
var t := 0.0
var bite_at := 0.0
var window := 0.7
var fish := ""
var kind := ""
var zone := 0.5; var zone_w := 0.3; var zone_v := 0.0
var hook := 0.2; var hook_v := 0.0
var progress := 0.3
var bar: Control
var status: Label
var _held := false

var deep := false
## From Sten's restored boat: deeper water, bigger fish.
static func open_deep() -> void:
	if not Inv.has("rod"): return
	var m := FishingUI.new("배 위에서 낚시", Vector2(300, 0)); m.deep = true
	G.hud.open_modal(m)

static func open() -> void:
	if not Fishing.can_fish_here():
		Bus.say("물가에 서야 낚시를 할 수 있다.", "info"); return
	if not Inv.has("rod"):
		Bus.say("낚싯대가 없다. 강변의 어부 스텐이나 잡화점에서 구하자.", "info"); return
	var m := FishingUI.new("낚시", Vector2(300, 0))
	G.hud.open_modal(m)

func _ready() -> void:
	super._ready()
	kind = "deep" if deep else Fishing.water_kind(G.player.global_position)
	_setup()

func _setup() -> void:
	phase = "setup"
	await clear_body(false)
	var place := {"river":"강","pond":"연못","deep":"깊은 강 (배 위)","dock":"부두 끝"}.get(kind, "물가")
	text("%s · %s · %s" % [place, Clock.time_str(), {"clear":"맑음","rain":"비","snow":"눈","fog":"안개"}.get(Clock.weather, Clock.weather)])
	if WS.fact("river_trouble") and not WS.fact("river_clean") and kind == "river":
		text("[color=#c08070]강물이 탁하다. 입질이 뜸할 것 같다.[/color]")
	var bs := Fishing.usable_baits()
	if not (Fishing.bait in bs): Fishing.bait = ""
	text("미끼: [color=#f0c860]%s[/color]" % (Fishing.cfg().bait.get(Fishing.bait, "없음 (입질이 드물다)")))
	for b in bs:
		var bb: String = b
		if bb == Fishing.bait: continue
		option("미끼 바꾸기 → %s%s" % [Fishing.cfg().bait.get(bb, "없음"), (" ×%d" % Inv.count(bb)) if bb != "" else ""], func(): Fishing.bait = bb; _setup())
	option("낚싯줄을 던진다 (Space로 챔질)", _cast)
	option("그만둔다", close)

func _cast() -> void:
	await clear_body(false)
	phase = "wait"; t = 0.0
	fish = Fishing.roll(kind, Fishing.bait)
	bite_at = randf_range(1.6, 4.2) if fish != "" else randf_range(5.0, 6.0)
	window = 0.75 + Fishing.level("fishing") * 0.015
	status = UIKit.label("찌를 지켜본다...", 12, UIKit.C_TEXT); add(status)
	text("[color=#8a8078]찌가 '!'로 바뀌면 Space. 너무 빨리 당기면 놓친다.[/color]")
	option("줄을 거둔다", func(): Clock.advance(5); _setup())

func _process(delta: float) -> void:
	if phase in ["setup", "done", "hooking"]: return
	t += delta
	var pressed := Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var just := pressed and not _held
	_held = pressed
	match phase:
		"wait":
			status.text = "찌를 지켜본다" + ".".repeat(int(t * 2) % 4)
			if just:
				_result("너무 빨리 당겼다. 물고기가 놀라 달아났다.", false, false); return
			if t >= bite_at:
				if fish == "":
					_result("입질이 없다. 장소나 시간, 미끼를 바꿔 보자.", false, true); return
				phase = "bite"; t = 0.0; status.text = "!  !  !"; status.add_theme_color_override("font_color", UIKit.C_GOLD)
				Sfx.play("alert", 0.05, -6)
		"bite":
			if just: _start_reel(); return
			if t > window: _result("놓쳤다! 챔질이 늦었다.", false, true)
		"reel":
			var d := Fishing.difficulty(fish)
			zone_v += randf_range(-1.0, 1.0) * (1.6 + d * 3.0) * delta
			zone_v = clamp(zone_v, -0.45 - d * 0.4, 0.45 + d * 0.4)
			zone = clamp(zone + zone_v * delta, zone_w / 2, 1.0 - zone_w / 2)
			if zone <= zone_w / 2 or zone >= 1.0 - zone_w / 2: zone_v = -zone_v * 0.6
			hook_v += (1.9 if pressed else -1.6) * delta
			hook_v = clamp(hook_v, -0.9, 0.9)
			hook = clamp(hook + hook_v * delta, 0.0, 1.0)
			if hook <= 0.0 or hook >= 1.0: hook_v *= -0.3
			var inside: bool = abs(hook - zone) <= zone_w / 2
			progress += (0.34 if inside else -0.22) * delta
			bar.queue_redraw()
			if progress >= 1.0: _land()
			elif progress <= 0.0: _result("줄이 느슨해지며 물고기가 빠져나갔다.", false, true)
			elif t > 14.0: _result("물고기가 지쳐 바늘을 털어냈다.", false, true)

func _start_reel() -> void:
	phase = "hooking"   # paused while the panel is rebuilt
	await clear_body()
	t = 0.0; progress = 0.32; hook = 0.2; hook_v = 0.0
	status = UIKit.label("", 12, UIKit.C_TEXT); add(status)
	var d := Fishing.difficulty(fish)
	zone_w = clamp(0.42 - d * 0.28, 0.14, 0.4); zone = 0.5; zone_v = 0.0
	status.text = "걸렸다! Space를 누르고 있으면 바늘(흰 선)이 오른쪽으로 — 초록 구역 안에 유지"
	status.add_theme_font_size_override("font_size", 10)
	bar = Control.new(); bar.custom_minimum_size = Vector2(270, 34); add(bar)
	bar.draw.connect(_draw_bar)
	text("[color=#8a8078]아래 막대가 다 차면 낚는다. 비우면 놓친다.[/color]")
	phase = "reel"

func _draw_bar() -> void:
	var w := 270.0
	# water track in a dark rim, the safe stretch lit along its top, the hook as a bright float
	bar.draw_rect(Rect2(-1, 5, w + 2, 16), Color(0.04, 0.03, 0.07))
	bar.draw_rect(Rect2(0, 6, w, 14), Color(0.10, 0.19, 0.30))
	bar.draw_rect(Rect2(0, 6, w, 3), Color(0.07, 0.14, 0.24))
	var zx: float = (zone - zone_w / 2) * w
	bar.draw_rect(Rect2(zx, 6, zone_w * w, 14), Color(0.30, 0.68, 0.42))
	bar.draw_rect(Rect2(zx, 6, zone_w * w, 2), Color(0.62, 0.92, 0.62))
	bar.draw_rect(Rect2(zx, 18, zone_w * w, 2), Color(0.18, 0.46, 0.30))
	bar.draw_rect(Rect2(hook * w - 3, 2, 6, 22), Color(0.10, 0.06, 0.10))
	bar.draw_rect(Rect2(hook * w - 2, 3, 4, 20), Color(1.0, 0.93, 0.66))
	bar.draw_rect(Rect2(hook * w - 2, 3, 4, 5), Color(0.92, 0.32, 0.28))
	bar.draw_rect(Rect2(-1, 25, w + 2, 8), Color(0.04, 0.03, 0.07))
	bar.draw_rect(Rect2(0, 26, w, 6), Color(0.13, 0.10, 0.17))
	var pw: float = w * clamp(progress, 0.0, 1.0)
	bar.draw_rect(Rect2(0, 26, pw, 6), Color(0.88, 0.69, 0.25))
	bar.draw_rect(Rect2(0, 27, pw, 1), Color(1.0, 0.94, 0.69))
	bar.draw_rect(Rect2(0, 31, pw, 1), Color(0.63, 0.45, 0.11))

func _land() -> void:
	phase = "done"
	Fishing.consume_bait()
	Clock.advance(float(Fishing.cfg().attempt_minutes))
	var sz := Fishing.land(fish)
	await clear_body(false)
	var f: Dictionary = Fishing.cfg().fish[fish]
	add(_fish_icon("fish_" + fish))
	text("[color=#9fe870]%s[/color] — %dcm\n[color=#8a8078]%s[/color]" % [f.name, sz, f.desc])
	_after()

func _result(msg: String, _ok: bool, used_bait: bool) -> void:
	phase = "done"
	if used_bait: Fishing.consume_bait()
	Clock.advance(float(Fishing.cfg().attempt_minutes))
	Fishing.add_hobby("fishing", 0.6)
	if used_bait and fish == "" and randf() < 0.08:
		Inv.add("junk_boot"); msg += "\n…대신 낡은 장화가 걸려 올라왔다."
	await clear_body(false)
	text(msg)
	_after()

func _after() -> void:
	option("한 번 더", _setup)
	option("그만둔다", close)

func _fish_icon(id: String) -> Control:
	var tr := TextureRect.new(); tr.texture = G.icon(id); tr.custom_minimum_size = Vector2(32, 32)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return tr

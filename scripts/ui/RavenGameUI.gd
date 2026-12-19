extends Modal
class_name RavenGameUI
## The "까마귀 길" board on a tavern table: a painted wooden board, a loop of squares, World Trees and Ravens,
## bone-white pawns (you) and blood-red pawns (them), a tumbling die. Click a glowing pawn (or its button).
## Optional stake (in-game gold, capped, few per day) — never a main income.
var g: RavenGame
var opp := ""
var prof := {}
var stake := 0
var board: RavenBoard
var info: Label
var log_lbl: Label
var roll_btn: Button
var move_box: HBoxContainer
var _ai_t := -1.0
var _ai_phase := ""

static func cfg() -> Dictionary: return DB.d.get("ravengame", {})

static func open_with(opp_id: String, prof_key := "") -> void:
	var p: Dictionary = cfg().opponents.get(prof_key if prof_key != "" else opp_id, cfg().opponents["guest"])
	var title: String = "까마귀 길 — " + (DB.npc(opp_id).get("name", "여관 손님") if opp_id != "" else "연습 상대")
	var m := RavenGameUI.new(title, Vector2(340, 0)); m.opp = opp_id; m.prof = p
	G.hud.open_modal(m)

func _ready() -> void:
	super._ready()
	_setup()

func _setup() -> void:
	await clear_body()
	text("[color=#c8b898]%s[/color]" % cfg().rules)
	if not prof.is_empty(): text("상대: %s" % prof.get("style", ""))
	var used := WS.counter("raven_bets_%d" % Clock.day())
	var cap := int(cfg().get("bet_per_day", 3))
	if not prof.get("needs_stake", false):
		option("그냥 한 판 (판돈 없음)", func(): _start(0))
	for s in cfg().get("stakes", [5, 10]):
		var ss: int = s
		option("판돈 %dG를 건다%s" % [ss, " — 오늘은 그만" if used >= cap else ""], func(): _start(ss), Inv.gold < ss or used >= cap)
	option("그만둔다", close)

func _start(s: int) -> void:
	stake = s
	if s > 0: WS.bump("raven_bets_%d" % Clock.day()); Inv.add_gold(-s)
	g = RavenGame.new()
	g.turn = 0 if randf() < 0.5 or opp == "" else 1
	await clear_body()
	info = UIKit.label("", 10, UIKit.C_TEXT, true); add(info)
	board = RavenBoard.new(); board.ui = self; board.custom_minimum_size = Vector2(320, 176); add(board)
	log_lbl = UIKit.label("", 10, UIKit.C_DIM, true); add(log_lbl)
	var row := UIKit.hbox(4); add(row)
	roll_btn = UIKit.button("주사위를 굴린다", _player_roll); roll_btn.custom_minimum_size = Vector2(110, 0); row.add_child(roll_btn)
	move_box = UIKit.hbox(4); row.add_child(move_box)
	_refresh()
	if g.turn == 1: _ai_t = 0.7; _ai_phase = "roll"

func _refresh() -> void:
	if g == null: return
	board.queue_redraw()
	for c in move_box.get_children(): c.queue_free()
	var mine := not g.over and g.turn == 0
	roll_btn.disabled = not mine or g.roll > 0
	if mine and g.roll > 0:
		for k in g.legal():
			var kk: int = k
			var t := g.target(kk)
			var lab := "말 %d → %s" % [kk + 1, "집" if t >= RavenGame.HOME else "%d칸" % (t + 1)]
			if t < RavenGame.HOME and g.kind(t) == "raven": lab += " (까마귀!)"
			elif t < RavenGame.HOME and g.kind(t) == "tree": lab += " (세계수)"
			move_box.add_child(UIKit.button(lab, func(): _player_move(kk)))
	if g.over:
		info.text = "끝!"
	elif g.turn == 0:
		info.text = "내 차례 — %s" % ("주사위를 굴리자" if g.roll == 0 else "빛나는 말을 골라 %d칸" % g.roll)
	else:
		info.text = "상대 차례…"
	info.text += "    (집: 나 %d/2 · 상대 %d/2)" % [_home(0), _home(1)]

func _home(side: int) -> int:
	var n := 0
	for v in g.pos[side]: if v >= RavenGame.HOME: n += 1
	return n

func _player_roll() -> void:
	if g.over or g.turn != 0 or g.roll > 0: return
	await board.tumble()
	g.throw_die()
	Sfx.play("pick", 0.2, -6)
	_refresh()

func _player_move(k: int) -> void:
	if g.over or g.turn != 0 or not (k in g.legal()): return
	var again := g.move(k)
	_say(0, again)
	_refresh()
	if g.over: _finish()
	elif g.turn == 1: _ai_t = 0.8; _ai_phase = "roll"

func _say(side: int, again: bool) -> void:
	var who := "나" if side == 0 else "상대"
	var t := ""
	if "capture" in g.last: t = "%s: 잡았다! 말 하나를 출발점으로 돌려보냈다." % who; Sfx.play("hit", 0.1, -8)
	elif g.last == "tree": t = "%s: 세계수 아래 — 안전, 한 번 더!" % who
	elif "raven" in g.last: t = "%s: 까마귀가 덮쳐 세 칸 뒤로." % who; Sfx.play("crow", 0.1, -10)
	elif g.last == "home": t = "%s: 말 하나가 집에 들어왔다." % who; Sfx.play("coin", 0.1, -8)
	if again and t == "": t = "%s: 6! 한 번 더." % who
	if t != "": log_lbl.text = t

func _process(delta: float) -> void:
	if _ai_t < 0.0 or g == null or g.over: return
	_ai_t -= delta
	if _ai_t > 0.0: return
	if _ai_phase == "roll":
		_ai_t = -1.0
		await board.tumble()
		g.throw_die(); Sfx.play("pick", 0.2, -8)
		_refresh()
		_ai_t = 0.6; _ai_phase = "move"
	elif _ai_phase == "move":
		_ai_t = -1.0
		var k := RavenGame.choose(g, float(prof.get("aggression", 1.0)), float(prof.get("caution", 1.0)), float(prof.get("noise", 0.0)))
		var again := false
		if k >= 0: again = g.move(k)
		else: g.pass_turn()
		_say(1, again)
		_refresh()
		if g.over: _finish()
		elif g.turn == 1: _ai_t = 0.7; _ai_phase = "roll"

func _finish() -> void:
	var w := g.winner
	Clock.advance(30)
	WS.bump("raven_games")
	var line := ""
	if w == 0:
		WS.bump("raven_wins")
		if stake > 0: Inv.add_gold(stake * 2)
		line = prof.get("lose_line", "졌군!")
	else: line = prof.get("win_line", "내가 이겼어.")
	if opp != "":
		var key := "raven_%s" % opp
		WS.bump(key)
		var kd := Children.kid(opp)
		if not kd.is_empty(): kd.bond = min(100, int(kd.bond) + 4); kd.last_seen = Clock.day(); kd.edu["letters"] = int(kd.edu.get("letters", 0)) + 1
		var d := {"aff":2} if w == 0 else {"aff":1}
		if w == 0 and prof.get("respects_win", false): d["respect"] = 3
		Social.change(opp, d, "", "")
		if WS.counter(key) == 3: Social.change(opp, {"aff":4,"trust":3}, "까마귀 길 단골 상대가 됐다", "rival_game")
	await clear_body(false)
	text("%s" % ("[color=#9fe870]승리![/color] 내 말이 먼저 집에 들어왔다." if w == 0 else "[color=#ff9a80]패배[/color] — 상대가 먼저 들어왔다."))
	if stake > 0: text("판돈: %s" % ("+%dG" % stake if w == 0 else "-%dG" % stake))
	if opp != "": text("%s: \"%s\"" % [DB.npc(opp).name, line])
	option("한 판 더", _setup)
	option("그만둔다", close)

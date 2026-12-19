extends RefCounted
class_name LessonUI
## Magic lesson: watch the rune sequence, then repeat it. Longer sequences as you advance.

static func open(npc: Node) -> void:
	var m := Modal.new("카엘의 수업", Vector2(300, 0))
	m.closable = false
	G.hud.open_modal(m)
	var n := 3 + Prof.rank("mage") + Prof.count("lessons") / 2
	var seq := []
	for i in n: seq.append(randi() % 4)
	_show(m, npc, seq, 0)

static func _show(m: Modal, npc: Node, seq: Array, i: int) -> void:
	await m.clear_body()
	var names := ["ᚠ 페후", "ᚢ 우루즈", "ᚦ 투리사즈", "ᚨ 안수즈"]
	m.text("\"룬의 순서를 기억해라.\" (%d개)" % seq.size())
	var row := UIKit.hbox(4); m.add(row)
	for k in 4:
		var l := UIKit.label(names[k], 12, UIKit.C_DIM); row.add_child(l)
		if i < seq.size() and seq[i] == k: l.add_theme_color_override("font_color", Color(0.75, 0.65, 1.0))
	if i < seq.size():
		Sfx.play("rune", 0.0, -6)
		await m.get_tree().create_timer(0.7).timeout
		if is_instance_valid(m): _show(m, npc, seq, i + 1)
	else:
		_input(m, npc, seq, [])

static func _input(m: Modal, npc: Node, seq: Array, got: Array) -> void:
	await m.clear_body()
	var names := ["ᚠ 페후", "ᚢ 우루즈", "ᚦ 투리사즈", "ᚨ 안수즈"]
	m.text("순서대로 누르시오 (%d/%d)" % [got.size(), seq.size()])
	for k in 4:
		var kk: int = k
		m.option(names[k], func():
			got.append(kk)
			if got[got.size() - 1] != seq[got.size() - 1]: _end(m, npc, false)
			elif got.size() == seq.size(): _end(m, npc, true)
			else: _input(m, npc, seq, got))

static func _end(m: Modal, npc: Node, ok: bool) -> void:
	await m.clear_body()
	Clock.advance(120)
	if ok:
		Prof.bump("lessons")
		Prof.add_xp("mage", 6.0, "int")
		Social.change(npc.id, {"trust":4,"respect":2}, "수업을 훌륭히 따라왔다", "lesson")
		var ls: Array = DB.d.spells.lessons
		for l in ls:
			if Prof.count("lessons") > int(l.after) * 2 and not (l.rune in Magic.runes):
				Magic.learn_rune(l.rune); break
		m.text("\"좋아! 룬이 네 안에 자리 잡는 게 보인다.\"")
	else:
		Prof.add_xp("mage", 2.0, "int")
		m.text("\"아깝군. 다시 해 보자.\" (수업 이수로 인정되지 않음)")
	m.option("수업을 마친다", m.close)

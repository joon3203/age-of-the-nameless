extends RefCounted
class_name ResearchUI
## Deduction experiment: pick one option per variable; result says how many match the hidden truth.
## Options in a zero-hit trial are auto-crossed; solve in few trials for a high-quality paper.

static func open() -> void:
	var m := Modal.new("연구 책상", Vector2(380, 0))
	G.hud.open_modal(m)
	_list(m)

static func _list(m: Modal) -> void:
	await m.clear_body()
	m.text("연구 자료: [color=#a0c8ff]%.1f[/color] (도서관 열람·강의·현장 관찰로 모은다)\n[color=#8a8078]주제를 고르고 변인을 바꿔 실험하라. 일치한 변인 수만 알려준다.[/color]" % Research.notes)
	if WS.fact("mutation_research_banned"):
		m.text("[color=#ff8070]시의회의 '변이 생물 연구 제한령'으로 일부 주제가 금지되었다.[/color]")
	var topics := Research.available_topics()
	if topics.is_empty(): m.text("지금 연구할 수 있는 주제가 없다. (현장 관찰로 새 주제가 열린다)")
	for id in topics:
		var t := Research.topic_def(id)
		var st: Dictionary = Research.topics.get(id, {})
		var tid: String = id
		m.option("[%s] %s  (시도 %d)" % [t.field, t.name, st.get("trials", []).size()], func(): _topic(m, tid, []))
	var locked := []
	for id in DB.d.research.topics:
		if not (id in topics) and not Research._published(id): locked.append(DB.d.research.topics[id].name)
	if not locked.is_empty():
		m.text("[color=#6a6058]잠긴 주제: %s[/color]" % ", ".join(locked))
	m.option("닫기", m.close)

static func _topic(m: Modal, id: String, picks: Array) -> void:
	await m.clear_body()
	var t := Research.topic_def(id)
	var st := Research.state(id)
	if picks.is_empty():
		for v in t.vars: picks.append(0)
	m.text("[color=#f0c860]%s[/color] — %s\n실험 1회: 자료 %.1f 소모 · 45분 · 보유 %.1f" % [t.name, t.field, Research.trial_cost(id), Research.notes])
	var crossed := _crossed(st, t)
	for i in t.vars.size():
		var row := UIKit.hbox(3); m.add(row)
		row.add_child(UIKit.label(t.vars[i].name, 12, UIKit.C_DIM))
		for k in t.vars[i].options.size():
			var ii: int = i; var kk: int = k
			var label: String = t.vars[i].options[k]
			if crossed.has("%d_%d" % [i, k]): label = "×" + label
			var b := UIKit.button(label, func():
				picks[ii] = kk; _topic(m, id, picks))
			if int(picks[i]) == k: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
			if crossed.has("%d_%d" % [i, k]): b.add_theme_color_override("font_color", Color(0.5, 0.42, 0.4))
			row.add_child(b)
	var hist := ""
	for tr in st.trials:
		var names := []
		for i in tr.pick.size(): names.append(t.vars[i].options[int(tr.pick[i])])
		hist += "· %s → [color=%s]%d/3 일치[/color]\n" % [" / ".join(names), "#9fe870" if tr.hits == 3 else ("#f0c860" if tr.hits > 0 else "#ff8070"), tr.hits]
	if hist != "": m.text(hist)
	var btn := UIKit.button("실험한다", func():
		var r := Research.run_trial(id, picks)
		if r < 0: Bus.say("연구 자료가 부족하다.", "bad"); return
		Sfx.play("magic" if r < 3 else "level")
		if r == 3:
			await m.clear_body()
			m.text("[color=#9fe870]가설이 입증되었다![/color] 논문 「%s」 완성.\n대학 강의실 연단에서 발표하면 연구비와 명성을 얻는다." % t.paper)
			m.option("닫기", m.close)
		else:
			_topic(m, id, picks), Research.notes < Research.trial_cost(id))
	m.add(btn)
	m.option("주제 목록", func(): _list(m))
	m.option("닫기", m.close)

static func _crossed(st: Dictionary, t: Dictionary) -> Dictionary:
	var out := {}
	for tr in st.trials:
		if int(tr.hits) == 0:
			for i in tr.pick.size(): out["%d_%d" % [i, int(tr.pick[i])]] = true
	return out

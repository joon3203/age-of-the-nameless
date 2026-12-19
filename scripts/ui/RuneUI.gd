extends RefCounted
class_name RuneUI
## Rune circle: combine an element rune with a form rune to discover spells. Failure backfires.

static func open() -> void:
	var m := Modal.new("룬 서클", Vector2(320, 0))
	G.hud.open_modal(m)
	_render(m, "", "")

static func _render(m: Modal, el: String, form: String) -> void:
	await m.clear_body()
	var R: Dictionary = DB.d.spells.runes
	m.text("마력 %d/%d · 마법 숙련 %d%s\n[color=#8a8078]원소 룬 + 형태 룬을 조합해 새 주문을 찾는다. 높은 단계일수록 실패 시 역류가 크다.[/color]" % [P.mana, P.max_mana(), Prof.level("mage"), "" if Prof.in_slot("mage") else " (비전공: 한계 15)"])
	var r1 := UIKit.hbox(3); m.add(r1); r1.add_child(UIKit.label("원소", 12, UIKit.C_DIM))
	for k in ["arcane", "fire", "frost", "wind"]:
		var kk: String = k
		var b := UIKit.button(R[k].name, func(): _render(m, kk, form), not (k in Magic.runes))
		if el == k: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
		r1.add_child(b)
	var r2 := UIKit.hbox(3); m.add(r2); r2.add_child(UIKit.label("형태", 12, UIKit.C_DIM))
	for k in ["bolt", "nova", "ward"]:
		var kk: String = k
		var b := UIKit.button(R[k].name, func(): _render(m, el, kk))
		if form == k: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
		r2.add_child(b)
	var known := []
	for id in Magic.known: known.append(Magic.spell(id).name)
	m.text("아는 주문: " + (", ".join(known) if not known.is_empty() else "없음"))
	m.text("[color=#8a8078]잠긴 원소 룬은 수업(카엘)이나 마법서로 배운다.[/color]")
	var go := UIKit.button("조합 실험", func():
		var r := Magic.experiment(el, form)
		Bus.say(r.text, "good" if r.ok else "bad")
		Clock.advance(30)
		_render(m, el, form), el == "" or form == "")
	m.add(go)
	m.option("닫기", m.close)

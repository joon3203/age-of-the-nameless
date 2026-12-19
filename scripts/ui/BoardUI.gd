extends RefCounted
class_name BoardUI
## Hunter guild board: take contracts, track progress, turn in for reward.

static func open() -> void:
	var m := Modal.new("헌터 길드 의뢰 게시판", Vector2(360, 0))
	G.hud.open_modal(m)
	_render(m)

static func _render(m: Modal) -> void:
	await m.clear_body()
	m.text("등급: [color=#f0c860]%s[/color] · 진행 중 %d/%d · 숲 위험도 %.1f" % [Prof.rank_name("hunter"), Contracts.active.size(), int(DB.bal("max_active_contracts", 3)), WS.danger()])
	if Prof.rank("hunter") < 0:
		m.text("[color=#8a8078]미등록자도 E급 의뢰는 받을 수 있다. 길드장 토르비에른에게 등록하면 숙련도 한계가 풀린다.[/color]")
	var sc := UIKit.scroll(Vector2(340, 160)); var v := UIKit.vbox(3); sc.add_child(v); m.add(sc)
	for c in Contracts.active:
		var done := Contracts.is_done(c)
		var proof := (" · 증거: %s ×%d" % [DB.item_name(c.proof), c.need]) if c.proof != "" else ""
		v.add_child(UIKit.rich("[color=%s]◆ %s[/color] (%d/%d)%s\n[color=#8a8078]%s[/color]" % ["#9fe870" if done else "#f0e0b0", c.name, c.have, c.need, proof, Contracts.track_hint(c)], 330))
		if done:
			var uid := int(c.uid)
			v.add_child(UIKit.button("   보고하고 보상 %dG 받기" % c.reward, func():
				var exam: String = DB.d.contracts.get(c.id, {}).get("exam", "")
				if Contracts.turn_in(uid) and exam != "": Prof.bump(exam); Bus.say("실기 시험 통과!", "good")
				_render(m)))
	if not Contracts.board.is_empty():
		v.add_child(UIKit.label("— 새 의뢰 —", 10, UIKit.C_DIM, true))
	for c in Contracts.board:
		var can := Contracts.can_take(c)
		var tier_name: String = ["E","D","C","B"][min(3, int(c.tier))]
		v.add_child(UIKit.rich("[color=#f0c860]%s[/color] [color=#8a8078][%s급 · %s][/color] 보상 %dG\n%s" % [c.name, tier_name, DB.bal("zones", {}).get(c.zone, {}).get("name", ""), c.reward, c.desc], 330))
		var uid2 := int(c.uid)
		var hb := UIKit.hbox(4); v.add_child(hb)
		hb.add_child(UIKit.button("   수락" if can else "   (등급 부족 또는 진행 중 의뢰 초과)", func():
			Contracts.accept(uid2); _render(m), not can))
		var shut: bool = c.get("haggle_shut", false) or int(c.get("haggled", 0)) >= 3
		hb.add_child(UIKit.button("값을 흥정한다" if not shut else "흥정 끝", func():
			var r := Contracts.haggle(uid2)
			if r.begins_with("up:"): Bus.say("의뢰인이 한숨을 쉰다. \"좋소, %sG 더 얹지.\"" % r.substr(3), "good")
			elif r == "down": Bus.say("의뢰인이 얼굴을 붉힌다. \"욕심이 지나치군. 그 값이면 됐소.\" (보상이 조금 깎였다)", "bad")
			_render(m), shut))
	m.option("닫기", m.close)

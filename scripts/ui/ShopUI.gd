extends RefCounted
class_name ShopUI
## Buy/sell with prices from Economy (relation, race bias, danger, supply). Fences take stolen goods; others refuse them.

static func open(shop_id: String) -> void:
	var s: Dictionary = DB.d.shops.get(shop_id, {})
	if s.is_empty(): return
	var owner: String = s.get("owner", shop_id)
	if Merchants.is_closed(shop_id):
		Bus.say("%s — 빚에 몰려 문을 닫았다. (며칠 뒤 다시 연다)" % s.name, "info"); return
	s = s.duplicate(); s["_id"] = shop_id
	var m := Modal.new(s.name, Vector2(380, 0))
	G.hud.open_modal(m)
	_render(m, s, owner)

## A sunk well around a list, so the two columns read as shelves rather than loose rows.
static func _well(c: Control) -> PanelContainer:
	var p := PanelContainer.new(); var sb := UIKit.box("slot", 3)
	sb.content_margin_left = 3; sb.content_margin_right = 2; sb.content_margin_top = 3; sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb); p.add_child(c)
	return p

static func _render(m: Modal, s: Dictionary, owner: String) -> void:
	await m.clear_body()
	var top := UIKit.hbox(6); m.add(top)
	top.add_child(UIKit.label("소지금 %dG" % Inv.gold, 12, UIKit.C_GOLD))
	if P.race == "dwarf" and DB.npc(owner).get("xenophobe", false):
		top.add_child(UIKit.label("(드워프 차별 가격)", 10, UIKit.C_BAD, true))
	var cols := UIKit.hbox(6); m.add(cols)
	# buy column
	var bl := UIKit.vbox(2); var bs := UIKit.scroll(Vector2(178, 146)); bs.add_child(bl)
	var bc := UIKit.vbox(2); bc.add_child(UIKit.label("구매", 12, UIKit.C_GOLD)); bc.add_child(_well(bs)); cols.add_child(bc)
	for id in s.stock:
		var it := DB.item(id)
		var price := Economy.buy_price(id, owner, float(s.buy_markup) * Merchants.mod(str(s.get("_id", owner))))
		var gate: Array = s.get("rank_gate", {}).get(id, [])
		var locked := not gate.is_empty() and Prof.rank(gate[0]) < int(gate[1])
		var fgate: String = str(s.get("fact_gate", {}).get(id, ""))
		if fgate != "" and not WS.fact(fgate): locked = true
		var row := UIKit.hbox(3)
		row.add_child(UIKit.icon(id))
		var b := UIKit.button("%s %dG" % [it.name, price], func():
			if Inv.gold < price: Bus.say("돈이 부족하다", "bad"); return
			Inv.add_gold(-price); Inv.add(id); Sfx.play("coin"); Merchants.bought(str(s.get("_id", owner)), price)
			_render(m, s, owner), locked or Inv.gold < price)
		b.custom_minimum_size = Vector2(150, 0)
		b.tooltip_text = it.get("desc", "") + ("\n[%s %s 이상]" % [Prof.def(gate[0]).name, Prof.def(gate[0]).ranks[int(gate[1])].name] if locked and not gate.is_empty() else "")
		if fgate != "" and not WS.fact(fgate): b.text = "🔒 " + b.text; b.tooltip_text += "\n[신뢰를 더 쌓아야 판다]"
		row.add_child(b); bl.add_child(row)
	# sell column
	var sl := UIKit.vbox(2); var ss := UIKit.scroll(Vector2(178, 146)); ss.add_child(sl)
	var sc := UIKit.vbox(2); sc.add_child(UIKit.label("판매", 12, UIKit.C_GOLD)); sc.add_child(_well(ss)); cols.add_child(sc)
	var fence: bool = s.get("fence", false)
	for id in Inv.items.keys():
		var it := DB.item(id)
		var ok: bool = it.get("type", "") in s.get("buys", []) or id in s.get("buys_ids", [])
		if not ok: continue
		if Inv.equip.weapon == id or Inv.equip.armor == id:
			if Inv.count(id) <= 1: continue
		var stolen_n := int(Inv.stolen.get(id, 0))
		var clean := Inv.count(id) - stolen_n
		if not fence and clean <= 0: continue
		var price := Economy.sell_price(id, owner, float(s.sell_markdown))
		var row := UIKit.hbox(3)
		row.add_child(UIKit.icon(id))
		var lbl := "%s ×%d  %dG" % [it.name, Inv.count(id) if fence else clean, price]
		if stolen_n > 0 and fence: lbl += " (장물)"
		var b := UIKit.button(lbl, func():
			Inv.remove(id); Inv.add_gold(price); Economy.sold(id); Sfx.play("coin"); Merchants.sold_to(str(s.get("_id", owner)), price)
			if s.get("respect", false): Social.change(owner, {"respect":3,"trust":2}, "연구 표본을 넘겼다", "sample"); Social.add_faction("university", 2)
			if s.get("fence", false): Social.add_faction("underworld", 1)
			if owner == "ilianel" and id in ["gel_mut", "crystal"]: Social.add_faction("mages", 1)
			_render(m, s, owner))
		b.custom_minimum_size = Vector2(150, 0); b.tooltip_text = it.get("desc", "")
		row.add_child(b); sl.add_child(row)
	if not fence and not Inv.stolen.is_empty():
		m.add(UIKit.label("훔친 물건은 여기서 팔 수 없다. (장물아비를 찾자)", 10, UIKit.C_DIM, true))
	m.option("닫기", m.close)

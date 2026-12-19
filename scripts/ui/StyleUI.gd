extends RefCounted
class_name StyleUI
## The wardrobe (which owned garment shows, hats, dyes) and the barber (hairstyle and colour), both with a live portrait.
static var _hair := ""
static var _color := ""

static func _owned(kind: String) -> Array:
	var out := []
	for id in Inv.items:
		var it := DB.item(id)
		if kind == "cloth" and it.has("armor") and not it.get("uniform", false): out.append(id)
		elif kind == "hat" and it.get("type", "") == "hat": out.append(id)
		elif kind == "dye" and it.get("type", "") == "dye": out.append(id)
	out.sort_custom(func(a, b): return DB.item_name(a) < DB.item_name(b))
	return out

static func wardrobe(page := "main") -> void:
	var m := Modal.new("옷장", Vector2(270, 0)); G.hud.open_modal(m)
	m.set_portrait(G.player.current_look(), "", "", true)
	var key := Player.dye_key()
	var hat_item: String = str(Inv.equip.get("hat", ""))
	match page:
		"main":
			m.text("겉모습: [color=#f0c860]%s[/color]\n모자: %s · 염색: %s" % [DB.item_name(key) if key != "" else "누더기", DB.item_name(hat_item) if hat_item != "" else "없음",
				"있음" if P.look.get("dyes", {}).has(key) else "없음"])
			m.text("[color=#8a8078]갑옷의 방어력은 그대로 두고, 가진 옷 중 하나를 겉모습으로 입을 수 있다.[/color]")
			m.option("겉모습 고르기 ▸ (%d벌)" % _owned("cloth").size(), func(): m.close(); wardrobe("cloth"))
			m.option("모자 ▸ (%d개)" % _owned("hat").size(), func(): m.close(); wardrobe("hat"))
			m.option("염색 ▸ (염료 %d개)" % _owned("dye").size(), func(): m.close(); wardrobe("dye"))
			m.option("닫기", m.close)
		"cloth":
			m.option("입은 갑옷 그대로 보이기", func(): P.look.erase("wear"); G.player.refresh_look(); m.close(); wardrobe("cloth"), not P.look.has("wear"))
			for id in _owned("cloth"):
				var iid: String = id
				m.option(("● " if key == iid else "") + DB.item_name(iid), func(): P.look["wear"] = iid; G.player.refresh_look(); m.close(); wardrobe("cloth"), key == iid)
			m.option("돌아가기", func(): m.close(); wardrobe())
		"hat":
			m.option("모자를 벗는다", func(): Inv.equip.hat = ""; Bus.inventory_changed.emit(); m.close(); wardrobe("hat"), hat_item == "")
			for id in _owned("hat"):
				var iid: String = id
				m.option(("● " if hat_item == iid else "") + DB.item_name(iid), func(): Inv.equip.hat = iid; Bus.inventory_changed.emit(); m.close(); wardrobe("hat"), hat_item == iid)
			if _owned("hat").is_empty(): m.text("가진 모자가 없다. 재단사 엘린이나 섬의 교역상에게서 살 수 있다.")
			m.option("돌아가기", func(): m.close(); wardrobe())
		"dye":
			if key == "": m.text("물들일 옷을 입고 있지 않다.")
			for id in _owned("dye"):
				var iid: String = id
				m.option("%s 쓰기 (%d개)" % [DB.item_name(iid), Inv.count(iid)], func(): apply_dye(iid); m.close(); wardrobe("dye"), key == "")
			if _owned("dye").is_empty(): m.text("염료가 없다. 엘린의 재단소에서 판다.")
			m.option("돌아가기", func(): m.close(); wardrobe())

## Dye the garment that is currently shown (one dye per garment; soap washes it out).
static func apply_dye(id: String) -> bool:
	var it := DB.item(id)
	var key := Player.dye_key()
	if key == "" or not Inv.has(id):
		Bus.say("물들일 옷을 입고 있지 않다.", "info"); return false
	var dyes: Dictionary = P.look.get("dyes", {}).duplicate()
	if str(it.get("dye", "")) == "": dyes.erase(key)
	else: dyes[key] = it.rgb
	P.look["dyes"] = dyes
	Inv.remove(id)
	if G.player: G.player.refresh_look()
	Sfx.play("pick")
	Bus.say("%s을(를) %s." % [DB.item_name(key), "원래 색으로 빨았다" if str(it.get("dye", "")) == "" else "물들였다"], "good")
	return true

static func barber() -> void:
	_hair = str(P.look.get("hair", "short")); _color = str(P.look.get("hair_color", "brown"))
	_barber_page()

static func _barber_page() -> void:
	var st: Dictionary = DB.d.style
	var styles: Array = st.hair_styles; var colors: Array = st.hair_colors
	var m := Modal.new("이발 — 엘린의 재단소", Vector2(260, 0)); G.hud.open_modal(m)
	m.set_portrait(G.player.current_look({"hair": _hair, "hair_color": _color}))
	var si := 0; var ci := 0
	for i in styles.size():
		if styles[i][0] == _hair: si = i
	for i in colors.size():
		if colors[i][0] == _color: ci = i
	m.text("머리 모양: [color=#f0c860]%s[/color]\n머리 색: [color=#f0c860]%s[/color]" % [styles[si][1], colors[ci][1]])
	var row := UIKit.hbox(3); m.add(row)
	row.add_child(UIKit.button("◀ 모양", func(): _hair = styles[(si - 1 + styles.size()) % styles.size()][0]; m.close(); _barber_page()))
	row.add_child(UIKit.button("모양 ▶", func(): _hair = styles[(si + 1) % styles.size()][0]; m.close(); _barber_page()))
	row.add_child(UIKit.button("◀ 색", func(): _color = colors[(ci - 1 + colors.size()) % colors.size()][0]; m.close(); _barber_page()))
	row.add_child(UIKit.button("색 ▶", func(): _color = colors[(ci + 1) % colors.size()][0]; m.close(); _barber_page()))
	var price := int(st.barber_price)
	var same: bool = _hair == str(P.look.get("hair", "")) and _color == str(P.look.get("hair_color", ""))
	m.option("이렇게 해 주세요 (%dG, 1시간)" % price, func():
		if Inv.gold < price: Bus.say("돈이 부족하다.", "bad"); return
		Inv.add_gold(-price); P.look["hair"] = _hair; P.look["hair_color"] = _color
		m.close()
		G.hud.fade_out_in(func(): Clock.advance(60); G.player.refresh_look(); Bus.say("새 머리가 마음에 든다.", "good")), same or Inv.gold < price)
	m.option("그만둔다", m.close)

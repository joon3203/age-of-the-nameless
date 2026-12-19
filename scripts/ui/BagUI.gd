extends RefCounted
class_name BagUI
## The traveller's satchel (I): a leather bag of pressed pockets instead of a list. Your face and what you wear on the
## left, wax-seal tabs and the pockets in the middle, the chosen thing laid out on the right with what you can do with
## it. Also opens the collector's book of curios, critters and fish you have found.
const CATS := [["all", "전체", "coin_pouch"], ["gear", "장비", "sword_iron"], ["food", "먹을 것", "bread"], ["mat", "재료", "herb"],
	["val", "귀중품·선물", "gem"], ["col", "수집품", "beetle_stag"], ["home", "가구", "fur_chair"], ["etc", "그 밖", "note"]]
const TYPE_NAMES := {"weapon": "무기", "armor": "옷·방어구", "hat": "모자", "dye": "염료", "tool": "도구", "food": "음식", "drink": "마실 것", "potion": "물약",
	"material": "재료", "seed": "씨앗", "bait": "미끼", "valuable": "귀중품", "gift": "선물", "curio": "옛 물건", "critter": "벌레·작은 것", "furniture": "가구",
	"book": "책", "misc": "그 밖", "kit": "손질 도구", "camp": "야영"}
const COLS := 7
const PK := 22
static var cat := "all"
static var sel := ""
static var _m: Modal

static func cat_of(id: String) -> String:
	var t := str(DB.item(id).get("type", ""))
	if t in ["weapon", "armor", "hat", "dye", "tool", "kit", "camp"]: return "gear"
	if t in ["food", "drink", "potion"]: return "food"
	if t in ["material", "seed", "bait"]: return "mat"
	if t in ["valuable", "gift"]: return "val"
	if t in ["curio", "critter"]: return "col"
	if t == "furniture": return "home"
	return "etc"

static func _box(tex: String, m := 4, pad := 2) -> StyleBoxTexture:
	var s := StyleBoxTexture.new(); s.texture = G.tex("ui/" + tex)
	s.texture_margin_left = m; s.texture_margin_right = m; s.texture_margin_top = m; s.texture_margin_bottom = m
	s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad; s.content_margin_bottom = pad
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT; s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT   # the leather grain repeats instead of stretching into blocks
	return s

static func sorted_ids() -> Array:
	var order := CATS.map(func(c): return c[0])
	var ids: Array = Inv.items.keys().filter(func(i): return cat == "all" or cat_of(i) == cat)
	ids.sort_custom(func(a, b):
		var ca := order.find(cat_of(a)); var cb := order.find(cat_of(b))
		return ca < cb if ca != cb else str(DB.item(a).name) < str(DB.item(b).name))
	return ids

static func open() -> void:
	if _m and is_instance_valid(_m) and not _m.is_queued_for_deletion(): return
	_m = Modal.new("", Vector2(456, 246)); _m.close_on_i = true; G.hud.open_modal(_m)
	_m.panel.add_theme_stylebox_override("panel", _box("bag", 10, 10))
	if sel != "" and not Inv.has(sel): sel = ""
	_build(_m)

static func _refresh() -> void:
	if _m and is_instance_valid(_m): _build.call_deferred(_m)

static func _build(m: Modal) -> void:
	if not is_instance_valid(m) or m.is_queued_for_deletion(): return
	for c in m.body.get_children(): c.free()
	m._buttons.clear()
	var ids := sorted_ids()
	if sel == "" or not Inv.has(sel): sel = ids[0] if not ids.is_empty() else ""
	# --- header: name of the bag, coin, collector's book
	var head := UIKit.hbox(6); m.add(head)
	var tl := UIKit.label("여행자의 가방", 12, Color(0.86, 0.74, 0.5)); tl.add_theme_font_override("font", UIKit.font_bold()); head.add_child(tl)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	var gold := UIKit.hbox(2); gold.add_child(UIKit.icon("coin_pouch", 12)); gold.add_child(UIKit.label("%dG" % Inv.gold, 11, UIKit.C_GOLD)); head.add_child(gold)
	var bk := UIKit.button("수집 도감", func(): book()); bk.add_theme_font_size_override("font_size", 10); head.add_child(bk)
	var row := UIKit.hbox(6); m.add(row)
	row.add_child(_left())
	row.add_child(_middle(ids))
	row.add_child(_right())
	m.add(UIKit.key_row([["클릭", "고르기"], ["두 번", "쓰기·입기"], ["1~4", "단축칸에"], ["I", "닫기"]], 9, Color(0.62, 0.55, 0.46)))

# ---------------------------------------------------------------- left: you
static func _left() -> Control:
	var v := UIKit.vbox(3); v.custom_minimum_size = Vector2(96, 0)
	var fr := PanelContainer.new(); fr.add_theme_stylebox_override("panel", _box("pocket", 4, 2)); fr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pt := Portrait.new(); fr.add_child(pt)
	var look: Dictionary = G.player.current_look() if G.player and G.player.has_method("current_look") else P.look
	pt.show_look(look, "", "neutral")
	v.add_child(fr)
	var eq := UIKit.hbox(2); eq.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(eq)
	for slot in [["weapon", "무기"], ["armor", "옷"], ["hat", "모자"]]:
		var id := str(Inv.equip.get(slot[0], ""))
		var p := _pocket(id, id != "" and id == sel, true)
		p.tooltip_text = "%s: %s" % [slot[1], DB.item_name(id) if id != "" else "없음"]
		eq.add_child(p)
	var w := Inv.weight(); var mw := Inv.max_weight()
	v.add_child(UIKit.label("무게 %.1f / %.0f" % [w, mw], 9, UIKit.C_BAD if w > mw else UIKit.C_DIM, true))
	var bar := Control.new(); bar.custom_minimum_size = Vector2(90, 4)
	var bg := ColorRect.new(); bg.color = Color(0.05, 0.03, 0.03); bg.size = Vector2(90, 4); bar.add_child(bg)
	var fg := ColorRect.new(); fg.color = Color(0.72, 0.56, 0.32) if w <= mw else Color(0.75, 0.25, 0.2); fg.size = Vector2(90.0 * clamp(w / mw, 0.0, 1.0), 4); bar.add_child(fg)
	v.add_child(bar)
	v.add_child(UIKit.label("방어 %.1f" % P.armor(), 9, UIKit.C_DIM, true))
	return v

# ---------------------------------------------------------------- middle: seals and pockets
static func _middle(ids: Array) -> Control:
	var v := UIKit.vbox(3)
	var seals := UIKit.hbox(2); v.add_child(seals)
	for c in CATS:
		var cid: String = c[0]
		var b := Button.new(); b.custom_minimum_size = Vector2(19, 19); b.focus_mode = Control.FOCUS_NONE; b.tooltip_text = c[1]
		var on := cat == cid
		for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, _box("seal_on" if on or st == "hover" else "seal", 0, 1))
		var ic := UIKit.icon(c[2], 12); ic.position = Vector2(3.5, 3.5); ic.size = Vector2(12, 12); ic.modulate = Color(1, 0.94, 0.84) if on else Color(0.8, 0.72, 0.66)
		b.add_child(ic)
		b.pressed.connect(func(): cat = cid; sel = ""; Sfx.play("click", 0.05, -6); _refresh())
		seals.add_child(b)
	v.add_child(UIKit.label(str(CATS.filter(func(c): return c[0] == cat)[0][1]) + "  ·  %d가지" % ids.size(), 9, Color(0.7, 0.6, 0.48), true))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(COLS * (PK + 2) + 6, 5 * (PK + 2)); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new(); grid.columns = COLS; grid.add_theme_constant_override("h_separation", 2); grid.add_theme_constant_override("v_separation", 2)
	sc.add_child(grid); v.add_child(sc)
	var n := max(ids.size(), COLS * 5)
	n = int(ceil(float(n) / COLS)) * COLS
	for i in n:
		var id: String = ids[i] if i < ids.size() else ""
		grid.add_child(_pocket(id, id != "" and id == sel, false))
	return v

## One pocket: the thing's icon, how many, and a coloured ring when chosen (bronze) or worn (red).
static func _pocket(id: String, chosen: bool, equip_row: bool) -> PanelContainer:
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(PK, PK); p.mouse_filter = Control.MOUSE_FILTER_STOP
	var worn: bool = id != "" and id in [Inv.equip.weapon, Inv.equip.armor, Inv.equip.get("hat", "")]
	p.add_theme_stylebox_override("panel", _box("pocket_hi" if chosen else ("pocket_eq" if worn and not equip_row else "pocket"), 4, 0))
	if id == "": return p
	var holder := Control.new(); holder.custom_minimum_size = Vector2(PK, PK); holder.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(holder)
	var ic := UIKit.icon(id, 16); ic.position = Vector2(3, 3); ic.size = Vector2(16, 16); ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; holder.add_child(ic)
	var cnt := Inv.count(id)
	if cnt > 1:
		var l := UIKit.outlined(UIKit.label(str(cnt), 8, Color(0.95, 0.9, 0.8), true)); l.position = Vector2(PK - 4 - str(cnt).length() * 5, PK - 11); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(l)
	if Inv.stolen.has(id):
		var s := ColorRect.new(); s.color = Color(0.8, 0.2, 0.2); s.size = Vector2(3, 3); s.position = Vector2(2, 2); holder.add_child(s)
	if id in Inv.quick:
		var q := UIKit.outlined(UIKit.label(str(Inv.quick.find(id) + 1), 7, Color(0.9, 0.78, 0.5), true)); q.position = Vector2(2, PK - 11); holder.add_child(q)
	p.tooltip_text = DB.item_name(id)
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if e.double_click: _use(id)
			else:
				sel = id; Sfx.play("click", 0.08, -10); _refresh()
		elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_4:
			pass)
	return p

# ---------------------------------------------------------------- right: the chosen thing
static func stat_lines(id: String) -> Array:
	var it := DB.item(id); var out := []
	var u: Dictionary = it.get("use", {})
	if u.has("food_h"): out.append("배부름 +%d시간" % int(u.food_h))
	if u.has("water_h"): out.append("갈증 해소 +%d시간" % int(u.water_h))
	if u.has("hp"): out.append("체력 +%d" % int(u.hp))
	if u.has("st"): out.append("기력 +%d" % int(u.st))
	if u.has("mp"): out.append("마력 +%d" % int(u.mp))
	if u.get("heal_injury", false): out.append("부상 치료")
	for k in [["dmg", "공격력"], ["damage", "공격력"], ["armor", "방어"], ["speed", "속도"]]:
		if it.has(k[0]) and typeof(it[k[0]]) in [TYPE_INT, TYPE_FLOAT]: out.append("%s %s" % [k[1], str(it[k[0]])])
	if str(it.type) == "furniture":
		var key: String = DB.d.furniture.by_item.get(id, "")
		if key != "": out.append("편안함 %+d" % int(DB.d.furniture.items[key].get("comfort", 0)))
	return out

static func _right() -> Control:
	var v := UIKit.vbox(2); v.custom_minimum_size = Vector2(148, 0)
	if sel == "":
		v.add_child(UIKit.label("가방이 비어 있다.", 10, UIKit.C_DIM, true)); return v
	var it := DB.item(sel)
	var top := UIKit.hbox(4); v.add_child(top)
	var fr := PanelContainer.new(); fr.add_theme_stylebox_override("panel", _box("pocket_hi", 4, 2)); fr.add_child(UIKit.icon(sel, 32)); top.add_child(fr)
	var nv := UIKit.vbox(0); top.add_child(nv)
	var price := int(it.get("price", 0))
	var ncol := Color(0.95, 0.78, 0.42) if price >= 100 else (Color(0.6, 0.78, 0.9) if price >= 40 else UIKit.C_TEXT)
	var nl := UIKit.label(str(it.name), 11, ncol); nl.add_theme_font_override("font", UIKit.font_bold()); nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nl.custom_minimum_size = Vector2(104, 0)
	nv.add_child(nl)
	nv.add_child(UIKit.label("%s · ×%d" % [TYPE_NAMES.get(str(it.type), str(it.type)), Inv.count(sel)], 9, Color(0.7, 0.6, 0.48), true))
	var d := UIKit.rich("[color=#b8ad98]%s[/color]" % str(it.get("desc", "")), 146); v.add_child(d)
	var t_ := str(it.type)
	for s in stat_lines(sel): v.add_child(UIKit.label("· " + s, 9, Color(0.66, 0.8, 0.6), true))
	if t_ in ["weapon", "armor"]: v.add_child(UIKit.label("상태 %d%%" % int(Inv.condition(sel)), 9, UIKit.C_BAD if Inv.condition(sel) < 25 else Color(0.66, 0.8, 0.6), true))
	v.add_child(UIKit.label("값 %dG · 무게 %.1f" % [price, float(it.get("weight", 0.2))], 9, UIKit.C_DIM, true))
	if Inv.stolen.has(sel): v.add_child(UIKit.label("장물 %d개 — 장물아비에게만 팔린다" % int(Inv.stolen[sel]), 9, UIKit.C_BAD, true))
	var acts := UIKit.hbox(2); v.add_child(acts)
	var t := str(it.type)
	var worn: bool = sel in [Inv.equip.weapon, Inv.equip.armor, Inv.equip.get("hat", "")]
	var verb := {"weapon": "해제" if worn else "장착", "armor": "벗기" if worn else "입기", "hat": "벗기" if worn else "쓰기", "food": "먹기", "drink": "마시기", "potion": "마시기", "book": "읽기", "dye": "물들이기", "kit": "손보기", "camp": "야영하기"}.get(t, "")
	var id := sel
	if verb != "": acts.add_child(_act(verb, func(): _use(id)))
	if t in ["food", "drink", "potion"]: acts.add_child(_act("단축칸", func(): quick(id)))
	if t == "furniture" and G.player.area == "house_player": acts.add_child(_act("배치", func(): _m.close(); BuildMode.start(id)))
	var drop := _act("버리기", func(): Inv.remove(id); Sfx.play("click", 0.05, -6); _refresh())
	drop.disabled = t == "misc" and price == 0
	acts.add_child(drop)
	return v

static func _act(t: String, cb: Callable) -> Button:
	var b := UIKit.button(t, cb); b.add_theme_font_size_override("font_size", 10); return b

static func _use(id: String) -> void:
	if Inv.use(id): _refresh()

## Put a consumable on the quick bar: the first empty slot, else the last one.
static func quick(id: String) -> void:
	if id in Inv.quick: return
	var i := Inv.quick.find("")
	if i < 0: i = 3
	Inv.quick[i] = id
	Bus.inventory_changed.emit()
	_refresh()

# ---------------------------------------------------------------- the collector's book
static func book_entries() -> Array:
	var out := []
	for id in DB.d.items:
		var t := str(DB.d.items[id].get("type", ""))
		if t in ["curio", "critter"] or str(id).begins_with("fish_"): out.append(id)
	out.sort_custom(func(a, b):
		var ta := str(DB.item(a).type); var tb := str(DB.item(b).type)
		return ta < tb if ta != tb else str(a) < str(b))
	return out

static func book() -> void:
	var m := Modal.new("", Vector2(380, 0)); G.hud.open_modal(m)
	m.panel.add_theme_stylebox_override("panel", _box("bag", 10, 10))
	var all := book_entries()
	var found := all.filter(func(i): return Inv.found.has(i))
	var tl := UIKit.label("수집 도감  —  %d / %d" % [found.size(), all.size()], 12, Color(0.86, 0.74, 0.5)); tl.add_theme_font_override("font", UIKit.font_bold()); m.add(tl)
	m.add(UIKit.label("땅을 파고, 나무를 흔들고, 낚싯대를 드리워 찾은 것들. 처음 손에 넣으면 여기 남는다.", 9, Color(0.66, 0.6, 0.5), true))
	var grid := GridContainer.new(); grid.columns = 12; grid.add_theme_constant_override("h_separation", 2); grid.add_theme_constant_override("v_separation", 2); m.add(grid)
	for id in all:
		var p := PanelContainer.new(); p.custom_minimum_size = Vector2(PK, PK); p.add_theme_stylebox_override("panel", _box("pocket", 4, 3))
		var ic := UIKit.icon(id, 16); p.add_child(ic)
		if Inv.found.has(id): p.tooltip_text = "%s — %s" % [DB.item_name(id), str(DB.item(id).get("desc", ""))]
		else: ic.modulate = Color(0, 0, 0, 0.85); p.tooltip_text = "???"
		grid.add_child(p)
	m.option("닫기", m.close)

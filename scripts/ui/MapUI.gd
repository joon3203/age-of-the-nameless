extends RefCounted
class_name MapUI
## World map generated from terrain data (1px per tile), with landmarks, contract zones and the player.
static var _img: ImageTexture

static func _build() -> ImageTexture:
	var w := G.world
	var mw := int(w.wd.size[0]); var mh: int = w.H
	var img := Image.create(mw, mh, false, Image.FORMAT_RGBA8)
	# an old surveyor's map: sepia inks, forests hatched darker, the moor grey
	for y in mh:
		for x in mw:
			var i: int = w._idx(x, y)
			var c := Color(0.62, 0.55, 0.40)
			if w.terr.dark[i]: c = Color(0.46, 0.42, 0.34)
			if w.terr.forest[i]:
				c = Color(0.36, 0.38, 0.26) if not w.terr.dark[i] else Color(0.22, 0.24, 0.2)
				if (x + y) % 3 == 0: c = c.darkened(0.15)
			if w.terr.farm[i]: c = Color(0.55, 0.45, 0.28)
			if w.terr.dirt[i]: c = Color(0.70, 0.62, 0.46)
			if w.terr.cobble[i]: c = Color(0.74, 0.70, 0.60)
			if w.terr.sand[i]: c = Color(0.72, 0.66, 0.48)
			if w.terr.water[i]: c = Color(0.27, 0.36, 0.42)
			if w.terr.bridge[i]: c = Color(0.45, 0.32, 0.22)
			img.set_pixel(x, y, c)
	# streets: inked over the paving so a city's grid reads on the map
	for rd in w.wd.get("roads", []):
		var pts: Array = rd.pts; var rw := maxf(1.0, float(rd.w) * 0.7)
		for i in range(pts.size() - 1):
			var a := Vector2(pts[i][0], pts[i][1]); var e := Vector2(pts[i + 1][0], pts[i + 1][1])
			var n := int(a.distance_to(e)) + 1
			for k in range(n + 1):
				var p := a.lerp(e, float(k) / n)
				var rr := Rect2i(int(p.x - rw / 2.0), int(p.y - rw / 2.0), int(ceil(rw)), int(ceil(rw))).intersection(Rect2i(0, 0, mw, mh))
				if rr.size.x <= 0 or rr.size.y <= 0 or not w._in(int(p.x), int(p.y)): continue
				if w.terr.water[w._idx(int(p.x), int(p.y))]: continue
				img.fill_rect(rr, Color(0.56, 0.5, 0.4))
	for b in w.buildings.values():
		var r: Rect2 = b.rect
		var bc := Color(0.42, 0.3, 0.24) if b.interior == "" else Color(0.62, 0.24, 0.18)
		img.fill_rect(Rect2i(int(r.position.x / 16) + 1, int(r.end.y / 16) - 4, max(2, int(r.size.x / 16) - 2), 4), bc)
		img.fill_rect(Rect2i(int(r.position.x / 16) + 1, int(r.end.y / 16) - 1, max(2, int(r.size.x / 16) - 2), 1), bc.darkened(0.35))
	var wl: Dictionary = w.wd.get("walls", {})
	for sg in wl.get("segments", []):
		var a := Vector2i(int(sg[0][0]), int(sg[0][1])); var e := Vector2i(int(sg[1][0]), int(sg[1][1]))
		img.fill_rect(Rect2i(min(a.x, e.x), min(a.y, e.y), abs(e.x - a.x) + 1, abs(e.y - a.y) + 1), Color(0.2, 0.18, 0.18))
	return ImageTexture.create_from_image(img)

const ZONE_LABELS := ["castle_ward", "noble_row", "west_ward", "slums", "dock", "elf_camp", "barrow_moor", "gallows_hill", "old_quarry", "west_woods", "dark_forest", "farmland",
	"campus", "saltness", "ringholm", "skeggen", "ravenrock", "north_woods", "coast", "ves_port", "ves_hill", "ves_beach", "au_town", "au_fields", "syl_glade"]
## Place categories for the finder (building id -> category). Anything else with an interior is "그 밖의 건물".
const CATS := {
	"inn": "먹고 자는 곳", "tavern_crow": "먹고 자는 곳", "harbor_tavern": "먹고 자는 곳", "mead_hall": "먹고 자는 곳",
	"shop": "상점", "smithy": "상점", "warehouse_w": "상점", "longhouse_0": "상점", "longhouse_1": "상점", "seer_hut": "상점",
	"guild": "길드·직업", "mage": "길드·직업", "university": "길드·직업", "temple": "길드·직업", "jail": "길드·직업", "barracks_e": "길드·직업", "keep": "길드·직업",
	"library": "공공 건물", "townhall": "공공 건물", "parliament": "공공 건물", "harbor_office": "공공 건물", "lighthouse": "공공 건물",
	"elf_tree": "엘프·섬", "longhouse_4": "엘프·섬", "boathouse": "공공 건물",
	"ves_tavern": "먹고 자는 곳", "ves_glass": "상점", "ves_customs": "공공 건물", "ves_guild": "길드·직업", "ves_lighthouse": "공공 건물", "ves_palace": "공공 건물", "ves_shrine": "공공 건물", "ves_watch": "길드·직업",
	"au_inn": "먹고 자는 곳", "au_granary": "상점", "au_prefect": "공공 건물", "au_chapel": "공공 건물", "au_fort": "길드·직업", "au_windmill": "공공 건물",
	"syl_inn": "먹고 자는 곳", "syl_house_0": "상점", "syl_hall": "공공 건물", "syl_shrine": "공공 건물", "syl_lodge": "길드·직업",
}
const CAT_COL := {"먹고 자는 곳": Color(1.0, 0.62, 0.42), "상점": Color(1.0, 0.86, 0.4), "길드·직업": Color(0.6, 0.9, 0.55), "공공 건물": Color(0.6, 0.8, 1.0),
	"엘프·섬": Color(0.75, 1.0, 0.85), "대학": Color(0.85, 0.75, 1.0), "그 밖의 건물": Color(0.85, 0.8, 0.7), "사람": Color(1.0, 0.7, 0.85)}
const VIEW := Vector2(296, 196)
static var zoom := 1.2
static var center := Vector2.ZERO      # map centre in tiles
static var focus := Vector2(-1, -1)    # highlighted place in tiles

static func _cat(id: String, b: Dictionary) -> String:
	if id.begins_with("col_") or id in ["university", "dormitory"]: return "대학"
	return CATS.get(id, "그 밖의 건물" if b.interior != "" else "")

## Every place worth finding: [name, category, tile position].
static func places() -> Array:
	var w := G.world; var out := []
	for id in w.buildings:
		var b: Dictionary = w.buildings[id]
		var c := _cat(id, b)
		if c == "" and not (b.name in ["배 창고", "소금곶 등대", "생선 창고", "학생 기숙사"]): continue
		if b.name.begins_with("매물"): continue
		if c == "": c = "그 밖의 건물"
		out.append([b.name, c, b.door / 16.0])
	for nid in ["harald", "solveig", "brun", "torbjorn", "einar", "astrid", "ilianel", "helga", "odil", "bern", "sten", "elin", "grim", "mira", "serendiel", "halfdan", "ulf", "brand", "heid", "egil", "ves_bianca", "ves_lucio", "ves_serafina", "ves_alma", "ves_teo", "ves_mirella", "ves_orso", "au_livia", "au_cassius", "au_vera", "au_drusus", "au_marcella", "au_titus", "au_quintus", "au_julia", "au_lucius", "syl_elowen", "syl_aerin", "syl_nimue", "syl_oren", "syl_galen", "syl_ithil", "syl_faelan", "syl_brannoc"]:
		var n = w.npcs.get(nid)
		if n == null or not is_instance_valid(n): continue
		var p: Vector2 = n.global_position
		if w.area_at(p) != "outside": p = w.door_pos_for_area(w.area_at(p))
		out.append(["%s (%s)" % [n.def.name, n.def.job], "사람", p / 16.0])
	return out

static func open() -> void:
	if _img == null: _img = _build()
	var w := G.world
	var pp := G.player.global_position
	if G.player.area != "outside": pp = w.door_pos_for_area(G.player.area)
	center = pp / 16.0; focus = Vector2(-1, -1)
	var m := Modal.new("지도 — %s" % Regions.label(), Vector2(456, 0)); G.hud.open_modal(m)
	var row := UIKit.hbox(6); m.add(row)
	var clip := Control.new(); clip.custom_minimum_size = VIEW; clip.clip_contents = true; clip.mouse_filter = Control.MOUSE_FILTER_STOP
	var mapframe := PanelContainer.new(); var mfs := StyleBoxFlat.new(); mfs.bg_color = Color(0.05, 0.04, 0.08); mfs.border_color = Color(0.79, 0.65, 0.35)
	mfs.set_border_width_all(1); mfs.set_content_margin_all(1); mapframe.add_theme_stylebox_override("panel", mfs)
	mapframe.add_child(clip); row.add_child(mapframe)
	var bg := ColorRect.new(); bg.color = Color(0.17, 0.22, 0.26); bg.size = VIEW; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; clip.add_child(bg)
	var holder := Control.new(); holder.mouse_filter = Control.MOUSE_FILTER_IGNORE; clip.add_child(holder)
	var side := UIKit.vbox(2); row.add_child(side)
	var zr := UIKit.hbox(2); side.add_child(zr)
	zr.add_child(UIKit.button("＋", func(): zoom = min(4.0, zoom * 1.5); _draw(holder)))
	zr.add_child(UIKit.button("－", func(): zoom = max(0.5, zoom / 1.5); _draw(holder)))
	zr.add_child(UIKit.button("나", func(): center = pp / 16.0; focus = Vector2(-1, -1); _draw(holder)))
	zr.add_child(UIKit.button("대륙", func(): m.close(); open_continent()))
	var qt: Variant = Quests.target_pos("", false)
	if qt != null and w.area_at(qt) != "outside": qt = w.door_pos_for_area(w.area_at(qt))
	if qt != null: zr.add_child(UIKit.button("★목표", func(): center = (qt as Vector2) / 16.0; focus = center; _draw(holder)))
	var sc := UIKit.scroll(Vector2(134, 176)); side.add_child(sc)
	var list := UIKit.vbox(1); sc.add_child(list)
	var pl := places()
	for cat in ["먹고 자는 곳", "상점", "길드·직업", "공공 건물", "대학", "엘프·섬", "사람", "그 밖의 건물"]:
		var items := pl.filter(func(e): return e[1] == cat)
		if items.is_empty(): continue
		list.add_child(UIKit.label("■ " + cat, 9, CAT_COL[cat], true))
		items.sort_custom(func(a, b): return a[0] < b[0])
		for e in items:
			var ee: Array = e
			var b := UIKit.button(ee[0], func(): center = ee[2]; focus = ee[2]; zoom = max(zoom, 1.8); _draw(holder))
			b.add_theme_font_size_override("font_size", 9); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(122, 0); b.clip_text = true
			list.add_child(b)
	var foot := UIKit.hbox(8); m.add(foot)
	foot.add_child(UIKit.key_row([["휠", "확대·축소"], ["끌기", "이동"]], 9, UIKit.C_DIM))
	foot.add_child(UIKit.label("● 나   ★ 지금 할 일   ◆ 임무   ▒ 의뢰 지역", 9, UIKit.C_DIM, true))
	var drag := {"on": false}
	clip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: zoom = min(4.0, zoom * 1.25); _draw(holder)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: zoom = max(0.5, zoom / 1.25); _draw(holder)
			elif e.button_index == MOUSE_BUTTON_LEFT: drag.on = e.pressed
		elif e is InputEventMouseMotion and drag.on:
			center -= e.relative / zoom; _draw(holder))
	_draw(holder)

## Lays the map out around `center` at the current zoom: terrain image, area names, place names, markers.
static func _draw(holder: Control) -> void:
	for c in holder.get_children(): c.free()
	var w := G.world
	var mw := float(_img.get_width()); var mh := float(_img.get_height())
	center = center.clamp(Vector2.ZERO, Vector2(mw, mh))
	var off := VIEW / 2.0 - center * zoom
	var tr := TextureRect.new(); tr.texture = _img; tr.stretch_mode = TextureRect.STRETCH_SCALE; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.position = off; tr.size = Vector2(mw, mh) * zoom; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tr)
	var to := func(t: Vector2) -> Vector2: return off + t * zoom
	var vis := func(p: Vector2) -> bool: return Rect2(Vector2(-40, -10), VIEW + Vector2(80, 20)).has_point(p)
	for c in Contracts.active:
		for z in w.wd.zones:
			if z.id == c.zone:
				var r := ColorRect.new(); r.color = Color(1, 0.8, 0.2, 0.16); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
				r.position = to.call(Vector2(z.rect[0], z.rect[1])); r.size = Vector2(z.rect[2], z.rect[3]) * zoom
				holder.add_child(r)
	# area names: large and faint (place names keep clear of them)
	var used: Array = []
	var zn: Dictionary = DB.bal("zones", {})
	for z in w.wd.zones:
		if not (z.id in ZONE_LABELS): continue
		var p: Vector2 = to.call(Vector2(z.rect[0] + z.rect[2] / 2.0, z.rect[1] + z.rect[3] / 2.0))
		if not vis.call(p): continue
		var zname := str(zn.get(z.id, {}).get("name", z.id))
		var l := UIKit.outlined(UIKit.label(zname, 10 if zoom >= 1.2 else 8, Color(0.98, 0.92, 0.75, 0.7), true))
		l.position = p - Vector2(zname.length() * 4.5, 6); holder.add_child(l)
		used.append(Rect2(l.position, Vector2(zname.length() * 9.5 + 4, 11)))
	# place names: coloured by kind, minor ones only when zoomed in
	for e in places():
		if e[1] == "사람" and zoom < 1.8: continue
		if e[1] == "그 밖의 건물" and zoom < 1.8: continue
		var p: Vector2 = to.call(e[2])
		if not vis.call(p): continue
		var dot := ColorRect.new(); dot.color = CAT_COL[e[1]]; dot.size = Vector2(3, 3); dot.position = p - Vector2(1.5, 1.5); dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(dot)
		var txt: String = e[0] if e[1] != "사람" else str(e[0]).get_slice(" (", 0)
		var lr := Rect2(p + Vector2(3, -6), Vector2(txt.length() * 8.5 + 4, 10))
		if used.any(func(u): return u.intersects(lr)): continue
		used.append(lr)
		var l := UIKit.outlined(UIKit.label(txt, 8, CAT_COL[e[1]], true)); l.position = lr.position; holder.add_child(l)
	var obj: Variant = Duty.objective_pos()
	if obj != null:
		var mk := UIKit.outlined(UIKit.label("◆", 10, Color(1, 0.75, 0.55), true)); mk.position = to.call((obj as Vector2) / 16.0) - Vector2(4, 6); holder.add_child(mk)
	var qt: Variant = Quests.target_pos("", false)
	if qt != null and w.area_at(qt) != "outside": qt = w.door_pos_for_area(w.area_at(qt))
	if qt != null:
		var qm := UIKit.outlined(UIKit.label("★", 13, Color(1, 0.85, 0.3), true)); qm.position = to.call((qt as Vector2) / 16.0) - Vector2(5, 9); holder.add_child(qm)
	if focus.x >= 0:
		var ring := Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, 0); sb.border_color = Color(1, 1, 1); sb.set_border_width_all(1); sb.set_corner_radius_all(9)
		ring.add_theme_stylebox_override("panel", sb); ring.size = Vector2(18, 18); ring.position = to.call(focus) - Vector2(9, 9); ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(ring)
		var rtw := ring.create_tween().set_loops(); rtw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		rtw.tween_property(ring, "modulate:a", 0.25, 0.4); rtw.tween_property(ring, "modulate:a", 1.0, 0.4)
	var pp := G.player.global_position
	if G.player.area != "outside": pp = w.door_pos_for_area(G.player.area)
	var me := Panel.new(); var mes := StyleBoxFlat.new(); mes.bg_color = Color(1, 0.32, 0.3); mes.border_color = Color(1, 0.97, 0.9); mes.set_border_width_all(1); mes.set_corner_radius_all(4)
	me.add_theme_stylebox_override("panel", mes); me.size = Vector2(7, 7); me.position = to.call(pp / 16.0) - Vector2(3.5, 3.5); me.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(me)
	var tw := me.create_tween().set_loops(); tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(me, "modulate:a", 0.2, 0.4); tw.tween_property(me, "modulate:a", 1.0, 0.4)

# ------------------------------------------------------------------------------------------------ the continent
## The whole land on one sheet (assets/gen/ui/continent.png, data/continent.json): seven kingdoms, the places you
## know, the sea lanes, and where you stand. The local map of the country you are in is one button away.
static var c_zoom := 0.5
static var c_center := Vector2(296, 196)
static var c_sel := ""

static func _here() -> Vector2:
	var cd: Dictionary = DB.d.continent
	var pid := str(cd.here.get(Regions.current, ""))
	for p in cd.places:
		if p.id == pid: return Vector2(float(p.pos[0]), float(p.pos[1]))
	return Vector2(296, 196)

static func kingdom_status(k: String) -> String:
	var known := false; var been := false
	for rid in Regions.cfg().get("regions", {}):
		if Regions.kingdom(rid) == k:
			known = true
			if rid == Regions.current: return "지금 있는 곳"
			if Regions.visited.get(rid, false): been = true
	if been: return "가 본 곳"
	return "길은 알지만 가 보지 않았다" if known else "미답 — 아직 길이 열리지 않았다"

static func open_continent() -> void:
	var cd: Dictionary = DB.d.continent
	c_sel = Regions.kingdom(); c_zoom = 0.5; c_center = Vector2(float(cd.size[0]), float(cd.size[1])) / 2.0
	var m := Modal.new("대륙 지도", Vector2(456, 0)); G.hud.open_modal(m)
	var row := UIKit.hbox(6); m.add(row)
	var clip := Control.new(); clip.custom_minimum_size = VIEW; clip.clip_contents = true; clip.mouse_filter = Control.MOUSE_FILTER_STOP
	var mapframe := PanelContainer.new(); var mfs := StyleBoxFlat.new(); mfs.bg_color = Color(0.03, 0.03, 0.04); mfs.border_color = Color(0.55, 0.45, 0.28)
	mfs.set_border_width_all(1); mfs.set_content_margin_all(1); mapframe.add_theme_stylebox_override("panel", mfs)
	mapframe.add_child(clip); row.add_child(mapframe)
	var holder := Control.new(); holder.mouse_filter = Control.MOUSE_FILTER_IGNORE; clip.add_child(holder)
	var side := UIKit.vbox(2); row.add_child(side)
	var info := UIKit.rich("", 430); info.custom_minimum_size = Vector2(430, 38)
	mapframe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var redraw := func(): _draw_continent(holder); info.text = _kingdom_text(c_sel)
	var zr := UIKit.hbox(2); side.add_child(zr)
	zr.add_child(UIKit.button("＋", func(): c_zoom = min(2.0, c_zoom * 1.5); redraw.call()))
	zr.add_child(UIKit.button("－", func(): c_zoom = max(0.5, c_zoom / 1.5); redraw.call()))
	zr.add_child(UIKit.button("나", func(): c_center = _here(); c_sel = Regions.kingdom(); redraw.call()))
	zr.add_child(UIKit.button("지역", func(): m.close(); open()))
	for k in cd.kingdoms:
		var kk: String = k
		var known := kingdom_status(kk).begins_with("미답") == false
		var b := UIKit.button(("◆ " if kk == Regions.kingdom() else "   ") + str(cd.kingdoms[kk].name), func():
			c_sel = kk; c_center = Vector2(float(cd.kingdoms[kk].pos[0]), float(cd.kingdoms[kk].pos[1])); redraw.call())
		b.add_theme_font_size_override("font_size", 10); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(134, 0)
		if not known: b.add_theme_color_override("font_color", UIKit.C_DIM)
		side.add_child(b)
	m.add(info)
	var foot := UIKit.hbox(8); m.add(foot)
	foot.add_child(UIKit.key_row([["휠", "확대·축소"], ["끌기", "이동"]], 9, UIKit.C_DIM))
	foot.add_child(UIKit.label("● 나   ◆ 도시·항구   ┄ 뱃길(흰색)·가도(갈색)", 9, UIKit.C_DIM, true))
	var drag := {"on": false}
	clip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: c_zoom = min(2.0, c_zoom * 1.25); redraw.call()
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: c_zoom = max(0.5, c_zoom / 1.25); redraw.call()
			elif e.button_index == MOUSE_BUTTON_LEFT: drag.on = e.pressed
		elif e is InputEventMouseMotion and drag.on:
			c_center -= e.relative / c_zoom; redraw.call())
	redraw.call()

static func _kingdom_text(k: String) -> String:
	var cd: Dictionary = DB.d.continent
	var kd: Dictionary = cd.kingdoms.get(k, {})
	if kd.is_empty(): return ""
	var t := "[color=#d8b868]%s[/color]  [color=#8a8480]— %s[/color]\n[color=#b8b0a0]%s[/color]" % [str(kd.name), kingdom_status(k), str(kd.blurb)]
	for rid in Regions.cfg().get("routes", {}):
		var r: Dictionary = Regions.route(rid)
		if str(r.get("from", "")) == Regions.current and Regions.kingdom(str(r.to)) == k:
			if str(r.get("kind", "")) == "road": t += "  [color=#c09060]· %s 도보 %d일 / 역마차 %dG[/color]" % [str(r.ship), int(ceil(float(r.hours) / 24.0)), int(r.coach_fee)]
			else: t += "  [color=#9ab0b8]· %s %dG, 약 %d시간[/color]" % [str(r.ship), Regions.fee(rid), int(r.hours)]
	return t

static func _draw_continent(holder: Control) -> void:
	for c in holder.get_children(): c.free()
	var cd: Dictionary = DB.d.continent
	var tex: Texture2D = G.tex("ui/continent")
	var sz := Vector2(float(cd.size[0]), float(cd.size[1]))
	var half := VIEW / 2.0 / c_zoom
	c_center = c_center.clamp(half.min(sz / 2.0), (sz - half).max(sz / 2.0))
	var off := VIEW / 2.0 - c_center * c_zoom
	var tr := TextureRect.new(); tr.texture = tex; tr.stretch_mode = TextureRect.STRETCH_SCALE; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if c_zoom >= 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR
	tr.position = off; tr.size = sz * c_zoom; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tr)
	var to := func(p: Array) -> Vector2: return off + Vector2(float(p[0]), float(p[1])) * c_zoom
	# sea lanes: dotted, brighter when a ship sails it from where you are
	for ln in cd.lanes:
		var live := false
		for rid in ln.routes: live = live or str(Regions.route(rid).get("from", "")) == Regions.current
		var pts: Array = ln.pts
		for i in range(pts.size() - 1):
			var a: Vector2 = to.call(pts[i]); var b: Vector2 = to.call(pts[i + 1])
			var n := int(a.distance_to(b) / 4.0)
			for j in range(n):
				var d := ColorRect.new(); d.color = (Color(0.80, 0.56, 0.30) if str(ln.get("kind", "sea")) == "road" else Color(0.85, 0.8, 0.66)) * Color(1, 1, 1, 0.9 if live else 0.45); d.size = Vector2(2, 1) if c_zoom < 1.0 else Vector2(2, 2)
				d.position = a.lerp(b, float(j) / max(1, n)); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; holder.add_child(d)
	# kingdom names
	for k in cd.kingdoms:
		var kd: Dictionary = cd.kingdoms[k]
		var known := not kingdom_status(k).begins_with("미답")
		var col := Color(0.93, 0.86, 0.68) if known else Color(0.62, 0.6, 0.58, 0.85)
		if k == c_sel: col = Color(1.0, 0.92, 0.62)
		var nm := str(kd.name)
		var l := UIKit.outlined(UIKit.label(nm, 12 if c_zoom < 1.0 else 14, col))
		l.position = to.call(kd.pos) - Vector2(nm.length() * (6.0 if c_zoom < 1.0 else 7.0), 8); holder.add_child(l)
		if not known:
			var q := UIKit.outlined(UIKit.label("미답", 8, Color(0.6, 0.58, 0.56, 0.8), true)); q.position = to.call(kd.pos) + Vector2(-8, 6); holder.add_child(q)
	# places you know
	for p in cd.places:
		if not Regions.visited.get(str(p.region), false) and str(p.region) != Regions.current: continue
		var pos: Vector2 = to.call(p.pos)
		var dot := Panel.new(); var ds := StyleBoxFlat.new(); ds.bg_color = Color(0.86, 0.74, 0.44); ds.border_color = Color(0.08, 0.06, 0.05); ds.set_border_width_all(1)
		dot.add_theme_stylebox_override("panel", ds); dot.size = Vector2(5, 5); dot.position = pos - Vector2(2.5, 2.5); dot.rotation = PI / 4.0; dot.pivot_offset = Vector2(2.5, 2.5)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE; holder.add_child(dot)
		if c_zoom >= 0.9:
			var pl := UIKit.outlined(UIKit.label(str(p.name), 8, Color(0.9, 0.84, 0.7), true)); pl.position = pos + Vector2(5, -6); holder.add_child(pl)
	var me := Panel.new(); var mes := StyleBoxFlat.new(); mes.bg_color = Color(0.82, 0.16, 0.14); mes.border_color = Color(1, 0.95, 0.88); mes.set_border_width_all(1); mes.set_corner_radius_all(4)
	me.add_theme_stylebox_override("panel", mes); me.size = Vector2(7, 7); me.position = off + _here() * c_zoom - Vector2(3.5, 3.5); me.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(me)
	var tw := me.create_tween().set_loops(); tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(me, "modulate:a", 0.25, 0.45); tw.tween_property(me, "modulate:a", 1.0, 0.45)

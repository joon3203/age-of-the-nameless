extends RefCounted
class_name LoreUI
## 「세계 연대기」: the lore of the continent, by chapter. Pages open as you travel (region), learn (fact) or live
## through the story (quest). Locked pages show only their title as a smudge.
static var cat := ""
static var page := ""

static func unlocked(e: Dictionary) -> bool:
	var u: Dictionary = e.get("unlock", {})
	if u.has("region") and not Regions.visited.get(str(u.region), false): return false
	if u.has("quest") and not (Quests.is_done(str(u.quest)) or Quests.is_active(str(u.quest))): return false
	if u.has("fact") and not WS.fact(str(u.fact)): return false
	return true

static func cats() -> Array:
	var out := []
	for e in DB.d.get("lore", []):
		if not (e.cat in out): out.append(e.cat)
	return out

static func open() -> void:
	var m := Modal.new("", Vector2(440, 0)); G.hud.open_modal(m)
	m.panel.add_theme_stylebox_override("panel", BagUI._box("bag", 10, 10))
	if cat == "": cat = cats()[0]
	_build(m)

static func _build(m: Modal) -> void:
	if not is_instance_valid(m): return
	for c in m.body.get_children(): c.free()
	var all: Array = DB.d.get("lore", [])
	var opened := all.filter(func(e): return unlocked(e)).size()
	var tl := UIKit.label("세계 연대기  —  %d / %d" % [opened, all.size()], 12, Color(0.86, 0.74, 0.5)); tl.add_theme_font_override("font", UIKit.font_bold()); m.add(tl)
	var tabs := UIKit.hbox(2); m.add(tabs)
	for c in cats():
		var cc: String = c
		var b := UIKit.button(c, func(): cat = cc; page = ""; _build.call_deferred(m))
		b.add_theme_font_size_override("font_size", 10)
		if c == cat: b.add_theme_stylebox_override("normal", UIKit.box("tab_on", 3))
		tabs.add_child(b)
	var row := UIKit.hbox(6); m.add(row)
	var list := UIKit.vbox(1); list.custom_minimum_size = Vector2(120, 0); row.add_child(list)
	var here := all.filter(func(e): return e.cat == cat)
	if page == "" or not here.any(func(e): return e.id == page and unlocked(e)):
		for e in here:
			if unlocked(e): page = e.id; break
	for e in here:
		var ee: Dictionary = e
		var ok := unlocked(e)
		var b := UIKit.button(str(e.title) if ok else "· · ·", func(): page = ee.id; _build.call_deferred(m), not ok)
		b.add_theme_font_size_override("font_size", 10); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.clip_text = true; b.custom_minimum_size = Vector2(120, 0)
		if e.id == page: b.add_theme_stylebox_override("normal", UIKit.box("slot_hi", 4))
		list.add_child(b)
	var sc := UIKit.scroll(Vector2(290, 170)); row.add_child(sc)
	var tv := UIKit.vbox(3); sc.add_child(tv)
	for e in here:
		if e.id != page: continue
		var h := UIKit.label(str(e.title), 12, Color(0.9, 0.8, 0.58)); h.add_theme_font_override("font", UIKit.font_bold()); tv.add_child(h)
		tv.add_child(UIKit.rich("[color=#cfc4ae]%s[/color]" % str(e.text), 280))
	if page == "": tv.add_child(UIKit.label("아직 아무것도 모른다. 세상을 돌아다녀 보자.", 10, UIKit.C_DIM, true))
	m.option("닫기", m.close)

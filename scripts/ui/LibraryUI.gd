extends RefCounted
class_name LibraryUI
## The public library's shelves: browse a shelf, read a book (time passes, an excerpt is shown, a one-time effect applies).
const SHELVES := {"history": "역사·지리", "nature": "자연·박물", "craft": "기술·생활", "arcane": "마법·룬", "tales": "이야기·시", "law": "법·정치·신앙"}

static func books_on(shelf: String) -> Array:
	var out := []
	for id in DB.d.get("books", {}):
		if DB.d.books[id].shelf == shelf: out.append(id)
	return out

static func is_read(id: String) -> bool: return Research.books_read.get(id, false)

static func open(shelf: String) -> void:
	var m := Modal.new("서가: %s" % SHELVES.get(shelf, shelf), Vector2(290, 0)); G.hud.open_modal(m)
	var ids := books_on(shelf)
	var nread := ids.filter(func(i): return is_read(i)).size()
	m.text("[color=#8a8078]이 서가의 책 %d권 중 %d권을 읽었다. 처음 읽는 책만 배움이 된다.[/color]" % [ids.size(), nread])
	for id in ids:
		var bid: String = id
		var b: Dictionary = DB.d.books[bid]
		m.option("%s「%s」 (%d시간)" % ["✓ " if is_read(bid) else "", b.title, int(b.hours)], func(): m.close(); _read(bid))
	m.option("닫기", m.close)

static func _effect_text(b: Dictionary) -> String:
	var e: Dictionary = b.eff; var parts := []
	if e.has("prof") and float(e.get("xp", 0)) > 0: parts.append("%s 경험" % str(Prof.def(e.prof).get("name", e.prof)))
	if e.has("notes"): parts.append("연구 자료 +%s" % str(e.notes))
	if e.has("stat"): parts.append("%s 단련" % P.stat_label(e.stat))
	if e.has("rune"): parts.append("룬 습득: %s" % str(e.rune))
	return ", ".join(parts)

static func _read(id: String) -> void:
	var b: Dictionary = DB.d.books[id]
	var first := not is_read(id)
	G.hud.fade_out_in(func():
		Clock.advance(float(b.hours) * 60.0)
		WS.bump("library_reads")
		if first:
			Research.books_read[id] = true
			var e: Dictionary = b.eff
			if e.has("prof") and float(e.get("xp", 0)) > 0: Prof.add_xp(e.prof, float(e.xp), str(e.get("stat", "int")))
			if e.has("notes"): Research.add_notes(float(e.notes))
			if e.has("stat"): P.train_stat(e.stat, 2.5)
			if e.has("rune"): Magic.learn_rune(e.rune)
			if e.has("fact"): WS.set_fact(e.fact)
			WS.bump("library_books")
		var m := Modal.new("「%s」" % b.title, Vector2(300, 0)); G.hud.open_modal(m)
		m.text("[color=#d8cbb0]%s[/color]" % b.text)
		if first:
			var et := _effect_text(b)
			if et != "": m.text("[color=#9ac888](%s)[/color]" % et)
		else:
			m.text("[color=#8a8078](이미 읽은 책이다. 다시 읽으니 그때 생각이 난다.)[/color]")
		var cp: String = b.eff.get("copy", "")
		if cp != "" and Quests.is_active("q_elf_2") and not Inv.has(cp):
			m.option("필사본을 만든다 (2시간, 잉크값 5G)", func():
				if Inv.gold < 5: Bus.say("잉크값이 모자란다.", "bad"); return
				Inv.add_gold(-5); m.close()
				G.hud.fade_out_in(func(): Clock.advance(120); Inv.add(cp); Bus.say("「%s」을(를) 옮겨 적었다." % DB.item_name(cp), "good")), Inv.gold < 5)
		m.option("책을 덮는다", m.close))

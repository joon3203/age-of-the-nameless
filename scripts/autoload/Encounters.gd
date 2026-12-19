extends Node
## Street encounters (data/encounters.json): now and then, while walking outdoors, a small scene with a choice.
## At most three a day, never two in a row within an in-game hour, never the same one twice in a day.
const CITY := ["town", "castle_ward", "noble_row", "west_ward", "slums", "dock"]
var _t := 0.0
var last_hour := -99.0

func new_game() -> void:
	last_hour = -99.0

func _process(d: float) -> void:
	_t -= d
	if _t > 0.0: return
	_t = 6.0
	if G.test_mode or not G.in_game or G.player == null or G.modal_open() or G.player.area != "outside" or not P.alive: return
	if Crime.is_wanted() or Power.in_battle() or not Regions.at_home(): return
	if Clock.total_minutes - last_hour < 90.0 or WS.counter("enc_%d" % Clock.day()) >= 3: return
	if Clock.hour() < 7 or Clock.hour() >= 21 or randf() > 0.12: return
	var id := pick(G.world.zone_at(G.player.global_position).get("id", ""))
	if id != "": open(id)

func pick(zone: String) -> String:
	var pool := []
	for id in DB.d.get("encounters", {}):
		var zs: Array = DB.d.encounters[id].zones
		if (zone in zs or ("town" in zs and zone in CITY)) and not WS.fact("enc_%s_%d" % [id, Clock.day()]): pool.append(id)
	return "" if pool.is_empty() else pool[randi() % pool.size()]

func open(id: String) -> void:
	var e: Dictionary = DB.d.encounters[id]
	last_hour = Clock.total_minutes
	WS.set_counter("enc_%d" % Clock.day(), WS.counter("enc_%d" % Clock.day()) + 1)
	WS.set_fact("enc_%s_%d" % [id, Clock.day()])
	var m := Modal.new(e.title, Vector2(280, 0)); G.hud.open_modal(m)
	m.text(e.text)
	for o in e.options:
		var oo: Dictionary = o
		var label: String = oo.label
		if oo.has("check"): label += " [%s %d · 성공 %d%%]" % [P.stat_label(oo.check.stat), int(oo.check.dc), int(chance(oo) * 100)]
		m.option(label, func(): await m.clear_body(false); m.text(choose(oo)); m.option("계속", m.close), int(oo.get("cost", 0)) > Inv.gold)

func chance(o: Dictionary) -> float:
	if not o.has("check"): return 1.0
	return clamp(0.5 + (P.stat(o.check.stat) - float(o.check.dc)) * 0.12, 0.1, 0.95)

## Applies the option and returns what happened.
func choose(o: Dictionary) -> String:
	if o.has("cost"): Inv.add_gold(-int(o.cost))
	if o.has("time"): Clock.advance(float(o.time))
	var ok := randf() < chance(o)
	var eff: Dictionary = o.get("eff", {}) if ok else o.get("fail_eff", {})
	var notes := []
	if eff.has("gold"):
		Inv.add_gold(int(eff.gold)); notes.append("%+dG" % int(eff.gold))
	if eff.has("fame"): Social.add_fame(int(eff.fame), "hero"); notes.append("명성 +%d" % int(eff.fame))
	if eff.has("infamy"): Social.add_infamy(int(eff.infamy)); notes.append("악명 +%d" % int(eff.infamy))
	if eff.has("item"): Inv.add(eff.item); notes.append(DB.item_name(eff.item))
	if eff.has("stat"): P.train_stat(eff.stat, 1.5); notes.append("%s 단련" % P.stat_label(eff.stat))
	if eff.has("hp"): P.hp = max(1.0, P.hp + float(eff.hp)); Bus.stats_changed.emit()
	for f in eff.get("faction", {}): Social.add_faction(f, int(eff.faction[f]))
	for n in eff.get("rel", {}): Social.change(n, {"aff": int(eff.rel[n])}, "", "")
	for p in eff.get("xp", {}): Prof.add_xp(p, float(eff.xp[p]))
	WS.bump("encounters")
	var txt: String = o.get("result", "") if ok else o.get("fail", o.get("result", ""))
	if not notes.is_empty(): txt += "\n[color=#9ac888](%s)[/color]" % ", ".join(notes)
	return txt if txt != "" else "..."

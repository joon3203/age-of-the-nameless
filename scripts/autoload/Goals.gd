extends Node
## Personal goals the player pins (max 3). Suggestions, never a forced quest line; finishing one offers follow-ups.
var pinned: Array = []
var done := {}
var _t := 0.0

func new_game() -> void:
	pinned = []; done = {}
	if not Bus.gold_changed.is_connected(_on_gold): Bus.gold_changed.connect(_on_gold)

func cfg() -> Dictionary: return DB.d.get("goals", {})
func goal(id: String) -> Dictionary: return cfg().goals.get(id, {})

func _on_gold(d: int) -> void:
	if d > 0 and G.in_game: WS.bump("gold_earned", d)

func choose_path(path: String) -> void:
	pinned = []
	for g in cfg().paths[path].goals: pin(g)
	WS.set_fact("path_" + path)

func pin(id: String) -> bool:
	if id in pinned or done.has(id) or pinned.size() >= 3 or goal(id).is_empty(): return false
	pinned.append(id); return true

func unpin(id: String) -> void: pinned.erase(id)

func count(k: String) -> int: return max(WS.counter(k), Prof.count(k))

func met(id: String) -> bool:
	var w: Dictionary = goal(id).get("when", {})
	if w.has("has") and not Inv.has(w.has): return false
	if w.has("fact") and not WS.fact(w.fact): return false
	for k in w.get("count", {}):
		if count(k) < int(w.count[k]): return false
	return true

func _process(delta: float) -> void:
	_t += delta
	if _t < 1.0 or not G.in_game: return
	_t = 0.0
	for id in pinned.duplicate():
		if met(id): complete(id)
	if Incidents.active() and not done.has("g_river") and not ("g_river" in pinned) and pinned.size() < 3 and WS.fact("river_cause_known"):
		pin("g_river")

func complete(id: String) -> void:
	pinned.erase(id); done[id] = Clock.day()
	Bus.say("목표 달성: %s" % goal(id).name, "good")
	Sfx.play("level", 0.0, -6)
	for nx in goal(id).get("next", []): pin(nx)

func tracker_text() -> String:
	var t := ""
	for id in pinned:
		var g := goal(id)
		t += "[color=#e8dcc0]○ %s[/color]\n[color=#8a8078]  %s[/color]\n" % [g.name, g.hint]
	for l in Incidents.status_lines() + Cases.status_lines(): t += "[color=#c0a0ff]• %s[/color]\n" % l
	return t

func to_dict() -> Dictionary: return {"p":pinned,"d":done}
func from_dict(o: Dictionary) -> void:
	pinned = o.get("p", []); done = o.get("d", {})

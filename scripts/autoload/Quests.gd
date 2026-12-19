extends Node
## Quests from data/quests.json.
## - Story chapters ("story": true, no giver) start on their own one after another and finish on their own.
## - Favours are given by named NPCs and paid out when you come back to them.
## Steps: kill / fetch (items handed over) / have (items kept) / visit (anchor, zone or interior) / meet (talk to someone) /
## talk (a scripted line from someone) / count (a counter grows by n) / prof (any profession) / fame / quest / return.
## One quest is "tracked": the HUD shows its current step and the guide arrow points at where it happens.
var active := {}     # quest id -> {"step": int, "n": int, "base": int}
var done := {}       # quest id -> day finished
var tracked := ""
var _t := 0.0
var _story_t := 0.0

func _ready() -> void:
	Bus.monster_killed.connect(_on_kill)

func new_game() -> void:
	active = {}; done = {}; tracked = ""

func q(id: String) -> Dictionary: return DB.d.get("quests", {}).get(id, {})
func is_done(id: String) -> bool: return done.has(id)
func is_active(id: String) -> bool: return active.has(id)
func is_story(id: String) -> bool: return q(id).get("story", false)

func step(id: String) -> Dictionary:
	if not active.has(id): return {}
	var st: Array = q(id).steps
	var i := int(active[id].step)
	return st[i] if i < st.size() else {}

func available(id: String) -> bool:
	if done.has(id) or active.has(id): return false
	for r in q(id).get("requires", []):
		if not done.has(r): return false
	return true

## Favours this NPC can hand out right now.
func offers_from(npc_id: String) -> Array:
	var out := []
	for id in DB.d.get("quests", {}):
		if q(id).giver == npc_id and available(id): out.append(id)
	return out

func start(id: String, quiet := false) -> void:
	if not available(id): return
	active[id] = {"step": 0, "n": 0, "base": 0}
	_step_begins(id)
	if tracked == "" or not active.has(tracked): tracked = id
	if not quiet:
		Bus.say("%s 「%s」 — %s" % ["주 이야기" if is_story(id) else "새 의뢰", q(id).name, step(id).get("text", "")], "news")
		Sfx.play("level", 0.0, -6)
	_check_now(id)

func _step_begins(id: String) -> void:
	var s := step(id)
	active[id].n = 0
	if s.get("type", "") == "count": active[id].base = _counter(s.key)

func _counter(k: String) -> int: return max(WS.counter(k), Prof.count(k))

## Kill steps count kills of the named monster anywhere (optionally in one zone).
func _on_kill(mid: String, zone: String, _pos: Vector2) -> void:
	for id in active.keys():
		var s := step(id)
		if s.get("type", "") != "kill" or s.mon != mid: continue
		if s.has("zone") and s.zone != zone: continue
		active[id].n = int(active[id].n) + 1
		var need := int(s.get("n", 1))
		if int(active[id].n) >= need:
			Bus.say("✓ %s" % s.text, "good")
			_advance(id)
		else:
			Bus.say("「%s」: %s (%d/%d)" % [q(id).name, s.text, int(active[id].n), need], "info")

func _advance(id: String) -> void:
	if not active.has(id): return
	active[id].step = int(active[id].step) + 1
	if int(active[id].step) >= q(id).steps.size():
		if is_story(id) or q(id).giver == "": complete(id)
		return
	_step_begins(id)
	var s := step(id)
	if s.type != "return" and not is_story(id): Bus.say("다음: %s" % s.text, "info")
	_check_now(id)

## Steps that may already be true the moment they begin.
func _check_now(id: String) -> void:
	var s := step(id)
	match s.get("type", ""):
		"fetch", "have":
			if Inv.has(s.item, int(s.get("n", 1))): _advance(id)
		"prof":
			for p in DB.d.professions:
				if Prof.rank(p) >= 0: _advance(id); return
		"fame":
			if Social.fame >= int(s.n): _advance(id)
		"quest":
			if done.has(s.id): _advance(id)
		"count":
			if _counter(s.key) - int(active[id].base) >= int(s.n): _advance(id)
		"fact":
			if WS.fact(str(s.key)): _advance(id)

func _process(d: float) -> void:
	if G.player == null or not G.in_game: return
	_story_t -= d
	if _story_t <= 0.0:
		_story_t = 1.5
		_start_next_chapter()
	_t -= d
	if _t > 0.0: return
	_t = 0.5
	for id in active.keys():
		if not active.has(id): continue
		var s := step(id)
		match s.get("type", ""):
			"fetch", "have", "prof", "fame", "quest", "count", "fact": _check_now(id)
			"visit":
				if s.get("night", false) and not (Clock.hour() >= 21 or Clock.hour() < 4): continue
				if s.get("day", false) and (Clock.hour() < 7 or Clock.hour() >= 20): continue
				if s.get("session", false) and not Politics.in_session(): continue
				if _at_place(s):
					if s.has("line"):
						var m := Modal.new(q(id).name, Vector2(270, 0)); G.hud.open_modal(m)
						m.text(s.line); m.option("계속", m.close)
					_advance(id)

func _at_place(s: Dictionary) -> bool:
	var pl: Node2D = G.player
	if s.has("region") and Regions.current != str(s.region): return false
	if s.has("area"): return pl.area == s.area
	if s.has("zone"): return pl.area == "outside" and G.world.zone_at(pl.global_position).get("id", "") == s.zone
	var a: Vector2 = G.world.anchors.get(s.get("anchor", ""), Vector2(-9999, -9999))
	return pl.global_position.distance_to(a) <= float(s.get("r", 40))

## Story chapters start by themselves (not while a window is open, so their intro can be shown).
func _start_next_chapter() -> void:
	if G.modal_open() or G.test_mode and not WS.fact("story_in_tests"): return
	if WS.fact("free_mode"): return          # free play: the story waits until you ask for it (system menu)
	for id in DB.d.get("quests", {}):
		if not is_story(id) or not available(id): continue
		start(id, true)
		tracked = id
		var m := Modal.new(q(id).name, Vector2(300, 0)); G.hud.open_modal(m)
		m.text("[color=#d8cbb0]%s[/color]" % q(id).get("intro", ""))
		m.text("[color=#f0c860]▶ %s[/color]" % step(id).get("text", ""))
		m.text("[color=#8a8078]화면의 화살표가 갈 곳을 가리킨다. Tab > 일지에서 모든 목표를 볼 수 있다.[/color]")
		m.option("시작한다", m.close)
		Sfx.play("level", 0.0, -6)
		return

## Meeting someone: called whenever a conversation opens.
func on_talk(npc_id: String) -> void:
	for id in active.keys():
		var s := step(id)
		if s.get("type", "") == "meet" and s.npc == npc_id:
			Bus.say("✓ %s" % s.text, "good")
			_advance(id)

## Talking to someone: a scripted "talk" step for them, or the final return to the giver.
func talk_step_for(npc_id: String) -> String:
	for id in active:
		var s := step(id)
		if s.get("type", "") == "talk" and s.npc == npc_id: return id
	return ""

func can_return_to(npc_id: String) -> Array:
	var out := []
	for id in active:
		if q(id).giver != npc_id or npc_id == "": continue
		var s := step(id)
		if s.get("type", "") == "return": out.append(id)
		elif s.get("type", "") == "fetch" and Inv.has(s.item, int(s.get("n", 1))): out.append(id)
	return out

func do_talk(id: String) -> String:
	var s := step(id); var line: String = s.get("line", "")
	_advance(id)
	return line

## Hand over every fetched item and pay out.
func complete(id: String) -> String:
	if not active.has(id): return ""
	var qd := q(id)
	for s in qd.steps:
		if s.type == "fetch": Inv.remove(s.item, int(s.get("n", 1)))
	active.erase(id); done[id] = Clock.day()
	if not is_story(id): WS.bump("quests_done")
	var r: Dictionary = qd.get("reward", {})
	var parts := []
	if r.has("gold"): Inv.add_gold(int(r.gold)); parts.append("%dG" % int(r.gold))
	for pair in r.get("items", []):
		Inv.add(pair[0], int(pair[1])); parts.append("%s ×%d" % [DB.item_name(pair[0]), int(pair[1])])
	for n in r.get("rel", {}): Social.change(n, {"aff": int(r.rel[n]), "trust": int(r.rel[n]) / 2, "respect": int(r.rel[n]) / 2}, "부탁을 들어줬다", "quest_" + id)
	for f in r.get("faction", {}): Social.add_faction(f, int(r.faction[f]))
	if r.has("fame"): Social.add_fame(int(r.fame), "hero"); parts.append("명성 +%d" % int(r.fame))
	for p in r.get("xp", {}): Prof.add_xp(p, float(r.xp[p]))
	if r.has("fact"): WS.set_fact(r.fact)
	WS.set_fact(id + "_done")
	if r.has("title"): WS.set_fact("title_" + str(r.title)); parts.append("칭호 「%s」" % r.title)
	Sfx.play("level")
	if tracked == id: tracked = _next_tracked()
	if is_story(id) and G.hud and not G.test_mode:
		var m := Modal.new("%s — 완료" % qd.name, Vector2(300, 0)); G.hud.open_modal(m)
		m.text("[color=#d8cbb0]%s[/color]" % qd.get("outro", ""))
		if not parts.is_empty(): m.text("[color=#f0c860]보상: %s[/color]" % ", ".join(parts))
		m.option("계속", m.close)
	else:
		Bus.say("%s 완료: 「%s」 — %s" % ["주 이야기" if is_story(id) else "의뢰", qd.name, ", ".join(parts) if not parts.is_empty() else "고마움"], "good")
	return qd.get("done", qd.get("outro", ""))

func _next_tracked() -> String:
	for id in active:
		if is_story(id): return id
	return active.keys()[0] if not active.is_empty() else ""

func track(id: String) -> void:
	if active.has(id): tracked = id

# ---------------------------------------------------------------- where to go
## World position the tracked step happens at, routed through doors and the harbour: if the target is inside a building
## the arrow points at its door; if it is across the sea, at the pier. Returns null when there is nowhere to point.
func target_pos(id := "", routed := true) -> Variant:
	if id == "": id = tracked
	if not active.has(id) or G.world == null: return null
	var s := step(id)
	var w := G.world
	var p: Variant = null
	var where: Dictionary = s.get("where", {})
	if s.has("region") and Regions.current != str(s.region): return null      # it is in another country
	match s.get("type", ""):
		"meet", "talk": p = _npc_pos(s.npc)
		"return": p = _npc_pos(q(id).giver)
		"kill": p = _monster_pos(s.mon)
		"fetch", "have":
			p = _gather_pos(s.item)
			if p == null and s.get("type", "") == "fetch" and Inv.has(s.item, int(s.get("n", 1))): p = _npc_pos(q(id).giver)
		"visit":
			if s.has("area"): p = _area_pos(s.area)
			elif s.has("anchor"): p = w.anchors.get(s.anchor)
	# inside the right building, point at the thing to use (e.g. the nearest shelf)
	if where.has("kind") and G.player.area == str(where.get("area", G.player.area)):
		var bd := INF
		for e in w.interactables:
			if e.area == G.player.area and e.kind == where.kind:
				var d: float = e.pos.distance_to(G.player.global_position)
				if d < bd: bd = d; p = e.pos
	if p == null and not where.is_empty():
		if where.has("npc"): p = _npc_pos(where.npc)
		elif where.has("anchor"): p = w.anchors.get(where.anchor)
		elif where.has("area"): p = _area_pos(where.area)
	if p == null and s.has("zone"):
		for z in w.wd.zones:
			if z.id == s.zone: p = Vector2(z.rect[0] + z.rect[2] / 2.0, z.rect[1] + z.rect[3] / 2.0) * 16.0
	if p == null: return null
	return route(p) if routed else p

## The next waypoint toward a world position: leave the building you are in, cross the sea by ship.
func route(p: Vector2) -> Vector2:
	var w := G.world; var pl: Node2D = G.player
	var tgt_area: String = w.area_at(p)
	if pl.area != "outside" and pl.area != tgt_area: return w.interiors[pl.area].exit
	if pl.area == "outside" and tgt_area != "outside": p = w.door_pos_for_area(tgt_area)
	if pl.area != "outside": return p
	var on_isle := _isle(pl.global_position); var to_isle := _isle(p)
	if on_isle != to_isle: return w.anchors.get("pier_sea_crow_isle" if on_isle else "pier_sea_crow", p)
	return p

func _isle(p: Vector2) -> bool:
	var sea: Dictionary = G.world.wd.get("sea", {})
	return not sea.is_empty() and p.y > (float(sea.y0) + 20.0) * 16.0

func _area_pos(area: String) -> Variant:
	if not G.world.interiors.has(area): return null
	return G.world.interiors[area].entry

func _npc_pos(nid: String) -> Variant:
	var n = G.world.npcs.get(nid)
	if n == null or not is_instance_valid(n): return null
	return n.global_position

func _monster_pos(mid: String) -> Variant:
	var pp: Vector2 = G.player.global_position
	var best: Variant = null; var bd := INF
	for m in G.world.monsters:
		if is_instance_valid(m) and not m.dead and m.id == mid:
			var d: float = m.global_position.distance_to(pp)
			if d < bd: bd = d; best = m.global_position
	if best != null: return best
	for sp in G.world.spawners:
		if sp.def.mon == mid:
			var c := Vector2(sp.def.pos[0], sp.def.pos[1]) * 16.0
			var d := c.distance_to(pp)
			if d < bd: bd = d; best = c
	return best

func _gather_pos(item: String) -> Variant:
	var pp: Vector2 = G.player.global_position
	var best: Variant = null; var bd := INF
	for e in G.world.gather_nodes:
		if e.item == item:
			var d: float = e.pos.distance_to(pp)
			if d < bd: bd = d; best = e.pos
	return best

## One-line description of the tracked step with progress, for the HUD.
func step_line(id: String) -> String:
	var s := step(id)
	var prog := ""
	match s.get("type", ""):
		"kill": prog = " (%d/%d)" % [int(active[id].n), int(s.get("n", 1))]
		"fetch", "have": prog = " (%d/%d)" % [Inv.count(s.item), int(s.get("n", 1))]
		"count": prog = " (%d/%d)" % [_counter(s.key) - int(active[id].base), int(s.n)]
		"fame": prog = " (%d/%d)" % [Social.fame, int(s.n)]
		"return": return "%s에게 돌아가 보고한다" % DB.npc(q(id).giver).get("name", "의뢰인")
	return str(s.get("text", "")) + prog

func journal_lines() -> Array:
	var out := []
	for id in active:
		var qd := q(id); var s := step(id)
		var who := "주 이야기" if is_story(id) else "의뢰인 %s" % DB.npc(qd.giver).get("name", qd.giver)
		var tip := ("\n   [color=#8a8078]%s[/color]" % s.tip) if s.has("tip") else ""
		out.append("[color=#f0c860]%s %s[/color] [color=#8a8078]%s · %s[/color]\n   ▶ %s%s" % ["◆" if id == tracked else "●", qd.name, qd.get("region", ""), who, step_line(id), tip])
	for id in done:
		out.append("[color=#6a8a60]✓ %s[/color]" % q(id).name)
	return out

func to_dict() -> Dictionary: return {"a": active, "d": done, "t": tracked}
func from_dict(o: Dictionary) -> void:
	active = o.get("a", {}); done = o.get("d", {}); tracked = str(o.get("t", ""))
	for id in active:
		if not active[id].has("base"): active[id]["base"] = 0
		# a step whose counter changed in an update must not start out behind
		var st := step(id)
		if st.get("type", "") == "count" and int(active[id].base) > _counter(st.key): active[id].base = _counter(st.key)

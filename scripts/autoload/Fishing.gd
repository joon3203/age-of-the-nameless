extends Node
## Fishing + hobby skills (fishing, cooking). Hobbies never use a profession slot.
## Which fish bites depends on water (river/pond), hour, weather, season, bait and the river's health —
## all of it shown in the journal once discovered, so players can plan instead of grinding.
var journal := {}      # fish id -> {n, best, first}
var hobby := {"fishing": 0.0, "cooking": 0.0}
var bait := ""         # selected bait item id ("" = none)
var last_size := 0

func new_game() -> void:
	journal = {}; hobby = {"fishing": 0.0, "cooking": 0.0}; bait = ""

func cfg() -> Dictionary: return DB.d.get("fishing", {})
func level(h: String) -> int: return int(float(hobby.get(h, 0.0)))
func add_hobby(h: String, xp: float) -> void:
	var before := level(h)
	hobby[h] = float(hobby.get(h, 0.0)) + xp * 0.25 / (1.0 + float(hobby.get(h, 0.0)) * 0.05)
	if level(h) > before and level(h) % 5 == 0:
		Bus.say("%s 솜씨가 늘었다. (Lv %d)" % ["낚시" if h == "fishing" else "요리", level(h)], "good")

## "river" / "pond" / "" for the water near a world position.
func water_kind(pos: Vector2) -> String:
	if G.world == null or not G.world.is_water_near(pos, 40): return ""
	if pos.distance_to(G.world.anchors.get("dock_pier", Vector2(-9999, 0))) < 56: return "dock"
	for p in DB.d.world.ponds:
		if pos.distance_to(Vector2(float(p[0]), float(p[1])) * 16.0) < (float(p[2]) + 4.0) * 16.0: return "pond"
	return "river"

func can_fish_here() -> bool:
	return G.player != null and G.player.area == "outside" and water_kind(G.player.global_position) != ""

func _hour_ok(f: Dictionary) -> bool:
	var hs: Array = f.get("hours", [])
	if hs.is_empty(): return true
	var h := Clock.hour()
	for i in range(0, hs.size(), 2):
		var a := float(hs[i]); var b := float(hs[i + 1])
		if (a < b and h >= a and h < b) or (a > b and (h >= a or h < b)): return true
	return false

## Weighted candidates for the current conditions. Pure function of state so it can be shown/tested.
func candidates(kind: String, b: String) -> Array:
	var out := []
	var deep := kind == "deep"
	var dock := kind == "dock"
	if deep or dock: kind = "river"
	var trouble := WS.fact("river_trouble") and not WS.fact("river_clean")
	for id in cfg().fish:
		var f: Dictionary = cfg().fish[id]
		if not (kind in f.where) and not (dock and "pond" in f.where and id == "catfish"): continue
		if f.has("requires") and not (trouble and WS.fact(f.requires)): continue
		if f.has("season") and not f.season.any(func(x): return int(x) == Clock.season()): continue
		if f.has("weather") and not (Clock.weather in f.weather): continue
		if not _hour_ok(f): continue
		if not (b in f.bait): continue
		var w := float(f.w)
		if trouble and kind == "river" and id != "blackscale": w *= float(cfg().trouble_mul)
		if b != "" and f.bait.size() > 0 and f.bait[0] == b: w *= 1.6   # favourite bait
		if dock and id in ["catfish", "eel"]: w *= 2.0
		if deep: w *= 2.5 if id in ["trout", "rainbow", "eel"] else (0.3 if id == "minnow" else 1.0)
		out.append({"id":id,"w":w})
	return out

func roll(kind: String, b: String) -> String:
	if b == "" and randf() > float(cfg().no_bait_chance): return ""
	var cs := candidates(kind, b)
	var total := 0.0
	for c in cs: total += float(c.w)
	if total <= 0.0: return ""
	var r := randf() * total
	for c in cs:
		r -= float(c.w)
		if r <= 0.0: return c.id
	return cs[-1].id

func difficulty(id: String) -> float:
	return clamp(float(cfg().fish[id].diff) - level("fishing") * 0.008, 0.1, 0.9)

## Bait the player can use right now (in inventory). Keeps the chosen one if still owned.
func usable_baits() -> Array:
	var out := [""]
	for b in cfg().bait: if Inv.has(b): out.append(b)
	return out

func consume_bait() -> void:
	if bait != "" and not Inv.remove(bait): bait = ""
	if bait != "" and not Inv.has(bait): bait = ""

## Called by the minigame when a fish is landed. Returns size in cm.
func land(id: String) -> int:
	var f: Dictionary = cfg().fish[id]
	var sz := randi_range(int(f.size[0]), int(f.size[1]))
	last_size = sz
	Inv.add("fish_" + id)
	var first := not journal.has(id)
	var j: Dictionary = journal.get(id, {"n":0,"best":0,"first":Clock.date_str()})
	j.n = int(j.n) + 1; j.best = max(int(j.best), sz)
	journal[id] = j
	WS.bump("fish_caught"); WS.set_counter("fish_species", journal.size())
	if f.has("research"): Research.observe(f.research)
	add_hobby("fishing", 3.0 + float(f.diff) * 6.0)
	if first:
		Bus.say("새로운 물고기: %s (%dcm) — 일지에 기록했다." % [f.name, sz], "good")
		P.log_history("처음으로 %s을(를) 낚았다." % f.name)
	else:
		Bus.say("%s를 낚았다! (%dcm)" % [f.name, sz], "good")
	Sfx.play("pick")
	Bus.fish_caught.emit(id)
	return sz

func journal_lines() -> Array:
	var out := []
	for id in cfg().fish:
		var f: Dictionary = cfg().fish[id]
		if journal.has(id):
			var j: Dictionary = journal[id]
			var cond := "%s · 미끼 %s" % ["강" if f.where.has("river") and not f.where.has("pond") else ("연못" if not f.where.has("river") else "강·연못"), ", ".join(f.bait.filter(func(b): return b != "").map(func(b): return cfg().bait.get(b, b))) if f.bait.any(func(b): return b != "") else "없어도 됨"]
			if f.has("hours") and not f.hours.is_empty(): cond += " · %s시" % "~".join(f.hours.map(func(h): return str(int(h))))
			if f.has("weather"): cond += " · 비"
			if f.has("season"): cond += " · 겨울"
			out.append("[color=#f0c860]%s[/color] ×%d · 최대 %dcm · %s\n  [color=#8a8078]%s (%s)[/color]" % [f.name, int(j.n), int(j.best), j.first, f.desc, cond])
		else:
			out.append("[color=#5a5060]??? — 아직 낚지 못했다[/color]")
	return out

func to_dict() -> Dictionary: return {"j":journal,"h":hobby,"b":bait}
func from_dict(o: Dictionary) -> void:
	journal = o.get("j", {}); bait = o.get("b", "")
	hobby = {"fishing": 0.0, "cooking": 0.0}
	for k in o.get("h", {}): hobby[k] = float(o.h[k])

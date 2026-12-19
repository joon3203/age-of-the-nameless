extends Node
## The humanist: novelist and philosopher (the concept's 인문학자).
## Novels are made of what the player actually lived — "inspirations" unlock from real deeds and places
## (jail, wolves, the gallows, a wedding, famine, revolts...). Pick a genre and up to three inspirations:
## inspirations that fit the genre make a better book; the city's taste (shifting weekly) decides sales;
## under a junta, an occupation or a king, satire can get its author arrested.
## Philosophy: meditate once a day at a place of weight, gather thoughts, publish a treatise of faith or reason.
var seen := {}           # zone ids visited
var draft := {}          # {genre, insp:[ids], done:int}
var works: Array = []    # {kind, title, quality, weeks_left, genre}
var thoughts: Array = [] # place ids meditated at
var taste := "adventure"
var _t := 0.0

func cfg() -> Dictionary: return DB.d.get("letters", {})
func gname(g: String) -> String: return str(cfg().genres.get(g, g))

func new_game() -> void:
	seen = {}; draft = {}; works = []; thoughts = []; taste = "adventure"
	if not Bus.day_passed.is_connected(_on_day): Bus.day_passed.connect(_on_day)

func _process(delta: float) -> void:
	_t += delta
	if _t < 1.0 or G.world == null or G.player == null or G.player.area != "outside": return
	_t = 0.0
	var z: String = G.world.zone_at(G.player.global_position).get("id", "")
	if z != "" and not seen.has(z): seen[z] = true

# ---------------------------------------------------------------- inspirations
func _met(w: Dictionary) -> bool:
	for k in w:
		match k:
			"counter_above":
				for c in w[k]: if WS.counter(c) < int(w[k][c]): return false
			"fact": if not WS.fact(w[k]): return false
			"jailed": if Crime.times_jailed < int(w[k]): return false
			"zone_seen": if not seen.has(w[k]): return false
	return true

func inspirations() -> Array:
	return cfg().inspirations.filter(func(i): return _met(i.when))

func insp(id: String) -> Dictionary:
	for i in cfg().inspirations: if i.id == id: return i
	return {}

## Quality 1..10: skill, fitting inspirations, variety; shown while drafting.
func quality(genre: String, ids: Array) -> int:
	var q := 1.0 + Prof.level("humanist") / 20.0
	for id in ids:
		var i := insp(id)
		q += 2.0 if genre in i.get("tags", []) else 0.5
	if ids.size() >= 3: q += 1.0
	return clamp(int(round(q)), 1, 10)

func start_draft(genre: String, ids: Array) -> bool:
	if Prof.rank("humanist") < 0 or not draft.is_empty() or not cfg().genres.has(genre) or ids.is_empty() or ids.size() > 3: return false
	for id in ids: if not _met(insp(id).get("when", {"fact":"__never"})): return false
	draft = {"genre":genre,"insp":ids.duplicate(),"done":0}
	return true

func write_session() -> bool:
	if draft.is_empty() or WS.fact("writing_%d" % Clock.day()): return false
	WS.set_fact("writing_%d" % Clock.day())
	Clock.advance(float(cfg().session_hours) * 60.0)
	draft.done = int(draft.done) + 1
	Prof.add_xp("humanist", 3.0, "int")
	return true

func draft_ready() -> bool: return not draft.is_empty() and int(draft.done) >= int(cfg().sessions)

func censor_risk(genre: String) -> float:
	return float(cfg().censor_chance) if genre == "satire" and Power.regime in cfg().censor_regimes else 0.0

## Publish the finished novel. Returns {title, quality, arrested}.
func publish() -> Dictionary:
	if not draft_ready(): return {}
	var g: String = draft.genre
	var q := quality(g, draft.insp)
	var first: Dictionary = insp(draft.insp[0])
	var title := "%s — %s" % [first.name, gname(g)]
	var w := {"kind":"novel","title":title,"quality":q,"weeks_left":int(cfg().sale_weeks),"genre":g}
	works.append(w)
	draft = {}
	Prof.bump("works"); WS.bump("novels")
	Prof.add_xp("humanist", 6.0 + q, "int")
	Social.add_fame(1 + q / 3 + (2 if g == taste else 0), "humanist")
	P.log_history("소설 「%s」을(를) 펴냈다 (품질 %d)." % [title, q])
	var arrested := false
	if randf() < censor_risk(g):
		arrested = true
		Crime.bounty += 60; Bus.wanted_changed.emit(Crime.wanted_level())
		WS.post_news("%s 정권이 풍자극 「%s」을(를) 금서로 정하고 작가를 수배했다." % [Power.regime_name(), title])
	elif g == "satire":
		Social.add_faction("citizens", 4); Power.add_unrest(3.0, "풍자극이 돈다")
	return {"title":title,"quality":q,"arrested":arrested}

func weekly_sales(w: Dictionary) -> int:
	return int(int(w.quality) * float(cfg().sale_mul) * (1.6 if w.genre == taste else 1.0) * (1.4 if Science.has_invention("press") else 1.0))

# ---------------------------------------------------------------- philosophy
func can_meditate() -> String:
	if Prof.rank("humanist") < 0 or WS.fact("meditate_%d" % Clock.day()) or G.world == null or G.player == null: return ""
	for pl in cfg().places:
		var a: Variant = G.world.anchors.get(pl, null)
		if a != null and G.player.global_position.distance_to(a) < 90.0: return pl
	return ""

func meditate() -> bool:
	var pl := can_meditate()
	if pl == "": return false
	WS.set_fact("meditate_%d" % Clock.day())
	Clock.advance(90)
	thoughts.append(pl)
	P.train_stat("wil", 2.0); Prof.add_xp("humanist", 2.5, "wil")
	return true

## A treatise of faith or of reason: needs three thoughts; shifts temple or university and earns fame.
func publish_treatise(stance: String) -> bool:
	if thoughts.size() < 3 or not (stance in ["faith", "reason"]): return false
	var places: Array = thoughts.slice(0, 3)
	thoughts = thoughts.slice(3)
	var q := 2 + int(Prof.level("humanist") / 15.0) + (1 if places.has("gallows_hill") else 0)
	works.append({"kind":"treatise","title":"%s에서의 사색" % cfg().places[places[0]],"quality":q,"weeks_left":2,"genre":stance})
	Prof.bump("works")
	Social.add_fame(2 + q / 2, "humanist")
	if stance == "faith": Social.add_faction("temple", 4 + q); Social.add_faction("university", -2)
	else: Social.add_faction("university", 4 + q); Social.add_faction("temple", -3)
	Prof.add_xp("humanist", 8.0, "int")
	P.log_history("논고 「%s에서의 사색」을 펴냈다 (%s)." % [cfg().places[places[0]], "신앙" if stance == "faith" else "이성"])
	return true

func _on_day(d: int) -> void:
	if d % 7 == 0:
		taste = cfg().genres.keys()[(d / 7 + 3) % cfg().genres.size()]
		var pay := 0
		for w in works:
			if int(w.weeks_left) > 0:
				pay += weekly_sales(w) if w.kind == "novel" else int(w.quality) * 3
				w.weeks_left = int(w.weeks_left) - 1
		if pay > 0: Inv.add_gold(pay); Bus.say("인세 %dG가 들어왔다. 요즘 사람들은 %s을(를) 찾는다." % [pay, gname(taste)], "good")

func to_dict() -> Dictionary: return {"s":seen,"d":draft,"w":works,"t":thoughts,"ta":taste}
func from_dict(o: Dictionary) -> void:
	seen = o.get("s", {}); draft = o.get("d", {}); works = o.get("w", []); thoughts = o.get("t", []); taste = o.get("ta", "adventure")

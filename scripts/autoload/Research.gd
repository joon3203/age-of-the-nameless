extends Node
## Scholarship: gather notes -> run deduction experiments -> paper -> present for grant & fame.
## Each topic has hidden solution (one option for each of 3 variables), seeded per save.
var notes := 0.0              # general research notes, spent on trial runs
var field := {}               # topic data: tag -> count (observations of monsters, samples)
var topics := {}              # topic_id -> {solution:[..], trials:[{pick,hits}], eliminated:{}, solved:bool}
var papers: Array = []        # {topic,quality,presented,day}
var books_read := {}
var seed_ := 0

func new_game() -> void:
	notes = 0.0; field = {}; topics = {}; papers = []; books_read = {}; seed_ = G.rng.randi()

func topic_def(id: String) -> Dictionary: return DB.d.research.topics.get(id, {})

func available_topics() -> Array:
	var out := []
	for id in DB.d.research.topics:
		var t := topic_def(id)
		if t.has("requires_fact") and not WS.fact(t.requires_fact): continue
		if WS.fact(t.get("banned_by","__none")): continue
		if t.has("rank") and Prof.rank("scholar") < int(t.rank): continue
		if t.has("field_needed"):
			var ok := true
			for tag in t.field_needed:
				if int(field.get(tag,0)) < int(t.field_needed[tag]): ok = false
			if not ok: continue
		if _published(id): continue
		out.append(id)
	return out

func _published(id: String) -> bool:
	for p in papers:
		if p.topic == id: return true
	return false

func state(id: String) -> Dictionary:
	if not topics.has(id):
		var t := topic_def(id); var sol := []
		var r := RandomNumberGenerator.new(); r.seed = hash(str(seed_) + id)
		for v in t.vars:
			sol.append(r.randi_range(0, v.options.size() - 1))
		topics[id] = {"solution":sol,"trials":[],"eliminated":[],"solved":false}
	return topics[id]

func trial_cost(id: String) -> float: return float(topic_def(id).get("trial_cost", 1.0))

## Run one controlled experiment. picks = option index per variable. Returns hit count; -1 if no notes.
func run_trial(id: String, picks: Array) -> int:
	var c := trial_cost(id)
	if notes < c: return -1
	notes -= c
	var st := state(id); var hits := 0
	for i in range(picks.size()):
		if int(picks[i]) == int(st.solution[i]): hits += 1
	st.trials.append({"pick":picks.duplicate(),"hits":hits})
	Clock.advance(45.0)
	Prof.add_xp("scholar", 1.5, "int")
	if hits == picks.size():
		st.solved = true
		_write_paper(id, st)
	return hits

func _write_paper(id: String, st: Dictionary) -> void:
	var t := topic_def(id)
	var n: int = st.trials.size()
	var q: int = clamp(6 - n, 1, 5) + (1 if P.stat("int") >= 10 else 0)
	var p := {"topic":id,"quality":q,"presented":false,"day":Clock.day(),"name":t.paper}
	papers.append(p)
	Prof.bump("papers")
	Prof.add_xp("scholar", 6.0 + q * 2.0, "int")
	P.log_history("논문 「%s」을(를) 완성했다 (품질 %d)." % [t.paper, q])
	Bus.say("논문 완성: 「%s」 — 대학에서 발표하자" % t.paper, "good")
	Sfx.play("level")

func present(idx: int) -> Dictionary:
	var p: Dictionary = papers[idx]
	if p.presented: return {}
	p.presented = true
	var t := topic_def(p.topic)
	var grant := int(float(t.get("grant", 30)) * (0.6 + 0.2 * int(p.quality)) * Science.grant_mul(str(t.get("field", ""))))
	Inv.add_gold(grant)
	Social.add_fame(int(t.get("fame", 3)) + int(p.quality) / 2, "scholar")
	Social.add_faction("university", 3 + int(p.quality))
	Prof.bump("presented")
	Prof.add_xp("scholar", 5.0 + int(p.quality), "cha")
	WS.set_fact("published_" + p.topic)
	Combos.on_present(p)
	P.log_history("「%s」을(를) 학회에서 발표했다." % p.name)
	return {"grant":grant,"quality":p.quality,"name":p.name}

func add_notes(n: float) -> void:
	notes += n
	Bus.say("연구 자료 +%.1f (보유 %.1f)" % [n, notes], "info")

func observe(tag: String, amount := 1) -> void:
	field[tag] = int(field.get(tag,0)) + amount
	notes += 0.5 * amount
	if Combos.has("hunter", "scholar"): notes += 0.5 * amount   # tracker's eye + scholar's method
	Prof.add_xp("scholar", 1.0)
	Bus.say("관찰 기록: %s (%d회) · 자료 +%.1f" % [DB.d.research.field_tags.get(tag, tag), field[tag], 0.5 * amount], "info")

## Sit and read at a shelf. Time passes, notes accrue, weak ones limited per day.
func study_at_library(hours: float) -> void:
	Clock.advance(hours * 60.0)
	var base := 0.6 + P.stat("int") * 0.05
	if DB.d.races[P.race].has("study_mul"): base *= float(DB.d.races[P.race].study_mul)
	add_notes(base * hours)
	Prof.add_xp("scholar", 1.2 * hours, "int")

func read_book_item(id: String) -> bool:
	var it := DB.item(id)
	var b: Dictionary = it.get("book", {})
	if books_read.get(id, false):
		Bus.say("이미 읽은 책이다.", "info"); return false
	books_read[id] = true
	Clock.advance(float(b.get("hours", 1)) * 60.0)
	if b.has("rune"): Magic.learn_rune(b.rune)
	if b.has("spell"): Magic.learn_spell(b.spell)
	if b.has("prof"): Prof.add_xp(b.prof, float(b.get("xp", 3)))
	if b.has("notes"): add_notes(float(b.notes))
	P.train_stat("int", 3.0)
	Bus.say("「%s」을(를) 읽었다." % it.name, "good")
	return true

func to_dict() -> Dictionary: return {"n":notes,"f":field,"t":topics,"p":papers,"b":books_read,"s":seed_}
func from_dict(o: Dictionary) -> void:
	notes=float(o.n); field=o.f; topics=o.t; papers=o.p; books_read=o.b; seed_=int(o.s)

extends Node
## City-wide state + consequence rules. Rules in events.json turn player deeds into lasting changes:
## new contracts, price shifts, faction swings, laws, NPC behaviour. This is where systems interconnect.
var facts := {}
var counters := {}
var danger_ := 3.0           # 0..10 forest danger index
var news_log: Array = []
var _fired := {}
var policy := {"tax_rate":0.1}

func new_game() -> void:
	facts = {}; counters = {}; danger_ = 3.0; news_log = []; _fired = {}; policy = {"tax_rate":float(DB.bal("tax_rate",0.1))}
	if not Bus.hour_passed.is_connected(_on_hour):
		Bus.hour_passed.connect(_on_hour)
		Bus.day_passed.connect(_on_day)
		Bus.monster_killed.connect(_on_kill)

func fact(k: String) -> bool: return facts.get(k, false)
func set_fact(k: String, v := true) -> void:
	facts[k] = v
	Bus.fact_set.emit(k)
func counter(k: String) -> int: return int(counters.get(k, 0))
func set_counter(k: String, v: int) -> void: counters[k] = v
func bump(k: String, n := 1) -> void: counters[k] = counter(k) + n
func danger() -> float: return danger_
func tax_rate() -> float: return float(policy.tax_rate)
func has_vacancy(_k: String) -> bool: return bool(facts.get("vacancy_" + _k, false))

func post_news(t: String) -> void:
	news_log.push_front({"date":Clock.date_str(),"text":t})
	if news_log.size() > 30: news_log.pop_back()
	Bus.news.emit(t)
	Bus.say(t, "news")

func _on_kill(mid: String, zone: String, _p: Vector2) -> void:
	danger_ = max(0.0, danger_ - float(DB.mon(mid).get("danger_drop", 0.05)))
	bump("kills_total")
	bump("kills_" + mid)

func _on_day(_d: int) -> void:
	# monsters breed if nobody hunts
	danger_ = min(10.0, danger_ + float(DB.bal("danger_daily_growth", 0.25)))

func on_contract_done(_c: Dictionary) -> void:
	bump("contracts_done")

func _on_hour(_h: int) -> void:
	evaluate_rules()

func evaluate_rules() -> void:
	for ev in DB.d.events:
		if ev.get("once", true) and _fired.get(ev.id, false): continue
		if _cond(ev.get("when", {})):
			_fired[ev.id] = true
			_do(ev.get("do", []))

func _cond(w: Dictionary) -> bool:
	for k in w:
		var v = w[k]
		match k:
			"fact": if not fact(v): return false
			"not_fact": if fact(v): return false
			"all_facts":
				for f in v: if not fact(f): return false
			"danger_above": if danger_ <= float(v): return false
			"danger_below": if danger_ >= float(v): return false
			"fame_above": if Social.fame < int(v): return false
			"infamy_above": if Social.infamy < int(v): return false
			"tag_above":
				for t in v: if int(Social.fame_tags.get(t,0)) < int(v[t]): return false
			"counter_above":
				for c in v: if counter(c) < int(v[c]): return false
			"faction_above":
				for f in v: if Social.faction(f) < int(v[f]): return false
			"faction_below":
				for f in v: if Social.faction(f) > int(v[f]): return false
			"day_above": if Clock.day() < int(v): return false
	return true

func _do(acts: Array) -> void:
	for a in acts:
		match a.type:
			"news": post_news(a.text)
			"fact": set_fact(a.fact, a.get("value", true))
			"unfact": facts.erase(a.fact)
			"contract": Contracts.inject(a.id)
			"faction": Social.add_faction(a.faction, int(a.delta))
			"npc": Social.change(a.npc, a.delta, a.get("memory",""), a.get("tag",""))
			"price": Economy.price_mods[a.tag] = float(a.mul)
			"danger": danger_ = clamp(danger_ + float(a.delta), 0.0, 10.0)
			"gold": Inv.add_gold(int(a.amount)); Bus.say(a.get("say",""), "good")
			"tax": policy.tax_rate = float(a.rate)
			"case": if Cases.active(a.id): Cases._close(a.id, a.by)
			"history": P.log_history(a.text)
			"fame": Social.add_fame(int(a.delta), a.get("tag",""))
			"request":
				# NPC comes to the player with a concrete offer (see NPC.approach)
				if G.world: G.world.queue_approach(a.npc, a.topic)
	Bus.stats_changed.emit()

func to_dict() -> Dictionary: return {"f":facts,"c":counters,"d":danger_,"n":news_log,"fi":_fired,"p":policy}
func from_dict(o: Dictionary) -> void:
	facts=o.f; counters=o.c; danger_=float(o.d); news_log=o.n; _fired=o.fi; policy=o.p

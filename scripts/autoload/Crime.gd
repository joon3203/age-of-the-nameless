extends Node
## Crime pipeline: act -> witnesses (with identity certainty) -> report -> record/bounty -> arrest/trial/jail.
## Nothing is known until a witness actually reaches a guard.
var bounty := 0
var records: Array = []     # reported crimes {type,day,victim,certain,paid}
var pending: Array = []     # committed, not yet reported {id,type,victim,witnesses:[ids],pos,day,unsolved}
var jail_until := -1.0
var times_jailed := 0
var _next_id := 1

func new_game() -> void:
	bounty = 0; records = []; pending = []; jail_until = -1.0; times_jailed = 0; _next_id = 1

func wanted_level() -> int:
	if bounty <= 0: return 0
	if bounty < 60: return 1
	if bounty < 200: return 2
	return 3

func is_wanted() -> bool: return bounty > 0

func crime_def(t: String) -> Dictionary: return DB.bal("crimes", {}).get(t, {})

## Called by gameplay at the moment a crime happens.
func commit(type: String, victim := "", pos := Vector2.ZERO) -> Dictionary:
	var c := {"id":_next_id,"type":type,"victim":victim,"pos":[pos.x,pos.y],"day":Clock.day(),"witnesses":[],"unsolved":true}
	_next_id += 1
	var witnesses: Array = G.world.find_witnesses(pos, victim) if G.world else []
	for w in witnesses:
		c.witnesses.append(w.id)
		w.witness_crime(c)
	pending.append(c)
	Bus.crime_committed.emit(c)
	if witnesses.is_empty():
		Bus.say("아무도 보지 못한 것 같다...", "crime")
	else:
		Bus.say("누군가 봤다! %d명의 목격자." % witnesses.size(), "crime")
		Sfx.play("alert")
	return c

## Certainty 0..1: distance, darkness, disguise, familiarity. Below threshold -> "unknown suspect".
func identity_certainty(npc_id: String, dist: float) -> float:
	var v: float = 1.0 - clamp(dist / 140.0, 0.0, 0.7)
	if Clock.is_night(): v -= 0.25
	if Inv.equip.armor != "" and DB.item(Inv.equip.armor).get("disguise", false): v -= 0.35
	if Social.rel(npc_id).met: v += 0.3
	if P.race != "human": v += 0.1   # conspicuous in this city
	if Inv.equip.armor != "" and DB.item(Inv.equip.armor).get("uniform", false): v += 0.3  # everyone knows the watch
	v -= Duty.stealth_bonus()
	return clamp(v, 0.05, 1.0)

## A witness reached a guard (or the victim noticed and went to the watch).
func report(crime_id: int, witness_id: String, certainty: float) -> void:
	var c: Variant = null
	for p in pending:
		if p.id == crime_id: c = p
	if c == null: return
	if Power.player_rules():
		# the ruler is above the law — but the streets remember
		pending.erase(c); Power.state_crime(); return
	var def := crime_def(c.type)
	if certainty >= float(DB.bal("identify_threshold", 0.45)):
		pending.erase(c)
		var b := int(def.get("bounty", 20))
		bounty += b
		Social.add_infamy(int(def.get("infamy", 3)))
		Social.add_faction("guards", -int(def.get("rep", 3)))
		Social.add_faction("citizens", -int(def.get("rep", 3)))
		records.append({"type":c.type,"day":c.day,"victim":c.victim,"witness":witness_id})
		P.log_history("%s 혐의로 수배되었다 (현상금 %d)." % [def.get("name", c.type), bounty])
		Bus.say("%s이(가) 경비대에 신고했다! 현상금 %dG" % [DB.npc(witness_id).get("name","목격자"), bounty], "crime")
		Bus.crime_reported.emit(c)
		Bus.wanted_changed.emit(wanted_level())
		Sfx.play("alert")
	else:
		c.unsolved = true
		Bus.say("경비대가 인상착의가 불분명한 용의자를 수사 중이라는 소문이 돈다.", "news")
		WS.set_counter("watch_alert", WS.counter("watch_alert") + 1)
		c.witnesses.erase(witness_id)
		if c.witnesses.is_empty(): pending.erase(c)

func witness_silenced(witness_id: String) -> void:
	for p in pending:
		p.witnesses.erase(witness_id)

func pay_bounty() -> bool:
	var fee := int(bounty * float(DB.bal("bounty_settle_mul", 1.25)))
	if Inv.gold < fee: return false
	Inv.add_gold(-fee)
	P.log_history("현상금 %dG를 물고 사면받았다." % fee)
	bounty = 0
	Bus.wanted_changed.emit(0)
	return true

## Trial: evidence + reputation + race bias decide. Result is deterministic given state so players can plan.
func trial() -> Dictionary:
	var sev := 0
	for r in records: sev += int(crime_def(r.type).get("severity", 1))
	var base_days: float = clamp(1.0 + bounty / 40.0, 1.0, 14.0)
	var standing := 0.0
	for f in Regions.kinfo("court", ["citizens", "council"]): standing += Social.faction(str(f))
	var repmod: float = clamp(1.0 - standing * 0.01, 0.6, 1.5)
	if P.race == "dwarf" and not WS.fact("equal_rights"): repmod *= float(DB.bal("dwarf_court_bias", 1.2))
	var days := ceili(base_days * repmod)
	var fine: int = min(Inv.gold, int(bounty * 0.5))
	return Court.adjust({"days":days,"fine":fine,"sev":sev})

func serve_sentence() -> Dictionary:
	var v := trial()
	if Court.verdict():
		# acquitted: the charges are dropped, though stolen goods found on you are still taken
		for id in Inv.stolen.keys(): Inv.remove(id, int(Inv.stolen[id]))
		Inv.stolen.clear()
		bounty = 0; records.clear()
		P.log_history("재판에서 무죄로 풀려났다.")
		Bus.wanted_changed.emit(0)
		Clock.advance(240)
		v.days = 0; v.fine = 0; v.acquitted = true
		return v
	Inv.add_gold(-int(v.fine))
	for id in Inv.stolen.keys():
		Inv.remove(id, int(Inv.stolen[id]))
	Inv.stolen.clear()
	bounty = 0
	times_jailed += 1
	records.clear()
	P.log_history("재판 끝에 %d일을 감옥에서 보냈다." % v.days)
	Social.add_infamy(2)
	Bus.wanted_changed.emit(0)
	# Jail feeds you gruel: hunger doesn't kill, but body wastes.
	Clock.advance(float(v.days) * 1440.0)
	P.since_food = 600.0; P.since_water = 300.0; P.since_sleep = 0.0
	P.hp = P.max_hp() * 0.7; P.stamina = P.max_stamina()
	for s in ["str","con"]:
		P.stat_xp[s] = max(0.0, float(P.stat_xp.get(s,0.0)) - 5.0 * v.days)
	return v

## The part of the record that belongs to one kingdom: its bounty and its case files. (How often you have been
## jailed, and the case counter, stay with you.)
func local_dict() -> Dictionary: return {"b":bounty,"rec":records,"pen":pending}
func set_local(o: Dictionary) -> void:
	bounty = int(o.get("b", 0)); records = o.get("rec", []); pending = o.get("pen", [])
	for p in pending: p.id = int(p.id)

func to_dict() -> Dictionary: return {"b":bounty,"rec":records,"pen":pending,"j":times_jailed,"n":_next_id}
func from_dict(o: Dictionary) -> void:
	bounty=int(o.b); records=o.rec; pending=o.pen; times_jailed=int(o.j); _next_id=int(o.n)
	for p in pending:
		p.id = int(p.id)

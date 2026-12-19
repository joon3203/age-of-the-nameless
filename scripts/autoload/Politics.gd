extends Node
## Politician career: canvass + speeches -> election -> council bills that rewrite city rules (via WS actions).
## Every number that decides an outcome is visible to the player beforehand (projection, predicted votes).
var pledges := {}        # npc_id -> true, for the coming election
var platform := ""       # last speech platform id
var lobby := {}          # "bill:npc" -> bonus
var favors := {}         # "bill:npc" -> true (favor already asked)
var corruption := 0
var rival_seat := true   # the rival currently holds the contested seat

func new_game() -> void:
	pledges = {}; platform = ""; lobby = {}; favors = {}; corruption = 0; rival_seat = true
	if not Bus.hour_passed.is_connected(_on_hour):
		Bus.hour_passed.connect(_on_hour)
		Bus.day_passed.connect(_on_day)
		Bus.fact_set.connect(_on_fact)

func cfg() -> Dictionary: return DB.d.get("politics", {})
func rank() -> int: return Prof.rank("politician")
func bill(id: String) -> Dictionary: return cfg().bills.get(id, {})

# ---------------------------------------------------------------- election
func election_day() -> int:
	var every := int(cfg().election_every)
	var d := Clock.day()
	var e := (d / every) * every + every - 1
	if d == e and WS.fact("election_%d" % e): e += every
	return e

func days_to_election() -> int: return election_day() - Clock.day()

func is_candidate() -> bool: return rank() == 0

func support_score(id: String) -> int:
	var r := Social.rel(id); var n := DB.npc(id)
	var s: float = float(r.aff) * 0.5 + float(r.trust) * 0.5 + float(r.respect) * 0.3
	s += Social.faction(n.get("faction", "citizens")) * 0.5
	s += (P.stat("cha") - 5) * 3.0 + Social.fame * 0.2 - Social.infamy * 0.5
	if platform != "" and n.get("faction", "") in cfg().platforms[platform].likes: s += float(cfg().platform_bonus)
	if WS.fact("scandal"): s -= 10.0
	return int(round(s))

func can_canvass(id: String) -> bool:
	var n := DB.npc(id)
	return is_candidate() and Power.elections_on() and not Power.exiled() and not pledges.has(id) and n.get("faction", "") != "underworld" and id != cfg().rival and id != "kid" and not n.get("child", false)

func canvass(id: String) -> bool:
	WS.set_fact("canvass_%s_%d" % [id, Clock.day()])
	Clock.advance(30)
	Prof.add_xp("politician", 2.0, "cha")
	if support_score(id) >= int(cfg().pledge_threshold):
		pledges[id] = true
		Social.change(id, {"trust":2}, "지지를 약속했다", "pledge")
		Bus.say("%s이(가) 지지를 약속했다. (지지 %d명)" % [DB.npc(id).name, pledges.size()], "good")
		return true
	Social.change(id, {"aff":-2}, "표를 구걸했다", "canvass_no")
	Bus.say("%s은(는) 확답을 피했다." % DB.npc(id).name, "info")
	return false

## {you, rival} — deterministic, shown to the player.
func projection() -> Dictionary:
	var c := cfg()
	var you: int = pledges.size() * int(c.pledge_votes) + max(0, Social.faction("citizens")) / int(c.citizens_div) + Social.fame / int(c.fame_div) + Combos.patrol_votes()
	var rival: int = int(c.rival_base) + (4 if WS.fact("scandal") else 0) + Social.infamy / 4
	return {"you":you,"rival":rival}

func hold_election() -> Dictionary:
	var e := Clock.day()
	WS.set_fact("election_%d" % e)
	var res := projection()
	var rv: String = DB.npc(cfg().rival).name
	if is_candidate():
		res.won = int(res.you) > int(res.rival)
		if res.won:
			Prof.bump("elections_won")
			Prof.apply_rankup("politician")
			rival_seat = false
			Social.change(cfg().rival, {"aff":-8,"respect":6}, "선거에서 나를 이겼다", "election")
			WS.post_news("선거 결과: 무명의 후보가 %d 대 %d로 %s을(를) 꺾고 의원이 되었다!" % [res.you, res.rival, rv])
			P.log_history("시의원 선거에서 당선되었다 (%d:%d)." % [res.you, res.rival])
		else:
			Social.add_faction("council", -2)
			WS.post_news("선거 결과: %s이(가) %d 대 %d로 의석을 지켰다." % [rv, res.rival, res.you])
			P.log_history("시의원 선거에서 낙선했다 (%d:%d)." % [res.you, res.rival])
	else:
		res.won = false
	pledges.clear()
	return res

func _on_hour(h: int) -> void:
	if h == int(cfg().get("election_hour", 18)) and Clock.day() == election_day() and not WS.fact("election_%d" % Clock.day()):
		if Power.elections_on(): hold_election()
		else:
			WS.set_fact("election_%d" % Clock.day()); pledges.clear()
			if is_candidate(): Bus.say("%s 아래에서는 선거가 열리지 않는다." % Power.regime_name(), "news")
	elif h == 9 and is_candidate() and days_to_election() == 1:
		Bus.say("내일 저녁 6시 시의원 선거! 예상 득표 %d:%d" % [projection().you, projection().rival], "news")

func _on_day(d: int) -> void:
	if rank() >= 1 and d % 7 == 0:
		var pay := int(cfg().salary) + int(cfg().salary_per_rank) * (rank() - 1)
		Inv.add_gold(pay); Bus.say("의원 세비 %dG가 지급되었다." % pay, "good")

# ---------------------------------------------------------------- speeches
func speech(pid: String) -> float:
	var pf: Dictionary = cfg().platforms[pid]
	var power: float = 0.6 + (P.stat("cha") + P.stat("int")) * 0.04 + Social.fame * 0.01 - Social.infamy * 0.015
	for f in pf.effects: Social.add_faction(f, int(round(float(pf.effects[f]) * power)), true)
	platform = pid
	Clock.advance(120)
	Prof.add_xp("politician", 5.0, "cha")
	Social.add_fame(1, "politician")
	WS.bump("speeches")
	return power

# ---------------------------------------------------------------- council
func councilors() -> Array:
	return cfg().councilors.filter(func(id): return not Social.dead_npcs.has(id) and not Duty.npc_jailed(id))

## The chamber sits every third day, 10-13h: councillors leave their work for their benches in the parliament.
func in_session() -> bool:
	return Clock.day() % 3 == 1 and Clock.hour() >= 10.0 and Clock.hour() < 13.0

func slot_override(id: String) -> Dictionary:
	if not in_session(): return {}
	var cs: Array = cfg().councilors
	var i := cs.find(id)
	if i < 0 or not councilors().has(id): return {}
	return {"at": "parl_seat_%d" % i}

func can_hold_session() -> bool:
	return rank() >= 1 and not Power.exiled() and Clock.hour() >= 9 and Clock.hour() < 18 and not WS.fact("session_%d" % Clock.day())

func available_bills() -> Array:
	var out := []
	for id in cfg().bills:
		var req: String = bill(id).get("requires_combo", "")
		if req != "" and not Combos.has(req.get_slice("+", 0), req.get_slice("+", 1)): continue
		if not WS.fact("bill_" + id): out.append(id)
	return out

func vote_score(npc_id: String, bill_id: String) -> int:
	var r := Social.rel(npc_id)
	var st := int(bill(bill_id).stance.get(npc_id, 0))
	var v: float = st * 30.0 + float(r.trust) * 0.5 + float(r.aff) * 0.2
	v += float(lobby.get(bill_id + ":" + npc_id, 0))
	if npc_id == "odil" and WS.fact("vacancy_mayor"): v -= 15.0   # rival for the mayoralty
	return int(round(v))

func votes_yes(npc_id: String, bill_id: String) -> bool: return vote_score(npc_id, bill_id) >= int(cfg().yes_threshold)

func needed_yes() -> int:
	# 5 councillors + you = 6 seats. Majority 4; the chair breaks ties (3); a mayor needs only 3 as well.
	return 3 if rank() >= 2 else 4

func predict(bill_id: String) -> Dictionary:
	var yes := ["나"]; var no := []
	for c in councilors():
		if votes_yes(c, bill_id): yes.append(DB.npc(c).name)
		else: no.append(DB.npc(c).name)
	return {"yes":yes,"no":no,"pass":yes.size() >= needed_yes()}

func propose(bill_id: String) -> bool:
	WS.set_fact("session_%d" % Clock.day())
	Clock.advance(180)
	var b := bill(bill_id)
	var pr := predict(bill_id)
	for c in councilors():
		var st := int(b.stance.get(c, 0))
		if st < 0 and votes_yes(c, bill_id): Social.change(c, {"aff":-2}, "원치 않는 법안에 표를 줬다", "vote")
	for k in lobby.keys(): if str(k).begins_with(bill_id + ":"): lobby.erase(k)
	if pr.pass:
		WS.set_fact("bill_" + bill_id)
		WS._do(b.do)
		Prof.bump("bills_passed"); WS.bump("bills_total")
		Prof.add_xp("politician", 10.0, "int"); Social.add_fame(2, "politician"); Social.add_faction("council", 3)
		P.log_history("법안 '%s'을(를) 통과시켰다 (찬성 %d)." % [b.name, pr.yes.size()])
		Bus.say("가결! %s" % b.name, "good")
		WS.evaluate_rules()
		return true
	Prof.add_xp("politician", 3.0, "int"); Social.add_faction("council", -2)
	Bus.say("부결: %s (찬성 %d/%d)" % [b.name, pr.yes.size(), needed_yes()], "bad")
	return false

## Ask a favour: costs the councillor's goodwill but is clean.
func ask_favor(npc_id: String, bill_id: String) -> bool:
	var key := bill_id + ":" + npc_id
	if favors.has(key) or int(Social.rel(npc_id).trust) < int(cfg().favor_trust): return false
	favors[key] = true
	lobby[key] = int(lobby.get(key, 0)) + int(cfg().favor_bonus)
	Social.change(npc_id, {"trust":-5}, "법안 지지를 빚졌다", "favor")
	return true

## Bribe: works, but every bribe is written in someone's ledger. Corruption is visible; 3 = public scandal.
func bribe(npc_id: String, bill_id: String) -> bool:
	if Inv.gold < int(cfg().bribe_cost): return false
	Inv.add_gold(-int(cfg().bribe_cost))
	var key := bill_id + ":" + npc_id
	lobby[key] = int(lobby.get(key, 0)) + int(cfg().bribe_bonus)
	corruption += 1
	WS.set_counter("corruption", corruption)
	Social.add_faction("underworld", 1)
	Bus.say("돈주머니가 조용히 오갔다. (부패 %d/%d)" % [corruption, int(cfg().scandal_at)], "crime")
	WS.evaluate_rules()
	return true

func _on_fact(f: String) -> void:
	if f == "scandal" and rank() >= 1:
		Prof.rank_["politician"] = 0
		Prof.counters["elections_won"] = 0
		rival_seat = true
		Social.add_infamy(8)
		P.log_history("뇌물 스캔들로 의원직에서 탄핵되었다.")
		Bus.say("탄핵! 의원직을 잃었다. 다시 선거에 나서야 한다.", "bad")
		Bus.profession_changed.emit("politician")

func tracker_text() -> String:
	var r := rank()
	if r < 0: return ""
	var t := ""
	if r == 0:
		var p := projection()
		t = "[color=#c0d0ff]◆ 선거 D-%d · %d:%d · 지지%d[/color]\n" % [days_to_election(), p.you, p.rival, pledges.size()]
	if corruption > 0: t += "[color=#ff9a80]부패 %d/%d[/color]\n" % [corruption, int(cfg().scandal_at)]
	return t

func to_dict() -> Dictionary: return {"pl":pledges,"pf":platform,"lb":lobby,"fv":favors,"cor":corruption,"rs":rival_seat}
func from_dict(o: Dictionary) -> void:
	pledges = o.get("pl", {}); platform = o.get("pf", ""); lobby = o.get("lb", {}); favors = o.get("fv", {})
	corruption = int(o.get("cor", 0)); rival_seat = bool(o.get("rs", true))

extends Node
## Two-slot specialisation. Everyone may dabble up to unspec_cap; past lock_at a slot is fixed.
## Titles come from rank-ups (requirements in professions.json), never from raw skill alone.
var level_ := {}     # pid -> float proficiency 0..100
var rank_ := {}      # pid -> int rank index, -1 = unregistered
var slots: Array = ["", ""]
var locked := {}     # pid -> bool
var counters := {}   # free-form achievement counters e.g. hunter_contracts
var titles_past: Array = []

func new_game() -> void:
	level_ = {}; rank_ = {}; slots = ["", ""]; locked = {}; counters = {}; titles_past = []
	for pid in DB.d.professions:
		level_[pid] = 0.0; rank_[pid] = -1

func def(pid: String) -> Dictionary: return DB.d.professions.get(pid, {})
func level(pid: String) -> float: return float(level_.get(pid, 0.0))
func rank(pid: String) -> int: return int(rank_.get(pid, -1))
func rank_name(pid: String) -> String:
	var r := rank(pid)
	return "미등록" if r < 0 else str(def(pid).ranks[r].name)
func in_slot(pid: String) -> bool: return pid in slots
func free_slot() -> int: return slots.find("")
func cap(pid: String) -> float:
	return 100.0 if in_slot(pid) else float(DB.bal("unspec_cap", 15))

func count(key: String) -> int: return int(counters.get(key, 0))
func bump(key: String, n := 1) -> void: counters[key] = count(key) + n

func add_xp(pid: String, amount: float, stat_hint := "") -> void:
	if not level_.has(pid): return
	var mul := P.learn_mul()
	var r: Dictionary = DB.d.races[P.race]
	mul *= float(r.get("learn", {}).get(pid, 1.0))
	# diminishing returns with level: real investment required
	var cur := level(pid)
	var gain := amount * mul / (1.0 + cur * 0.03)
	var c := cap(pid)
	if cur >= c:
		if not in_slot(pid) and int(cur) == int(c):
			_cap_hint(pid)
		return
	level_[pid] = min(c, cur + gain)
	if stat_hint != "": P.train_stat(stat_hint, amount * 0.5)
	if in_slot(pid) and not locked.get(pid, false) and level(pid) >= float(DB.bal("lock_at", 30)):
		locked[pid] = true
		Bus.say("%s의 길이 몸에 배었다. 전문 슬롯이 고정되었다." % def(pid).name, "good")
		P.log_history("%s 전문화가 확정되었다." % def(pid).name)
	Bus.profession_changed.emit(pid)

var _hinted := {}
func _cap_hint(pid: String) -> void:
	if _hinted.get(pid, false): return
	_hinted[pid] = true
	Bus.say("%s 숙련도의 한계. 정식 등록(전문 슬롯)이 있어야 더 성장한다." % def(pid).name, "info")

func register(pid: String) -> bool:
	## Takes a slot and grants rank 0.
	if in_slot(pid):
		rank_[pid] = max(0, rank(pid)); return true
	var i := free_slot()
	if i < 0: return false
	slots[i] = pid
	rank_[pid] = 0
	P.log_history("%s의 길에 들어섰다." % def(pid).name)
	Bus.say("%s 등록: %s" % [def(pid).name, rank_name(pid)], "good")
	Sfx.play("level")
	Bus.profession_changed.emit(pid)
	return true

func abandon(pid: String) -> bool:
	## Deep specialisations wipe skill/title but never the chronicle or relationships.
	if not in_slot(pid): return false
	if rank(pid) >= 0: titles_past.append({"pid":pid,"rank":rank_name(pid),"day":Clock.day()})
	P.log_history("%s의 길을 내려놓았다 (최종: %s)." % [def(pid).name, rank_name(pid)])
	slots[slots.find(pid)] = ""
	locked.erase(pid)
	level_[pid] = 0.0
	rank_[pid] = -1
	if pid == "mage": Magic.on_abandon()
	Bus.profession_changed.emit(pid)
	return true

## Entry conditions some guilds impose before they take you at all.
func reg_missing(pid: String) -> Array:
	var rq: Dictionary = def(pid).get("reg_req", {})
	var miss := []
	if rq.get("not_wanted", false) and Crime.is_wanted(): miss.append("수배자는 받지 않는다")
	if rq.has("infamy_below") and Social.infamy >= int(rq.infamy_below): miss.append("악명이 너무 높다 (%d)" % Social.infamy)
	for s in rq.get("stat", {}):
		if P.stat(s) < int(rq.stat[s]): miss.append("%s %d 필요" % [P.stat_label(s), rq.stat[s]])
	for f in rq.get("rep", {}):
		if Social.faction(f) < int(rq.rep[f]): miss.append("%s 평판 %d 필요" % [Social.faction_label(f), rq.rep[f]])
	if rq.get("not_soldier_known", false) and Prof.rank("soldier") >= 2: miss.append("\"경비대 간부를 믿을 순 없지.\"")
	return miss

## Returns {ok:bool, missing:Array[String], next:Dictionary}
func check_rankup(pid: String) -> Dictionary:
	var r := rank(pid); var ranks: Array = def(pid).ranks
	if r < 0: return {"ok":false,"missing":["먼저 등록해야 한다"],"next":{}}
	if r + 1 >= ranks.size(): return {"ok":false,"missing":["이미 최고 등급이다"],"next":{}}
	var nx: Dictionary = ranks[r + 1]; var req: Dictionary = nx.get("req", {})
	var miss := []
	if req.has("level") and level(pid) < float(req.level): miss.append("숙련도 %d 필요 (현재 %d)" % [req.level, level(pid)])
	if req.has("gold") and Inv.gold < int(req.gold): miss.append("심사비 %dG 필요" % req.gold)
	for k in req.get("count", {}):
		var label: String = DB.bal("counter_labels", {}).get(k, k)
		if count(k) < int(req.count[k]): miss.append("%s %d/%d" % [label, count(k), req.count[k]])
	if req.has("rep"):
		for fac in req.rep:
			if Social.faction(fac) < int(req.rep[fac]):
				miss.append("%s 평판 %d 필요 (현재 %d)" % [Social.faction_label(fac), req.rep[fac], Social.faction(fac)])
	if req.has("trust"):
		for n in req.trust:
			if Social.rel(n).trust < int(req.trust[n]):
				miss.append("%s의 신뢰 %d 필요" % [DB.npc(n).name, req.trust[n]])
	if req.has("vacancy") and not WS.has_vacancy(req.vacancy):
		miss.append("현재 공석이 없다")
	return {"ok":miss.is_empty(),"missing":miss,"next":nx}

func apply_rankup(pid: String) -> void:
	var r := rank(pid) + 1
	var nx: Dictionary = def(pid).ranks[r]
	Inv.add_gold(-int(nx.get("req", {}).get("gold", 0)))
	rank_[pid] = r
	Social.add_fame(int(nx.get("fame", 3)))
	Bus.say("승급: %s — %s" % [def(pid).name, nx.name], "good")
	P.log_history("%s 등급이 '%s'(으)로 올랐다." % [def(pid).name, nx.name])
	Bus.rank_up.emit(pid, nx.name)
	Bus.profession_changed.emit(pid)
	Sfx.play("level")

func is_tax_exempt() -> bool:
	## Students and clergy pay no tax (design rule).
	for pid in slots:
		if pid == "": continue
		var r := rank(pid)
		if r >= 0 and bool(def(pid).ranks[r].get("tax_exempt", false)): return true
	return false

func to_dict() -> Dictionary: return {"lv":level_,"rk":rank_,"slots":slots,"locked":locked,"cnt":counters,"past":titles_past}
func from_dict(o: Dictionary) -> void:
	new_game()
	for k in o.lv: level_[k] = float(o.lv[k])
	for k in o.rk: rank_[k] = int(o.rk[k])
	slots = o.slots; locked = o.locked; counters = o.cnt; titles_past = o.past

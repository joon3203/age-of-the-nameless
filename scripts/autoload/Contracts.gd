extends Node
## Guild contract board. Contracts are data; board rolls daily; world events can inject new ones.
var board: Array = []       # available contract instances
var active: Array = []      # accepted
var _uid := 1

func new_game() -> void:
	board = []; active = []; _uid = 1
	if not Bus.monster_killed.is_connected(_on_kill):
		Bus.monster_killed.connect(_on_kill)
		Bus.day_passed.connect(func(_d): reroll())
	reroll()

func _make(id: String) -> Dictionary:
	var def: Dictionary = DB.d.contracts[id]
	var mult: float = 1.0 + float(WS.danger()) * 0.05
	var inst := {"uid":_uid,"id":id,"name":def.name,"desc":def.desc,"target":def.target,"need":int(def.need),"have":0,
		"reward":int(float(def.reward) * mult),"tier":int(def.get("tier",0)),"zone":def.get("zone",""),"proof":def.get("proof",""),"special":def.get("special",false),"day":Clock.day()}
	_uid += 1
	return inst

func reroll() -> void:
	var keep: Array = board.filter(func(c): return c.get("special", false))
	board = keep
	var pool: Array = []
	for id in DB.d.contracts:
		var def: Dictionary = DB.d.contracts[id]
		if def.get("special", false): continue
		if def.has("requires_fact") and not WS.fact(def.requires_fact): continue
		if int(def.get("tier",0)) <= max(0, Prof.rank("hunter")) + 1:
			pool.append(id)
	pool.shuffle()
	for i in range(min(int(DB.bal("board_size", 4)), pool.size())):
		board.append(_make(pool[i]))
	Bus.contract_changed.emit()

func inject(id: String) -> void:
	for c in board: if c.id == id: return
	for c in active: if c.id == id: return
	board.push_front(_make(id))
	Bus.contract_changed.emit()

func can_take(c: Dictionary) -> bool:
	return int(c.tier) <= max(0, Prof.rank("hunter")) and active.size() < int(DB.bal("max_active_contracts", 3))

## Haggling (the Witcher): ask for more before you take the job. Charm and fame help; push too far and the client
## walks away from the table — the job stays, but at a fixed price and no more haggling.
func haggle(uid: int) -> String:
	for c in board:
		if int(c.uid) != uid: continue
		var tries := int(c.get("haggled", 0))
		if tries >= 3 or c.get("haggle_shut", false): return "shut"
		c["haggled"] = tries + 1
		var chance: float = clamp(0.45 + P.stat("cha") * 0.04 + Social.fame * 0.004 - tries * 0.18, 0.1, 0.9)
		if randf() < chance:
			var raise := int(ceil(int(c.reward) * randf_range(0.10, 0.22)))
			c.reward = int(c.reward) + raise
			P.train_stat("cha", 1.0)
			return "up:%d" % raise
		c["haggle_shut"] = true
		c.reward = int(int(c.reward) * 0.95)
		return "down"
	return "none"

func accept(uid: int) -> bool:
	for c in board:
		if int(c.uid) == uid:
			if not can_take(c): return false
			board.erase(c); active.append(c)
			Bus.say("의뢰 수락: %s" % c.name, "info")
			Bus.contract_changed.emit()
			return true
	return false

func _on_kill(mid: String, zone: String, _pos: Vector2) -> void:
	P.kills[mid] = int(P.kills.get(mid, 0)) + 1
	for c in active:
		if c.target == mid and int(c.have) < int(c.need):
			c.have = int(c.have) + 1
			Bus.say("%s: %d/%d" % [c.name, c.have, c.need], "info")
			Bus.contract_changed.emit()

func is_done(c: Dictionary) -> bool:
	if int(c.have) < int(c.need): return false
	if c.proof != "" and not Inv.has(c.proof, int(c.need)): return false
	return true

func turn_in(uid: int) -> bool:
	for c in active:
		if int(c.uid) == uid and is_done(c):
			if c.proof != "": Inv.remove(c.proof, int(c.need))
			active.erase(c)
			Inv.add_gold(int(c.reward))
			Prof.bump("hunter_contracts")
			Prof.add_xp("hunter", 6.0 + float(c.tier) * 4.0, "dex")
			Social.add_faction("guild", 2 + int(c.tier))
			Social.add_fame(1 + int(c.tier), "hero")
			WS.on_contract_done(c)
			Bus.say("의뢰 완료! 보상 %dG" % c.reward, "good")
			Sfx.play("coin")
			Bus.contract_changed.emit()
			return true
	return false

func track_hint(c: Dictionary) -> String:
	return "%s — 대상: %s %d/%d" % [DB.bal("zones", {}).get(c.zone, {}).get("name", "숲"), DB.mon(c.target).get("name", c.target), c.have, c.need]

func to_dict() -> Dictionary: return {"b":board,"a":active,"u":_uid}
func from_dict(o: Dictionary) -> void:
	board=o.b; active=o.a; _uid=int(o.u)

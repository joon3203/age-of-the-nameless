extends Node
## Contract killing (the concept's 살인 청부업자). Grim of the Black Crow hands out a name and a district.
## The mark walks there at night with bodyguards; killing them is murder — if anyone sees, it is reported
## like any other murder. Bring back the signet ring for the fee. Three clean kills and the underworld
## starts calling you by a darker name.
var job := {}        # {name, spot, deadline_day, spawned, done}
var kills := 0
var _units: Array = []
var _t := 0.0

func cfg() -> Dictionary: return DB.bal("hits", {})

func new_game() -> void:
	job = {}; kills = 0; _units = []
	if not Bus.monster_killed.is_connected(_on_kill): Bus.monster_killed.connect(_on_kill)

func eligible() -> bool:
	return Prof.rank("thief") >= 1 or Social.faction("underworld") >= int(cfg().underworld_req)

func can_take() -> bool: return eligible() and job.is_empty() and not Duty.has_job()

func fee() -> int: return int(cfg().pay) + int(cfg().pay_per_rank) * max(0, Prof.rank("thief"))

func take() -> bool:
	if not can_take(): return false
	var ms: Array = cfg().marks
	var mk: Array = ms[(Clock.day() + kills) % ms.size()]
	job = {"name":mk[0],"spot":mk[1],"deadline_day":Clock.day() + int(cfg().nights),"spawned":false,"done":false}
	return true

func guards_n() -> int: return min(int(cfg().max_guards), int(cfg().guards_base) + int(cfg().guards_per_rank) * max(0, Prof.rank("thief")))

func _process(delta: float) -> void:
	if job.is_empty() or G.world == null or G.player == null: return
	_t += delta
	if _t < 0.5: return
	_t = 0.0
	if not job.done and Clock.day() > int(job.deadline_day):
		_fail("표적이 도시를 떠났다."); return
	if not job.spawned and Clock.is_night() and not job.done:
		var at: Vector2 = G.world.anchors.get(job.spot, G.world.anchors.plaza)
		if G.player.area == "outside" and G.player.global_position.distance_to(at) < 260.0:
			_spawn(at)

func _spawn(at: Vector2) -> void:
	job.spawned = true
	_units.clear()
	var mk: Node = G.world.spawn_monster("mark", at, "town")
	if mk: _units.append(mk)
	for i in guards_n():
		var g: Node = G.world.spawn_monster("bodyguard", at + Vector2(randf_range(-30, 30), randf_range(-20, 20)), "town")
		if g: _units.append(g)
	Bus.say("%s이(가) 경호원 %d명과 함께 나타났다." % [job.name, guards_n()], "crime")

func _on_kill(mid: String, _z: String, pos: Vector2) -> void:
	if mid != "mark" or job.is_empty() or job.done: return
	job.done = true
	# a killing in the city is murder: whoever saw it goes to the watch
	Crime.commit("murder", "", pos)
	Prof.add_xp("thief", 10.0, "dex")
	Bus.say("표적이 쓰러졌다. 인장 반지를 그림에게.", "crime")

func can_collect() -> bool: return not job.is_empty() and job.done and Inv.has("signet_ring")

func collect() -> int:
	if not can_collect(): return 0
	Inv.remove("signet_ring")
	var pay := fee()
	Inv.add_gold(pay)
	kills += 1
	Social.add_faction("underworld", 6); Social.add_infamy(4)
	Prof.bump("hits")
	P.log_history("청부를 끝냈다: %s." % job.name)
	if kills == 3:
		WS.set_fact("assassin")
		P.log_history("뒷골목은 당신을 '까마귀'라 부르기 시작했다.")
		Bus.say("뒷골목의 이름: 까마귀 (청부 살인자)", "crime")
	for u in _units:
		if is_instance_valid(u) and not u.dead: u._remove()
	_units.clear()
	job = {}
	return pay

func _fail(why: String) -> void:
	for u in _units:
		if is_instance_valid(u) and not u.dead: u._remove()
	_units.clear()
	job = {}
	Social.add_faction("underworld", -5); Social.change("grim", {"trust":-6}, "청부를 망쳤다", "hit_fail")
	Bus.say("청부 실패: " + why, "bad")

func tracker_text() -> String:
	if job.is_empty(): return ""
	if job.done: return "[color=#c08080]✝ 청부 완료 — 인장 반지를 그림에게[/color]\n"
	return "[color=#c08080]✝ 청부: %s · %s, 밤 · D-%d[/color]\n" % [job.name, DB.bal("zones", {}).get(G.world.zone_at(G.world.anchors.get(job.spot, Vector2.ZERO)).get("id", ""), {}).get("name", job.spot) if G.world else job.spot, int(job.deadline_day) - Clock.day()]

func to_dict() -> Dictionary: return {"j":job,"k":kills}
func from_dict(o: Dictionary) -> void:
	job = o.get("j", {}); kills = int(o.get("k", 0))
	if not job.is_empty(): job.spawned = false

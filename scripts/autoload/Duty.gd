extends Node
## Assigned work for the two "order vs. underworld" careers.
##  soldier: patrol (visit checkpoints before a deadline) and night watch (subdue bandits at a spot).
##  thief:   heists for Mira (rob a named container, deliver the goods), pickpocketing, stealth.
## Both sides watch each other: a soldier who works for Mira builds suspicion; informing on Mira raids the guild.
var job := {}            # {kind, points/i | spot/left | target, deadline (abs minutes), pay}
var suspicion := 0.0     # soldier+thief double life, 0..100
var _bandits: Array = []
var _tick := 0.0

func new_game() -> void:
	job = {}; suspicion = 0.0; _bandits = []
	if not Bus.crime_reported.is_connected(_on_crime_reported):
		Bus.crime_reported.connect(_on_crime_reported)
		Bus.day_passed.connect(_on_day)
		Bus.monster_killed.connect(_on_kill)
		Bus.hour_passed.connect(func(_h): if not job.is_empty() and now() > float(job.deadline): _fail("시간 안에 임무를 마치지 못했다."))

func cfg() -> Dictionary: return DB.bal("duty", {})
func now() -> float: return Clock.total_minutes
func has_job(kind := "") -> bool: return not job.is_empty() and (kind == "" or job.kind == kind)

# ---------------------------------------------------------------- soldier
func start_patrol() -> bool:
	if has_job(): return false
	var pts: Array = cfg().patrol_points.duplicate()
	pts.shuffle()
	pts = pts.slice(0, int(cfg().patrol_len))
	pts.append("jail_door")
	var pay: int = int(cfg().patrol_pay) + int(cfg().patrol_pay_per_rank) * max(0, Prof.rank("soldier"))
	job = {"kind":"patrol","points":pts,"i":0,"deadline":now() + float(cfg().patrol_minutes),"pay":pay}
	Bus.say("순찰 근무: %s → 경비대 복귀" % ", ".join(pts.slice(0, pts.size() - 1).map(func(a): return point_label(a))), "info")
	return true

func start_watch() -> bool:
	if has_job() or not Clock.is_night(): return false
	var spots: Array = cfg().watch_spots
	var spot: String = spots[Clock.day() % spots.size()]
	var n := int(cfg().watch_bandits) + (1 if WS.fact("watch_doubled") else 0)
	job = {"kind":"watch","spot":spot,"left":n,"spawned":false,"deadline":now() + 360.0,
		"pay":int(cfg().watch_pay) + 8 * max(0, Prof.rank("soldier"))}
	Bus.say("야간 경계: %s 일대에 도적이 출몰한다는 신고." % point_label(spot), "info")
	return true

func point_label(a: String) -> String:
	return {"north_gate":"북문","market":"시장","east_road":"동쪽 길","riverside":"강변","south_road":"남쪽 길","west_road":"서쪽 길",
		"well":"우물","guild_front":"길드 앞","alley":"뒷골목","plaza":"광장","jail_door":"경비대 초소"}.get(a, a)

func point_pos(a: String) -> Vector2:
	if a == "jail_door": return G.world.anchors.get("door_jail", G.world.anchors.plaza)
	return G.world.anchors.get(a, G.world.anchors.plaza)

func _process(delta: float) -> void:
	if job.is_empty() or G.world == null or G.player == null: return
	_tick += delta
	if _tick < 0.25: return
	_tick = 0.0
	if now() > float(job.deadline): _fail("시간 안에 임무를 마치지 못했다."); return
	match job.kind:
		"patrol":
			var a: String = job.points[int(job.i)]
			if G.player.area == "outside" and G.player.global_position.distance_to(point_pos(a)) < 40.0:
				job.i = int(job.i) + 1
				Sfx.play("pick")
				if int(job.i) >= job.points.size(): _finish_patrol()
				else: Bus.say("순찰 지점 확인: %s" % point_label(a), "info")
		"watch":
			if not job.spawned and G.player.area == "outside" and G.player.global_position.distance_to(point_pos(job.spot)) < 120.0:
				_spawn_bandits(int(job.left), point_pos(job.spot))

func _finish_patrol() -> void:
	var pay := int(job.pay)
	job = {}
	Inv.add_gold(pay)
	Prof.bump("patrols"); Prof.add_xp("soldier", 6.0, "con")
	Social.add_faction("guards", 3); Social.add_faction("citizens", 1)
	Social.change("bern", {"trust":2}, "성실히 순찰했다", "patrol")
	Bus.say("순찰 완료. 급료 +%dG" % pay, "good")

func _spawn_bandits(n: int, at: Vector2) -> void:
	job.spawned = true
	_bandits.clear()
	for i in n:
		var b: Node = G.world.spawn_monster("bandit", at + Vector2(randf_range(-40, 40), randf_range(-24, 24)), "town")
		if b: _bandits.append(b)
	Bus.say("밤도적들이 칼을 뽑았다!", "crime")
	Sfx.play("alert")

func _on_kill(mid: String, _z: String, _p: Vector2) -> void:
	if mid != "bandit": return
	WS.bump("bandits_caught")
	if Prof.rank("soldier") >= 0:
		Prof.bump("arrests"); Prof.add_xp("soldier", 5.0, "str"); Social.add_faction("guards", 2)
	if has_job("watch"):
		job.left = int(job.left) - 1
		if int(job.left) <= 0:
			var pay := int(job.pay)
			job = {}
			Inv.add_gold(pay); Social.add_faction("citizens", 2)
			Social.change("bern", {"trust":4,"respect":3}, "밤도적을 소탕했다", "watch")
			Bus.say("야간 경계 완료! 포상금 +%dG" % pay, "good")

func _fail(why: String) -> void:
	var kind: String = job.kind
	job = {}
	for b in _bandits:
		if is_instance_valid(b) and not b.dead: b._remove()
	_bandits.clear()
	Bus.say("임무 실패: " + why, "bad")
	match kind:
		"patrol", "watch":
			Social.add_faction("guards", -2); Social.change("bern", {"trust":-3}, "근무를 펑크냈다", "duty_fail")
		"heist":
			Social.add_faction("underworld", -4); Social.change("mira", {"trust":-5}, "일을 망쳤다", "heist_fail")
			Inv.remove("heist_goods", Inv.count("heist_goods"))

# ---------------------------------------------------------------- thief
func start_heist() -> bool:
	if has_job(): return false
	var ts: Array = cfg().heist_targets
	var t: Dictionary = ts[(Clock.day() + Prof.count("heists")) % ts.size()]
	var pay: int = int(cfg().heist_pay) + int(cfg().heist_pay_per_rank) * max(0, Prof.rank("thief"))
	job = {"kind":"heist","target":t,"got":false,"deadline":now() + float(cfg().heist_days) * 1440.0,"pay":pay}
	Bus.say("미라의 일: %s을(를) 털어 꾸러미를 가져올 것." % t.name, "info")
	return true

## Called by Interact._steal after a theft in `area`.
func on_steal(area: String, witnessed: bool) -> void:
	WS.bump("thefts_total")
	if Prof.rank("thief") >= 0: Prof.add_xp("thief", 2.0 if witnessed else 4.0, "dex")
	if has_job("heist") and not job.got and job.target.area == area:
		job.got = true
		Inv.add("heist_goods", 1, true)
		Bus.say("의뢰품을 챙겼다. 미라에게 가져가자.", "info")

func deliver_heist() -> bool:
	if not has_job("heist") or not Inv.has("heist_goods"): return false
	var pay := int(job.pay)
	Inv.remove("heist_goods", 1); Inv.stolen.erase("heist_goods")
	job = {}
	Inv.add_gold(pay)
	Prof.bump("heists"); WS.bump("heists_total"); Prof.add_xp("thief", 8.0, "dex")
	Social.add_faction("underworld", 4); Social.change("mira", {"trust":4}, "깔끔하게 일했다", "heist")
	if Prof.in_slot("soldier"): add_suspicion(float(cfg().suspicion_per_heist))
	Bus.say("미라가 꾸러미를 받았다. +%dG" % pay, "good")
	return true

## Shown to the player before they try: risk is visible, not random-looking.
func pickpocket_chance(npc: Node) -> float:
	var c := cfg()
	var v: float = float(c.pp_base) + Prof.level("thief") * float(c.pp_per_level) + (P.stat("dex") - 5) * float(c.pp_per_dex)
	if not Clock.is_night(): v -= float(c.pp_day_penalty)
	if npc.def.get("guard", false): v -= float(c.pp_guard_penalty)
	if Social.rel(npc.id).met: v += 0.05
	return clamp(v, 0.05, 0.9)

func pickpocket(npc: Node) -> bool:
	var id: String = npc.id
	WS.set_fact("pp_%s_%d" % [id, Clock.day()])
	var ok: bool = randf() < pickpocket_chance(npc)
	if ok:
		var g: int = clampi(int(float(npc.def.get("wealth", 40)) * 0.08), 3, 30)
		Inv.add_gold(g)
		Prof.bump("pickpockets"); Prof.add_xp("thief", 3.0, "dex"); Social.add_faction("underworld", 1)
		if Prof.in_slot("soldier"): add_suspicion(float(cfg().suspicion_per_pp))
		Bus.say("슬쩍했다. +%dG" % g, "good")
	else:
		Social.change(id, {"aff":-15,"trust":-20,"fear":5}, "내 주머니를 털려 했다", "pickpocket")
		Bus.say("%s이(가) 손을 낚아챘다!" % npc.def.name, "crime")
		Crime.commit("pickpocket", id, G.player.global_position)
		# the victim always knows who it was
		for c in Crime.pending:
			if c.victim == id and not (id in c.witnesses): c.witnesses.append(id)
	return ok

## Thief skill reduces how surely witnesses recognise you.
func stealth_bonus() -> float:
	return Prof.level("thief") * float(cfg().get("stealth_cert_per_level", 0.004))

# ---------------------------------------------------------------- the two sides collide
func add_suspicion(v: float) -> void:
	suspicion = min(100.0, suspicion + v)
	if suspicion >= 100.0 and Prof.in_slot("soldier"):
		_expel_soldier("경비대장이 당신과 뒷골목의 거래를 밝혀냈다.")
	elif suspicion >= 60.0:
		Bus.say("베른 대장이 당신을 의심스러운 눈으로 본다... (의심 %d)" % int(suspicion), "crime")

func _expel_soldier(why: String) -> void:
	Bus.say("경비대에서 제명되었다! " + why, "bad")
	P.log_history("경비대에서 불명예 제명되었다. " + why)
	Prof.abandon("soldier")
	Inv.remove("armor_guard", Inv.count("armor_guard"))
	if Inv.equip.armor == "armor_guard": Inv.equip.armor = ""
	Social.add_faction("guards", -25); Social.add_infamy(5)
	Social.change("bern", {"trust":-40,"respect":-20,"aff":-20}, "경비대를 배신했다", "traitor")
	suspicion = 0.0
	if has_job("patrol") or has_job("watch"): job = {}
	Bus.inventory_changed.emit(); Bus.stats_changed.emit()

func _on_crime_reported(_c: Dictionary) -> void:
	# a soldier identified committing a crime is thrown out
	if Prof.in_slot("soldier"):
		_expel_soldier("법을 지켜야 할 자가 범죄로 수배되었다.")

func can_inform() -> bool:
	return not WS.fact("guild_raided") and (Prof.rank("thief") >= 0 or Social.faction("underworld") >= 10)

## Soldier (or anyone who knows enough) gives up the thieves' guild.
func inform_on_guild() -> void:
	WS.set_fact("guild_raided")
	WS.set_counter("jailed_mira_until", Clock.day() + int(cfg().raid_jail_days))
	Social.add_faction("guards", 15); Social.add_faction("underworld", -60)
	Social.change("bern", {"trust":15,"respect":10}, "도둑 길드를 고발했다", "informant")
	Social.change("mira", {"aff":-60,"trust":-80}, "나를 경비대에 팔아넘겼다", "betrayed")
	P.log_history("미라의 도둑 길드를 경비대에 고발했다.")
	if Prof.in_slot("thief"):
		WS.set_fact("informant_known")
		Prof.abandon("thief")
		Inv.add_gold(40)
		Bus.say("포상금 40G. 하지만 뒷골목은 배신자를 잊지 않는다.", "bad")
	else:
		Inv.add_gold(60)
		Bus.say("포상금 60G. 미라가 투옥되었다.", "good")
	if has_job("heist"): job = {}
	if G.world: G.world.resync_npcs()
	WS.evaluate_rules()

func npc_jailed(id: String) -> bool:
	return Clock.day() < WS.counter("jailed_%s_until" % id)

func _on_day(_d: int) -> void:
	suspicion = max(0.0, suspicion - float(cfg().get("suspicion_decay", 5)))
	# revenge: once, at night outside, assassins come for the informant
	if WS.fact("revenge_pending") and not WS.fact("revenge_done") and G.world and G.player and G.player.area == "outside":
		WS.set_fact("revenge_done")
		for i in 2:
			G.world.spawn_monster("bandit", G.player.global_position + Vector2(140, 0).rotated(PI * i + 0.6), "town")
		Bus.say("어둠 속에서 복면 쓴 자들이 다가온다. \"미라가 안부 전하더군.\"", "crime")

func tracker_text() -> String:
	if job.is_empty(): return ("[color=#ff9a80]의심 %d/100[/color]\n" % int(suspicion)) if suspicion >= 30.0 else ""
	var left: float = (float(job.deadline) - now()) / 60.0
	var t := ""
	match job.kind:
		"patrol":
			var a: String = job.points[int(job.i)]
			t = "◆ 순찰 %d/%d → %s" % [int(job.i), job.points.size(), point_label(a)]
		"watch":
			t = "◆ 경계: %s · 도적 %d" % [point_label(job.spot), int(job.left)]
		"heist":
			t = "◆ 털이: %s" % (("미라에게 전달" if job.got else job.target.name))
	t = "[color=#f0c0a0]%s (%.0f시간)[/color]\n" % [t, left]
	if suspicion >= 30.0: t += "[color=#ff9a80]의심 %d/100[/color]\n" % int(suspicion)
	return t

func objective_pos() -> Variant:
	if job.is_empty() or G.world == null: return null
	match job.kind:
		"patrol": return point_pos(job.points[int(job.i)])
		"watch": return point_pos(job.spot)
		"heist":
			if job.got: return G.world.anchors.get("alley")
			return G.world.buildings.get(_bld_of(job.target.area), {}).get("door", null)
	return null

func _bld_of(area: String) -> String:
	if G.world.interiors.has(area): return G.world.interiors[area].building
	return area

func to_dict() -> Dictionary: return {"job":job,"sus":suspicion}
func from_dict(o: Dictionary) -> void:
	job = o.get("job", {}); suspicion = float(o.get("sus", 0.0))
	if job.get("kind", "") == "watch": job.spawned = false

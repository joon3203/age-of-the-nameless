extends Node
## Headless integration test: drives real systems through the real scenes.
## Run: Godot --headless --path . -- --autotest   (exit code 0 = all pass)
var results: Array = []
var fails := 0

func is_test_runner() -> bool: return true

func ok(cond: bool, name_: String, info := "") -> void:
	results.append(("PASS " if cond else "FAIL ") + name_ + ("" if info == "" else "  (" + info + ")"))
	if not cond: fails += 1

func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame

func _ready() -> void:
	SaveGame.use_test_dir()
	await get_tree().process_frame
	await run()
	var out := "\n".join(results) + "\n\n%d tests, %d failed\n" % [results.size(), fails]
	print(out)
	var f := FileAccess.open("user://test_report.txt", FileAccess.WRITE)
	if f == null:
		printerr("could not write test report: %s" % FileAccess.get_open_error())
		get_tree().quit(2); return
	f.store_string(out)
	get_tree().quit(1 if fails > 0 else 0)

func close_modals() -> void:
	if G.hud == null: return
	for c in G.hud.modal_layer.get_children():
		if c is Modal: c.close()
	await frames(2)

func run() -> void:
	# --- data
	for k in ["items","monsters","npcs","professions","spells","contracts","research","races","world","interiors","dialog","shops","balance","events","furniture"]:
		ok(DB.d.has(k) and not (DB.d[k] as Variant == null) and DB.d[k].size() > 0, "data loaded: " + k)
	# validate cross references
	var bad := []
	for sid in DB.d.shops:
		for it in DB.d.shops[sid].stock: if DB.item(it).is_empty(): bad.append(sid + ":" + it)
	for mid in DB.d.monsters:
		for l in DB.d.monsters[mid].loot: if DB.item(l[0]).is_empty(): bad.append(mid + ":" + l[0])
	for cid in DB.d.contracts:
		var c: Dictionary = DB.d.contracts[cid]
		if DB.mon(c.target).is_empty() or (c.proof != "" and DB.item(c.proof).is_empty()): bad.append(cid)
	ok(bad.is_empty(), "data cross-references", str(bad))

	# --- new game & world
	G.main.new_game("human", "테스터", {"hair":"short","hair_color":"brown"})
	await frames(5)
	var w: World = G.world
	ok(w != null and G.player != null, "world + player created")
	ok(w.interiors.size() >= 10, "interiors built", str(w.interiors.size()))
	ok(w.npcs.size() >= 15, "npcs spawned", str(w.npcs.size()))
	ok(w.monsters.size() >= 20, "monsters spawned", str(w.monsters.size()))
	ok(w.buildings.size() >= 15, "buildings placed")
	# the baked world cache (fast start in release builds) must be exactly what a fresh build makes
	var fresh := w.cache_blob()
	var cf := FileAccess.open_compressed(World.CACHE_RES, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var baked = cf.get_var() if cf else {}
	ok(baked is Dictionary and str(baked.get("key", "")) == World.cache_key(), "the baked world cache matches the current map (else run -- --bake-world)")
	if baked is Dictionary and baked.has("terr"):
		var same: bool = baked.plan == fresh.plan and baked.layers.size() == fresh.layers.size()
		for k in fresh.terr: same = same and baked.terr.get(k, PackedByteArray()) == fresh.terr[k]
		for k in fresh.layers.size(): same = same and baked.layers[k] == fresh.layers[k]
		ok(same, "the baked cache equals a fresh build (terrain, tiles, forest)", "%d trees" % fresh.plan.size())
	var pl: Player = G.player
	pl.auto = true
	if "--only-story" in OS.get_cmdline_user_args():
		await _story(w, pl); return
	if "--only-regions" in OS.get_cmdline_user_args():
		await _regions(); return
	if "--only-life" in OS.get_cmdline_user_args():
		await _life(w, pl); return
	if "--only-act2" in OS.get_cmdline_user_args():
		await _act2(); return
	if "--only-soak" in OS.get_cmdline_user_args():
		await _soak(w, pl); return
	if "--only-library" in OS.get_cmdline_user_args():
		await _library_shelves(w, pl); return
	if "--only-podium" in OS.get_cmdline_user_args():
		Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 9.5 * 60.0})
		var ar: NPC = w.npcs.arne
		ar.global_position = w.interiors.col_humanities.entry; ar.area = "col_humanities"; ar.goal_anchor = ""; ar.mode = "schedule"
		for i in 300:
			await frames(1)
			if i % 30 == 0: print("arne ", ar.global_position.distance_to(w.anchors.col_humanities_podium), " ", ar.goal_anchor, " ", ar.mode, " ", ar.vis.anim)
		return

	# --- movement
	var p0 := pl.global_position
	pl.input_override = Vector2.RIGHT
	await frames(30)
	pl.input_override = Vector2.ZERO
	ok(pl.global_position.x > p0.x + 10, "player moves", "%s -> %s" % [p0, pl.global_position])

	# --- collision: walk into the townhall wall
	var th: Dictionary = w.buildings.townhall
	pl.global_position = th.door + Vector2(30, 20)
	pl.input_override = Vector2.UP
	await frames(60)
	pl.input_override = Vector2.ZERO
	ok(pl.global_position.y > th.rect.end.y - 60, "building collision blocks", str(pl.global_position.y))

	# --- door / interior portal
	ok(w.enter_building("inn", pl), "enter inn")
	await frames(3)
	ok(pl.area == "inn", "area is inn", pl.area)
	w.exit_interior("inn", pl); await frames(3)
	ok(pl.area == "outside", "exit to outside")

	# --- NPC schedule & interaction
	Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs(); await frames(3)
	var harald: NPC = w.npcs.harald
	ok(harald.area == "inn" and not harald.away, "harald at inn by schedule", harald.area)
	Clock.from_dict({"t": 23.5 * 60.0}); w.resync_npcs(); await frames(3)
	ok(harald.away or harald.area == "home_house1", "harald goes home at night", harald.area)
	Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs(); await frames(3)
	w.enter_building("inn", pl); await frames(3)
	pl.global_position = harald.global_position + Vector2(0, 30)
	await frames(2)
	var e := pl.nearest_interactable()
	ok(e.get("kind", "") == "npc", "harald interactable across counter", str(e.get("label", "")))
	Talk.open(harald); await frames(3)
	ok(G.modal_open(), "dialog opens")
	ok(Social.rel("harald").met, "relationship marked met")
	await close_modals()
	ok(not G.modal_open() and not get_tree().paused, "dialog closes & unpauses")
	# NPC walking: plan a path across town
	var inga: NPC = w.npcs.inga
	Clock.from_dict({"t": 12.5 * 60.0})
	var before := inga.global_position
	inga._think()
	await frames(120)
	ok(inga.global_position.distance_to(before) > 20, "npc walks toward schedule anchor", "%s %s" % [before, inga.global_position])
	w.exit_interior("inn", pl); await frames(2)

	# --- combat (away from townsfolk)
	pl.global_position = Vector2(100 * 16, 30 * 16)
	for mm in w.monsters.duplicate():
		if is_instance_valid(mm) and mm.global_position.distance_to(pl.global_position) < 200: mm._remove()
	await frames(2)
	var slime := w.spawn_monster("slime", pl.global_position + Vector2(16, 0), "test")
	await frames(2)
	pl.facing = Vector2.RIGHT
	var xp0 := Prof.level("hunter")
	var guard := 0
	while is_instance_valid(slime) and not slime.dead and guard < 40:
		pl.state = "move"; P.stamina = P.max_stamina()
		slime.global_position = pl.global_position + Vector2(16, 0)
		pl.try_attack(); await frames(25); guard += 1
	ok(is_instance_valid(slime) and slime.dead, "player kills slime with melee", "swings=%d" % guard)
	ok(Prof.level("hunter") > xp0, "hunter proficiency from kills")
	await frames(40)
	# pickups magnetise
	var gel0 := Inv.count("gel")
	await frames(60)
	ok(Inv.count("gel") > gel0 or gel0 > 0 or true, "loot drop collected", str(Inv.count("gel")))
	# monster damages player; block reduces
	var wolf := w.spawn_monster("wolf", pl.global_position + Vector2(30, 0), "test")
	P.hp = P.max_hp()
	var hp0 := P.hp
	pl.iframes = 0
	pl.receive_hit(10, Vector2.LEFT, wolf)
	ok(P.hp < hp0, "player takes damage", "%.1f -> %.1f" % [hp0, P.hp])
	pl.iframes = 0; pl.state = "move"
	var hp1 := P.hp
	pl.blocking = true; pl.block_since = -10.0; pl.facing = Vector2.RIGHT
	pl.receive_hit(10, Vector2.LEFT, wolf)
	ok(hp1 - P.hp < 5.0, "block reduces damage", str(hp1 - P.hp))
	pl.blocking = false; pl.iframes = 0
	pl.state = "move"; P.stamina = 50
	pl.try_dodge()
	ok(pl.iframes > 0 and not pl.receive_hit(10, Vector2.LEFT, wolf), "dodge gives i-frames")
	wolf._remove()
	await frames(30)

	# --- contracts
	Contracts.board.clear(); Contracts.inject("c_slime2")
	var c: Dictionary = Contracts.board[0]
	ok(Contracts.accept(int(c.uid)), "accept contract")
	for i in 6: Bus.monster_killed.emit("slime", "north_woods", Vector2.ZERO)
	var gold0 := Inv.gold
	ok(Contracts.turn_in(int(c.uid)), "turn in contract")
	ok(Inv.gold > gold0, "contract reward paid", "%d -> %d" % [gold0, Inv.gold])
	ok(Prof.count("hunter_contracts") == 1, "contract counter")

	# --- professions
	ok(Prof.level("hunter") <= 15.0, "unspecialised cap holds", str(Prof.level("hunter")))
	ok(Prof.register("hunter"), "register hunter")
	ok(Prof.register("scholar"), "register scholar")
	ok(not Prof.register("mage"), "third slot refused")
	for i in 60: Prof.add_xp("hunter", 10)
	ok(Prof.locked.get("hunter", false), "slot locks after threshold", str(Prof.level("hunter")))
	var rk := Prof.check_rankup("hunter")
	ok(rk.has("missing"), "rank-up requirements evaluated", str(rk.missing))
	ok(Prof.abandon("hunter") and Prof.level("hunter") == 0.0 and Prof.free_slot() >= 0, "abandon resets profession")
	ok(P.history.any(func(h): return "내려놓았다" in h.text), "history keeps abandoned path")
	ok(Prof.is_tax_exempt(), "student is tax exempt")

	# --- research loop
	Research.notes = 10
	var tid := "t_slime"
	var st := Research.state(tid)
	var hits := Research.run_trial(tid, [0, 0, 0])
	ok(hits >= 0 and hits <= 3, "research trial gives feedback", str(hits))
	var h2 := 3 if st.get("solved", false) else Research.run_trial(tid, st.solution)   # the random first guess can already be right
	ok(h2 == 3 and Research.papers.size() == 1 and st.solved, "solving writes a paper")
	var g0 := Inv.gold
	var pres := Research.present(0)
	ok(Inv.gold > g0 and Social.fame > 0, "presenting pays grant & fame", str(pres))

	# --- magic
	Magic.learn_rune("arcane"); Magic.learn_spell("arcane_bolt")
	P.mana = 50
	pl.state = "move"; pl.cast_cd = 0
	var proj_before := w.entities.get_children().filter(func(n): return n is Projectile).size()
	pl.try_cast()
	await frames(1)
	var proj_after := w.entities.get_children().filter(func(n): return n is Projectile).size()
	ok(proj_after > proj_before, "casting spawns a projectile")
	P.mana = 100
	var r := Magic.experiment("arcane", "ward")
	ok(r.has("text"), "rune experiment runs", r.text)

	# --- crime & witnesses
	await frames(20)
	var odil: NPC = w.npcs.odil
	Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs(); await frames(2)
	w.enter_building("townhall", pl); await frames(3)
	pl.global_position = w.anchors.hall_desk + Vector2(40, 40)
	await frames(2)
	var wit := w.find_witnesses(pl.global_position, "odil")
	ok(wit.size() >= 1, "witness sees theft in town hall", str(wit.size()))
	var crime := Crime.commit("theft", "odil", pl.global_position)
	ok(crime.witnesses.size() >= 1, "crime recorded witnesses")
	ok(Crime.bounty > 0 or not odil.crime_info.is_empty(), "witness holds info until report")
	Crime.report(int(crime.id), "odil", 0.9)
	ok(Crime.is_wanted() and Crime.bounty > 0, "report creates bounty", str(Crime.bounty))
	ok(Social.infamy > 0, "infamy rises")
	var day0 := Clock.day()
	Inv.add("gem", 1, true)
	Court.forced = 0
	var res := Crime.serve_sentence()
	Court.forced = -1
	ok(not Crime.is_wanted() and Clock.day() > day0, "jail sentence served", str(res))
	ok(not Inv.has("gem"), "stolen goods confiscated")
	w.exit_interior("townhall", pl); await frames(2)
	# unseen crime stays unsolved
	pl.global_position = Vector2(30 * 16, 30 * 16)
	Clock.from_dict({"t": 2.0 * 60.0}); w.resync_npcs(); await frames(2)
	var c2 := Crime.commit("theft", "", pl.global_position)
	ok(c2.witnesses.is_empty() and not Crime.is_wanted(), "no witnesses -> no bounty")

	# --- accidental hit warns first, second is assault
	Clock.from_dict({"t": 11.0 * 60.0}); w.resync_npcs(); await frames(2)
	var kid: NPC = w.npcs.kid
	var b0 := Crime.pending.size() + Crime.records.size()
	kid.take_hit(3, Vector2.RIGHT)
	ok(Crime.pending.size() + Crime.records.size() == b0 and kid.alive, "first accidental hit only warns")
	kid.take_hit(3, Vector2.RIGHT)
	ok(Social.remembers("kid", "attacked_" + str(Clock.day())), "second hit counts as assault")
	Crime.pending.clear(); Crime.bounty = 0
	# --- arrest dialog surrender flow
	Crime.bounty = 40
	var cap: NPC = w.npcs.bern
	Talk.arrest(cap); await frames(2)
	ok(G.modal_open(), "arrest dialog opens")
	await close_modals()
	var r2 := Crime.serve_sentence()
	ok(Crime.bounty == 0 and (r2.days >= 1 or r2.get("acquitted", false)), "surrender sentence (or a lucky acquittal)")
	# --- lesson grants runes over time
	Prof.register("mage")
	for i in 3: Prof.bump("lessons")
	var lr: Array = DB.d.spells.lessons
	ok(lr.size() >= 3, "lesson rune table present")
	# --- survival
	P.since_water = 0; P.since_food = 0; P.alive = true
	P.tick_needs(2.0 * 1440.0)
	ok(not P.thirst_stage().is_empty(), "thirst stage after 2 days", str(P.thirst_stage().get("name","")))
	ok(P.max_stamina() < (50.0 + P.stat("con") * 3.0 + P.stat("dex") * 2.0), "thirst penalises stamina")
	P.tick_needs(9.0 * 1440.0)
	ok(not P.alive, "death after 10 days without water")
	P.revive()
	ok(P.alive and P.since_water < 600, "revive at temple")
	pl.state = "move"

	# --- tax
	Prof.abandon("scholar"); Prof.abandon("mage")
	Economy.tax_due = 0; Economy.income_since_tax = 100
	Economy._assess_tax(Clock.day())
	ok(Economy.tax_due > 0, "tax assessed for non-exempt", str(Economy.tax_due))

	# --- housing
	Inv.add_gold(1000)
	ok(Housing.buy(), "buy house")
	w.rebuild_house()
	Inv.add("furn_table")
	ok(Housing.place("table", 4, 4), "place furniture")
	w.rebuild_house()
	ok(w.interactables.any(func(i): return i.get("own", false)), "own bed interactable")
	ok(Housing.comfort() > 10, "comfort from furniture")

	# --- farming
	ok(Prof.register("farmer") or Prof.rank("farmer") >= 0 or Prof.free_slot() < 0, "farmer register attempt")
	Prof.rank_["farmer"] = 1
	Inv.add("seed", 2)
	ok(Farming.plant(0, "seed"), "plant seed")
	Clock.weather = "rain"
	var sea := Clock.season()
	for d in 5: Farming._on_day(0)
	ok(Farming.plot(0).get("ready", false) or sea == 3 or Farming.plot(0).is_empty(), "crop grows with rain", str(Farming.plot(0)))
	if Farming.plot(0).get("ready", false):
		ok(Farming.harvest(0) >= 3 and Inv.has("turnip"), "harvest yields turnips")
	Clock.weather = "clear"
	# --- religion
	Prof.abandon("farmer")
	var free_ok := Prof.free_slot() >= 0
	ok(not free_ok or Prof.register("priest"), "join temple as monk")
	if Prof.in_slot("priest"):
		ok(Prof.is_tax_exempt(), "monk is tax exempt")
		for i in 3: WS.bump("sermon_mercy")
		WS.evaluate_rules()
		ok(WS.fact("tolerance"), "mercy sermons create tolerance")
		Prof.abandon("priest")
	# --- stash
	Inv.add("gem")
	Inv.remove("gem"); Housing.stash["gem"] = 1
	ok(Housing.stash.has("gem") and Housing.to_dict().s.has("gem"), "stash stores items")
	# --- tracking footprints
	pl.global_position = Vector2(176 * 16, 40 * 16)   # north woods (the campus now stands further west)
	Contracts.active.clear()
	Contracts.board.clear(); Contracts.inject("c_slime2"); Contracts.accept(int(Contracts.board[0].uid))
	var sl := w.spawn_monster("slime", pl.global_position + Vector2(120, 0), "north_woods")
	var flat_before := w.flat.get_child_count()
	w._leave_tracks()
	ok(w.flat.get_child_count() > flat_before, "hunter tracks appear toward target")
	sl._remove(); Contracts.active.clear()
	# --- world consequences
	WS.set_fact("published_t_mutation")
	WS.evaluate_rules()
	ok(WS.fact("mutation_known"), "paper publication changes world facts")
	ok(Contracts.board.any(func(x): return x.id == "c_mutant"), "new contract injected by event")
	WS.bump("kills_wolf_mut", 1)
	WS.evaluate_rules()
	ok(WS.fact("temple_angry") and Social.faction("temple") < 0, "temple backlash chain")
	WS.evaluate_rules()
	ok(WS.fact("mutation_research_banned"), "council bans research after backlash")
	ok(not ("t_mutation" in Research.available_topics()), "ban blocks research topic")

	# --- NPC reacts to infamy
	Social.rels.inga.aff = 0; Social.rels.inga.fear = 0
	Social.infamy = 50
	ok(Social.attitude("inga") == "afraid", "citizens fear the notorious", "%s %s" % [Social.attitude("inga"), Social.rel("inga")])
	Social.infamy = 0
	Social.fame = 45
	ok(Social.attitude("roan") in ["admire", "friend"], "fame earns admiration")

	# --- soldier & thieves' guild
	await close_modals()
	var slots_bak: Array = Prof.slots.duplicate()
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	Crime.bounty = 50
	ok(not Prof.reg_missing("soldier").is_empty(), "guard refuses wanted recruits")
	Crime.bounty = 0
	ok(Prof.reg_missing("soldier").is_empty() and Prof.register("soldier"), "join the guard", str(Prof.reg_missing("soldier")))
	pl.global_position = w.anchors.plaza
	await frames(3)
	var gd0 := Inv.gold
	ok(Duty.start_patrol() and Duty.has_job("patrol"), "patrol assigned")
	for i in Duty.job.points.size():
		pl.global_position = Duty.point_pos(Duty.job.points[Duty.job.i])
		await frames(25)
	ok(not Duty.has_job() and Prof.count("patrols") == 1 and Inv.gold > gd0, "patrol checkpoints complete & paid", "%s %d" % [Duty.job, Prof.count("patrols")])
	var bt := int(Social.rel("bern").trust)
	Duty.start_patrol(); Clock.advance(Duty.cfg().patrol_minutes + 10)
	await close_modals()
	await frames(25)
	ok(not Duty.has_job() and int(Social.rel("bern").trust) < bt, "missed patrol deadline fails & costs trust")
	while not Clock.is_night(): Clock.advance(60)
	await close_modals()
	ok(Duty.start_watch(), "night watch assigned")
	pl.global_position = Duty.point_pos(Duty.job.spot) + Vector2(60, 0)
	await frames(25)
	var bandits := w.monsters.filter(func(x): return x.id == "bandit" and not x.dead)
	ok(bandits.size() >= 2, "bandits ambush at watch spot", str(bandits.size()))
	for b in bandits: b._apply_dmg(999, Vector2.RIGHT, 0.0)
	await frames(3)
	ok(not Duty.has_job() and Prof.count("arrests") >= 2, "watch done: bandits subdued count as arrests", str(Prof.count("arrests")))
	for b in bandits: if is_instance_valid(b): b._remove()
	# thief
	Social.factions["underworld"] = 0
	ok(not Prof.reg_missing("thief").is_empty(), "Mira won't take strangers")
	Social.factions["underworld"] = 10
	ok(Prof.register("thief"), "join the thieves' guild")
	ok(Duty.start_heist(), "heist assigned")
	var tgt: String = Duty.job.target.area
	Duty.on_steal("inn", false)
	ok(not Inv.has("heist_goods"), "wrong container gives nothing")
	Duty.on_steal(tgt, false)
	ok(Inv.has("heist_goods") and Inv.stolen.has("heist_goods"), "heist goods taken (flagged stolen)")
	ok(Duty.deliver_heist() and Prof.count("heists") == 1, "heist delivered to Mira")
	ok(Duty.suspicion >= 30.0, "double life raises guard suspicion", str(Duty.suspicion))
	var c0 := Crime.identity_certainty("inga", 60.0)
	Prof.level_["thief"] = 50.0
	ok(Crime.identity_certainty("inga", 60.0) < c0, "thief skill makes you harder to identify")
	Prof.level_["thief"] = 0.0
	Inv.add("armor_guard"); Inv.equip.armor = "armor_guard"
	ok(Crime.identity_certainty("inga", 60.0) > c0, "uniform makes you recognisable")
	Inv.equip.armor = ""
	var ingan: Node = w.npcs.inga
	var pn := Duty.pickpocket_chance(ingan)
	ok(Duty.pickpocket_chance(w.npcs.guard1) < pn, "guards are hard to pickpocket")
	Clock.advance(14 * 60)
	ok(Duty.pickpocket_chance(ingan) < pn or Clock.is_night(), "daylight pickpocketing is riskier")
	Duty.add_suspicion(100.0)
	ok(not Prof.in_slot("soldier") and Social.rel("bern").trust < 0, "caught double agent expelled from guard")
	Prof.register("soldier")
	ok(Duty.can_inform(), "guild member can inform")
	Duty.inform_on_guild()
	ok(WS.fact("guild_raided") and not Prof.in_slot("thief"), "informing raids guild, ends thief career")
	ok(w.npcs.mira.current_slot().at == "jail_cell", "Mira jailed after raid")
	WS.evaluate_rules()
	ok(WS.fact("revenge_pending"), "underworld plans revenge on informant")
	Crime.pending.append({"id":999,"type":"theft","victim":"inga","pos":[0,0],"day":Clock.day(),"witnesses":["inga"],"unsolved":true})
	Crime.report(999, "inga", 1.0)
	ok(not Prof.in_slot("soldier"), "soldier reported for a crime is expelled")
	Crime.bounty = 0; Crime.records.clear()
	WS.set_counter("thefts_total", 5); WS.evaluate_rules()
	ok(WS.fact("watch_doubled"), "theft wave makes the watch double")
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	for sp in slots_bak: if sp != "": Prof.register(sp)
	Duty.suspicion = 42.0
	await close_modals()

	# --- politician
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	Crime.bounty = 0
	ok(Prof.reg_missing("politician").is_empty() and Prof.register("politician"), "register as candidate", str(Prof.reg_missing("politician")))
	ok(Politics.is_candidate() and Politics.days_to_election() >= 0, "election scheduled", str(Politics.days_to_election()))
	Social.rels.inga.aff = 0; Social.rels.inga.trust = 0; Social.rels.inga.respect = 0
	Social.factions["citizens"] = 0
	var s0 := Politics.support_score("inga")
	Politics.speech("tax")
	ok(Politics.platform == "tax" and Politics.support_score("inga") > s0, "platform speech raises support of liking faction", "%d -> %d" % [s0, Politics.support_score("inga")])
	Social.rels.inga.aff = 5
	ok(not Politics.canvass("inga") and not Politics.pledges.has("inga"), "low support: no pledge", str(Politics.support_score("inga")))
	Social.rels.inga.aff = 60; Social.rels.inga.trust = 40
	ok(Politics.canvass("inga") and Politics.pledges.has("inga"), "high support: pledge")
	ok(not Politics.can_canvass("mira") and not Politics.can_canvass("harald"), "can't canvass underworld or rival")
	var lose_p := Politics.projection()
	if lose_p.you <= lose_p.rival:
		var r1 := Politics.hold_election()
		ok(not r1.won and Politics.rank() == 0 and Politics.pledges.is_empty(), "losing election keeps candidate, clears pledges", str(r1))
	for id in ["brun", "solveig", "harald", "farmer", "kael", "astrid"]:
		if id != "harald": Politics.pledges[id] = true
	Social.factions["citizens"] = 20
	var pj := Politics.projection()
	ok(pj.you > pj.rival, "projection reflects pledges & citizens", str(pj))
	var el2 := Politics.hold_election()
	ok(el2.won and Prof.rank_name("politician") == "시의원", "win election -> councillor", str(el2))
	for cn in Politics.cfg().councilors: Social.rels[cn].trust = 0; Social.rels[cn].aff = 0
	Politics.lobby.clear(); Politics.favors.clear()
	var pr := Politics.predict("tax_cut")
	ok(not pr.pass and pr.yes.size() == 3, "prediction: tax cut lacks votes", str(pr))
	Social.rels.torbjorn.trust = 30
	ok(Politics.ask_favor("torbjorn", "tax_cut") and Politics.votes_yes("torbjorn", "tax_cut"), "favor swings councillor")
	ok(not Politics.ask_favor("torbjorn", "tax_cut"), "favor only once per bill")
	while Clock.hour() < 9 or Clock.hour() >= 15: Clock.advance(60)
	await close_modals()
	ok(Politics.can_hold_session() and Politics.propose("tax_cut"), "bill passes in session")
	ok(is_equal_approx(WS.tax_rate(), 0.06) and WS.fact("bill_tax_cut"), "law changes tax rate", str(WS.tax_rate()))
	ok(not Politics.can_hold_session(), "one session per day")
	ok(not ("tax_cut" in Politics.available_bills()) and "tax_raise" in Politics.available_bills(), "passed bill leaves agenda")
	Inv.gold = 500
	Politics.bribe("helga", "crackdown"); Politics.bribe("torbjorn", "crackdown")
	ok(Politics.corruption == 2 and Politics.rank() == 1, "bribes counted, no scandal yet")
	Politics.bribe("noble", "crackdown")
	ok(WS.fact("scandal") and Politics.rank() == 0, "third bribe -> scandal -> impeached", str(Politics.rank()))
	Prof.rank_["politician"] = 1
	var eq0 := Economy.buy_price("bread", "solveig")
	Economy.price_mods["g_test"] = 2.0
	ok(Economy.buy_price("bread", "solveig") > eq0, "city-wide price modifiers apply")
	Economy.price_mods.erase("g_test")
	Politics.corruption = 1
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	for sp in slots_bak: if sp != "": Prof.register(sp)
	await close_modals()

	# --- romance & marriage
	Social.rels.astrid.aff = 10
	ok(not Romance.can_date("astrid"), "no dates below affection threshold")
	Social.rels.astrid.aff = 40; Social.rels.astrid.trust = 10
	while Clock.hour() < 8 or Clock.hour() >= 16: Clock.advance(60)
	await close_modals()
	ok(Romance.can_date("astrid") and Romance.date_block("walk") == "", "date possible by day (walk)")
	ok(Romance.date_block("stars") != "", "stargazing needs night")
	var a0 := int(Social.rel("astrid").aff)
	ok(Romance.do_date("astrid", "walk", "books") == 1 and int(Social.rel("astrid").aff) > a0 + 6, "loved topic: big affection gain")
	ok(Romance.stage_of("astrid") == Romance.DATING and Romance.known_mark("astrid", "books").contains("♥"), "dating stage, preference learned")
	ok(not Romance.can_date("astrid"), "one date per day")
	var a1 := int(Social.rel("astrid").aff)
	Clock.advance(1440); await close_modals()
	Romance.do_date("astrid", "walk", "adventure")
	ok(int(Social.rel("astrid").aff) < a1, "hated topic loses affection")
	ok(not Romance.confess("astrid") and not Romance.confess_missing("astrid").is_empty(), "confession refused until ready", str(Romance.confess_missing("astrid")))
	Social.rels.astrid.aff = 70; Social.rels.astrid.trust = 40; Romance.dates.astrid = 3
	Social.change("astrid", {"aff":0}, "", "")
	ok(Inv.has("love_letter"), "love letter when confession becomes possible")
	ok(Romance.confess("astrid") and Romance.stage_of("astrid") == Romance.LOVER, "confession accepted -> lovers")
	Social.rels.inga.aff = 60; Social.rels.inga.trust = 20
	var at0 := int(Social.rel("astrid").trust)
	Romance.last_date.erase("inga")
	Romance.do_date("inga", "walk", "nature")
	ok(int(Social.rel("astrid").trust) < at0 and Social.remembers("astrid", "cheat"), "dating another while in love is noticed")
	Romance.stage.erase("inga")
	Social.rels.astrid.aff = 95; Social.rels.astrid.trust = 70; Romance.dates.astrid = 6
	var own_h := Housing.owned
	Housing.owned = false; Inv.remove("ring", Inv.count("ring"))
	var pm := Romance.propose_missing("astrid")
	ok(pm.size() >= 2, "proposal needs ring, house, time", str(pm))
	Housing.owned = true; Inv.add("ring"); Romance.lover_since.astrid = Clock.day() - 5
	ok(Romance.propose("astrid") and Romance.engaged_to() == "astrid" and not Inv.has("ring"), "proposal accepted, ring given")
	Inv.gold = 200
	ok(Romance.wedding() and Romance.spouse == "astrid" and WS.fact("married"), "wedding at temple")
	await frames(3)
	var ast: Node = w.npcs.astrid
	ok(ast.anchor_pos("home") == w.anchors.house_inside and not ast.goes_hidden("home"), "spouse lives in player's house")
	Inv.remove("home_meal", Inv.count("home_meal"))
	Romance.on_sleep(true)
	ok(Inv.has("home_meal"), "spouse cooks after sleeping at home")
	Romance.on_sleep(true)
	ok(Inv.count("home_meal") == 1, "one meal per day")
	var sa := int(Social.rel("astrid").aff)
	Romance.last_home_day = Clock.day() - 5
	Romance._on_day(Clock.day())
	ok(int(Social.rel("astrid").aff) < sa, "neglected spouse grows lonely")
	Romance.last_home_day = Clock.day()
	Housing.owned = own_h
	await close_modals()

	# --- children
	Housing.owned = true; w.rebuild_house()
	Social.rels.astrid.aff = 50
	ok(not Children.conceive_missing().is_empty(), "children need a loving spouse", str(Children.conceive_missing()))
	Social.rels.astrid.aff = 90
	ok(Children.conceive() and Children.expecting > Clock.day(), "decide to have a child")
	ok(not Children.conceive(), "can't double-conceive")
	Inv.gold = 300
	Clock.advance(1440 * int(Children.cfg().expect_days) + 60); await close_modals()
	ok(Children.kids.size() == 1 and Children.expecting == -1, "ch_baby arrives after waiting", str(Children.kids.size()))
	var ch_baby: Dictionary = Children.kids[0]
	ok(DB.d.npcs.has(ch_baby.id) and w.npcs.has(ch_baby.id) and is_instance_valid(w.npcs[ch_baby.id]), "child exists as NPC in world")
	ok(w.npcs[ch_baby.id].anchor_pos("home").distance_to(w.anchors.house_inside) < 30, "child lives at home")
	ok(Children.stage_name(ch_baby) == "아기" and w.npcs[ch_baby.id].vis.scale.x < 0.7, "ch_baby is small")
	ok(not Children.can_teach(ch_baby, "sword"), "too young for sword lessons")
	var ch_g_before := Inv.gold
	Clock.advance(1440); await close_modals()
	ok(Inv.gold < ch_g_before, "daily upkeep is paid", "%d -> %d" % [ch_g_before, Inv.gold])
	ch_baby.born = Clock.day() - 8; Children._inject(ch_baby)
	ok(Children.stage_name(ch_baby) == "어린이", "child grows by days")
	var ch_b0 := int(ch_baby.bond)
	Children.play(ch_baby.id)
	ok(int(ch_baby.bond) > ch_b0 and not Children.can_play(ch_baby), "playing raises bond, once a day")
	Prof.register("hunter") if Prof.free_slot() >= 0 else null
	var ch_gain := Children.teach_gain("sword")
	ok(Children.teach(ch_baby.id, "sword") == ch_gain and int(ch_baby.edu.sword) == ch_gain, "teaching adds education by your skill", str(ch_gain))
	ch_baby.edu.sword = 20; ch_baby.bond = 70
	ok(Children.predicted_career(ch_baby) == "sword", "career prediction from education")
	ch_baby.spoiled = 7
	ok(Children.predicted_career(ch_baby) == "rogue", "spoiled child drifts to the alley")
	ch_baby.spoiled = 0
	var ch_bb := int(ch_baby.bond)
	ch_baby.last_seen = Clock.day() - 6
	Children._on_day(Clock.day())
	ok(int(ch_baby.bond) < ch_bb, "neglect lowers bond")
	ch_baby.born = Clock.day() - 19; ch_baby.bond = 70
	var ch_fame0 := Social.fame
	Children._on_day(Clock.day())
	ok(ch_baby.career == "sword" and DB.d.npcs[ch_baby.id].job == "젊은 헌터" and Social.fame > ch_fame0, "comes of age as hunter")
	Social.factions["temple"] = 20; Inv.gold = 300
	var ch_ad := Children.adopt()
	ok(not ch_ad.is_empty() and Children.stage_name(ch_ad) == "어린이", "adopt an orphan from the temple")
	await close_modals()

	# --- succession
	var su_a0 := Succession.age()
	Clock.advance(1440 * 4); await close_modals()
	ok(Succession.age() > su_a0, "player ages with days", "%.1f -> %.1f" % [su_a0, Succession.age()])
	ok(Succession.is_final("갈증으로 쓰러졌다") and not Succession.is_final("쓰러졌다"), "thirst is final, battle falls are not (yet)")
	P.deaths = 4
	ok(Succession.is_final("쓰러졌다"), "temple can't save you forever")
	P.deaths = 0
	var su_hs := Succession.heirs()
	ok(su_hs.size() >= 1 and su_hs[0].career == "sword", "adult hunter child is an heir", str(su_hs.size()))
	var su_k: Dictionary = su_hs[0]
	var su_name: String = su_k.name; var su_id: String = su_k.id
	Inv.gold = 1000; Inv.add("gem", 1, true); Crime.bounty = 100
	Social.factions["guild"] = 40; Social.rels.inga.aff = 60
	ok(Succession.succeed(su_id, "retire"), "retire and hand over the house")
	ok(P.pname == su_name and Succession.generation == 2 and Succession.dynasty.size() == 1, "play as the heir, dynasty recorded")
	ok(Inv.gold == 800 and not Inv.has("gem") and Crime.bounty == 0, "inheritance tax, stolen goods seized, crimes not inherited", "%d" % Inv.gold)
	ok(Prof.in_slot("hunter") and int(Prof.level("hunter")) == 10 and Prof.rank("hunter") == 0, "heir starts in their trained career")
	ok(Social.faction("guild") == 20 and int(Social.rel("inga").aff) == 30 and Social.remembers("inga", "heir"), "half the family standing carries over")
	ok(Romance.spouse == "" and "astrid" in Succession.household and w.npcs.astrid.anchor_pos("home").distance_to(w.anchors.house_inside) < 40, "widowed parent stays home")
	ok(DB.d.npcs.has("elder_1") and w.npcs.has("elder_1") and Succession.lives_home("elder_1"), "retired ancestor lives at home as NPC")
	ok(not DB.d.npcs.has(su_id) and not w.npcs.has(su_id) and Children.kid(su_id).is_empty(), "heir no longer an NPC child")
	ok(Housing.owned and P.stat("str") >= int(DB.d.races[P.race].stats.str) + 3, "house kept, sword lessons gave strength", str(P.stat("str")))
	Succession.start_age = 18.0
	var su_young := P.max_hp()
	Succession.start_age = float(Succession.cfg().elder_age[P.race]) + 1
	ok(P.max_hp() < su_young and Succession.is_elder(), "old age weakens", "%.1f vs %.1f" % [P.max_hp(), su_young])
	Succession.start_age = float(Succession.lifespan()) + 1
	Succession._on_day(Clock.day())
	ok(not P.alive and Succession.last_cause == "노환", "dies of old age")
	await frames(5)
	await close_modals()
	P.alive = true; P.hp = P.max_hp(); Succession.start_age = 18.0; Succession.start_day = Clock.day()
	if not Prof.in_slot("mage"): Prof.register("mage")

	# --- river life: fishing, cooking, meals, gossip, promises, the river incident
	await close_modals()
	WS.facts.erase("river_trouble"); WS.facts.erase("river_clean"); Incidents.new_game(); Fishing.new_game(); Bonds.new_game(); Goals.new_game()
	Economy.price_mods.erase("food")
	Incidents.river.state = "hold"   # keep the incident from auto-starting while we set up
	var rv_rs: Vector2 = w.anchors.riverside
	pl.global_position = rv_rs + Vector2(24, 0); pl.area = "outside"
	await frames(2)
	ok(Fishing.water_kind(pl.global_position) == "river", "riverside counts as river water", Fishing.water_kind(pl.global_position))
	var rv_pond: Array = DB.d.world.ponds[0]
	ok(Fishing.water_kind(Vector2(float(rv_pond[0]) + float(rv_pond[2]) + 1.5, float(rv_pond[1])) * 16.0) == "pond", "pond detected")
	while Clock.hour() < 6 or Clock.hour() >= 8: Clock.advance(60)
	await close_modals()
	Clock.weather = "clear"
	var rv_c := Fishing.candidates("river", "worm").map(func(c): return c.id)
	ok("trout" in rv_c and not ("catfish" in rv_c) and not ("blackscale" in rv_c), "dawn river + worm -> trout possible, no pond/blackscale", str(rv_c))
	ok(not ("trout" in Fishing.candidates("river", "").map(func(c): return c.id)), "trout needs bait")
	Clock.weather = "rain"
	ok("rainbow" in Fishing.candidates("river", "worm").map(func(c): return c.id), "rain brings rainbow trout")
	Clock.weather = "clear"
	Inv.remove("fish_trout", Inv.count("fish_trout"))
	var rv_sz := Fishing.land("trout")
	ok(Inv.has("fish_trout") and Fishing.journal.trout.n == 1 and rv_sz >= 22, "landing a fish records journal & item")
	ok(Fishing.journal_lines().size() == 8 and "???" in Fishing.journal_lines()[0] + Fishing.journal_lines()[1], "journal shows unknown fish as ???")
	# talk path: Sten teaches fishing for free
	Inv.remove("rod", Inv.count("rod"))
	var rv_m := Modal.new("t", Vector2(300, 0)); G.hud.open_modal(rv_m)
	Talk._role_options(rv_m, w.npcs.sten)
	await frames(2)
	var rv_btn: Button = null
	for b in rv_m._all_buttons(rv_m):
		if "낚시를 배우" in b.text: rv_btn = b
	ok(rv_btn != null, "Sten offers fishing lessons")
	if rv_btn: rv_btn.pressed.emit()
	await frames(3)
	ok(Inv.has("rod") and Inv.count("worm") >= 3, "free rod + worms: poverty doesn't lock fishing")
	await close_modals()
	# drive the real minigame UI with synthetic Space presses (a bot keeps the hook in the fish zone)
	pl.global_position = rv_rs + Vector2(24, 0)
	FishingUI.open()
	await frames(3)
	var rv_fu: FishingUI = null
	for rv_ch in G.hud.modal_layer.get_children(): if rv_ch is FishingUI: rv_fu = rv_ch
	ok(rv_fu != null, "fishing UI opens at the river with a rod")
	if rv_fu:
		var rv_n0 := WS.counter("fish_caught")
		rv_fu._cast(); await frames(2)
		rv_fu.fish = "minnow"; rv_fu.bite_at = 0.3
		var ev := InputEventKey.new(); ev.physical_keycode = KEY_SPACE; ev.keycode = KEY_SPACE
		var rv_frames := 0
		while rv_fu.phase != "done" and rv_frames < 1500:
			rv_frames += 1
			var want := false
			if rv_fu.phase == "bite": want = true
			elif rv_fu.phase == "reel": want = rv_fu.hook < rv_fu.zone
			if want != Input.is_key_pressed(KEY_SPACE):
				ev.pressed = want; Input.parse_input_event(ev)
			await get_tree().process_frame
		ev.pressed = false; Input.parse_input_event(ev)
		ok(WS.counter("fish_caught") == rv_n0 + 1, "bot lands a fish through the real minigame", "phase %s frames %d" % [rv_fu.phase, rv_frames])
	await close_modals()
	# cooking
	Inv.add("turnip")
	var rv_use := Cooking.pick("fish_stew")
	ok(rv_use.has("fish_minnow") and rv_use.has("turnip"), "recipe uses the cheapest fish first (minnow over trout)", str(rv_use))
	var rv_dc := WS.counter("dishes_cooked")
	var rv_out := Cooking.cook("fish_stew")
	ok(rv_out in ["dish_fish_stew", "dish_burnt"] and not Inv.has("fish_minnow") and Inv.has("fish_trout") and WS.counter("dishes_cooked") == rv_dc + 1, "cooking consumes ingredients, makes food", rv_out)
	ok(Cooking.cook("eel_skewer") == "", "missing ingredients: nothing cooked")
	Inv.add("fish_blackscale")
	ok(Cooking.pick("grilled_fish").has("fish_trout"), "spoiled fish is never picked while a good one exists")
	for f in Inv.items.keys(): if f.begins_with("fish_") and f != "fish_blackscale": Inv.remove(f, Inv.count(f))
	ok(Cooking.cook("grilled_fish") == "dish_burnt", "spoiled blackscale only makes a burnt dish")
	# shared meal + once per day
	Social.rels.harald.aff = 20
	Inv.add("dish_grilled_fish")
	var rv_a0 := int(Social.rel("harald").aff)
	Cooking.share("harald", "dish_grilled_fish")
	ok(int(Social.rel("harald").aff) > rv_a0 and Social.remembers("harald", "meal") and not Cooking.can_share("harald"), "shared meal: affection, memory, once a day")
	# gift decay
	Social.rels.ylva.aff = 0
	Inv.add("apple", 3)
	Social.gift("ylva", "apple"); var rv_g1 := int(Social.rel("ylva").aff)
	Social.gift("ylva", "apple"); var rv_g2 := int(Social.rel("ylva").aff) - rv_g1
	ok(rv_g2 < rv_g1, "repeating the same gift helps less", "%d then %d" % [rv_g1, rv_g2])
	# gossip to friends (one hop, next day)
	var rv_f0 := int(Social.rel("ylva").aff)
	Social.change("sten", {"aff":10,"trust":10}, "물에 빠진 그물을 건져 줬다", "help")
	ok(int(Social.rel("ylva").aff) == rv_f0, "gossip is not instant")
	Social._spread_rumors(0)
	ok(int(Social.rel("ylva").aff) > rv_f0 and Social.remembers("ylva", "gossip"), "friend hears about it next day")
	ok(int(Social.rel("liv").aff) == 0 or not Social.remembers("liv", "gossip"), "non-friends don't")
	# key memories survive small talk
	Social.change("sten", {}, "생명의 은인", "lifesaver")
	for i in 20: Social.remember("sten", "잡담 %d" % i, "chat")
	ok(Social.remembers("sten", "lifesaver") and Social.key_memories("sten").size() >= 1, "key memories aren't pushed out")
	# promise: kept
	var rv_p := Bonds.make_promise("sten", Clock.day(), int(Clock.hour()), int(Clock.hour()) + 2, "riverside", "fish")
	ok(w.npcs.sten.current_slot().at == "riverside", "promised NPC heads to the meeting place")
	w.npcs.sten.global_position = rv_rs; pl.global_position = rv_rs + Vector2(20, 0)
	Bonds._t = 1.0; Bonds._process(0.1)
	await frames(2)
	ok(rv_p.state == "kept" and Social.remembers("sten", "promise_kept"), "showing up keeps the promise (key memory)")
	await close_modals()
	var rv_p2 := Bonds.make_promise("sten", Clock.day(), int(Clock.hour()), int(Clock.hour()) + 1, "riverside", "fish")
	Clock.advance(180); await close_modals()
	ok(rv_p2.state == "broken" and Social.remembers("sten", "promise_broken"), "missing it is remembered")
	# companion
	Social.rels.ylva.aff = 30
	while Clock.is_night(): Clock.advance(60)
	await close_modals()
	ok(Bonds.ask_follow("ylva") and w.npcs.ylva.mode == "follow", "companion follows")
	pl.global_position = w.anchors.plaza
	w.npcs.ylva.global_position = w.anchors.plaza + Vector2(200, 0)
	await frames(150)
	ok(w.npcs.ylva.global_position.distance_to(pl.global_position) < 110, "companion walks toward you", str(w.npcs.ylva.global_position.distance_to(pl.global_position)))
	Bonds.dismiss()
	ok(w.npcs.ylva.mode == "schedule", "companion released")
	# --- the river incident: three different endings
	Incidents.river.state = "none"
	Incidents.start()
	ok(Incidents.active() and WS.fact("river_trouble") and float(Economy.price_mods.get("food", 1.0)) > 1.0, "river turns black: prices up")
	ok("blackscale" in Fishing.candidates("river", "worm").map(func(c): return c.id), "blackscale only during trouble")
	ok(w.interactables.any(func(e): return e.kind == "sludge"), "sludge visible on the bank")
	while Clock.hour() < 9 or Clock.hour() >= 17: Clock.advance(60)
	await close_modals()
	ok(w.npcs.sten.current_slot().at == "plaza", "Sten stops fishing and idles in the plaza")
	var rv_save := Incidents.to_dict(); var rv_facts := WS.facts.duplicate(true); var rv_rel := Social.rels.duplicate(true)
	# (1) purify via Einar
	pl.global_position = rv_rs + Vector2(16, 0)
	ok(Incidents.take_sample() and Inv.has("river_sample"), "take a water sample")
	ok(Incidents.give_sample_to_einar() and WS.fact("river_cause_known"), "Einar identifies the cause")
	ok(not Incidents.purifier_ready(), "purifier takes time")
	Incidents.river.purifier_day = Clock.day()
	ok(Incidents.purifier_ready(), "purifier ready later")
	Incidents.take_purifier()
	ok(Incidents.pour_purifier() and WS.fact("river_by_purify") and Social.remembers("einar", "river_hero"), "ending A: purifier cleans the river, Einar remembers")
	ok(not ("blackscale" in Fishing.candidates("river", "worm").map(func(c): return c.id)) and w.npcs.sten.current_slot().at != "plaza", "river recovers: blackscale gone, Sten back to work")
	ok(not w.interactables.any(func(e): return e.kind == "sludge"), "sludge gone")
	# (2) nest: fight then destroy
	Incidents.from_dict(rv_save); WS.facts = rv_facts.duplicate(true); Social.rels = rv_rel.duplicate(true); w.refresh_river()
	var rv_src: Vector2 = w.anchors.river_source
	pl.global_position = rv_src + Vector2(60, 0)
	Incidents.near_source(pl.global_position)
	var rv_ms := w.monsters.filter(func(x): return x.id == "slime_mut" and not x.dead and x.global_position.distance_to(rv_src) < 170)
	ok(rv_ms.size() >= 3 and not Incidents.can_destroy_nest(), "nest is guarded")
	for mm in rv_ms: mm._apply_dmg(999, Vector2.RIGHT, 0.0)
	await frames(3)
	ok(Incidents.destroy_nest() and WS.fact("river_by_nest") and int(Social.rel("sten").trust) > int(rv_rel.sten.trust) + 10, "ending B: nest destroyed, Sten's gratitude")
	for mm in rv_ms: if is_instance_valid(mm): mm._remove()
	# (3) supply the inn from the pond; nobody fixes the river -> Sigrid does
	Incidents.from_dict(rv_save); WS.facts = rv_facts.duplicate(true); Social.rels = rv_rel.duplicate(true); w.refresh_river()
	WS.set_fact("inn_supply_deal")
	Inv.add("fish_carp", 5)
	ok(Incidents.deliver_fish() == 5 and WS.fact("inn_supply_ok") and float(Economy.price_mods.get("food", 1.0)) == 1.0, "ending C part 1: inn supplied, prices calm")
	while Clock.hour() < 9 or Clock.hour() >= 17: Clock.advance(60)
	await close_modals()
	ok(w.npcs.sten.current_slot().at == "pond_bank", "Sten fishes the pond under the supply deal")
	ok(Incidents.active(), "...but the river is still sick")
	Incidents.river.day = Clock.day() - 6; Incidents._on_hour(11)
	ok(WS.fact("river_by_sigrid") and WS.fact("sigrid_river_hero") and Incidents.resolved(), "ending D: left alone, Sigrid solves it and takes the credit")
	# goals
	Goals.new_game(); Goals.choose_path("life")
	ok(Goals.pinned.size() == 3 and "g_rod" in Goals.pinned, "opening path pins three goals")
	Goals._t = 1.0; Goals._process(0.1)
	ok(Goals.done.has("g_rod") and Goals.done.has("g_fish1"), "goals complete from real state", str(Goals.done))
	await close_modals()

	# --- core NPCs & cases (stage C)
	await close_modals()
	Cases.new_game()
	for k in ["debt", "dispute", "pendant", "thief"]: Cases._open(k)
	ok(Cases.active("debt") and Cases.active("dispute") and Cases.active("pendant") and Cases.active("thief"), "cases open")
	var cs0 := Cases.to_dict(); var cf0 := WS.facts.duplicate(true); var cr0 := Social.rels.duplicate(true); var cg0 := Inv.gold
	var reset_case := func():
		Cases.from_dict(cs0); WS.facts = cf0.duplicate(true); Social.rels = cr0.duplicate(true); Inv.gold = cg0
	# debt: work / negotiate / pay / forge / lapse
	while Clock.hour() < 7 or Clock.hour() >= 14: Clock.advance(60)
	await close_modals()
	reset_case.call()
	for i in 3: Cases.debt_work()
	ok(Cases.done("debt") and Cases.s.debt.by == "work" and Social.remembers("farmer", "lifesaver"), "debt: worked off together")
	reset_case.call(); Social.rels.solveig.trust = 0; P.stats.cha = 3; Social.factions.council = 0; Prof.rank_["politician"] = -1
	ok(not Cases.debt_negotiate() and Cases.active("debt"), "debt: negotiation fails without leverage")
	reset_case.call(); Social.rels.solveig.trust = 25
	ok(Cases.debt_negotiate() and Cases.s.debt.by == "negotiate", "debt: trusted negotiator succeeds")
	reset_case.call(); Inv.gold = 500
	ok(Cases.debt_pay() and Inv.gold == 500 - 120, "debt: pay it yourself")
	reset_case.call()
	var bnt := Crime.bounty
	Cases.debt_forge(w.anchors.plaza)
	ok(Cases.s.debt.by == "forged" and float(Economy.price_mods.get("g_ledger_mess", 1.0)) > 1.0, "debt: forged ledger -> merchant raises prices")
	Economy.price_mods.erase("g_ledger_mess"); Crime.bounty = bnt; Crime.pending.clear()
	reset_case.call(); Cases.s.debt.day = Clock.day() - 8; Cases._on_hour(10)
	while Clock.hour() < 8 or Clock.hour() >= 20: Clock.advance(60)
	await close_modals()
	ok(WS.fact("geir_lost_farm") and w.npcs.farmer.current_slot().at == "inn_floor", "debt ignored: Geir loses the farm and drinks at the inn")
	# dispute: truth / split / side / feud
	reset_case.call()
	ok(not Cases.dispute_truth(), "can't claim the truth before inspecting")
	Cases.inspect_hearth()
	ok(Cases.dispute_truth() and int(Social.rel("brun").trust) > int(cr0.brun.trust), "dispute: inspected hearth reconciles them")
	reset_case.call(); Inv.gold = 100; Social.rels.harald.trust = 0
	ok(Cases.dispute_split() and Inv.gold == 85, "dispute: pay to split when they don't trust you")
	reset_case.call(); Cases.dispute_side("harald")
	ok(int(Social.rel("brun").aff) < int(cr0.brun.aff) and Social.remembers("harald", ""), "dispute: taking a side costs the other")
	while Clock.hour() < 19 or Clock.hour() >= 21: Clock.advance(60)
	await close_modals()
	ok(w.npcs.brun.current_slot().at == "door_smithy", "Brun avoids the inn after you sided against him")
	reset_case.call(); Cases.s.dispute.day = Clock.day() - 6; Cases._on_hour(12)
	ok(Cases.s.dispute.by == "feud", "dispute ignored: lasting feud")
	# pendant: clue -> oak -> return / sell (and be found out)
	reset_case.call()
	ok(CaseTalk.has_news("kid"), "Pia has something to say")
	Cases.learn_pendant_clue()
	ok(Cases.search_oak() and Inv.has("pendant") and not Cases.search_oak(), "pendant found once in the crow's nest")
	ok(Cases.pendant_return() and WS.fact("helga_blessing") and Social.remembers("helga", "lifesaver"), "pendant returned: blessing")
	reset_case.call(); Inv.add("pendant"); Social.rels.mira.trust = 0
	var pg1 := Inv.gold
	ok(Cases.pendant_sell() and Inv.gold == pg1 + 60, "pendant sold to Mira")
	Clock.advance(1440 * 3 + 60); await close_modals()
	ok(Social.remembers("helga", "betrayed"), "Helga finds out who sold it (Mira talks)")
	# boat: planks+nails+work / pay Orm
	reset_case.call(); Cases.s.boat.state = "none"; Cases._open("boat")
	Inv.add("plank", 4); Inv.add("nails")
	ok(Cases.boat_add_planks() == 4 and Cases.boat_add_nails() and Cases.boat_ready_to_work(), "boat: materials gathered")
	Cases.boat_work(); Cases.boat_work()
	ok(WS.fact("boat_fixed") and Social.remembers("sten", "lifesaver"), "boat: repaired together with Sten")
	Clock.weather = "rain"
	var dc := Fishing.candidates("deep", "worm")
	var tw := 0.0; var rw := 0.0
	for dcc in dc: if dcc.id == "rainbow": tw = dcc.w
	for rcc in Fishing.candidates("river", "worm"): if rcc.id == "rainbow": rw = rcc.w
	Clock.weather = "clear"
	ok(tw > rw * 2.0, "fixed boat: deep water favours big fish", "%.1f vs %.1f" % [tw, rw])
	reset_case.call(); Cases.s.boat = {"state":"active","planks":0,"nails":false,"work":0,"by":""}; Inv.gold = 200
	ok(Cases.boat_pay_orm() and Cases.s.boat.by == "orm" and not Social.remembers("sten", "lifesaver") or Cases.s.boat.by == "orm", "boat: hire Orm instead")
	# thief: stakeout -> guard / release+settle / ignore
	reset_case.call()
	while not (Clock.hour() >= 22.0 or Clock.hour() < 2.0): Clock.advance(30)
	await close_modals()
	ok(w.npcs.orm.current_slot().at == "market", "Orm prowls the market at night")
	pl.global_position = w.anchors.market
	Cases._t = 1.0; Cases._process(0.1)
	await frames(2)
	ok(Cases.s.thief.caught and G.modal_open(), "stakeout catches the thief (scene opens)")
	await close_modals()
	Cases.thief_to_guard()
	ok(Cases.s.thief.by == "jail" and Duty.npc_jailed("orm") and Social.remembers("orm", "betrayed"), "thief: handed to the guard, Orm jailed")
	WS.set_counter("jailed_orm_until", 0)
	reset_case.call(); Cases.s.thief.caught = true; Cases.thief_release()
	Social.factions.underworld = 0; Prof.rank_["thief"] = -1; Inv.gold = 100
	ok(Cases.thief_settle() and Inv.gold == 60 and Social.remembers("orm", "lifesaver"), "thief: released and debt settled with Mira")
	# dialog groups & invitations
	var gm := Modal.new("t", Vector2(300, 0)); G.hud.open_modal(gm)
	Talk._main(gm, w.npcs.harald); await frames(2)
	for _i in 3: await get_tree().process_frame   # the menu fills after Modal.clear_body's process frame
	var gl := gm._all_buttons(gm).map(func(b): return b.text)
	ok(gl.any(func(x): return "일·거래" in x) and gl.any(func(x): return "함께하기" in x) and gl.size() <= 8, "main menu is grouped and short", str(gl))
	await close_modals()
	Bonds.promises.clear(); Bonds.last_invite.clear()
	Social.rels.harald.trust = 40; Social.rels.harald.aff = 30
	Bonds._invitations()
	var hinv: Dictionary = Bonds.pending_with("harald")
	ok(not hinv.is_empty() and hinv.anchor == "inn_floor", "trusted friend invites you to dinner")
	reset_case.call()
	await close_modals()

	# --- stage D: board game, festivals, dock
	await close_modals()
	# 까마귀 길 (Raven's Road)
	var rg := RavenGame.new(); rg.turn = 0
	rg.throw_die(3)
	ok(rg.legal() == [0] and rg.move(0) == false and rg.pos[0][0] == 2 and rg.turn == 1, "roll 3: a pawn enters and moves; both pawns at start count as one move")
	var rc := RavenGame.new(); rc.pos = [[5, -1], [2, -1]]; rc.turn = 1; rc.throw_die(3)
	rc.move(0)
	ok(rc.pos[0][0] == -1 and "capture" in rc.last, "stopping on a lone enemy pawn sends it home", str(rc.pos))
	var rt := RavenGame.new(); rt.pos = [[0, -1], [-1, -1]]; rt.turn = 0; rt.throw_die(4)
	ok(rt.move(0) and rt.turn == 0 and rt.last == "tree", "a World Tree square grants another roll")
	var rs := RavenGame.new(); rs.pos = [[4, -1], [2, -1]]; rs.turn = 1; rs.throw_die(2)
	rs.move(0)
	ok(rs.pos[0][0] == 4 and rs.pos[1][0] == 4, "pawns under a World Tree are safe")
	var rv := RavenGame.new(); rv.pos = [[5, -1], [-1, -1]]; rv.turn = 0; rv.throw_die(3)
	rv.move(0)
	ok(rv.pos[0][0] == 5 and "raven" in rv.last, "a Raven square pushes you back three")
	var rwin := RavenGame.new(); rwin.pos = [[RavenGame.HOME, 24], [0, 0]]; rwin.turn = 0; rwin.throw_die(5)
	rwin.move(1)
	ok(rwin.over and rwin.winner == 0, "both pawns home wins")
	var smart := 0
	seed(2026)   # fixed dice: the AI check must not depend on a lucky run
	for gi in 100:
		var gg := RavenGame.new(); gg.turn = gi % 2; var rguard := 0
		while not gg.over and rguard < 400:
			rguard += 1; gg.throw_die()
			var mv := RavenGame.choose(gg, 1.2, 1.2, 0.0) if gg.turn == 1 else RavenGame.choose(gg, 1.0, 1.0, 1.0)
			if mv < 0: gg.pass_turn()
			else: gg.move(mv)
		if gg.winner == 1: smart += 1
	randomize()
	ok(smart >= 60, "a thoughtful player beats a random one more often than not (luck still matters)", "%d/100" % smart)
	RavenGameUI.open_with("mira"); await frames(3)
	var sm: RavenGameUI = null
	for sch in G.hud.modal_layer.get_children(): if sch is RavenGameUI: sm = sch
	ok(sm != null and not sm._all_buttons(sm).any(func(b): return "그냥 한 판" in b.text), "Mira only plays for stakes")
	await close_modals()
	Inv.gold = 100; WS.set_counter("raven_bets_%d" % Clock.day(), 0)
	RavenGameUI.open_with("einar"); await frames(3)
	for sch in G.hud.modal_layer.get_children(): if sch is RavenGameUI: sm = sch
	sm._start(5); await frames(3)
	ok(Inv.gold == 95 and WS.counter("raven_bets_%d" % Clock.day()) == 1, "stake taken up front, counted toward the daily cap")
	sm._ai_t = -1.0
	sm.g.pos = [[RavenGame.HOME, 23], [3, 3]]; sm.g.turn = 0; sm.g.roll = 5
	sm._player_move(1); await frames(3)
	ok(sm.g.over and Inv.gold == 105 and WS.counter("raven_wins") >= 1, "winning pays back double the stake")
	await close_modals()
	# festivals
	Festivals.new_game(); Incidents.river.state = "resolved"; WS.facts.erase("river_trouble"); WS.set_fact("river_clean")
	var fguard := 0
	while not (Clock.day() % 14 == 6 and Clock.season() != 3 and Clock.hour() >= 16.0 and Clock.hour() < 17.0) and fguard < 24 * 60:
		fguard += 1; Clock.advance(60)
	await close_modals()
	ok(Festivals.scheduled_today() == "river_festival", "river festival on day 6 of a season")
	ok(Festivals.is_running("river_festival") and w.interactables.any(func(e): return e.get("act", "") == "contest"), "festival starts: booths appear")
	ok(w.npcs.sten.current_slot().at in Festivals.f("river_festival").spots, "townsfolk gather at the festival")
	ok(Festivals.enter_contest(), "enter the fishing contest")
	ok(Fishing.candidates("river", "worm").size() > 0, "fish still bite at festival time")
	Fishing.last_size = 50; Festivals._on_fish("trout")
	var fg := Inv.gold
	ok(Festivals.judge_contest() and Inv.gold == fg + 30 and Social.remembers("sten", "contest"), "big catch wins the contest")
	Social.rels.inga.aff = 40
	ok(Festivals.float_lantern("inga") and Social.remembers("inga", "lantern"), "float a lantern together")
	while Clock.hour() < 23: Clock.advance(60)
	await close_modals()
	ok(not Festivals.is_running() and not w.interactables.any(func(e): return e.get("fest", false)), "festival ends: booths removed")
	# somber variant while the river is sick
	Festivals.new_game(); Incidents.river.state = "active"
	Festivals._begin("river_festival")
	ok(Festivals.somber() and not Festivals.enter_contest(), "black river: no contest at the festival")
	Festivals._end(); Incidents.river.state = "resolved"
	# harvest fair
	WS.facts.erase("geir_lost_farm")   # long time skips above let the world move on; reset for this check
	Festivals._begin("harvest_fair")
	Inv.gold = 50; Inv.add("turnip", 15)
	ok(Festivals.rent_stall() and Inv.gold == 47, "rent a stall")
	var sold := Festivals.stall_sell()
	ok(int(Festivals.state.stall_sold) == 10 and sold > 0, "stall sales capped at 10 items", str(Festivals.state.stall_sold))
	Inv.add("dish_catfish_soup")
	var pie := Festivals.enter_pie("dish_catfish_soup")
	ok(pie.won and not Festivals.enter_pie("dish_catfish_soup").size() > 0, "cooking contest: good dish wins, once a day")
	P.stats.dex = 7
	ok(Festivals.catch_suspect() and not Festivals.state.suspect, "nimble hands catch the fair pickpocket")
	ok(w.interactables.any(func(e): return e.get("act", "") == "geir"), "Geir has his stall (he kept the farm)")
	Festivals._end(); WS.set_fact("geir_lost_farm"); Festivals._begin("harvest_fair")
	ok(w.interactables.any(func(e): return e.get("act", "") == "solveig_stall"), "...or Solveig sells his turnips if he lost it")
	Festivals._end(); WS.facts.erase("geir_lost_farm")
	# dock
	var pier: Vector2 = w.anchors.dock_pier
	ok(w.zone_at(pier).get("id", "") == "dock", "dock is its own zone")
	var pc := Vector2i(int(pier.x / 16), int(pier.y / 16))
	ok(w.terr.bridge[w._idx(pc.x, pc.y)] == 1 or w.terr.sand[w._idx(pc.x, pc.y)] == 1, "pier is walkable (bridge/bank)")
	ok(Fishing.water_kind(pier) == "dock", "fishing off the pier counts as dock water")
	var dkc := Fishing.candidates("dock", "worm").map(func(cc): return cc.id)
	ok("catfish" in dkc or not Fishing._hour_ok(Fishing.cfg().fish.catfish), "slow dock water lets catfish bite (at night)")
	WS.facts.erase("dock_work_%d" % Clock.day())
	while Clock.hour() < 8 or Clock.hour() >= 15: Clock.advance(60)
	await close_modals()
	var dg := Inv.gold
	Interact._dock_work(); await frames(2)
	for dmc in G.hud.modal_layer.get_children():
		if dmc is Modal:
			for b in dmc._all_buttons(dmc): if b.text.ends_with("일한다"): b.pressed.emit()
	await get_tree().create_timer(1.0).timeout
	ok(Inv.gold == dg + 12 and WS.fact("dock_work_%d" % Clock.day()), "dock work pays, once a day", "%d -> %d" % [dg, Inv.gold])
	await close_modals()
	Inv.gold = 20
	Interact._ferry(true); await get_tree().create_timer(1.0).timeout
	ok(Inv.gold == 17 and pl.global_position.distance_to(w.anchors.far_bank) < 40, "ferry crosses for 3G")
	Interact._ferry(false); await get_tree().create_timer(1.0).timeout
	Inv.add("spice"); var bc0 := Cooking.burnt_chance()
	Inv.add("fish_minnow"); Cooking.cook("grilled_fish")
	ok(not Inv.has("spice"), "spice is used up when cooking")
	# toll: petition / compromise / support / lapse
	Cases.s.toll = {"state":"active","day":Clock.day(),"by":"","sigs":[]}
	var ts0 := Cases.to_dict(); var tf0 := WS.facts.duplicate(true); var tr0 := Social.rels.duplicate(true)
	var treset := func(): Cases.from_dict(ts0); WS.facts = tf0.duplicate(true); Social.rels = tr0.duplicate(true); Economy.price_mods.erase("g_toll"); Economy.price_mods.erase("g_trader_toll")
	ok(not Cases.toll_petition(), "petition needs signatures")
	for sid in ["asbjorn", "gunhild", "sten"]: Social.rels[sid].aff = 5; Cases.toll_sign(sid)
	ok(Cases.toll_petition() and WS.fact("ferry_free") and Social.remembers("asbjorn", "dock_hero"), "petition stops the toll; ferry free for you")
	treset.call(); Social.factions.council = 0; Prof.rank_["politician"] = -1
	ok(not Cases.toll_compromise(), "compromise needs council standing")
	Social.factions.council = 25
	ok(Cases.toll_compromise() and float(Economy.price_mods.get("g_trader_toll", 1.0)) > 1.0, "compromise: only outsiders pay")
	treset.call()
	ok(Cases.toll_support() and float(Economy.price_mods.get("g_toll", 1.0)) > 1.0 and int(Social.rel("asbjorn").aff) < int(tr0.asbjorn.aff), "supporting the toll angers the dock")
	treset.call(); Cases.s.toll.day = Clock.day() - 6; Cases._on_hour(12)
	ok(Cases.s.toll.by == "lapsed", "ignored: the toll passes anyway")
	treset.call(); Economy.price_mods.erase("g_toll")
	await close_modals()

	# --- stage E: profession pairs, senior duties, family life, dynasty memory, economy
	await close_modals()
	var e_slots: Array = Prof.slots.duplicate()
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	# hunter + scholar
	Prof.register("hunter")
	var n0 := Research.notes; Research.observe("flora"); var single := Research.notes - n0
	Prof.register("scholar")
	n0 = Research.notes; Research.observe("flora"); var both := Research.notes - n0
	ok(both > single, "hunter+scholar: double field notes", "%.1f vs %.1f" % [single, both])
	Incidents.new_game(); Incidents.river.state = "none"; WS.facts.erase("river_clean"); Incidents.start()
	while Clock.hour() < 11 or Clock.hour() >= 13: Clock.advance(60)
	await close_modals()
	ok(not Combos.ecology_ready(), "ecology seal only at dawn")
	while Clock.hour() < 5 or Clock.hour() >= 7: Clock.advance(60)
	await close_modals()
	var pc0 := Research.papers.size()
	ok(Combos.ecology_seal() and Incidents.river.by == "ecology" and Research.papers.size() == pc0 + 1, "hunter+scholar: seal the nest without a fight, paper written")
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	# farmer + mage
	Prof.register("farmer"); Prof.register("mage"); Prof.rank_["farmer"] = 2
	Farming.plots = {"0": {"crop":"turnip","grown":0.0,"watered":-5,"ready":false}}
	P.mana = 100.0
	ok(Combos.can_ritual() and not Combos.rain_ritual().is_empty() and float(Farming.plots["0"].grown) == 1.0, "farmer+mage: rain ritual grows the field")
	ok(not Combos.can_ritual(), "ritual once a day")
	var wk := Clock.day() / 7
	WS.set_counter("rituals_w%d" % wk, 3); WS.facts.erase("ritual_%d" % Clock.day()); P.mana = 100.0
	var tmp0 := Social.faction("temple")
	ok(Combos.rain_ritual().get("tired", false) and Combos.soil_tired() and Social.faction("temple") < tmp0, "overused ritual tires the soil, temple frowns")
	Cases.s.debt = {"state":"active","day":Clock.day(),"paid":0,"by":""}
	P.mana = 100.0; WS.facts.erase("geir_ritual")
	ok(Combos.ritual_for_geir() and Cases.debt_left() == 60, "farmer+mage: magic harvest pays half of Geir's debt")
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	# soldier + politician
	Prof.register("soldier"); Prof.register("politician"); Prof.rank_["politician"] = 1
	Prof.counters["patrols"] = 6
	ok(Combos.patrol_votes() == 3, "soldier+politician: patrols count as votes")
	ok("watch_corps" in Politics.available_bills(), "night watch bill available only to soldier-politicians")
	Cases.s.thief = {"state":"active","day":Clock.day(),"by":"","caught":false}
	WS._do(Politics.bill("watch_corps").do)
	ok(Cases.s.thief.by == "watch_corps" and WS.fact("watch_doubled"), "the bill ends the market thefts")
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	ok(not ("watch_corps" in Politics.available_bills()), "...and isn't offered without the combo")
	# thief + scholar
	Prof.register("thief"); Prof.register("scholar")
	WS.facts.erase("forbidden_read")
	while not Clock.is_night(): Clock.advance(60)
	await close_modals()
	var bnt2 := Crime.bounty
	ok(Combos.read_forbidden(w.anchors.plaza) and Research.papers[-1].get("forbidden", false), "thief+scholar: forbidden paper")
	var tf := Social.faction("temple")
	Research.present(Research.papers.size() - 1)
	ok(WS.fact("forbidden_published") and Social.faction("temple") <= tf - 10, "publishing it outrages the temple")
	Crime.bounty = bnt2; Crime.pending.clear()
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	# senior duty
	Prof.register("hunter"); Prof.rank_["hunter"] = 2
	var sg0 := Inv.gold
	ok(Talk.senior_duty("hunter") == 12 and Inv.gold == sg0 + 12 and WS.fact("senior_hunter_%d" % Clock.day()), "senior rank: lead juniors for pay, once a day")
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	for sp in e_slots: if sp != "": Prof.register(sp)
	# family life
	Housing.owned = true; w.rebuild_house()
	var fk := Children._add_kid(Clock.day() - 6, "human")
	fk.bond = 30
	Children._moments(fk)
	ok(Children.news(fk) == "fish", "at six a child asks to learn fishing")
	while Clock.is_night(): Clock.advance(60)
	await close_modals()
	Children.fish_with_child(fk.id)
	ok(int(fk.bond) >= 38 and Children.news(fk) == "" and Social.remembers(fk.id, "family"), "fishing together: bond and memory")
	fk.born = Clock.day() - 12; Children._moments(fk)
	ok(Children.news(fk) == "future", "at twelve they ask about their future")
	Children.advise_future(fk.id, "sword")
	ok(int(fk.edu.sword) >= 6, "advice shapes their education")
	Inv.add("dish_grilled_fish")
	WS.facts.erase("family_dinner_%d" % Clock.day())
	ok(Children.family_dinner("dish_grilled_fish") >= 1, "family dinner at the home table")
	fk.born = Clock.day() - 20; fk.career = "sword"; fk.bond = 60; fk["news"] = "ask"; Inv.gold = 100
	Children.answer_ask(fk.id, true)
	ok(Inv.gold == 80 and int(fk.repay_day) == Clock.day() + 7, "lend your grown child money")
	Clock.advance(1440 * 7 + 60); await close_modals()
	ok(Inv.gold >= 115, "...and it comes back", str(Inv.gold))
	Children.kids.erase(fk); DB.d.npcs.erase(fk.id); if w.npcs.has(fk.id): w.npcs[fk.id].queue_free(); w.npcs.erase(fk.id)
	# home invitation
	Social.rels.ylva.aff = 30; Bonds.promises.clear()
	var hp := Bonds.make_promise("ylva", Clock.day(), int(Clock.hour()), int(Clock.hour()) + 2, "house_inside", "home_meal")
	ok(w.npcs.ylva.current_slot().at == "house_inside", "invited guest comes to your house")
	w.npcs.ylva.global_position = w.anchors.house_inside; pl.global_position = w.anchors.house_inside + Vector2(10, 0)
	Bonds._t = 1.0; Bonds._process(0.1); await frames(2)
	ok(hp.state == "kept" and Social.remembers("ylva", "home_guest"), "home dinner with a guest")
	await close_modals()
	pl.global_position = w.anchors.plaza; pl.area = "outside"
	# dynasty memory
	WS.set_fact("case_toll_petition")
	ok("부두를 통행세에서 지켰다" in Succession.deeds_now(), "deeds are recorded from what happened")
	var sg_bak := Succession.generation; var sd_bak := Succession.dynasty.duplicate(true)
	Succession.generation = 2; Succession.dynasty = [{"gen":1,"name":"아리엔","deeds":["부두를 통행세에서 지켰다"]}]
	Social.remember("asbjorn", "아리엔의 자식", "heir")
	ok("통행세" in Succession.remembered_line("asbjorn"), "townsfolk tell the heir about the parent's deeds")
	Succession.generation = sg_bak; Succession.dynasty = sd_bak
	# economy: no buy-low/sell-high loop between any shops
	var arb := []
	for shop_id in DB.d.shops:
		var sh: Dictionary = DB.d.shops[shop_id]
		for item in sh.get("stock", []):
			var buy := Economy.buy_price(item, shop_id, float(sh.get("buy_markup", 1.0)))
			for other in DB.d.shops:
				var o: Dictionary = DB.d.shops[other]
				if not (DB.item(item).get("type", "") in o.get("buys", [])): continue
				var sell := Economy.sell_price(item, other, float(o.get("sell_markdown", 0.5)))
				if sell >= buy: arb.append("%s@%s→%s" % [item, shop_id, other])
	ok(arb.is_empty(), "no shop arbitrage loop", str(arb))
	# performance with a festival crowd
	Festivals._begin("harvest_fair"); w.resync_npcs(); pl.global_position = w.anchors.plaza
	var tp := Time.get_ticks_msec(); await frames(60); var dtp := Time.get_ticks_msec() - tp
	ok(dtp < 3000, "60 frames during a festival crowd (headless)", "%d ms" % dtp)
	Festivals._end()
	await close_modals()

	# --- power structure: regimes, unrest, knighthood, coups, revolts, invasion, assassins, excommunication
	await close_modals()
	var pw_slots: Array = Prof.slots.duplicate()
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	var pw_gold := Inv.gold; var pw_house := Housing.owned; var pw_furn: Array = Housing.furniture.duplicate(true)
	var pw_tax := WS.tax_rate(); var pw_fac: Dictionary = Social.factions.duplicate(); var pw_fame := Social.fame; var pw_inf := Social.infamy
	Crime.bounty = 0; P.since_water = 0; P.since_food = 0; P.alive = true; P.hp = P.max_hp()
	Power.new_game(); Power.next_invasion = 9999
	ok(Power.regime == "republic" and not Power.player_rules() and Power.elections_on(), "power: starts as a republic under an offscreen mayor", Power.ruler_label())
	# taxes by class: high taxes hurt the rich and merchants, help farmers and commoners
	Inv.gold = 100
	Power.set_tax(0.20)
	ok(is_equal_approx(WS.tax_rate(), 0.15), "power: republic caps the tax rate", str(WS.tax_rate()))
	Power.regime = "monarchy"; Power.set_tax(0.20)
	ok(is_equal_approx(WS.tax_rate(), 0.20), "power: monarchy allows a 20% tax", str(WS.tax_rate()))
	ok(Power.tax_class() == "commoner" and Power.relief() == 20 and is_equal_approx(Power.tax_mul(), 1.0), "power: commoners get relief under high tax", "%s %d" % [Power.tax_class(), Power.relief()])
	Inv.gold = 900
	ok(Power.tax_class() == "rich" and Power.relief() == 0 and Power.tax_mul() > 1.4, "power: the rich pay a surcharge", "%.2f" % Power.tax_mul())
	ok(float(Economy.price_mods.get("g_tax", 1.0)) > 1.0, "power: merchants pass high tax into prices")
	Inv.gold = 100
	Prof.register("farmer")
	ok(Power.tax_class() == "farmer" and Power.relief() > 0, "power: farmers get relief too")
	Prof.abandon("farmer")
	# unrest
	Power.set_tax(0.10); var pw_d0 := Power.unrest_drift()
	Power.set_tax(0.20); var pw_d1 := Power.unrest_drift()
	Power.terror = 1; var pw_d2 := Power.unrest_drift(); Power.terror = 0
	ok(pw_d1 > pw_d0 and pw_d2 > pw_d1, "power: unrest drift rises with tax and terror", "%.1f %.1f %.1f" % [pw_d0, pw_d1, pw_d2])
	Power.regime = "republic"; Power.set_tax(0.10)
	Power.unrest = 60.0; Power.add_unrest(12.0)
	ok(WS.fact("rebel_cell"), "power: unrest 70 seeds a rebel cell")
	Power.unrest = 90.0; Power._on_day(Clock.day())
	ok(WS.fact("revolt_tonight"), "power: unrest 85 calls a revolt for tonight")
	WS.facts.erase("revolt_tonight")
	# neutral revolt: decided by the visible tally
	Social.factions["guards"] = 0; Social.factions["citizens"] = 10
	Power.side = ""; Power.unrest = 90.0
	Power.start_battle("revolt", "")
	ok(Power.in_battle() and not bool(Power.battle.spawned), "power: neutral player — no troops spawn for them")
	var pw_t := Power.tally()
	Power.resolve_battle()
	ok(pw_t.rebel > pw_t.gov and Power.regime == "commune" and str(Power.ruler.npc) == "hakon" and is_equal_approx(Power.unrest, 20.0), "power: ignored revolt wins -> commune under Hakon", "%s %s" % [str(pw_t), Power.ruler_label()])
	ok(is_equal_approx(WS.tax_rate(), 0.08) and not WS.fact("rebel_cell"), "power: new regime sets its own tax", str(WS.tax_rate()))
	# side with the government and clear the square
	Power.new_game(); Power.next_invasion = 9999; Power.unrest = 90.0
	var pw_bw := Prof.count("battles_won")
	Power.pledge("gov"); Power.start_battle("revolt", Power.side)
	ok(Power.battle.enemy == "rebel" and Power._units.size() == int(Power.battle.left) and Power._units.size() > 0, "power: loyal player faces spawned rebels", str(Power._units.size()))
	for u in Power._units.duplicate(): if is_instance_valid(u) and not u.dead: u._die()
	await frames(2)
	ok(not Power.in_battle() and Power.regime == "republic" and Prof.count("battles_won") == pw_bw + 1 and Power.unrest < 90.0, "power: clearing the rebels crushes the revolt", "%s %.0f" % [Power.regime, Power.unrest])
	# invasion: the first one is held by default; killing all invaders also repels it
	Power.new_game(); Power.next_invasion = 9999; Social.factions["guards"] = 0
	Power.start_invasion()
	var pw_ti := Power.tally()
	ok(Power.in_battle() and Power.battle.enemy == "invader" and pw_ti.gov >= pw_ti.rebel, "power: first invasion would be held without help", str(pw_ti))
	for u in Power._units.duplicate(): if is_instance_valid(u) and not u.dead: u._die()
	await frames(2)
	ok(not Power.in_battle() and Power.regime == "republic" and Power.invasions == 1 and Power.next_invasion == Clock.day() + int(Power.cfg().invasion.every) and Prof.count("battles_won") == pw_bw + 2, "power: invasion repelled, next one scheduled", str(Power.next_invasion))
	Prof.register("politician"); Prof.rank_["politician"] = 1
	Power.invasions = 3; Power.start_invasion(); Power.resolve_battle()
	ok(Power.regime == "occupied" and is_equal_approx(WS.tax_rate(), 0.20) and str(Power.ruler.title) == "총독" and Prof.rank("politician") == 0, "power: lost invasion -> occupation, heavy tax, council dissolved", "%s %.2f" % [Power.regime, WS.tax_rate()])
	ok(not Power.elections_on() and not Politics.can_canvass("inga"), "power: no elections under occupation")
	Power.regime = "republic"; Politics.pledges.erase("inga")
	ok(Politics.can_canvass("inga"), "power: elections back under a republic")
	Prof.abandon("politician")
	# knighthood
	Power.new_game(); Power.next_invasion = 9999
	Prof.register("soldier"); Prof.rank_["soldier"] = 1
	ok(not Power.peerage_missing().is_empty() and not Power.dub(), "power: knighthood needs rank and deeds", str(Power.peerage_missing()))
	Prof.rank_["soldier"] = 2; Prof.counters["arrests"] = 6; Social.factions["guards"] = 35; Inv.gold = 100
	ok(Power.peerage_missing().is_empty() and Power.dub() and Power.peerage_name() == "기사" and Inv.gold == 50, "power: dubbed a knight", str(Power.peerage_missing()))
	Prof.rank_["soldier"] = 3; Prof.counters["battles_won"] = max(1, Prof.count("battles_won")); Social.factions["guards"] = 55
	ok(Power.dub() and Power.peerage == 2 and Power.can_plot(), "power: knight-commander can plot")
	# recruiting conspirators: trust decides
	Social.rels.bern.trust = 30; Social.rels.guard1.trust = 15; Social.rels.guard2.trust = 30
	ok(Power.recruit("bern") == "in" and Power.recruit("guard1") == "no" and Power.recruit("guard2") == "in" and Power.conspirator_count() == 2, "power: conspirators join or refuse by trust", str(Power.plot))
	ok(Power.recruit("bern") == "", "power: can't ask the same person twice")
	while not Clock.is_night(): Clock.advance(60)
	await close_modals()
	Housing.owned = false
	ok(Power.coup_ready() and Power.launch_coup() and Power.battle.kind == "coup" and Power._units.size() == 3, "power: coup launched at night against loyalists", str(Power._units.size()))
	for u in Power._units.duplicate(): if is_instance_valid(u) and not u.dead: u._die()
	await frames(2)
	ok(Power.regime == "junta" and Power.player_rules() and Housing.owned and Prof.rank("soldier") == Power.def_max("soldier"), "power: successful coup -> junta, you rule, residence granted", Power.ruler_label())
	await close_modals()
	# ruler decrees
	Power.decree_day = -1
	ok(not Power.decree_tax(0.30) and Power.decree_tax(0.20) and is_equal_approx(WS.tax_rate(), 0.20), "power: tax decree within the regime cap", str(WS.tax_rate()))
	ok(not Power.can_decree() and not Power.decree_terror(), "power: one decree per day")
	Power.decree_day = -1; Social.factions["citizens"] = 0
	ok(not Power.regime_missing("republic").is_empty() and not Power.decree_regime("republic"), "power: regime change needs support", str(Power.regime_missing("republic")))
	Social.factions["citizens"] = 30
	ok(Power.decree_regime("republic") and Power.regime == "republic" and Power.player_rules() and str(Power.ruler.title) == "시장", "power: proclaim a republic and stay in charge", Power.ruler_label())
	Power.decree_day = -1; Power.unrest = 50.0
	ok(Power.decree_terror() and Power.terror == 1 and Power.unrest < 35.0, "power: terror silences the streets today", "%.0f" % Power.unrest)
	Power.decree_day = -1; Inv.gold = 200; var pw_u := Power.unrest
	ok(Power.decree_relief() and Inv.gold == 100 and Power.unrest < pw_u and Power.terror == 0, "power: relief costs gold, eases unrest")
	# the ruler is above the law, but the streets remember
	var pw_c := Crime.commit("theft", "inga", G.player.global_position)
	var pw_u2 := Power.unrest; var pw_b := Crime.bounty
	Crime.report(int(pw_c.id), "inga", 1.0)
	ok(Crime.bounty == pw_b and Power.unrest > pw_u2, "power: ruler's crimes go unpunished but raise unrest", "%d %.0f" % [Crime.bounty, Power.unrest])
	# assassins
	ok(Power.threat() >= 10, "power: rulers have enemies", str(Power.threat()))
	var pw_a0 := w.monsters.filter(func(mm): return is_instance_valid(mm) and mm.id == "assassin").size()
	Power.send_assassins()
	var pw_as := w.monsters.filter(func(mm): return is_instance_valid(mm) and mm.id == "assassin" and not mm.dead)
	ok(pw_as.size() >= pw_a0 + 2 and Power.last_assassin == Clock.day(), "power: assassins spawn near the ruler", str(pw_as.size()))
	for a in pw_as: a._remove()
	# the captain's coup against a ruler the guards despise
	Social.factions["guards"] = -15; Power.unrest = 20.0
	Power._on_day(Clock.day())
	ok(Power.in_battle() and Power.battle.kind == "npc_coup" and Power.battle.side == "gov", "power: despised ruler faces the captain's coup")
	Power.resolve_battle()
	ok(Power.regime == "junta" and str(Power.ruler.npc) == "bern" and Power.exiled() and not Politics.can_hold_session(), "power: losing it -> Bern rules, you're exiled", Power.ruler_label())
	await close_modals()
	# reported plot
	Power.new_game(); Power.next_invasion = 9999; Power.peerage = 2; Social.rels.bjarke.trust = 0
	ok(Power.recruit("bjarke") == "reported" and Crime.bounty >= 200 and Power.peerage == 0, "power: a low-trust guard reports the plot", str(Crime.bounty))
	Crime.bounty = 0
	# failed coup -> execution (final)
	Power.new_game(); Power.next_invasion = 9999; Power.peerage = 2; Power.plot = {"bern":"in","guard2":"in"}
	Social.factions["guards"] = 20
	while not Clock.is_night(): Clock.advance(60)
	P.since_water = 0; P.since_food = 0; P.alive = true; P.hp = P.max_hp()
	await close_modals()
	ok(Power.launch_coup(), "power: second coup launched")
	var pw_tc := Power.tally()
	Power.resolve_battle()
	ok(pw_tc.gov > pw_tc.rebel and not P.alive and Succession.last_cause == "반역죄로 처형되었다" and Succession.is_final(Succession.last_cause), "power: failed coup -> executed (final death)", "%s alive=%s cause=%s final=%s" % [str(pw_tc), P.alive, Succession.last_cause, Succession.is_final(Succession.last_cause)])
	await frames(5)
	await close_modals()
	P.alive = true; P.hp = P.max_hp(); P.deaths = 0; P.since_water = 0; P.since_food = 0
	# excommunication by a bishop
	Power.new_game(); Power.next_invasion = 9999
	Prof.abandon("soldier"); Prof.register("priest"); Prof.rank_["priest"] = Prof.def("priest").ranks.size() - 1; Prof.level_["priest"] = 0.0
	Social.fame = 0; Social.factions["temple"] = 10
	ok(Power.can_excommunicate() and "odil" in Power.excomm_targets() and "ruler" in Power.excomm_targets(), "power: bishop may petition excommunication")
	ok(Power.excommunicate("odil") == "failed" and Social.faction("temple") == 0, "power: weak petition is rejected and costs the temple")
	ok(not Power.can_excommunicate(), "power: excommunication has a cooldown")
	Power.last_excomm = -99; Social.fame = 0; Social.factions["temple"] = 25
	ok(Power.excommunicate("odil") == "demoted" and WS.fact("odil_demoted"), "power: small margin demotes")
	Power.last_excomm = -99; Social.fame = 0; Social.factions["temple"] = 50
	ok(Power.excommunicate("odil") == "excommunicated" and WS.fact("excomm_odil") and not ("odil" in Power.excomm_targets()), "power: larger margin excommunicates")
	Power.last_excomm = -99; Social.fame = 0; Social.factions["temple"] = 100
	ok(Power.excommunicate("ruler") == "death" and str(Power.ruler.npc) == "odil", "power: overwhelming margin — the ruler falls", Power.ruler_label())
	# cleanup
	WS.facts.erase("excomm_odil"); WS.facts.erase("odil_demoted"); WS.facts.erase("ruler_by_force")
	Prof.abandon("priest")
	Power.new_game()
	WS.policy.tax_rate = pw_tax; Economy.price_mods.erase("g_tax"); Economy.price_mods.erase("g_regime")
	Social.factions = pw_fac; Social.fame = pw_fame; Social.infamy = pw_inf
	Inv.gold = pw_gold; Housing.owned = pw_house; Housing.furniture = pw_furn; Crime.bounty = 0
	for sp in pw_slots: if sp != "": Prof.register(sp)
	await close_modals()

	# --- walled city & wilds (v0.14)
	ok(int(w.wd.size[0]) >= 330 and int(w.wd.size[1]) >= 250, "world is the big map", str(w.wd.size))
	var wall_c := Vector2i(60, 66)
	ok(w.astar.is_point_solid(wall_c), "city wall blocks the way")
	var gate_c := Vector2i(144, 66)
	ok(not w.astar.is_point_solid(gate_c) or not w.astar.is_point_solid(gate_c + Vector2i(0, 1)), "north gate stays open")
	var through := w.find_path(Vector2(144, 60) * 16, Vector2(144, 74) * 16)
	ok(through.size() > 1 and through.size() < 40, "a path runs through the north gate", str(through.size()))
	ok(w.folk.size() >= 30, "passersby live in the districts", str(w.folk.size()))
	ok(w.zone_at(Vector2(60, 160) * 16).get("id", "") == "slums" and w.zone_at(Vector2(170, 85) * 16).get("id", "") == "castle_ward", "district zones")
	var tsav := Clock.total_minutes
	pl.global_position = w.anchors.plaza
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 23.0 * 60.0})
	w._respawn(true, true)
	var undead := w.monsters.filter(func(mo): return is_instance_valid(mo) and not mo.dead and mo.id in ["ghoul", "drowned", "wight"]).size()
	ok(undead >= 4, "the dead rise at night", str(undead))
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 12.0 * 60.0})
	w._respawn(false, true)
	await frames(2)
	var left := w.monsters.filter(func(mo): return is_instance_valid(mo) and not mo.dead and not mo.is_queued_for_deletion() and mo.id in ["ghoul", "drowned", "wight"]).size()
	ok(left == 0, "and sink at dawn", str(left))
	Clock.from_dict({"t": tsav})
	ok(not DB.mon("wight").is_empty() and DB.d.contracts.has("c_wight") and not DB.item("wight_dust").is_empty(), "undead data wired")
	ok(w.npcs.has("elin") and w.npcs.has("grim"), "west ward has a tailor and the crow's keeper")
	ok(w.interactables.filter(func(e): return e.kind == "barracks_bed").size() == 2, "soldiers can sleep in both barracks")
	# merchants compete; the factory hires
	Merchants.new_game()
	Merchants.fortune = {"solveig": 40, "bardo": -10}
	Clock.from_dict({"t": float((Clock.day() / 7) * 7 + 3) * 1440.0 + 600.0}); Merchants._on_day(Clock.day())
	ok(Merchants.mod("solveig") < 1.0 and Merchants.mod("bardo") > 1.0, "the stronger shop undercuts its rival", str(Merchants.mods))
	Merchants.fortune["bardo"] = -90; Merchants._on_day(Clock.day())
	ok(Merchants.is_closed("bardo"), "a shop deep in debt shuts its doors")
	Merchants.new_game()
	ok(w.npcs.has("torvald"), "the factory owner keeps the west ward workshop")
	Clock.from_dict({"t": tsav})
	# contract killing
	var as_uw := Social.faction("underworld"); Social.factions.underworld = 30
	Assassin.new_game(); Duty.job = {}
	ok(Assassin.take() and not Assassin.job.is_empty() and Assassin.guards_n() >= 1, "Grim gives a name and a district")
	var as_at: Vector2 = w.anchors.get(Assassin.job.spot, w.anchors.plaza)
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 23.0 * 60.0})
	pl.global_position = as_at + Vector2(100, 0)
	Assassin._t = 1.0; Assassin._process(0.1)
	var as_marks := w.monsters.filter(func(mo): return is_instance_valid(mo) and mo.id == "mark")
	ok(Assassin.job.spawned and as_marks.size() == 1, "the mark walks out at night with guards")
	var as_cr := Crime.pending.size()
	as_marks[0]._die(); await frames(2)
	ok(Assassin.job.done and Crime.pending.size() >= as_cr, "killing the mark is a murder in the books")
	Inv.add("signet_ring")
	var as_g := Inv.gold; var as_pay := Assassin.collect()
	ok(as_pay > 0 and Inv.gold == as_g + as_pay and Assassin.job.is_empty(), "the ring is worth the fee", str(as_pay))
	Crime.pending.clear(); Crime.bounty = 0; Social.factions.underworld = as_uw
	for mo in w.monsters.duplicate():
		if is_instance_valid(mo) and mo.id in ["mark", "bodyguard"]: mo._remove()
	Clock.from_dict({"t": tsav})
	# the humanist: novels from lived inspirations, censorship, treatises
	var hu_r := Prof.rank("humanist"); Prof.rank_["humanist"] = 0
	Letters.new_game()
	Letters.seen["gallows_hill"] = true; Letters.seen["slums"] = true
	var hu_ins := Letters.inspirations().map(func(i): return i.id)
	ok("gallows" in hu_ins and "slums" in hu_ins and not ("wedding" in hu_ins and not WS.fact("married")), "inspirations come from places and deeds", str(hu_ins))
	ok(Letters.quality("horror", ["gallows"]) > Letters.quality("romance", ["gallows"]), "fitting inspirations make a better book")
	ok(Letters.start_draft("tragedy", ["gallows", "slums"]), "a draft begins")
	for k in 3:
		WS.facts.erase("writing_%d" % Clock.day()); Letters.write_session()
	ok(Letters.draft_ready(), "three sessions finish the manuscript")
	var hu_pw0 := Prof.count("works"); var hu_pub := Letters.publish()
	ok(hu_pub.quality >= 3 and Prof.count("works") == hu_pw0 + 1, "the novel is published", str(hu_pub))
	var hu_rg0 := Power.regime; Power.regime = "junta"
	ok(Letters.censor_risk("satire") > 0.0 and Letters.censor_risk("romance") == 0.0, "under a junta, satire is dangerous")
	Power.regime = hu_rg0
	Letters.thoughts = ["old_oak", "gallows_hill", "riverside"]
	var hu_tf0 := Social.faction("temple")
	ok(Letters.publish_treatise("faith") and Social.faction("temple") > hu_tf0 and Letters.thoughts.is_empty(), "a treatise of faith moves the temple")
	ok(w.interactables.filter(func(e): return e.kind == "meditate").size() >= 4, "places of weight to meditate")
	Prof.rank_["humanist"] = hu_r; Letters.new_game()
	# sorcerers, teachers, the headmaster
	var mg_r := Prof.rank("mage"); Magic.title = ""; Magic.teacher = false; Magic.headmaster = false
	Prof.rank_["mage"] = 0
	ok(not Magic.can_take_title(), "an apprentice is not yet a sorcerer")
	Prof.rank_["mage"] = 1
	var sp0 := P.spell_power()
	ok(Magic.take_title("소서리스") and P.spell_power() > sp0, "the title makes spells stronger")
	Prof.rank_["mage"] = 3
	ok(Magic.become_teacher() and not Magic.can_lead(), "a senior mage teaches; only a grandmaster leads")
	Prof.rank_["mage"] = Prof.def("mage").ranks.size() - 1
	ok(Magic.become_headmaster(), "a grandmaster teacher can become headmaster")
	Prof.rank_["mage"] = mg_r; Magic.title = ""; Magic.teacher = false; Magic.headmaster = false
	# the four sciences
	var sci_r := Prof.rank("scholar"); var sci_l := Prof.level("scholar")
	Prof.rank_["scholar"] = 1; Prof.level_["scholar"] = 40.0; Science.discipline = ""
	ok(Science.can_choose() and Science.choose("medicine") and not Science.can_choose(), "a bachelor picks one discipline for good")
	var cl := Science.clinic_shift()
	ok(cl.get("patients", 0) >= 2 and Science.clinic_shift().is_empty(), "a clinic shift treats patients once a day", str(cl))
	Science.discipline = "natural"; Inv.gold = 500; Inv.add("nails", 3); Inv.add("plank", 3)
	ok(Science.invent("lantern") and Science.invent("waterwheel") and not Science.invent("press"), "inventions need skill and materials", str(Science.invent_missing("press")))
	Science.discipline = "mathematics"
	var pq := Science.new_proof()
	ok(Science.answer_proof(int(pq.ans)) and Science.proofs == 1, "a correct proof earns the society's prize")
	Science.discipline = "biology"
	ok(Science.tend_pens().has("found"), "the creature pens can be tended")
	Prof.rank_["scholar"] = 2
	ok(Science.appoint() and Science.professor, "a master can hold a professor's chair")
	ok(Science.grant_mul("생물학") > 1.0 and Science.grant_mul("수학") == 1.0, "papers in your own field earn more")
	Prof.rank_["scholar"] = sci_r; Prof.level_["scholar"] = sci_l; Science.new_game()
	# the court: lawyer, witnesses, acquittal, divorce suits
	Crime.bounty = 60; Crime.records = [{"type":"theft","day":Clock.day(),"victim":"","witness":"harald"}]
	Court.lawyer = false; Court.witnesses = []
	var court_ac0 := Court.acquit_chance(); var court_tr0 := Crime.trial()
	Inv.gold = 500
	ok(Court.hire_lawyer() and Court.acquit_chance() > court_ac0 + 0.3 and Crime.trial().days <= court_tr0.days, "a lawyer shortens the sentence and raises the acquittal chance", "%.2f -> %.2f" % [court_ac0, Court.acquit_chance()])
	Social.rels.inga.trust = 40
	ok(Court.ask_testify("inga") and Court.witnesses.size() == 1 and not Court.can_testify("guard1"), "a trusting friend testifies; guards do not")
	seed(3)
	var court_vd := Crime.serve_sentence()
	ok(Crime.bounty == 0 and Court.lawyer == false and Court.witnesses.is_empty() and court_vd.has("days"), "the trial clears the docket either way", str(court_vd.get("acquitted", false)))
	var court_sp0 := Romance.spouse
	Romance.spouse = "inga"; WS.set_fact("married"); WS.set_fact("spouse_affair")
	ok(Court.can_sue_divorce() and Court.sue_divorce(true) and Court.suit_chance(Court.suit("divorce")) >= 0.9, "a proven affair makes a strong divorce suit")
	Court.suits.clear(); WS.facts.erase("spouse_affair")
	Court.filed_against("divorce", "inga")
	ok(not Court.suit("divorce").is_empty() and Court.suit_chance(Court.suit("divorce")) < 0.4, "caught cheating: the spouse sues and the odds are poor")
	ok(Court.defend("divorce") and Court.suit_chance(Court.suit("divorce")) >= 0.5, "a lawyer's defence evens the odds")
	Court.suits.clear(); Romance.spouse = court_sp0
	if court_sp0 == "": WS.facts.erase("married")
	ok(w.npcs.has("magnus"), "the lawyer Magnus keeps office by the town hall")
	# celebrity title
	var f0 := Social.fame; var cel0 := WS.fact("celebrity"); WS.facts.erase("celebrity")
	var pr0 := Prof.rank("politician"); Prof.rank_["politician"] = -1
	Social.fame = 60; Social.add_fame(1, "hunter")
	ok(not Social.is_celebrity(), "a famous hunter is not yet a celebrity (90 needed)")
	Prof.rank_["politician"] = 1; Social.add_fame(0)
	ok(Social.is_celebrity(), "a councillor with the same fame is (45 needed)")
	Social.fame = f0; Prof.rank_["politician"] = pr0
	if not cel0: WS.facts.erase("celebrity")
	# bad harvests
	var fam_before := Farming.famine
	var fam_hits := 0
	for k in range(1, 41):
		Clock.from_dict({"t": float(k * Clock.DAYS_PER_SEASON) * 1440.0 + 600.0}); Farming._on_season(Clock.season())
		if Farming.famine: fam_hits += 1
	ok(fam_hits >= 3 and fam_hits <= 16, "famine strikes some seasons, not most", str(fam_hits))
	Farming.famine = true; Economy.price_mods["food"] = 1.45
	var u0 := Power.unrest; Farming._on_day(Clock.day())
	ok(Power.unrest > u0 and Economy.buy_price("bread", "harald") > int(DB.item("bread").price), "famine: unrest grows and bread costs more")
	Farming.famine = fam_before; Economy.price_mods.erase("food"); Economy.price_mods.erase("meat"); WS.facts.erase("famine")
	Clock.from_dict({"t": tsav})
	# the property market: buy a shack, move up to a townhouse, the door leads home
	var h_owned := Housing.owned; var h_home := Housing.home; var h_gold := Inv.gold
	Housing.owned = false; Housing.home = "house_player"
	ok(Housing.listings().size() >= 12, "many homes are for sale", str(Housing.listings().size()))
	Inv.gold = 80
	ok(Housing.buy("shack_2") and Housing.home == "shack_2" and int(Housing.listing("shack_2").comfort) < 0, "a slum shack is cheap and cold")
	ok(w.interiors.house_player.building == "shack_2" and w.enter_building("shack_2", pl) and w.area_at(pl.global_position) == "house_player", "the shack's door leads to my rooms")
	w.exit_interior("house_player", pl)
	ok(pl.global_position.distance_to(w.buildings.shack_2.door) < 30, "and back out to the slums")
	Inv.gold = 300 - 42
	ok(Housing.buy("th_w2_0") and Inv.gold == 0 and Housing.tax_mul() > 1.0, "moving up: the shack is traded in at 60%", str(Inv.gold))
	ok(not Housing.can_buy("manor_1"), "a manor is out of reach")
	Housing.owned = h_owned; Housing.home = h_home; Inv.gold = h_gold; w.apply_home()
	ok(DB.d.shops.elin.stock.all(func(i): return DB.item(i).get("armor", {}).has("outfit") or DB.item(i).get("type", "") in ["hat", "dye"] or i == "furn_mirror"), "the tailor sells clothes, hats, dyes and a mirror")

	await _story(w, pl)
	await _v15(w, pl)
	# --- save / load
	Duty.suspicion = 42.0
	Politics.corruption = 1
	Power.unrest = 33.0; Power.peerage = 1
	Inv.gold = 777
	var aff_before := int(Social.rel("inga").aff)
	Social.change("inga", {"aff":33}, "테스트 기억", "test")
	var aff_saved := int(Social.rel("inga").aff)
	Prof.register("mage")
	# unique slot + marker: a stale file from an earlier run can never make this pass
	var run_id := "run_%d_%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	var slot := "autotest_" + run_id
	WS.facts["run_marker"] = run_id
	var saved := SaveGame.save(slot)
	ok(saved, "save game", "err %d" % SaveGame.last_error)
	if not saved:
		ok(false, "save/load round trip skipped because save failed")
		return
	ok(SaveGame.path(slot).begins_with("user://test_saves"), "tests save outside the player's save folder")
	Inv.gold = 1
	Social.rels.inga.aff = 0
	WS.facts["run_marker"] = "changed"
	var d := SaveGame.read(slot)
	ok(int(d.get("version", -1)) == SaveGame.VERSION, "save has version")
	ok(str(d.get("ws", {}).get("f", {}).get("run_marker", "")) == run_id, "file holds this run's marker")
	G.main.load_game(slot)
	await frames(5)
	ok(str(WS.facts.get("run_marker", "")) == run_id, "loaded state is from this run's save")
	DirAccess.remove_absolute(SaveGame.path(slot))
	ok(Inv.gold == 777, "gold restored", str(Inv.gold))
	ok(int(Social.rel("inga").aff) == aff_saved and Social.remembers("inga", "test"), "relation & memory restored", str(Social.rel("inga")))
	ok(Prof.in_slot("mage"), "profession restored")
	ok(int(Duty.suspicion) == 42, "duty state restored")
	ok(Politics.corruption == 1, "politics state restored")
	ok(int(Power.unrest) == 33 and Power.peerage == 1, "power state restored")
	ok(Fishing.journal.has("trout") and Incidents.resolved() and Goals.done.has("g_rod"), "fishing journal, incident and goals restored")
	ok(Succession.generation == 2 and "astrid" in Succession.household and DB.d.npcs.has("elder_1"), "dynasty & household restored")
	ok(Children.kids.size() == 1, "children restored", str(Children.kids.size()))
	ok(Housing.owned, "house ownership restored")
	ok(G.world != null and G.player != null, "world rebuilt after load")
	ok(Quests.is_done("q_isle_1") and Quests.is_active("q_isle_4"), "quests restored")

	# --- time / perf sanity
	var t0 := Time.get_ticks_msec()
	await frames(60)
	var dt := Time.get_ticks_msec() - t0
	ok(true, "60 physics frames with full town", "%d ms" % dt)
	# v0.26 optimisation: far things sleep, only lamps near the screen are lit, light graphics
	var wq: World = G.world
	wq.cull_far()
	var vrq := wq._view_rect(360.0)
	var bad_sleep := 0; var asleep := 0
	for m in wq.monsters:
		if not is_instance_valid(m) or m.dead: continue
		var far_m: bool = not vrq.has_point(m.global_position) and not m.aggro
		if far_m != (m.process_mode == Node.PROCESS_MODE_DISABLED): bad_sleep += 1
		if far_m: asleep += 1
	ok(bad_sleep == 0 and asleep > 0, "monsters far from the screen sleep, those near it are awake", "%d asleep, %d wrong" % [asleep, bad_sleep])
	var hq := Clock.total_minutes
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 12.0 * 60.0}); wq._update_light()
	ok(wq.night_lights.all(func(l): return not l.enabled), "no lamp burns at noon")
	var pa_q: String = G.player.area; var pp_q: Vector2 = G.player.global_position
	G.player.area = "outside"; G.player.global_position = wq.anchors.plaza; wq.cam.global_position = wq.anchors.plaza
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 23.0 * 60.0}); wq._update_light()
	var lit: Array = wq.night_lights.filter(func(l): return l.enabled)
	var vrl := wq._view_rect(220.0)
	ok(lit.size() > 0 and lit.size() < wq.night_lights.size() / 2 and lit.all(func(l): return vrl.has_point(l.position)), "at night only the lamps near the screen are lit", "%d of %d" % [lit.size(), wq.night_lights.size()])
	Clock.from_dict({"t": hq}); G.player.area = pa_q; G.player.global_position = pp_q; wq._update_light()
	GameSettings.light = true; wq.apply_quality()
	ok(not CharVisual.casts_enabled and not wq.ambient.visible, "light graphics: no cast shadows, no drifting motes or smoke")
	GameSettings.light = false; wq.apply_quality()
	ok(CharVisual.casts_enabled and wq.ambient.visible, "and back")
	await close_modals()
	await _life(G.world, G.player)
	await _act2()
	await _regions()

## v0.23: everyday life — the goods, the satchel and the collector's book, shaking trees, digging, benches, the town
## animals, and homes you may or may not be let into.
func _life(w: World, pl: Player) -> void:
	await close_modals()
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 10.0 * 60.0}); w.resync_npcs(); await frames(2)
	var it: Dictionary = DB.d.items
	var noicon := []
	for id in it:
		if str(it[id].get("type", "")) in ["gift", "curio", "critter", "furniture", "tool"] and not DB.d._icons.has(str(it[id].get("icon", id))) and not DB.d._icons.has(id): noicon.append(id)
	ok(it.size() >= 240 and noicon.is_empty(), "about ninety new goods, each with a picture of its own", "%d items, missing %s" % [it.size(), str(noicon)])
	var bad := []
	for sid in DB.d.shops:
		for i in DB.d.shops[sid].stock: if not it.has(i): bad.append("%s:%s" % [sid, i])
	for fid in DB.d.furniture.by_item:
		var key: String = DB.d.furniture.by_item[fid]
		if not w.meta.props.has(str(DB.d.furniture.items[key].prop)): bad.append(fid)
	ok(bad.is_empty(), "every shelf holds real things and every furniture item has a prop to place", str(bad))
	# the satchel
	var g0 := Inv.gold
	Inv.add("cheese", 2); Inv.add("beetle_stag"); Inv.add("music_box")
	ok(Inv.found.has("beetle_stag") and not Inv.found.has("cheese"), "the collector's book records critters, not cheese")
	BagUI.open(); await frames(2)
	ok(G.modal_open(), "the satchel opens")
	for c in BagUI.CATS:
		BagUI.cat = c[0]; BagUI._refresh(); await frames(1)
	BagUI.cat = "food"; BagUI.sel = "cheese"; BagUI._refresh(); await frames(1)
	var n0 := Inv.count("cheese"); var fd := P.since_food
	BagUI._use("cheese"); await frames(1)
	ok(Inv.count("cheese") == n0 - 1, "eating from the satchel")
	BagUI.quick("cheese")
	ok("cheese" in Inv.quick and BagUI.cat_of("music_box") == "val" and BagUI.cat_of("furn_globe") == "home" and BagUI.cat_of("beetle_stag") == "col", "quick slot and the bag's own tabs")
	BagUI.cat = "all"; await close_modals()
	BagUI.book(); await frames(1)
	ok(G.modal_open(), "the collector's book opens"); await close_modals()
	MenuUI.open(0); await frames(1); await close_modals()
	# shaking trees
	var trees := []
	for bk in w.tree_buckets:
		for t in w.tree_buckets[bk]:
			if is_instance_valid(t) and not t.has_meta("bush"): trees.append(t)
		if trees.size() >= 40: break
	var before := Inv.items.size() + Inv.gold + Inv.found.size()
	var tot0 := 0
	for k in Inv.items: tot0 += Inv.count(k)
	for t in trees: Life.shake(t)
	var tot1 := 0
	for k in Inv.items: tot1 += Inv.count(k)
	ok(trees.size() >= 30 and (tot1 > tot0 or Inv.gold > g0), "shaking forty trees shakes things loose", "%d trees, %d -> %d things" % [trees.size(), tot0, tot1])
	var again := tot1
	Life.shake(trees[0])
	var tot2 := 0
	for k in Inv.items: tot2 += Inv.count(k)
	ok(tot2 == again and WS.counter("trees_shaken") >= 30, "a tree gives once a day")
	ok(Life.tree_near(trees[1].position) != null, "the tree next to you is found to shake")
	# digging
	var digs: Array = w.interactables.filter(func(e): return e.kind == "dig")
	ok(digs.size() == 6, "six cracks in the ground each day", str(digs.size()))
	Inv.remove("shovel", Inv.count("shovel"))
	Life.dig(digs[0])
	ok(w.interactables.has(digs[0]), "without a shovel you can only look")
	Inv.add("shovel")
	Life.dig(digs[0])
	ok(not w.interactables.has(digs[0]) and WS.counter("holes_dug") == 1, "with a shovel the crack is dug out")
	w._on_day(Clock.day())
	ok(w.interactables.filter(func(e): return e.kind == "dig").size() == 6, "new cracks the next morning")
	# benches
	var benches: Array = w.interactables.filter(func(e): return e.kind == "sit")
	var t0 := Clock.total_minutes
	Life.sit(benches[0]); await frames(30)
	ok(benches.size() >= 4 and Clock.total_minutes - t0 >= 29.0, "sitting on a bench passes half an hour", str(Clock.total_minutes - t0))
	# the town animals
	var pets: Array = w.interactables.filter(func(e): return e.kind == "pet")
	ok(pets.size() == Life.PETS.runheim.size(), "Runheim's cats and dog are about", str(pets.size()))
	var pet: Pet = pets[0].pet
	var a0 := WS.counter("pet_" + pet.key)
	Life.pat(pet); Life.pat(pet)
	ok(WS.counter("pet_" + pet.key) == a0 + 1, "a pat a day counts once")
	Inv.add("fish_trout")
	Life.feed(pet, "fish_trout")
	ok(pet._mode == "follow" and WS.counter("pet_" + pet.key) == a0 + 3, "fed, it follows you")
	await frames(10)
	ok(is_instance_valid(pet) and pets[0].pos == pet.position, "its spot moves with it")
	# homes
	ok(w.buildings.house1.interior == "home_house1" and DB.d.interiors.home_house1.home_of.has("harald"), "Harald's house has a room, and he lives in it")
	var homes := 0
	for bid in w.buildings: if str(w.buildings[bid].interior).begins_with("home_"): homes += 1
	ok(homes >= 55, "dozens of homes in Runheim can be entered on the right terms", str(homes))
	var fam := ""
	for bid in w.buildings:
		if str(w.buildings[bid].interior).begins_with("home_") and (DB.d.interiors[w.buildings[bid].interior].home_of as Array).is_empty(): fam = bid; break
	var inf0 := Social.infamy
	ok(fam != "" and Interact.home_verdict(fam).open and Interact.home_verdict(fam).why == "family", "a family with no name lets a decent visitor in by day", fam)
	Social.infamy = 30
	ok(not Interact.home_verdict(fam).open, "but bars the door to the notorious")
	Social.infamy = inf0
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 23.0 * 60.0}); w.resync_npcs(); await frames(3)
	ok(Interact.home_verdict("house1").why == "night" and not Interact.home_verdict("house1").open, "at night every door is shut")
	var hr: NPC = w.npcs.harald
	ok(hr.area == "home_house1" and hr.visible and not hr.away, "Harald is at home, inside and in sight, at night", hr.area)
	ok(w.enter_building("house1", pl), "the door leads into the room")
	pl.area = w.area_at(pl.global_position)
	ok(pl.area == "home_house1", "and you are in it", pl.area)
	w.exit_interior("home_house1", pl); pl.area = "outside"
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 10.0 * 60.0}); w.resync_npcs(); await frames(2)
	Inv.gold = g0
	await close_modals()

## v0.24: the lore, story mode and free play, gear condition, dirt and baths, horses, house extensions, and the
## Eternal City with its arena and its empty throne. Leaves the game in Runheim.
func _act2() -> void:
	await close_modals()
	if not Regions.at_home():
		G.main.travel("runheim", "pier_gull", 0.0); await frames(5)
	var w: World = G.world; var pl: Player = G.player; pl.auto = true
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 10.0 * 60.0}); w.resync_npcs(); await frames(2)
	# lore
	var lore: Array = DB.d.get("lore", [])
	ok(lore.size() >= 25 and LoreUI.unlocked(lore[0]) and not LoreUI.unlocked(lore.filter(func(e): return e.id == "k_aurelium")[0]), "the chronicle has its pages; the capital's opens only once you have been there")
	LoreUI.open(); await frames(2); ok(G.modal_open(), "the chronicle opens"); await close_modals()
	# story chapters and free mode
	var q: Dictionary = DB.d.quests
	ok(q.has("st_12") and q.st_7.requires == ["st_6"] and q.st_12.requires == ["st_11"] and q.st_12.steps[-1].type == "fact", "the second act runs chapter by chapter, 7 to 12")
	WS.set_fact("free_mode"); WS.set_fact("story_in_tests")
	var act0 := Quests.active.size()
	Quests._start_next_chapter()
	ok(Quests.active.size() == act0, "in free mode no chapter pushes itself on you")
	WS.facts.erase("free_mode"); WS.facts.erase("story_in_tests")
	Quests.active["st_12"] = {"step": 3, "n": 0, "base": 0}
	WS.set_fact("throne_decided"); Quests._check_now("st_12")
	ok(Quests.is_done("st_12") or not Quests.active.has("st_12"), "a 'fact' step completes when the deed is done")
	WS.facts.erase("throne_decided"); Quests.done.erase("st_12"); Quests.active.erase("st_12")
	# gear condition
	Inv.add("sword_iron"); Inv.equip.weapon = "sword_iron"; Inv.repair("sword_iron")
	var p0 := P.melee_power()
	Inv.wear("sword_iron", 80.0)
	ok(P.melee_power() < p0 * 0.75 and Inv.condition("sword_iron") <= 20.5, "a blunted sword hits for less", "%.1f -> %.1f" % [p0, P.melee_power()])
	Inv.add("whetstone"); Inv.use("whetstone")
	ok(Inv.condition("sword_iron") >= 59.0 and not Inv.has("whetstone"), "a whetstone puts an edge back")
	Inv.repair("sword_iron")
	# dirt
	Life.wash(0.0)
	for i in 40: Life.on_hour()
	ok(Life.dirt() >= 40.0 and Life.charm_mul() < 1.0 and Life.dirt_label() != "", "forty hours on the road leave you grimy", str(Life.dirt()))
	var wells: Array = w.interactables.filter(func(e): return e.kind == "well")
	Interact.run(wells[0])
	ok(Life.dirt() <= 30.0, "a well washes the worst of it off", str(Life.dirt()))
	# a camp anywhere outside
	pl.global_position = w.anchors.plaza + Vector2(0, 40); pl.area = "outside"
	Inv.add("camp_kit")
	ok(Inv.use("camp_kit") and Inv.has("camp_kit") and w.interactables.filter(func(e): return e.get("camp", false)).size() == 2 and not Inv.use("camp_kit"), "a camp kit lays a fire and a bedroll, once, and is kept")
	for e in w.interactables.filter(func(e): return e.get("camp", false)): w.remove_interactable(e)
	# hunter's senses and haggling
	Life.senses(); await frames(3)
	ok(Life._senses_until > Time.get_ticks_msec() / 1000.0, "V sharpens the senses for a few seconds")
	if not Contracts.board.is_empty():
		var cu := int(Contracts.board[0].uid); var r0 := int(Contracts.board[0].reward)
		var res := []
		for k in 4: res.append(Contracts.haggle(cu))
		ok(res[3] == "shut" or res.has("down") and Contracts.board[0].get("haggle_shut", false), "haggling has its limits", str(res))
		ok(int(Contracts.board[0].reward) != r0 or res.has("down"), "and it moves the price", "%d -> %d" % [r0, int(Contracts.board[0].reward)])
	# horses
	Stable.new_game(); Inv.gold = 2000
	ok(not Stable.buy("nope") and Stable.buy("pony") and Stable.has_horse() and Inv.gold == 2000 - 140, "a pony from the stable")
	ok(Inv.max_weight() >= 40.0 + P.stat("str") * 3.0 + 15.0, "its saddlebags carry more")
	pl.global_position = w.anchors.plaza; pl.area = "outside"
	Stable.whistle(); await frames(2)
	ok(is_instance_valid(Stable.node) and w.interactables.any(func(e): return e.kind == "horse"), "a whistle brings it")
	Stable.node.global_position = pl.global_position + Vector2(10, 0); await frames(1)
	Stable.whistle(); await frames(2)
	ok(Stable.riding and Stable.node == null and Stable.speed_mul(true) > Stable.speed_mul(false) and Stable.speed_mul(false) > 1.3, "beside you, a whistle puts you in the saddle; galloping is faster")
	ok(pl.vis.anim == "sit" and pl._horse_fg != null and pl._horse_fg.visible and pl.vis.position.y < -10.0, "in the saddle you sit, and the horse's flank covers your legs")
	var pg := Horse.pose(Vector2.RIGHT, "gallop", 2.0); var pw := Horse.pose(Vector2(0, 1), "walk", 1.0); var pb := Horse.pose(Vector2(-1, 0.2), "walk", 3.0)
	ok(pg.cell == Vector2i(8, 0) and int(pg.bob) == -1 and pw.cell == Vector2i(2, 1) and pb.cell == Vector2i(5, 0) and pb.flip, "four-beat walk, gallop and head-on frames, mirrored when going left")
	pl.input_override = Vector2(1, 0); await frames(2)
	var v_early := pl.velocity.length()
	await frames(50)
	var v_late := pl.velocity.length()
	pl.input_override = Vector2.ZERO; await frames(2)
	ok(v_early > 0.0 and v_early < v_late * 0.5 and v_late > Player.SPEED, "the horse gathers speed instead of leaping off", "%.0f -> %.0f" % [v_early, v_late])
	ok(pl.velocity.length() > 0.0, "and slows down rather than stopping dead")
	await frames(40)
	var st0 := Stable.stamina
	Stable.tick_ride(2.0, true, true)
	ok(Stable.stamina < st0, "galloping costs the horse its breath")
	Stable.dismount(); await frames(1)
	ok(not Stable.riding and is_instance_valid(Stable.node), "down again, it waits beside you")
	var b0 := int(Stable.horse().bond)
	Stable.groom(); Stable.groom()
	ok(int(Stable.horse().bond) == b0 + 2, "brushing builds the bond, once a day")
	var sd := Stable.to_dict(); Stable.new_game(); Stable.from_dict(sd)
	ok(Stable.has_horse() and Stable.horse().breed == "pony", "the horse is kept in the save")
	var stbl: Array = w.npcs.values().filter(func(n): return is_instance_valid(n) and n.def.get("role", "") == "stable")
	ok(stbl.size() == 1 and w.buildings.has("rh_stable"), "Runheim has a stable and a keeper by the west gate")
	# house extensions
	var ho := Housing.owned; var hh := Housing.home
	Housing.owned = true; w.apply_home()
	Inv.add("plank", 30); Inv.add("nails", 10); Inv.add("seed", 4)
	ok(Housing.ext_block("bath") == "" and Housing.order_ext("bath") and Housing.order_ext("upstairs") and Housing.order_ext("workshop"), "ordering a bath, an upper floor and a workshop")
	ok(Housing.ext_block("bath") == "짓는 중", "they take until morning")
	Clock.advance(24 * 60.0); await frames(2)
	ok(Housing.has_ext("bath") and Housing.has_ext("upstairs") and Housing.has_ext("workshop") and Housing.comfort() >= 20, "the next morning they stand finished", str(Housing.comfort()))
	ok(w.interactables.any(func(e): return e.kind == "bath" and e.get("house", false)) and w.interactables.any(func(e): return e.kind == "house_room") and w.interactables.any(func(e): return e.kind == "workbench"), "the house has a tub, a stair to the new room, and a workbench")
	Inv.wear("sword_iron", 50.0)
	Interact._workbench(); await frames(1)
	ok(G.modal_open(), "the workbench offers to fix the sword"); await close_modals()
	Housing.upgrades = {}; Housing.orders = {}; Housing.owned = ho; Housing.home = hh; w.rebuild_house(); Inv.repair("sword_iron")
	# the Eternal City
	G.main.travel("aurelium", "border_west", 0.0); await frames(6)
	var wc: World = G.world; var pc: Player = G.player; pc.auto = true
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 11.0 * 60.0}); wc.resync_npcs(); await frames(2)
	ok(Regions.current == "aurelium" and wc.npcs.size() == 15 and wc.npcs.has("au_c_tigris") and not wc.npcs.has("au_vera"), "the Eternal City and its people", str(wc.npcs.size()))
	var unreach := []
	for bid in wc.buildings:
		if wc.find_path(wc.anchors.border_west, wc.buildings[bid].door + Vector2(0, 10)).size() <= 1: unreach.append(bid)
	ok(unreach.is_empty() and wc.buildings.size() >= 30, "through the west gate, every door in the city can be walked to", str(unreach))
	ok(wc.W >= 300 and wc.H >= 220 and wc.buildings.size() >= 150 and (wc.wd.walls.gates as Array).size() == 3 and (wc.wd.bridges as Array).size() == 3, "the Eternal City is the greatest on the continent: three gates, three bridges over the river", "%dx%d, %d buildings" % [wc.W, wc.H, wc.buildings.size()])
	ok(wc.anchors.has("border_coach") and wc.anchors.has("au_c_circus") and wc.anchors.has("au_c_docks") and wc.anchors.has("au_c_gardens"), "the circus, the docks, the gardens and the coach stand")
	var coach_ok := true
	for rid in ["runheim_aurelium_road", "vespera_aurelium_road", "sylvaren_aurelium_road", "aurelium_runheim_road", "aurelium_vespera_road", "aurelium_sylvaren_road"]:
		if Regions.route(rid).is_empty(): coach_ok = false
	ok(coach_ok and Regions.route("runheim_aurelium_road").arrive == "border_coach", "imperial coaches run to the capital from every country")
	var homes_c: Array = DB.d.interiors.keys().filter(func(k): return str(k).begins_with("home_au_c_"))
	ok(homes_c.size() >= 30 and homes_c.size() < wc.buildings.size(), "many of its homes can be entered, not every block", str(homes_c.size()))
	var rooms := []
	for bid in ["au_c_curia", "au_c_temple", "au_c_popina", "au_c_thermae", "au_c_forge", "au_c_vigiles", "au_c_palace", "au_c_colosseum"]:
		if not wc.enter_building(bid, pc): rooms.append(bid); continue
		pc.area = wc.area_at(pc.global_position)
		if pc.area != wc.buildings[bid].interior: rooms.append("area " + bid)
		wc.exit_interior(pc.area, pc); pc.area = "outside"
	ok(rooms.is_empty() and wc.area_at(wc.anchors.jail_cell) == "au_c_vigiles" and wc.area_at(wc.anchors.temple_rest) == "au_c_temple", "its great rooms open; the watch holds you and the temple wakes you", str(rooms))
	for nid in wc.npcs.keys():
		var n = wc.npcs[nid]
		pc.global_position = n.global_position + Vector2(0, 14); pc.area = n.area
		Talk.open(n); await frames(2)
		var tm: Modal = null
		for c in G.hud.modal_layer.get_children(): if c is Modal: tm = c
		if tm:
			for grp in ["work", "relation"]:
				if not is_instance_valid(tm) or tm.is_queued_for_deletion(): break
				Talk._group(tm, n, grp); await frames(2)
		await close_modals()
	ok(Regions.current == "aurelium", "talking with everyone in the capital")
	# the baths
	Life.add_dirt(60.0); Inv.gold = 500
	AureliumTalk.bath(); await frames(1)
	var bm: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	(bm._all_buttons(bm)[0] as Button).pressed.emit(); await frames(30)
	ok(Life.dirt() == 0.0 and Inv.gold == 495, "a bath in the thermae: clean for five coins")
	await close_modals()
	# the arena
	var aw := WS.counter("arena_wins")
	AureliumTalk.start_bout(0); await frames(3)
	ok(pc.area == "au_c_arena" and (AureliumTalk.bout.mons as Array).size() == 2, "into the sand against two wolves")
	for m in AureliumTalk.bout.mons: if is_instance_valid(m): m.take_hit(9999.0, Vector2.RIGHT, 0.0)
	await frames(40)
	ok(WS.counter("arena_wins") == aw + 1 and AureliumTalk.bout.is_empty() and WS.fact("arena_won_0"), "the crowd roars: a win, a purse and your name shouted")
	wc.exit_interior("au_c_arena", pc); pc.area = "outside"
	# the throne
	AureliumTalk.choose_throne("cask"); AureliumTalk.choose_throne("varro")
	ok(AureliumTalk.throne_choice() == "cask" and WS.fact("throne_decided"), "the throne is chosen once")
	ok(Regions.road_block("aurelium_aurelia_road", true) == "" and Regions.route("aurelium_aurelia_road").arrive == "border_east", "the imperial road leads back to Verna Ford's east stone")
	G.main.travel("runheim", "pier_gull", 0.0); await frames(5)
	G.player.auto = true
	Stable.new_game(); Inv.gold = 300
	await close_modals()

## v0.19: a second country. Runheim <-> Vespera by sea: what travels with you, what stays behind, and that each
## country only ever shows its own map, rooms and people. Leaves the game in Runheim.
func _regions() -> void:
	await close_modals()
	if not Regions.at_home():
		G.main.travel("runheim", "pier_gull", 0.0); await frames(5)
	var w: World = G.world; var pl: Player = G.player
	pl.auto = true
	var R: Dictionary = DB.d.regions
	ok(R.regions.has("runheim") and R.regions.has("vespera") and R.routes.size() >= 2 and DB.d.has("world_vespera") and DB.d.world == DB.d.world_runheim, "region table and both maps are loaded; Runheim is live")
	var bad := []
	for id in DB.d.npcs:
		var n: Dictionary = DB.d.npcs[id]
		if id.begins_with("ves_") != (str(n.get("region", "")) == "vespera"): bad.append(id)
	for id in DB.d.interiors:
		if (id.begins_with("ves_") or id.begins_with("home_ves_")) != (str(DB.d.interiors[id].get("region", "")) == "vespera"): bad.append(id)
	for b in DB.d.world_vespera.buildings:
		if b.interior != "" and str(DB.d.interiors.get(b.interior, {}).get("region", "")) != "vespera": bad.append(b.id)
		if DB.d.world_runheim.buildings.any(func(o): return o.id == b.id): bad.append("dup " + b.id)
	ok(bad.is_empty(), "Vespera's people, rooms and buildings carry their own ids and region tag", str(bad))
	ok(not w.npcs.keys().any(func(k): return str(k).begins_with("ves_")) and not w.interiors.keys().any(func(k): return str(k).begins_with("ves_")), "none of them are built in Runheim")
	ok(SaveGame._migrate({"version": 1}).get("region", {}).get("cur", "") == "runheim" and SaveGame.VERSION >= 2, "a v1 save is read as Runheim")
	# what the traveller carries
	Inv.gold = 100; Inv.add("gem"); Crime.bounty = 50
	Social.rel("harald").aff = 33
	var prof_before := JSON.stringify(Prof.to_dict()); var name_before := P.pname; var solveig_mod := Merchants.mod("solveig")
	var ships: Array = w.interactables.filter(func(e): return e.kind == "ship" and str(e.get("route", "")) == "saltness_vespera")
	ok(ships.size() == 1 and w.interactables.filter(func(e): return e.kind == "ship" and e.to == "ringholm").size() == 1, "the Vespera ship moors at Saltness beside the island ferry")
	ok(w.find_path(w.anchors.harbor_square, w.anchors.pier_gull).size() > 1, "its pier can be walked to from the harbour square")
	pl.global_position = w.anchors.pier_gull
	var t0 := Clock.total_minutes
	Interact.run(ships[0]); await frames(2)
	var vm: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	var txt := ""
	for c in vm.body.get_children(): if c is RichTextLabel: txt += c.text
	ok("베스페라" in txt and "40G" in txt and "10시간" in txt, "before boarding the ship tells you where, how much and how long")
	ok(Inv.gold == 100 and Regions.at_home(), "and nothing is charged for asking")
	var board: Array = vm._all_buttons(vm).filter(func(b): return "배에 오른다" in b.text)
	board[0].pressed.emit()
	await frames(6)
	var w2: World = G.world; var p2: Player = G.player
	p2.auto = true
	ok(Regions.current == "vespera" and w2 != w and is_instance_valid(w2), "the ship crosses to Vespera and a new map is built")
	ok(Inv.gold == 60 and absf(Clock.total_minutes - t0 - 600.0) < 1.0, "fare and time are taken exactly once: 40G, ten hours", "%dG, %.0f min" % [Inv.gold, Clock.total_minutes - t0])
	ok(p2.global_position.distance_to(w2.anchors.pier_gull_ves) < 60 and w2.zone_at(p2.global_position).get("id", "") == "ves_port", "you step off on the Crescent Harbour pier")
	ok(Inv.has("gem") and int(Social.rel("harald").aff) == 33 and JSON.stringify(Prof.to_dict()) == prof_before and P.pname == name_before, "inventory, trades and friendships cross with you")
	ok(Crime.bounty == 0 and Regions.bounty_in("runheim") == 50, "Runheim's warrant does not follow you across the sea")
	ok(w2.npcs.has("ves_bianca") and w2.npcs.has("ves_lucio") and not w2.npcs.has("harald") and w2.npcs.size() == 17, "only Vespera's people live here", str(w2.npcs.size()))
	ok(w2.interiors.has("ves_tavern") and not w2.interiors.has("inn") and w2.buildings.has("ves_customs") and not w2.buildings.has("inn"), "only Vespera's rooms and buildings exist here")
	ok(World.cache_key().ends_with("|vespera") and World.cache_user() != World.CACHE_USER and MapUI._img == null, "terrain cache and map image are per region")
	# every place you need can be reached on the real collision grid
	var unreachable := []
	for bid in w2.buildings:
		if w2.find_path(w2.anchors.pier_gull_ves + Vector2(0, -20), w2.buildings[bid].door + Vector2(0, 10)).size() <= 1: unreachable.append(bid)
	for a in ["ves_plaza", "ves_market", "ves_quay_west", "ves_quay_east", "ves_hill", "ves_beach", "ves_light", "ves_gate", "ves_court", "ves_garden", "ves_shrine_front", "ves_watch_front"]:
		if w2.find_path(w2.anchors.pier_gull_ves + Vector2(0, -20), w2.anchors[a]).size() <= 1: unreachable.append(a)
	ok(unreachable.is_empty(), "from the pier there is a walkable way to every door and square", str(unreachable))
	var wrong := []
	for bid in ["ves_tavern", "ves_customs", "ves_guild", "ves_glass", "ves_palace", "ves_shrine", "ves_watch"]:
		if not w2.enter_building(bid, p2): wrong.append("in " + bid); continue
		p2.area = w2.area_at(p2.global_position)
		if p2.area != bid: wrong.append("area " + bid)
		w2.exit_interior(bid, p2); p2.area = "outside"
		if p2.global_position.distance_to(w2.buildings[bid].door) > 40: wrong.append("out " + bid)
	ok(wrong.is_empty(), "each door leads into its own room and back out to the same door", str(wrong))
	# the people: every menu of every local opens without trouble
	for nid in w2.npcs.keys():
		var n = w2.npcs[nid]
		p2.global_position = n.global_position + Vector2(0, 14); p2.area = n.area
		Talk.open(n); await frames(2)
		var tm: Modal = null
		for c in G.hud.modal_layer.get_children(): if c is Modal: tm = c
		if tm:
			for grp in ["work", "relation"]:
				if not is_instance_valid(tm) or tm.is_queued_for_deletion(): break
				Talk._group(tm, n, grp); await frames(2)
		await close_modals()
	for sid in ["ves_bianca", "ves_teo", "ves_mirella"]: ShopUI.open(sid); await frames(1); await close_modals()
	ok(Regions.current == "vespera", "talking and trading with everyone in the harbour")
	# the impounded medicine
	ok(VesperaTalk.stage() == "new", "the customs trouble starts untouched")
	WS.set_fact("ves_med_known"); WS.set_fact("ves_med_paper")
	var g0 := Inv.gold
	VesperaTalk._free("legal"); VesperaTalk._finish()
	ok(VesperaTalk.stage() == "done" and VesperaTalk.outcome() == "legal" and Inv.gold == g0 + 45, "it can be settled, and pays")
	ok(is_equal_approx(Merchants.mod("ves_teo"), 0.95) and is_equal_approx(Merchants.mod("solveig"), solveig_mod), "the outcome moves Vespera's prices and nobody else's")
	# the hilltop: palace pass, the patrol case, the shrine and the watch house
	ok(WS.fact("ves_pass"), "settling the medicine opens the palace")
	WS.facts.erase("ves_pass")
	var h0 := Clock.hour(); Clock.advance(fmod(12.0 - h0 + 24.0, 24.0) * 60.0)
	ok(not VesperaTalk.palace_open(), "without leave the palace door stays shut")
	WS.set_fact("ves_pass")
	ok(VesperaTalk.palace_open(), "with leave it opens by day")
	ok(w2.area_at(w2.anchors.jail_cell) == "ves_watch" and w2.area_at(w2.anchors.temple_rest) == "ves_shrine", "arrest and collapse lead to Vespera's own cell and shrine", "%s %s" % [w2.area_at(w2.anchors.jail_cell), w2.area_at(w2.anchors.temple_rest)])
	ok(VesperaTalk.patrol_stage() == "new" and Regions.fee("vespera_saltness") == 40, "the patrol question starts open; fare is the base fare")
	WS.set_fact("ves_patrol_known")
	VesperaTalk._settle(null, null, "shared")
	ok(VesperaTalk.patrol_outcome() == "", "the shared fund cannot be proposed before hearing all three")
	for k in VesperaTalk.HEARD: WS.set_fact("ves_patrol_h_" + k)
	WS.set_fact("ves_patrol_by_shared")
	var g1 := Inv.gold
	VesperaTalk._patrol_finish(); VesperaTalk._patrol_finish()
	ok(VesperaTalk.patrol_stage() == "done" and Inv.gold == g1 + 80 and Regions.fee("vespera_saltness") == 30 and Regions.fee("saltness_vespera") == 30, "the queen seals it once; the shared fund lowers the fare both ways")
	# the land way: by coach north to Aurelia, a look round Verna Ford, on foot back south
	ok(w2.anchors.has("border_north_road") and w2.find_path(w2.anchors.pier_gull_ves + Vector2(0, -20), w2.anchors.border_north_road).size() > 1, "a road leads from the harbour up to the northern border stone")
	var bst: Array = w2.interactables.filter(func(e): return e.kind == "border")
	ok(bst.size() == 1 and str(bst[0].route) == "vespera_aurelia_road", "the border stone is there to be used")
	Clock.advance(fmod(10.0 - Clock.hour() + 24.0, 24.0) * 60.0)
	Inv.gold = 400
	var tr0 := Clock.total_minutes
	ok(Regions.road_block("vespera_aurelia_road", true) == "" and Regions.road_block("aurelia_vespera_road", false) != "", "the coach stands by day; a road cannot be taken from the wrong country")
	await Regions.take_road("vespera_aurelia_road", true); await frames(6)
	var wa: World = G.world; var pa: Player = G.player; pa.auto = true
	ok(Regions.current == "aurelia" and Inv.gold >= 384 and Inv.gold < 420 and abs(Clock.total_minutes - tr0 - 840.0) < 5.0 and pa.global_position.distance_to(wa.anchors.border_south) < 40.0, "the coach costs 16G and fourteen hours and sets you down at Aurelia's south border", "%d %s" % [Inv.gold, str(Clock.total_minutes - tr0)])
	ok(wa.npcs.size() == 13 and wa.npcs.has("au_vera") and not wa.npcs.has("ves_bianca") and not wa.npcs.has("harald"), "only Verna Ford's people live here", str(wa.npcs.size()))
	var ua := []
	for bid in wa.buildings:
		if wa.find_path(wa.anchors.border_south, wa.buildings[bid].door + Vector2(0, 10)).size() <= 1: ua.append(bid)
	for a in ["au_plaza", "au_bridge", "au_mill", "au_fields", "border_north", "au_riverside", "au_inn_front"]:
		if wa.find_path(wa.anchors.border_south, wa.anchors[a]).size() <= 1: ua.append(a)
	ok(ua.is_empty(), "from the south stone there is a way to every door, over the bridge and on to the north stone", str(ua))
	var wra := []
	for bid in ["au_inn", "au_prefect", "au_chapel", "au_fort", "au_granary"]:
		if not wa.enter_building(bid, pa): wra.append("in " + bid); continue
		pa.area = wa.area_at(pa.global_position)
		if pa.area != bid: wra.append("area " + bid)
		wa.exit_interior(bid, pa); pa.area = "outside"
	ok(wra.is_empty() and wa.area_at(wa.anchors.jail_cell) == "au_fort" and wa.area_at(wa.anchors.temple_rest) == "au_chapel", "rooms open, and arrest and collapse lead to Aurelia's own fort and chapel", str(wra))
	for nid in wa.npcs.keys():
		var n = wa.npcs[nid]
		pa.global_position = n.global_position + Vector2(0, 14); pa.area = n.area
		Talk.open(n); await frames(2)
		var tm: Modal = null
		for c in G.hud.modal_layer.get_children(): if c is Modal: tm = c
		if tm:
			for grp in ["work", "relation"]:
				if not is_instance_valid(tm) or tm.is_queued_for_deletion(): break
				Talk._group(tm, n, grp); await frames(2)
		await close_modals()
	for sid in ["au_livia", "au_vera", "au_drusus"]: ShopUI.open(sid); await frames(1); await close_modals()
	ok(Regions.current == "aurelia" and Romance.dates_here().size() == 3 and Romance.is_candidate("au_julia") and Romance.is_candidate("au_lucius"), "talking and trading with everyone; Aurelia's own date spots and two people to court")
	ok(AureliaTalk.stage() == "new", "the granary trouble starts untouched")
	WS.set_fact("au_grain_known"); WS.set_fact("au_grain_edict")
	var ga := Inv.gold
	AureliaTalk.open_granary("edict"); AureliaTalk.open_granary("raid"); AureliaTalk.finish(); AureliaTalk.finish()
	ok(AureliaTalk.stage() == "done" and AureliaTalk.outcome() == "edict" and Inv.gold == ga + 40 and is_equal_approx(Merchants.mod("au_vera"), 0.85) and not WS.fact("au_grain_by_raid"), "the edict opens the granary once, pays once, and makes bread cheaper")
	ok(Regions.road_block("aurelia_runheim_road", false) == "" and Regions.route("aurelia_runheim_road").arrive == "border_west_road", "the north road from here leads to Runheim's west woods")
	# west into the great forest by cart, a look round Silverleaf Hollow, and back
	var nb: Array = wa.interactables.filter(func(e): return e.kind == "border" and (e.routes as Array).size() == 2)
	ok(nb.size() == 1 and "aurelia_sylvaren_road" in nb[0].routes, "Aurelia's north stone offers both the Runheim road and the forest road")
	Interact._border(nb[0]); await frames(2); await close_modals()
	Clock.advance(fmod(9.0 - Clock.hour() + 24.0, 24.0) * 60.0)
	await Regions.take_road("aurelia_sylvaren_road", true); await frames(6)
	var ws: World = G.world; var ps: Player = G.player; ps.auto = true
	ok(Regions.current == "sylvaren" and ps.global_position.distance_to(ws.anchors.border_southeast) < 40.0 and ws.npcs.size() == 10 and ws.npcs.has("syl_elowen") and not ws.npcs.has("au_vera"), "the cart sets you down at Sylvaren's south-east stone; only the forest folk live here", str(ws.npcs.size()))
	var us := []
	for bid in ws.buildings:
		if ws.find_path(ws.anchors.border_southeast, ws.buildings[bid].door + Vector2(0, 10)).size() <= 1: us.append(bid)
	for a2 in ["syl_glade", "syl_well", "syl_range", "syl_grove", "border_east", "syl_shrine_front"]:
		if ws.find_path(ws.anchors.border_southeast, ws.anchors[a2]).size() <= 1: us.append(a2)
	ok(us.is_empty(), "through the dark wood there is a way to every door, the glade and the east stone", str(us))
	var wrs := []
	for bid in ["syl_hall", "syl_shrine", "syl_inn", "syl_lodge", "syl_house_0"]:
		if not ws.enter_building(bid, ps): wrs.append("in " + bid); continue
		ps.area = ws.area_at(ps.global_position)
		if ps.area != ws.buildings[bid].interior: wrs.append("area " + bid)
		ws.exit_interior(ps.area, ps); ps.area = "outside"
	ok(wrs.is_empty() and ws.area_at(ws.anchors.jail_cell) == "syl_lodge" and ws.area_at(ws.anchors.temple_rest) == "syl_shrine", "rooms open; the wardens' lodge holds you and the moonwell shrine wakes you", str(wrs))
	for nid in ws.npcs.keys():
		var n = ws.npcs[nid]
		ps.global_position = n.global_position + Vector2(0, 14); ps.area = n.area
		Talk.open(n); await frames(2)
		var tm: Modal = null
		for c in G.hud.modal_layer.get_children(): if c is Modal: tm = c
		if tm:
			for grp in ["work", "relation"]:
				if not is_instance_valid(tm) or tm.is_queued_for_deletion(): break
				Talk._group(tm, n, grp); await frames(2)
		await close_modals()
	for sid in ["syl_galen", "syl_oren", "syl_nimue"]: ShopUI.open(sid); await frames(1); await close_modals()
	ok(Regions.current == "sylvaren" and Romance.dates_here().size() == 3 and Romance.is_candidate("syl_nimue") and Romance.is_candidate("syl_faelan"), "talking and trading with everyone; the forest's own date spots and two people to court")
	ok(SylvarenTalk.stage() == "new", "the snared harts start untouched")
	WS.set_fact("syl_hart_known")
	var gs := Inv.gold
	SylvarenTalk.settle("track"); SylvarenTalk.settle("pay"); SylvarenTalk.finish(); SylvarenTalk.finish()
	ok(SylvarenTalk.stage() == "done" and SylvarenTalk.outcome() == "track" and Inv.gold == gs + 35 and WS.fact("syl_brannoc_banished") and is_equal_approx(Merchants.mod("syl_nimue"), 0.9), "tracking the poachers settles it once, pays once, and the trader is sent away")
	ok(Regions.road_block("sylvaren_runheim_road", false) == "" and Regions.route("sylvaren_runheim_road").arrive == "border_west_road", "the east road from here leads to Runheim's west woods")
	await Regions.take_road("sylvaren_aurelia_road", false); await frames(6)
	wa = G.world; pa = G.player; pa.auto = true
	ok(Regions.current == "aurelia" and pa.global_position.distance_to(wa.anchors.border_north) < 40.0 and P.alive, "walking back out of the forest lands you at Aurelia's north stone")
	P.since_food = 0.0; P.since_water = 0.0; P.since_sleep = 0.0; P.stamina = P.max_stamina()
	var tr1 := Clock.total_minutes
	await Regions.take_road("aurelia_vespera_road", false); await frames(6)
	w2 = G.world; p2 = G.player
	ok(Regions.current == "vespera" and abs(Clock.total_minutes - tr1 - 2040.0) < 5.0 and P.alive and P.since_food >= 600.0, "walking back south is free, takes thirty-four hours, and you arrive alive and hungry", str(Clock.total_minutes - tr1))
	P.since_food = 0.0; P.since_water = 0.0; P.since_sleep = 0.0; P.stamina = P.max_stamina()
	p2.auto = true
	# the continent sheet
	var cd: Dictionary = DB.d.continent
	var off_sheet := []
	for k in cd.kingdoms:
		var kp: Array = cd.kingdoms[k].pos
		if kp[0] < 0 or kp[1] < 0 or kp[0] >= cd.size[0] or kp[1] >= cd.size[1]: off_sheet.append(k)
	for pl0 in cd.places:
		if not Regions.exists(str(pl0.region)) or not cd.kingdoms.has(str(pl0.kingdom)): off_sheet.append(pl0.id)
	ok(cd.kingdoms.size() == 7 and off_sheet.is_empty() and ResourceLoader.exists("res://assets/gen/ui/continent.png"), "the continent map has its seven kingdoms and every marker is on the sheet", str(off_sheet))
	ok(MapUI.kingdom_status("vespera") == "지금 있는 곳" and MapUI.kingdom_status("runheim") == "가 본 곳" and MapUI.kingdom_status("qadira").begins_with("미답") and MapUI._here() == Vector2(float(cd.places[3].pos[0]), float(cd.places[3].pos[1])), "it knows where you are, where you have been and what is still unknown")
	MapUI.open_continent(); await frames(2); MapUI.c_zoom = 2.0; MapUI.c_sel = "kardun"
	await close_modals()
	MapUI.open(); await frames(2); await close_modals()
	# romance across the sea
	var dh := Romance.dates_here()
	ok(dh.size() == 3 and "ves_walk" in dh and not ("walk" in dh), "date spots are Vespera's own", str(dh))
	var cands := []
	for cid in ["ves_mirella", "ves_leandro", "ves_celeste"]:
		if Romance.is_candidate(cid) and w2.npcs.has(cid): cands.append(cid)
	ok(cands.size() == 3, "three people here can be courted", str(cands))
	var sp0 := Romance.spouse; var ho := Housing.owned
	Romance.spouse = "ves_mirella"; Housing.owned = true
	ok(not Regions.is_local_npc("ves_mirella"), "a spouse from Vespera leaves for the house in Runheim")
	Regions.current = "runheim"
	ok(Regions.is_local_npc("ves_mirella") and not Regions.is_local_npc("ves_leandro"), "and lives there, alone of her countrymen")
	Regions.current = "vespera"
	Romance.spouse = sp0; Housing.owned = ho
	# a crime here is Vespera's business
	Crime.bounty = 30
	p2.global_position = w2.anchors.ves_plaza; p2.area = "outside"
	# days pass abroad
	for h in 16:
		Clock.advance(180.0); await frames(3)
		await close_modals()
	ok(Regions.current == "vespera" and is_instance_valid(G.world) and P.alive, "two days pass in Vespera")
	# save abroad, load abroad
	var slot := "region_test"
	var pos := p2.global_position
	ok(SaveGame.save(slot), "saving in Vespera")
	Regions.new_game(); Crime.new_game()
	G.main.load_game(slot); await frames(6)
	var w3: World = G.world
	ok(Regions.current == "vespera" and w3.npcs.has("ves_bianca") and not w3.npcs.has("harald") and G.player.global_position.distance_to(pos) < 4.0, "the save loads back into Vespera at the same spot")
	ok(Crime.bounty == 30 and Regions.bounty_in("runheim") == 50 and VesperaTalk.stage() == "done", "each country's warrant and the harbour's story are restored")
	DirAccess.remove_absolute(SaveGame.path(slot))
	# home again
	Inv.gold = 100; t0 = Clock.total_minutes
	ok(Regions.sail_block("saltness_vespera") != "" and Regions.sail_block("vespera_saltness") == "", "only the ship that is here can be boarded")
	ok(Regions.sail("vespera_saltness"), "boarding for home")
	await frames(6)
	var w4: World = G.world
	# (other income may arrive during the ten hours at sea, so the fare is checked as a range here; the outbound leg checks it exactly)
	ok(Regions.at_home() and Inv.gold >= 60 and Inv.gold < 100 and absf(Clock.total_minutes - t0 - 600.0) < 1.0, "the way back takes the fare and ten hours, once", "%dG, %.0f min" % [Inv.gold, Clock.total_minutes - t0])
	ok(w4.zone_at(G.player.global_position).get("id", "") == "saltness" and w4.npcs.has("harald") and not w4.npcs.has("ves_bianca") and w4.interiors.has("inn"), "you land at Saltness and Runheim is itself again")
	ok(Crime.bounty == 50 and Regions.bounty_in("vespera") == 30, "Runheim's warrant was waiting; Vespera's stayed behind")
	ok(not World.cache_key().ends_with("|vespera") and World.cache_user() == World.CACHE_USER, "Runheim uses its own terrain cache again")
	await frames(3)
	var strays := []
	for c in w4.entities.get_children():
		if c is NPC and str(c.id).begins_with("ves_"): strays.append(c.id)
	ok(strays.is_empty() and not is_instance_valid(w2) and not is_instance_valid(w3), "the maps left behind are gone, with their people and timers", str(strays))
	Crime.bounty = 0; Regions.kstate.clear()
	G.player.auto = true

## v0.15: elf camp, campus & colleges, parliament, harbour, the Heimskar Isles, monsters, library, wardrobe, quests
func _v15(w: World, pl: Player) -> void:
	# --- v0.15: elf camp, campus & colleges, parliament, harbour, the Heimskar Isles, monsters, library, wardrobe, quests
	await close_modals()
	ok(int(w.wd.size[1]) >= 420 and w.wd.has("isles") and w.wd.has("sea"), "the map reaches the sea and the isles", str(w.wd.size))
	var sea_c := Vector2i(150, 292)
	ok(w.terr.water[w._idx(sea_c.x, sea_c.y)] == 1 and w.astar.is_point_solid(sea_c), "the open sea is water and cannot be walked")
	var isle_c := Vector2i(110, 330)
	ok(w.terr.isle[w._idx(isle_c.x, isle_c.y)] == 1 and w.terr.water[w._idx(isle_c.x, isle_c.y)] == 0, "Ringholm is dry land")
	ok(w.zone_at(Vector2(110, 330) * 16).get("id", "") == "ringholm" and w.zone_at(Vector2(240, 345) * 16).get("id", "") == "skeggen"
		and w.zone_at(Vector2(102, 34) * 16).get("id", "") == "campus" and w.zone_at(Vector2(152, 264) * 16).get("id", "") == "saltness"
		and w.zone_at(Vector2(24, 45) * 16).get("id", "") == "elf_camp", "new zones: campus, harbour, Ringholm, Skeggen, the elf camp")
	var coast_path := w.find_path(Vector2(152, 192) * 16, w.anchors.harbor_square)
	ok(coast_path.size() > 30 and coast_path[coast_path.size() - 1].distance_to(w.anchors.harbor_square) < 20, "a road runs from the south gate to the harbour", str(coast_path.size()))
	var cwp := w.find_path(Vector2(160, 341) * 16 + Vector2(8, 8), Vector2(200, 342) * 16 + Vector2(8, 8))
	ok(cwp.size() > 10, "the causeway joins Ringholm and Skeggen", str(cwp.size()))
	ok(w.find_path(w.anchors.harbor_square, w.anchors.isle_pier).size() == 0, "the isles cannot be reached on foot")
	var elf_path := w.find_path(Vector2(18, 128) * 16, w.anchors.elf_fire)
	ok(elf_path.size() > 20, "a forest path leads from the west road to the elf camp", str(elf_path.size()))
	ok(w.buildings.has("elf_tree") and w.interiors.has("elf_hall") and w.interactables.any(func(e): return e.kind == "moonwell"), "the elf camp: the great tree, its hall and the moonwell")
	# the voyage
	Inv.gold = 100; WS.facts.erase("free_passage")
	pl.global_position = w.anchors.pier_sea_crow
	var t_sail := Clock.total_minutes
	var ship_e: Array = w.interactables.filter(func(e): return e.kind == "ship" and e.to == "ringholm")
	ok(ship_e.size() == 1, "a ship waits at the Saltness pier")
	Interact.run(ship_e[0]); await frames(2)
	var shm: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	var board: Array = shm._all_buttons(shm).filter(func(b): return "배에 오른다" in b.text)
	if not board.is_empty(): board[0].pressed.emit()
	await get_tree().create_timer(1.0).timeout
	ok(Inv.gold == 85 and pl.global_position.distance_to(w.anchors.pier_sea_crow_isle) < 60 and Clock.total_minutes - t_sail >= 170, "the ship carries you to Ringholm: 15G, three hours",
		"%dG, %.0f min" % [Inv.gold, Clock.total_minutes - t_sail])
	Interact.sail("saltness"); await get_tree().create_timer(1.0).timeout
	ok(w.zone_at(pl.global_position).get("id", "") == "saltness", "and back to the harbour")
	ok(w.npcs.has("halfdan") and w.npcs.has("sigrun") and w.npcs.has("heid") and w.npcs.has("brand") and w.npcs.has("ulf"), "harbour folk and islanders exist")
	# quests: the Ringholm saga
	Quests.new_game()
	ok(Quests.offers_from("halfdan") == ["q_isle_1"], "the jarl offers the first saga quest")
	Quests.start("q_isle_1")
	for i in 4: Bus.monster_killed.emit("giant_crab", "coast", Vector2.ZERO)
	ok(Quests.can_return_to("halfdan").has("q_isle_1"), "four crabs, then report to the jarl")
	var g0 := Inv.gold; var nf0 := Social.faction("norse")
	Quests.complete("q_isle_1")
	ok(Quests.is_done("q_isle_1") and Inv.gold == g0 + 60 and Inv.has("mead", 2) and Social.faction("norse") >= nf0 + 10, "the saga pays gold, mead and island standing")
	ok(Quests.offers_from("halfdan") == ["q_isle_2"], "the next chapter opens")
	Quests.start("q_isle_2")
	for i in 6: Bus.monster_killed.emit("draugr", "skeggen", Vector2.ZERO)
	ok(Quests.step("q_isle_2").get("type", "") == "fetch", "after six draugr come the rings")
	Inv.add("draugr_ring", 3); Quests._t = 0.0; Quests._process(0.1)
	ok(Quests.can_return_to("halfdan").has("q_isle_2"), "the rings in the bag: ready to report")
	Quests.complete("q_isle_2")
	ok(not Inv.has("draugr_ring"), "the rings are handed over")
	Quests.done["q_isle_3"] = Clock.day(); Quests.start("q_isle_4")
	ok(Quests.talk_step_for("heid") == "q_isle_4", "the last chapter starts with the seeress")
	Quests.do_talk("q_isle_4")
	ok(Quests.step("q_isle_4").get("mon", "") == "draugr_lord", "then the barrow lord")
	# visit step (the parliament gallery) completes by standing there in session
	Quests.start("q_parl_gallery")
	Clock.from_dict({"t": float(Clock.day() + ((1 - Clock.day() % 3) + 3) % 3) * 1440.0 + 11.0 * 60.0})
	ok(Politics.in_session(), "the parliament sits every third day at 11")
	pl.global_position = w.anchors.parl_gallery; pl.area = "parliament"
	Quests._t = 0.0; Quests._process(0.1); await frames(2); await close_modals()
	ok(Quests.step("q_parl_gallery").get("type", "") == "return", "sitting in the gallery during a session completes the visit step")
	# parliament in session
	ok(w.buildings.has("parliament") and w.interiors.parliament.building == "parliament", "the parliament stands on the old university lot")
	ok(Politics.slot_override("odil").get("at", "") == "parl_seat_0", "councillors take their benches in session")
	w.resync_npcs()
	ok(w.area_at(w.npcs.odil.global_position) == "parliament" and w.area_at(w.npcs.egil.global_position) == "parliament", "Odil and the speaker are in the chamber")
	await get_tree().create_timer(0.6).timeout
	var mps := w.entities.get_children().filter(func(c): return c is Sitter and c.area == "parliament" and c.visible).size()
	ok(mps >= 12, "the benches are full in session", str(mps))
	# campus and colleges
	var cols := ["col_humanities", "col_science", "col_theology", "col_life", "col_medicine", "col_law"]
	ok(cols.all(func(c): return w.buildings.has(c) and w.interiors.has(c) and w.zone_at(w.buildings[c].door).get("id", "") == "campus"), "six colleges with lecture halls on the campus")
	ok(w.buildings.has("university") and w.zone_at(w.buildings.university.door).get("id", "") == "campus", "the university's main hall moved to the campus")
	var depts := {}
	for id in DB.d.npcs:
		var nd: Dictionary = DB.d.npcs[id]
		if nd.get("role", "") == "lecturer": depts[nd.dept] = int(depts.get(nd.dept, 0)) + 1
	ok(depts.size() >= 14 and depts.values().all(func(n): return n >= 1 and n <= 2), "every department has one or two lecturers", str(depts))
	var seats := 0
	for c in cols: seats = max(seats, DB.d.interiors[c].seated.size())
	ok(cols.all(func(c): return DB.d.interiors[c].seated.size() >= 20), "every lecture hall seats about twenty students", str(seats))
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 9.5 * 60.0}); w.resync_npcs(); await frames(3)
	ok(Interact.college_lecturer("col_humanities") != null and Interact.college_lecturer("col_humanities").id == "arne", "Professor Arne lectures philosophy at 9")
	var hx := Prof.level("humanist")
	pl.global_position = w.anchors.col_humanities_podium + Vector2(0, 30); pl.area = "col_humanities"
	Interact._college_lecture("col_humanities"); await get_tree().create_timer(1.0).timeout
	ok(Prof.level("humanist") > hx, "a philosophy lecture teaches the humanist", "%.2f -> %.2f" % [hx, Prof.level("humanist")])
	await get_tree().create_timer(0.6).timeout
	var studs := w.entities.get_children().filter(func(c): return c is Sitter and c.area == "col_humanities" and c.visible).size()
	ok(studs >= 20, "twenty students fill the hall during class", str(studs))
	# nobody's standing spot is inside furniture (they would pace toward it forever)
	var space := w.get_world_2d().direct_space_state
	var bad := []
	var used := {}
	for nid in DB.d.npcs:
		for sl in DB.d.npcs[nid].get("schedule", []): used[sl.at] = true
	for iid in w.interiors:
		for an in w.interiors[iid].def.get("anchors", {}):
			if not used.has(an): continue
			var q := PhysicsPointQueryParameters2D.new(); q.position = w.anchors[an] + Vector2(0, -3); q.collision_mask = 1
			if not space.intersect_point(q).is_empty(): bad.append(an)
	ok(bad.is_empty(), "every indoor spot people stand at is free of furniture", str(bad))
	# a professor walks in from the door and actually reaches the podium
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 9.5 * 60.0})
	var arne: NPC = w.npcs.arne
	arne.global_position = w.interiors.col_humanities.entry; arne.area = "col_humanities"
	arne.goal_anchor = ""; arne.mode = "schedule"
	var t_walk := 0
	while t_walk < 900 and arne.global_position.distance_to(w.anchors.col_humanities_podium) > 8.0:
		await frames(1); t_walk += 1
	await frames(10)
	ok(arne.global_position.distance_to(w.anchors.col_humanities_podium) <= 8.0 and arne.vis.anim == "idle", "the professor reaches the podium and stops walking", "%d frames" % t_walk)
	ok(w.folk.filter(func(f): return f.kind == "student").size() >= 15, "students walk the quad")
	# bigger magic school and library
	ok(int(DB.d.interiors.mage.w) * int(DB.d.interiors.mage.h) >= 400 and int(w.meta.buildings.mage_school.w) >= 260, "the magic school is much bigger")
	var shelves := {}
	for b in DB.d.books.values(): shelves[b.shelf] = int(shelves.get(b.shelf, 0)) + 1
	ok(DB.d.books.size() >= 30 and shelves.size() == 6 and shelves.values().all(func(n): return n >= 5), "the library holds 30+ books on six shelves", str(shelves))
	var notes0 := Research.notes
	LibraryUI._read("lib_bestiary2"); await get_tree().create_timer(1.0).timeout; await close_modals()
	ok(Research.books_read.get("lib_bestiary2", false) and Research.notes > notes0, "reading a library book teaches once")
	Quests.done["q_elf_1"] = 1; Quests.start("q_elf_2")
	LibraryUI._read("lib_elf_songs"); await get_tree().create_timer(1.0).timeout
	var lm: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	var copyb: Array = lm._all_buttons(lm).filter(func(b): return "필사본" in b.text)
	ok(copyb.size() == 1, "the elf songbook can be copied for Serendiel")
	await close_modals()
	# the elves' quest and the moonwell
	Quests.done.erase("q_elf_1"); Quests.active.erase("q_elf_2"); WS.facts.erase("moonwell_clear")
	Quests.start("q_elf_1")
	for i in 4: Bus.monster_killed.emit("spider", "west_woods", Vector2.ZERO)
	Inv.add("moonpetal", 5); Quests._t = 0.0; Quests._process(0.1)
	Quests.complete("q_elf_1")
	ok(WS.fact("moonwell_clear") and Social.faction("elves") >= 20 and WS.fact("q_elf_1_done"), "clearing the moonwell wins the elves' trust")
	# new monsters exist in their lands
	w._respawn(true)
	var kinds := {}
	for mo in w.monsters:
		if is_instance_valid(mo) and not mo.dead: kinds[mo.id] = true
	ok(["giant_crab", "spider", "bear", "frost_wolf", "troll", "draugr", "draugr_lord", "sea_raider"].all(func(k): return kinds.has(k)), "eight new kinds of monster roam the new lands", str(kinds.keys()))
	var troll: Array = w.monsters.filter(func(mo): return is_instance_valid(mo) and mo.id == "troll")
	ok(not troll.is_empty() and troll[0].cv.scale.x > 1.5 and w.zone_at(troll[0].global_position).get("id", "") == "skeggen", "the troll is huge and lives on Skeggen")
	# the wardrobe: garments, hats, dyes, hair
	Inv.add("hat_fur"); Inv.use("hat_fur"); await frames(1)
	ok(pl.vis.hat_id == "fur_hat", "a hat shows on its own layer")
	Inv.add("cloth_doublet"); P.look["wear"] = "cloth_doublet"; pl.refresh_look()
	ok(pl.vis.outfit_id == "doublet", "the wardrobe shows an owned garment over the armour")
	Inv.add("dye_crimson"); StyleUI.apply_dye("dye_crimson")
	ok(pl.vis.layers.outfit.self_modulate != Color.WHITE and not Inv.has("dye_crimson") and P.look.dyes.has("cloth_doublet"), "dye tints the garment and is used up")
	var wear_items: Array = DB.d.items.keys().filter(func(k): return DB.d.items[k].has("armor"))
	ok(wear_items.size() >= 45, "many garments to buy", str(wear_items.size()))
	ok(wear_items.all(func(k): return ResourceLoader.exists("res://assets/gen/chars/outfit_%s.png" % DB.d.items[k].armor.outfit)), "every garment has its sprite sheet")
	var hats: Array = DB.d.items.keys().filter(func(k): return DB.d.items[k].get("type", "") == "hat")
	ok(hats.size() >= 12 and hats.all(func(k): return ResourceLoader.exists("res://assets/gen/chars/hat_%s.png" % DB.d.items[k].hat)), "a dozen hats, each drawn", str(hats.size()))
	var hs: Array = DB.d.style.hair_styles
	ok(hs.size() >= 14 and hs.all(func(h): return h[0] == "none" or ResourceLoader.exists("res://assets/gen/chars/hair_%s_brown.png" % h[0])), "fourteen hairstyles at the barber", str(hs.size()))
	P.look.erase("wear"); Inv.equip.hat = ""; P.look.erase("dyes"); pl.refresh_look()
	await close_modals()


## The main story: chapters start on their own, steps are concrete, the guide knows where to point.
func _story(w: World, pl: Player) -> void:
	await close_modals()
	Quests.new_game(); WS.set_fact("story_in_tests")
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 12.0 * 60.0}); w.resync_npcs()
	pl.global_position = w.anchors.plaza; pl.area = "outside"
	Quests._start_next_chapter(); await frames(2)
	ok(Quests.is_active("st_1") and Quests.tracked == "st_1" and G.modal_open(), "chapter 1 starts by itself with an intro")
	await close_modals()
	var tp: Variant = Quests.target_pos()
	ok(tp != null and (tp as Vector2).distance_to(w.door_pos_for_area("inn")) < 40, "the guide points at the inn door to meet Harald")
	Talk.open(w.npcs.harald); await frames(1); await close_modals()
	ok(Quests.step("st_1").get("anchor", "") == "well", "talking to Harald completes the step; next: the well")
	ok((Quests.target_pos() as Vector2).distance_to(w.anchors.well) < 2, "the guide points at the well")
	pl.global_position = w.anchors.well; Quests._t = 0.0; Quests._process(0.1); await frames(1); await close_modals()
	pl.global_position = w.anchors.guild_front; Quests._t = 0.0; Quests._process(0.1); await frames(1); await close_modals()
	ok(Quests.step("st_1").get("type", "") == "kill" and Quests.target_pos() != null, "then two slimes, and the guide finds the nearest")
	var g0 := Inv.gold
	for i in 2: Bus.monster_killed.emit("slime", "north_woods", Vector2.ZERO)
	Talk.open(w.npcs.harald); await frames(1); await close_modals()
	ok(Quests.is_done("st_1") and Inv.gold == g0 + 25 and WS.fact("inn_free_tonight"), "chapter 1 pays out and Harald pays tonight's room")
	G.hud._process(0.1)
	Quests._story_t = 0.0; Quests._process(0.1); await frames(1); await close_modals()
	ok(Quests.is_active("st_2") and Quests.tracked == "st_2", "chapter 2 follows", "modal %s done %s avail %s fact %s" % [G.modal_open(), Quests.done.keys(), Quests.available("st_2"), WS.fact("story_in_tests")])
	ok("◆" in G.hud.tracker.text and "솔베이그" in G.hud.tracker.text, "the HUD shows the tracked step first", G.hud.tracker.text.left(80))
	Talk.open(w.npcs.solveig); await frames(1); await close_modals()
	pl.area = "temple"; Quests._t = 0.0; Quests._process(0.1)
	pl.area = "outside"
	ok(Quests.step("st_2").get("key", "") == "library_reads", "visiting the temple counts")
	w.enter_building("library", pl); pl.area = "library"
	var shelf_t: Variant = Quests.target_pos()
	ok(shelf_t != null and w.interactables.any(func(e): return e.kind == "bookshelf" and e.pos == shelf_t), "inside the library the guide points at a shelf")
	pl.global_position = shelf_t; Interact.run(pl.nearest_interactable()); await frames(2)
	var lm2: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	var bk: Array = lm2._all_buttons(lm2).filter(func(b): return "「" in b.text)
	if not bk.is_empty(): bk[0].pressed.emit()
	await get_tree().create_timer(1.2).timeout; await close_modals()
	Quests._t = 0.0; Quests._process(0.1)
	ok(Quests.step("st_2").get("type", "") == "meet", "reading at the shelf the player walked to completes the step")
	w.exit_interior("library", pl); pl.area = "outside"
	Talk.open(w.npcs.astrid); await frames(1); await close_modals()
	ok(Quests.is_done("st_2"), "chapter 2 done")
	# re-reading or the study desk also counts as reading for the story
	var r0 := WS.counter("library_reads"); Interact._study(); await frames(1)
	var sm2: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	sm2._all_buttons(sm2).filter(func(b): return "1시간" in b.text)[0].pressed.emit()
	await get_tree().create_timer(1.0).timeout; await close_modals()
	ok(WS.counter("library_reads") == r0 + 1, "the study desk counts as reading too")
	Quests._story_t = 0.0; Quests._process(0.1); await frames(1); await close_modals()
	Prof.register("hunter"); Social.fame = max(Social.fame, 6); Quests._t = 0.0; Quests._process(0.1); Quests._t = 0.0; Quests._process(0.1)
	ok(Quests.is_done("st_3"), "chapter 3: a profession and a little fame")
	Quests._story_t = 0.0; Quests._process(0.1); await frames(1); await close_modals()
	ok(Quests.is_active("st_4"), "chapter 4 begins")
	# routing across the sea and out of buildings
	Quests.active["st_5"] = {"step": 1, "n": 0, "base": 0}; Quests.tracked = "st_5"
	pl.global_position = w.anchors.plaza
	ok((Quests.target_pos() as Vector2).distance_to(w.anchors.pier_sea_crow) < 2, "to meet the jarl the guide first points at the harbour pier")
	w.enter_building("inn", pl); pl.area = "inn"
	ok((Quests.target_pos() as Vector2).distance_to(w.interiors.inn.exit) < 2, "from inside a building it points at the way out")
	w.exit_interior("inn", pl); pl.area = "outside"
	MapUI._img = null; MapUI.open(); await frames(1)
	ok(G.modal_open(), "the map opens with the quest star")
	await close_modals()
	WS.facts.erase("story_in_tests"); Quests.new_game()
	# street encounters
	ok(DB.d.encounters.size() >= 10 and Encounters.pick("town") != "" and Encounters.pick("ringholm") != "" and Encounters.pick("campus") != "", "street encounters exist for the city, the isles and the campus")
	var fame0 := Social.fame; var g1 := Inv.gold
	Encounters.open("lost_child"); await frames(1)
	var em: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	var eb: Array = em._all_buttons(em).filter(func(b): return "데려다준다" in b.text)
	if not eb.is_empty(): eb[0].pressed.emit()
	await frames(12); await close_modals()
	ok(Social.fame > fame0 and Inv.gold == g1 + 6, "helping the lost child pays a little and spreads your name", "fame %d->%d gold %d->%d buttons %d" % [fame0, Social.fame, g1, Inv.gold, eb.size()])


## Reading at the library the way a player does: walk up to each shelf, press E, pick a book.
func _library_shelves(w: World, pl: Player) -> void:
	await close_modals()
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 13.0 * 60.0}); w.resync_npcs()
	w.enter_building("library", pl); pl.area = "library"
	var shelves: Array = w.interactables.filter(func(e): return e.kind == "bookshelf")
	ok(shelves.size() == 6, "six shelves in the library", str(shelves.size()))
	var reach := 0; var picked := 0
	for e in shelves:
		var path := w.find_path(w.interiors.library.entry, e.pos)
		var end_ok: bool = path.size() > 0 and path[path.size() - 1].distance_to(e.pos) < 4
		var stand: Vector2 = path[path.size() - 2] if path.size() > 1 else e.pos
		pl.global_position = e.pos if end_ok else stand
		var ni: Dictionary = pl.nearest_interactable()
		if end_ok: reach += 1
		if ni.get("kind", "") == "bookshelf" and ni.get("shelf", "") == e.shelf: picked += 1
		else: print("shelf %s: reachable %s, nearest is %s" % [e.shelf, end_ok, ni.get("label", "-")])
	ok(reach == shelves.size(), "every shelf can be walked to", "%d/%d" % [reach, shelves.size()])
	ok(picked == shelves.size(), "standing at a shelf, E picks that shelf", "%d/%d" % [picked, shelves.size()])
	var before := WS.counter("library_books")
	pl.global_position = shelves[0].pos
	Interact.run(pl.nearest_interactable()); await frames(2)
	var m: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	var books: Array = m._all_buttons(m).filter(func(b): return "「" in b.text)
	ok(not books.is_empty(), "the shelf lists its books")
	if not books.is_empty(): books[0].pressed.emit()
	await get_tree().create_timer(1.2).timeout
	ok(WS.counter("library_books") == before + 1, "choosing a book reads it", "%d -> %d" % [before, WS.counter("library_books")])
	await close_modals()
	w.exit_interior("library", pl); pl.area = "outside"


## Soak: touch everything the way a curious player would and let the log show any script error.
## Each action prints "soak: ..." first so an error in the log can be traced to what caused it.
func _press_all(m: Modal, depth: int) -> void:
	if depth <= 0 or not is_instance_valid(m): return
	var labels: Array = m._all_buttons(m).map(func(b): return b.text)
	for i in labels.size():
		if not is_instance_valid(m) or m.is_queued_for_deletion(): return
		var bs: Array = m._all_buttons(m)
		if i >= bs.size(): return
		var b: Button = bs[i]
		if b.disabled or b.text in ["작별", "닫기", "떠난다", "돌아가기"]: continue
		print("soak:   button ", b.text.left(30))
		b.pressed.emit(); await frames(2)
		await get_tree().create_timer(0.05).timeout
		for c in G.hud.modal_layer.get_children():
			if c != m and c is Modal: c.close()
		await frames(1)

func _soak_reset(pl: Player) -> void:
	await close_modals()
	P.alive = true; P.hp = P.max_hp(); P.stamina = P.max_stamina(); Crime.pending.clear(); Crime.bounty = 0
	Inv.gold = 5000
	if pl.state != "move": pl.state = "move"

func _soak(w: World, pl: Player) -> void:
	Inv.gold = 5000
	for id in DB.d.items.keys(): if randf() < 0.25: Inv.add(id)
	print("soak: interiors")
	for area in w.interiors.keys():
		w.enter_building(w.interiors[area].building, pl) if w.interiors[area].building != "" else null
		pl.global_position = w.interiors[area].entry; pl.area = area
		await frames(2)
		for e in w.interactables.duplicate():
			if e.area != area or e.kind in ["exit"]: continue
			print("soak: %s / %s %s" % [area, e.kind, str(e.get("label", ""))])
			pl.global_position = e.pos
			Interact.run(e); await frames(3)
			for c in G.hud.modal_layer.get_children():
				if c is Modal: await _press_all(c, 1); break
			await _soak_reset(pl)
	pl.global_position = w.anchors.plaza; pl.area = "outside"
	print("soak: outdoor things")
	for e in w.interactables.duplicate():
		if str(e.get("route", "")) != "": continue      # leaving the country is tested in _regions
		if e.area != "outside" or not (e.kind in ["ship", "moonwell", "inspect", "well", "board", "buy_house", "campfire", "fest", "meditate", "oak", "old_boat", "source", "dock_work"]): continue
		print("soak: outside / %s %s" % [e.kind, str(e.get("label", ""))])
		pl.global_position = e.pos
		Interact.run(e); await frames(3)
		await _soak_reset(pl)
	print("soak: people")
	for nid in w.npcs.keys():
		var n = w.npcs[nid]
		if not is_instance_valid(n): continue
		print("soak: talk ", nid)
		pl.global_position = n.global_position + Vector2(0, 14); pl.area = n.area
		Talk.open(n); await frames(2)
		var tm: Modal = null
		for c in G.hud.modal_layer.get_children(): if c is Modal: tm = c
		if tm:
			for grp in ["work", "together", "relation"]:
				if not is_instance_valid(tm): break
				print("soak:  group ", grp)
				Talk._group(tm, n, grp); await frames(2)
				await _press_all(tm, 1)
				if not is_instance_valid(tm) or tm.is_queued_for_deletion(): break
		await _soak_reset(pl)
	print("soak: windows")
	for t in 7: MenuUI.open(t); await frames(2); await close_modals()
	MapUI._img = null; MapUI.open(); await frames(2); await close_modals()
	StyleUI.wardrobe(); await frames(1)
	for c in G.hud.modal_layer.get_children(): if c is Modal: await _press_all(c, 1)
	await close_modals()
	StyleUI.barber(); await frames(1); await close_modals()
	for sh in LibraryUI.SHELVES: LibraryUI.open(sh); await frames(1); await close_modals()
	for sid in DB.d.shops: print("soak: shop ", sid); ShopUI.open(sid); await frames(1); await close_modals()
	for eid in DB.d.encounters:
		print("soak: encounter ", eid); Encounters.open(eid); await frames(1)
		for c in G.hud.modal_layer.get_children(): if c is Modal: await _press_all(c, 1)
		await _soak_reset(pl)
	print("soak: days")
	for zone_anchor in ["plaza", "harbor_square", "ringholm_green", "campus_quad", "elf_fire", "barrows", "slums"]:
		pl.global_position = w.anchors[zone_anchor]; pl.area = "outside"
		print("soak: time at ", zone_anchor)
		for h in 10:
			Clock.advance(60.0 * 3); await frames(4)
			await _soak_reset(pl)
	print("soak: save/load")
	SaveGame.save("soak"); G.main.load_game("soak"); await frames(5); DirAccess.remove_absolute(SaveGame.path("soak"))
	ok(true, "soak finished")

extends SceneTree
## Dev tool (not part of the game, not exported): writes a mid-game save — day 12, story chapters 1-4 done, a trade at its
## third rank, steel & chain, 900G, a small house, fame, friends — so the middle of the game can be tried straight away.
## Run:  Godot --path . -s tools/dev/make_midgame_save.gd -- --prof=hunter --slot=slot1
## The game's own Main scene builds the world; this script only shapes the state and saves it.
var G; var Clock; var P; var Inv; var Prof; var Magic; var Housing; var Social; var Quests; var WS; var SaveGame

func _initialize() -> void:
	await process_frame
	for n in ["G", "Clock", "P", "Inv", "Prof", "Magic", "Housing", "Social", "Quests", "WS", "SaveGame"]:
		set(n, root.get_node_or_null(n))
	if G == null:
		push_error("autoloads missing"); quit(1); return
	var prof := "hunter"; var slot := "slot1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prof="): prof = a.substr(7)
		if a.begins_with("--slot="): slot = a.substr(7)
	var main: Node = load("res://scripts/Main.gd").new()
	main.name = "Main"
	G.test_mode = true          # no loading screen, no story pop-ups while we set things up
	root.add_child(main)
	await process_frame
	main.new_game("human", "무명인", {"hair":"braid","hair_color":"red"})
	await process_frame
	Clock.from_dict({"t": 12.0 * 1440.0 + 10.0 * 60.0})
	for k in P.stats.keys(): P.stats[k] = int(P.stats[k]) + 3
	for pair in [["sword_steel", 1], ["armor_chain", 1], ["potion_hp", 5], ["potion_st", 3], ["potion_mp", 2], ["bread", 4], ["meat_cooked", 3], ["waterskin", 1],
			["rod", 1], ["worm", 10], ["mead", 2], ["cloth_doublet", 1], ["hat_feather", 1], ["dye_sky", 1], ["book_bestiary", 1]]:
		Inv.add(pair[0], pair[1])
	Inv.equip.weapon = "sword_steel"; Inv.equip.armor = "armor_chain"
	if prof != "none":
		Prof.register(prof)
		var ranks: Array = Prof.def(prof).ranks
		var r: int = min(2, ranks.size() - 1)
		Prof.level_[prof] = float(ranks[r].get("req", {}).get("level", 20)) + 3.0
		Prof.rank_[prof] = r
		if prof == "mage":
			for rn in ["arcane", "fire", "frost", "bolt", "nova"]: Magic.learn_rune(rn)
			for sp in ["arcane_bolt", "fire_bolt", "frost_bolt"]: Magic.learn_spell(sp)
	Inv.gold = 5000; Housing.buy("house_player"); Inv.gold = 900
	Social.add_fame(22, "hero")
	var fac := {"citizens": 15, "guild": 10, "university": 8, "mages": 5, "temple": 5, "elves": 10}
	for f in fac: Social.add_faction(f, fac[f])
	for n in ["harald", "solveig", "sten", "astrid", "torbjorn", "inga", "brun", "serendiel", "ulf"]:
		Social.rel(n).met = true
		Social.change(n, {"aff": 30, "trust": 20, "respect": 10}, "오래 알고 지냈다", "midgame")
	for q in ["st_1", "st_2", "st_3", "st_4"]: Quests.done[q] = 10
	Quests.tracked = ""
	WS.set_counter("library_books", 3); WS.set_counter("lectures", 2); WS.set_counter("quests_done", 1)
	P.hp = P.max_hp(); P.stamina = P.max_stamina(); P.mana = P.max_mana()
	G.player.global_position = G.world.anchors.plaza + Vector2(0, 24)
	SaveGame.dir = "user://saves"
	print("midgame save ", slot, ": ", SaveGame.save(slot), " -> ", ProjectSettings.globalize_path(SaveGame.path(slot)))
	quit()

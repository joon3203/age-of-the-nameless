extends Node
## Windowed screenshot tour for visual QA. Run with: Godot --path . -- --shots --out=/abs/dir
var out := "user://shots"

func is_test_runner() -> bool: return true

func _ready() -> void:
	SaveGame.use_test_dir()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	if "--showcase" in OS.get_cmdline_user_args():
		await _showcase()
		get_tree().quit(); return
	if "--guide" in OS.get_cmdline_user_args():
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red"})
		var w: World = G.world
		G.player.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		G.player.global_position = w.anchors.plaza + Vector2(0, 40); _snapcam(w)
		Quests._start_next_chapter()
		await snap("140_chapter_intro", 0.6)
		await close_modals()
		await snap("141_guide_arrow_offscreen", 0.8)
		Talk.open(w.npcs.harald); await close_modals()
		G.player.global_position = w.anchors.well + Vector2(-90, 50); _snapcam(w)
		await snap("142_guide_marker_onscreen", 0.8)
		Quests.active["st_1"].step = 3; Quests._step_begins("st_1")
		G.player.global_position = w.anchors.guild_front; _snapcam(w)
		await snap("143_guide_to_slimes", 0.8)
		MapUI._img = null; MapUI.zoom = 1.2; MapUI.open(); await snap("144_map_star", 0.6)
		var mm: Modal = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
		var inn_b: Array = mm._all_buttons(mm).filter(func(b): return b.text == "붉은 사슴 여관")
		if not inn_b.is_empty(): inn_b[0].pressed.emit()
		await snap("146_map_find_inn", 0.6); await close_modals()
		G.tracker_mode = 1; await snap("147_tracker_full", 0.5)
		G.tracker_mode = 2; await snap("148_tracker_hidden", 0.5); G.tracker_mode = 0
		MenuUI.open(5); await snap("145_journal", 0.6); await close_modals()
		get_tree().quit(); return
	if "--faces" in OS.get_cmdline_user_args():
		# dialogue portraits: creation screen, then a talk with a spread of people
		G.main.to_title(); await get_tree().process_frame
		(G.main.title as TitleScreen)._create()
		await snap("200_create_face", 0.5)
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f","eye_color":"green"})
		var w: World = G.world
		G.player.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		G.player.global_position = w.anchors.plaza + Vector2(0, 40); _snapcam(w)
		Social.rel("astrid").aff = 60; Social.rel("astrid").trust = 30; Romance.dates.astrid = 2; Romance.stage.astrid = 1
		Social.rel("inga").aff = 30
		var i := 201
		for id in ["astrid", "inga", "sigrid", "kael", "roan", "bern", "mira", "harald", "brun", "sigrun", "taurien", "elowen", "helga", "kid"]:
			if not w.npcs.has(id): continue
			Talk.open(w.npcs[id])
			await snap("%d_talk_%s" % [i, id], 0.5); i += 1
			await close_modals()
		StyleUI.barber(); await snap("220_barber", 0.5); await close_modals()
		get_tree().quit(); return
	if "--rooms" in OS.get_cmdline_user_args():
		# interiors only: walls, floors, furniture
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f"})
		var w: World = G.world; var pl := G.player
		pl.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		await get_tree().create_timer(0.6).timeout
		await close_modals()
		var i := 230
		for id in ["inn", "library", "temple", "shop", "guild", "mage", "townhall", "smithy"]:
			if not w.interiors.has(id): continue
			w.enter_building(id, pl); pl.area = id; w.cam.set_area_rect(w.area_rect(id)); w.cam.reset_smoothing()
			await snap("%d_room_%s" % [i, id], 0.8); i += 1
			w.exit_interior(id, pl); pl.area = "outside"
		Social.rel("astrid").met = true; Social.rel("astrid").aff = 45; Social.rel("harald").met = true; Social.rel("bern").met = true; Social.rel("bern").fear = 12
		for tb in [0, 1, 2, 3, 4, 5, 6]:
			MenuUI.open(tb); await snap("24%d_menu_tab%d" % [tb, tb], 0.5); await close_modals()
		MapUI._img = null; MapUI.zoom = 1.2; MapUI.open(); await snap("250_map", 0.6); await close_modals()
		ShopUI.open("solveig"); await snap("251_shop", 0.6); await close_modals()
		get_tree().quit(); return
	if "--settings" in OS.get_cmdline_user_args():
		# v0.26: the screen settings in the system tab
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f"})
		G.player.auto = true
		await get_tree().create_timer(0.6).timeout
		await close_modals()
		MenuUI.open(6); await snap("770_system_settings", 0.6); await close_modals()
		get_tree().quit(); return
	if "--horse" in OS.get_cmdline_user_args():
		# v0.25: the horse's gaits and the rider in the saddle, from every side
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f"})
		var w: World = G.world; var pl := G.player
		pl.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		await get_tree().create_timer(0.6).timeout
		await close_modals()
		Inv.gold = 3000
		pl.global_position = w.anchors.rh_stable_front + Vector2(0, 40); _snapcam(w)
		Stable.buy("courser"); Stable.whistle(); await snap("750_horse_coming", 0.5); await snap("751_horse_arrived", 2.2)
		await snap("752_horse_idle", 4.0)
		Stable.mount(); await snap("753_mounted", 0.4)
		for d in [["754_walk_right", Vector2(1, 0)], ["755_walk_down", Vector2(0, 1)], ["756_walk_up", Vector2(0, -1)], ["757_walk_left", Vector2(-1, 0)]]:
			pl.input_override = d[1]; await snap(d[0], 0.7)
		pl.gallop_override = true
		pl.input_override = Vector2(1, 0); await snap("758_gallop_a", 1.0); await snap("759_gallop_b", 0.13); await snap("760_gallop_c", 0.13)
		pl.input_override = Vector2(0, 1); await snap("761_gallop_down", 0.6)
		pl.gallop_override = false; pl.input_override = Vector2.ZERO; await snap("762_reined_in", 1.2)
		Stable.dismount(); await snap("763_dismounted", 0.5)
		get_tree().quit(); return
	if "--capital" in OS.get_cmdline_user_args():
		# v0.24: the Eternal City, the arena, the baths; a horse; the house extensions; the chronicle; the story/free choice
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f"})
		var w: World = G.world; var pl := G.player
		pl.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		await get_tree().create_timer(0.6).timeout
		await close_modals()
		Inv.gold = 3000; Regions.visited["aurelium"] = true; Regions.visited["vespera"] = true
		LoreUI.cat = "역사"; LoreUI.open(); await snap("700_chronicle", 0.6); await close_modals()
		pl.global_position = w.anchors.rh_stable_front; _snapcam(w); await snap("701_rh_stable", 0.6)
		Stable.buy("courser"); Stable.whistle(); await snap("702_horse_called", 1.4)
		Stable.node.global_position = pl.global_position + Vector2(10, 0); Stable.mount(); await snap("703_riding", 0.5)
		pl.input_override = Vector2(1, 0); await snap("704_riding_moving", 0.6); pl.input_override = Vector2.ZERO
		Stable.dismount()
		Housing.owned = true; Housing.upgrades = {"bath": 1, "garden": 1, "upstairs": 1, "workshop": 1, "cellar": 1, "stable": 1}; w.apply_home(); w.rebuild_house()
		w.enter_building("house_player", pl); pl.area = "house_player"; w.cam.set_area_rect(w.area_rect("house_player")); w.cam.reset_smoothing()
		await snap("705_house_extended", 0.7)
		Interact._house_ledger(); await snap("706_ledger", 0.5); await close_modals()
		pl.global_position = w.anchors.house_up_in; pl.area = "house_upstairs"; w.cam.set_area_rect(w.area_rect("house_upstairs")); w.cam.reset_smoothing()
		await snap("707_upstairs", 0.6)
		w.exit_interior("house_upstairs", pl); pl.area = "outside"; w.cam.set_area_rect(w.area_rect("outside"))
		G.main.travel("aurelium", "border_west", 0.0)
		await get_tree().create_timer(0.8).timeout
		w = G.world; pl = G.player; pl.auto = true
		Clock.from_dict({"t": 10.5 * 60.0}); w.resync_npcs()
		var i := 710
		for a in ["border_west", "au_c_gate", "au_c_via", "au_forum", "au_c_steps", "au_c_hill", "au_c_baths_front", "au_c_arena_front", "au_c_south", "au_c_north", "au_c_stable_front"]:
			pl.global_position = w.anchors[a]; _snapcam(w)
			await snap("%d_%s" % [i, a], 0.7); i += 1
		for id in ["au_c_curia", "au_c_temple", "au_c_popina", "au_c_thermae", "au_c_palace", "au_c_colosseum"]:
			w.enter_building(id, pl); var ar: String = w.buildings[id].interior; pl.area = ar; w.cam.set_area_rect(w.area_rect(ar)); w.cam.reset_smoothing()
			await snap("%d_room_%s" % [i, id], 0.8); i += 1
			w.exit_interior(ar, pl); pl.area = "outside"
		w.cam.set_area_rect(w.area_rect("outside"))
		for id in ["au_c_varro", "au_c_selene", "au_c_cask", "au_c_tigris", "au_c_ptolema", "au_c_nova"]:
			Talk.open(w.npcs[id]); await snap("%d_talk_%s" % [i, id], 0.5); i += 1; await close_modals()
		AureliumTalk.start_bout(1); await snap("%d_arena_bout" % i, 1.2); i += 1
		MapUI._img = null; MapUI.zoom = 0.8; MapUI.open(); await snap("%d_map" % i, 0.6); await close_modals()
		MapUI.open_continent(); await snap("%d_continent" % (i + 1), 0.6); await close_modals()
		get_tree().quit(); return
	if "--life" in OS.get_cmdline_user_args():
		# v0.23 everyday life: the satchel, the collector's book, shaking trees, digging, the town animals, visiting homes
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f"})
		var w: World = G.world; var pl := G.player
		pl.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		await get_tree().create_timer(0.6).timeout
		await close_modals()
		Inv.gold = 420
		for id in ["cheese", "honey", "apple_pie", "wine_red", "perfume", "music_box", "old_coin", "beetle_stag", "moth_moon", "shovel", "lantern_hand", "furn_globe", "furn_fireplace", "bouquet", "fish_trout", "rune_shard", "sword_iron"]:
			Inv.add(id, 1 if not id in ["cheese", "old_coin"] else 3)
		Inv.equip.weapon = "sword_iron"
		BagUI.sel = "music_box"; BagUI.open(); await snap("600_bag", 0.6)
		BagUI.cat = "col"; BagUI.sel = ""; BagUI._refresh(); await snap("601_bag_curios", 0.5)
		BagUI.cat = "home"; BagUI.sel = ""; BagUI._refresh(); await snap("602_bag_furniture", 0.5)
		BagUI.cat = "all"; await close_modals()
		BagUI.book(); await snap("603_book", 0.5); await close_modals()
		ShopUI.open("bardo"); await snap("604_shop_bardo", 0.5); await close_modals()
		# the town animals, a crack in the ground, a shaken tree, a bench, a home inside
		var pets: Array = w.interactables.filter(func(e): return e.kind == "pet")
		pl.global_position = pets[0].pos + Vector2(14, 6); _snapcam(w); await snap("605_pet", 0.6)
		Life.pat(pets[0].pet); await snap("606_pet_hearts", 0.35)
		var digs: Array = w.interactables.filter(func(e): return e.kind == "dig")
		pl.global_position = digs[0].pos + Vector2(0, 10); _snapcam(w); await snap("607_dig_spot", 0.6)
		Life.dig(digs[0]); await snap("608_dug", 0.5)
		var tr: Sprite2D = null; var tbest := 1e9
		for bk in w.prop_trees:
			for t in w.prop_trees[bk]:
				var dd: float = t.position.distance_to(w.anchors.plaza)
				if dd < tbest: tbest = dd; tr = t
		pl.global_position = tr.position + Vector2(0, 8); _snapcam(w); await snap("609_tree", 0.5)
		Life.shake(tr); await snap("610_tree_shaken", 0.3)
		Life.got("music_box"); await snap("611_banner", 0.4)
		Clock.from_dict({"t": 22.5 * 60.0}); w.resync_npcs()
		w.enter_building("house1", pl); pl.area = "home_house1"; w.cam.set_area_rect(w.area_rect("home_house1")); w.cam.reset_smoothing()
		await snap("612_home_inside", 0.8)
		w.exit_interior("home_house1", pl); pl.area = "outside"; w.cam.set_area_rect(w.area_rect("outside"))
		Clock.from_dict({"t": 11.0 * 60.0}); w.resync_npcs()
		Interact._home_door("house3"); await snap("613_home_door", 0.5); await close_modals()
		get_tree().quit(); return
	if "--sylvaren" in OS.get_cmdline_user_args():
		# into the great forest: Runheim's west stone and its fork, Silverleaf Hollow, its rooms and people, the maps
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f"})
		var w: World = G.world; var pl := G.player
		pl.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 9.0 * 60.0}); w.resync_npcs()
		await get_tree().create_timer(0.6).timeout
		await close_modals()
		Inv.gold = 300
		var bs: Array = w.interactables.filter(func(e): return e.kind == "border")
		Interact._border(bs[0]); await snap("500_border_fork", 0.5); await close_modals()
		await Regions.take_road("runheim_sylvaren_road", true)
		await get_tree().create_timer(0.8).timeout
		w = G.world; pl = G.player; pl.auto = true
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		await snap("501_syl_arrival", 0.8)
		var i := 502
		for a in ["syl_glade", "syl_shrine_front", "syl_hall_front", "syl_inn_front", "syl_range", "syl_grove", "syl_east", "syl_southeast"]:
			pl.global_position = w.anchors[a]; _snapcam(w)
			await snap("%d_%s" % [i, a], 0.7); i += 1
		for id in ["syl_hall", "syl_shrine", "syl_inn", "syl_lodge", "syl_house_0"]:
			w.enter_building(id, pl); var ar: String = w.buildings[id].interior; pl.area = ar; w.cam.set_area_rect(w.area_rect(ar)); w.cam.reset_smoothing()
			await snap("%d_room_%s" % [i, id], 0.8); i += 1
			w.exit_interior(ar, pl); pl.area = "outside"
		w.cam.set_area_rect(w.area_rect("outside"))
		for id in ["syl_elowen", "syl_thalion", "syl_aerin", "syl_lirael", "syl_nimue", "syl_faelan", "syl_brannoc"]:
			Talk.open(w.npcs[id]); await snap("%d_talk_%s" % [i, id], 0.5); i += 1; await close_modals()
		MapUI._img = null; MapUI.zoom = 1.6; MapUI.open(); await snap("%d_map" % i, 0.6); await close_modals()
		MapUI.open_continent(); await snap("%d_continent" % (i + 1), 0.6); await close_modals()
		Clock.from_dict({"t": 22.0 * 60.0}); w.resync_npcs()
		pl.global_position = w.anchors.syl_glade; _snapcam(w)
		await snap("%d_syl_night" % (i + 2), 1.0)
		get_tree().quit(); return
	if "--aurelia" in OS.get_cmdline_user_args():
		# overland: Runheim's west border stone, the road offer, Verna Ford, its rooms and people, the maps
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f"})
		var w: World = G.world; var pl := G.player
		pl.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 9.0 * 60.0}); w.resync_npcs()
		await get_tree().create_timer(0.6).timeout
		await close_modals()
		Inv.gold = 300
		pl.global_position = w.anchors.border_west_road; _snapcam(w)
		await snap("400_runheim_border", 0.8)
		Interact._road("runheim_aurelia_road"); await snap("401_road_offer", 0.5); await close_modals()
		await Regions.take_road("runheim_aurelia_road", true)
		await get_tree().create_timer(0.8).timeout
		w = G.world; pl = G.player; pl.auto = true
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		await snap("402_au_arrival", 0.8)
		var i := 403
		for a in ["au_plaza", "au_inn_front", "au_bridge", "au_mill", "au_fields", "au_backstreet", "au_chapel_front", "au_fort_front", "border_south"]:
			pl.global_position = w.anchors[a]; _snapcam(w)
			await snap("%d_%s" % [i, a], 0.7); i += 1
		for id in ["au_inn", "au_prefect", "au_chapel", "au_fort", "au_granary"]:
			w.enter_building(id, pl); pl.area = id; w.cam.set_area_rect(w.area_rect(id)); w.cam.reset_smoothing()
			await snap("%d_room_%s" % [i, id], 0.8); i += 1
			w.exit_interior(id, pl); pl.area = "outside"
		w.cam.set_area_rect(w.area_rect("outside"))
		for id in ["au_vera", "au_gaius", "au_julia", "au_lucius", "au_cassius", "au_livia"]:
			Talk.open(w.npcs[id]); await snap("%d_talk_%s" % [i, id], 0.5); i += 1; await close_modals()
		MapUI._img = null; MapUI.zoom = 1.6; MapUI.open(); await snap("%d_map" % i, 0.6); await close_modals()
		MapUI.open_continent(); await snap("%d_continent" % (i + 1), 0.6); await close_modals()
		Clock.from_dict({"t": 21.5 * 60.0}); w.resync_npcs()
		pl.global_position = w.anchors.au_plaza; _snapcam(w)
		await snap("%d_au_night" % (i + 2), 1.0)
		get_tree().quit(); return
	if "--vespera" in OS.get_cmdline_user_args():
		# across the sea: the ship at Saltness, the offer, the Crescent Harbour, its rooms and people, the map
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red","sex":"f"})
		var w: World = G.world; var pl := G.player
		pl.auto = true; WS.set_fact("story_in_tests")
		Clock.from_dict({"t": 9.0 * 60.0}); w.resync_npcs()
		await get_tree().create_timer(0.6).timeout
		await close_modals()
		Inv.gold = 300
		pl.global_position = w.anchors.pier_gull + Vector2(0, -12); _snapcam(w)
		await snap("300_saltness_gull", 0.8)
		Interact._voyage("saltness_vespera"); await snap("301_voyage_offer", 0.5); await close_modals()
		Regions.sail("saltness_vespera")
		await get_tree().create_timer(0.8).timeout
		w = G.world; pl = G.player; pl.auto = true
		Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
		await snap("302_ves_arrival", 0.8)
		var i := 303
		for a in ["ves_quay", "ves_plaza", "ves_quay_west", "ves_quay_east", "ves_backstreet", "ves_hill", "ves_light", "ves_beach", "ves_gate", "ves_court", "ves_garden", "ves_shrine_front", "ves_watch_front", "ves_pier", "border_north_road"]:
			pl.global_position = w.anchors[a]; _snapcam(w)
			await snap("%d_%s" % [i, a], 0.7); i += 1
		for id in ["ves_tavern", "ves_customs", "ves_guild", "ves_glass", "ves_palace", "ves_shrine", "ves_watch"]:
			w.enter_building(id, pl); pl.area = id; w.cam.set_area_rect(w.area_rect(id)); w.cam.reset_smoothing()
			await snap("%d_room_%s" % [i, id], 0.8); i += 1
			w.exit_interior(id, pl); pl.area = "outside"
		w.cam.set_area_rect(w.area_rect("outside"))
		for id in ["ves_alma", "ves_lucio", "ves_serafina", "ves_bianca", "ves_mirella", "ves_leandro", "ves_celeste", "ves_isadora", "ves_clara"]:
			Talk.open(w.npcs[id]); await snap("%d_talk_%s" % [i, id], 0.5); i += 1; await close_modals()
		MapUI._img = null; MapUI.zoom = 2.2; MapUI.open(); await snap("%d_map" % i, 0.6); await close_modals()
		Interact._road("vespera_runheim_road"); await snap("%d_road_offer" % (i + 4), 0.5); await close_modals()
		MapUI.open_continent(); await snap("%d_continent" % (i + 2), 0.6); MapUI.c_zoom = 1.5; MapUI.c_center = MapUI._here(); await close_modals()
		MenuUI.open(); await snap("%d_menu" % (i + 3), 0.6); await close_modals()
		Clock.from_dict({"t": 21.5 * 60.0}); w.resync_npcs()
		pl.global_position = w.anchors.ves_quay; _snapcam(w)
		await snap("%d_ves_night" % (i + 1), 1.0)
		get_tree().quit(); return
	if "--look" in OS.get_cmdline_user_args():
		await _look_tour()
		get_tree().quit(); return
	if "--loading" in OS.get_cmdline_user_args():
		G.main.to_title(); await get_tree().process_frame
		var ls := LoadingScreen.new("이름 없는 삶을 준비하는 중"); get_tree().root.add_child(ls)
		await snap("130_loading_screen", 0.4)
		get_tree().quit(); return
	if "--expansion" in OS.get_cmdline_user_args():
		G.main.new_game("human", "검수", {"hair":"braid","hair_color":"red"})
		G.player.auto = true
		await _expansion_tour()
		get_tree().quit(); return
	if "--city" in OS.get_cmdline_user_args():
		# quick visual pass over the city only
		G.main.new_game("human", "검수", {"hair":"short","hair_color":"brown"})
		G.player.auto = true
		await _city_tour()
		get_tree().quit(); return
	await _tour()
	get_tree().quit()

func snap(name_: String, wait := 0.5) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name_])
	print("shot ", name_)

func close_modals() -> void:
	for c in G.hud.modal_layer.get_children():
		if c is Modal: c.close()
	await get_tree().process_frame

func _tour() -> void:
	G.main.to_title()
	await snap("00_title", 0.8)
	(G.main.title as TitleScreen)._create()
	await snap("01_create", 0.5)
	G.main.new_game("elf", "아리엔", {"hair":"long","hair_color":"silver"})
	var w: World = G.world; var pl: Player = G.player
	pl.auto = true
	Clock.from_dict({"t": 11.0 * 60.0}); Clock.weather = "clear"; w.resync_npcs()
	pl.global_position = w.anchors.plaza + Vector2(0, 10); w.cam.reset_smoothing()
	await snap("02_plaza_day", 1.5)
	OpeningUI.open()
	await snap("40_opening_choice", 0.6)
	Goals.choose_path("life")
	await close_modals()
	pl.global_position = w.anchors.riverside + Vector2(20, 0); w.cam.reset_smoothing(); w.resync_npcs()
	w.npcs.sten.global_position = w.anchors.riverside + Vector2(-30, 10)
	await snap("41_riverside_goals", 1.2)
	var ms := Modal.new("", Vector2(300, 0)); G.hud.open_modal(ms)
	Talk._main(ms, w.npcs.sten)
	await snap("42_sten_talk", 0.6)
	await close_modals()
	Inv.add("rod"); Inv.add("worm", 3)
	FishingUI.open(); await get_tree().process_frame
	var fu: FishingUI = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	await snap("43_fishing_setup", 0.5)
	fu._cast(); await get_tree().process_frame
	fu.fish = "trout"; fu._start_reel(); await get_tree().process_frame; await get_tree().process_frame; fu.zone = 0.55; fu.hook = 0.5; fu.progress = 0.6
	await snap("44_fishing_reel", 0.3)
	await close_modals()
	Fishing.land("trout"); Fishing.land("minnow"); Inv.add("turnip"); Inv.add("herb")
	Cooking.open("모닥불")
	await snap("45_cooking", 0.5)
	await close_modals()
	Incidents.start()
	pl.global_position = w.anchors.riverside + Vector2(10, 0); w.cam.reset_smoothing()
	await snap("46_river_sludge", 1.0)
	pl.global_position = w.anchors.river_source + Vector2(0, 40); w.cam.reset_smoothing()
	await snap("47_river_source", 1.2)
	pl.global_position = w.anchors.plaza; w.cam.reset_smoothing()
	MenuUI.open(5)
	await snap("48_journal", 0.6)
	await close_modals()
	# stage C: cases & grouped dialog
	Cases.new_game(); for k in ["debt", "dispute", "pendant", "thief", "boat"]: Cases._open(k)
	Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
	pl.global_position = w.anchors.plaza; w.cam.reset_smoothing()
	var mg := Modal.new("", Vector2(300, 0)); G.hud.open_modal(mg)
	Talk._main(mg, w.npcs.farmer)
	await snap("50_grouped_dialog", 0.6)
	CaseTalk.menu(mg, w.npcs.farmer)
	await snap("51_case_debt", 0.6)
	await close_modals()
	var mbt := Modal.new("", Vector2(300, 0)); G.hud.open_modal(mbt)
	CaseTalk.menu(mbt, w.npcs.sten)
	await snap("52_case_boat", 0.6)
	await close_modals()
	pl.global_position = w.anchors.old_boat + Vector2(0, 30); w.cam.reset_smoothing()
	await snap("53_old_boat", 1.0)
	CaseTalk.thief_scene()
	await snap("54_night_thief", 0.6)
	await close_modals()
	Cases.new_game(); w.resync_npcs()
	# stage D: dock, festivals, stone game
	Clock.from_dict({"t": 11.0 * 60.0}); w.resync_npcs()
	pl.global_position = w.anchors.dock_square + Vector2(0, 20); w.cam.reset_smoothing()
	await snap("60_dock_day", 1.2)
	Clock.from_dict({"t": 20.0 * 60.0}); Incidents.new_game(); WS.facts.erase("river_trouble"); w.refresh_river()
	Festivals._begin("river_festival"); w.resync_npcs()
	pl.global_position = w.anchors.riverside + Vector2(-30, 0); w.cam.reset_smoothing()
	await snap("61_river_festival", 1.4)
	Festivals._end()
	Clock.from_dict({"t": 11.0 * 60.0}); Festivals._begin("harvest_fair"); w.resync_npcs()
	pl.global_position = w.anchors.plaza + Vector2(0, 30); w.cam.reset_smoothing()
	await snap("62_harvest_fair", 1.4)
	Festivals._end()
	RavenGameUI.open_with("einar"); await get_tree().process_frame
	var sgu: RavenGameUI = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	sgu._start(0); await get_tree().process_frame; await get_tree().process_frame
	sgu._ai_t = -1.0; sgu.g.pos = [[6, 13], [9, RavenGame.HOME]]; sgu.g.turn = 0; sgu.g.roll = 4; sgu.log_lbl.text = "상대: 잡았다! 말 하나를 출발점으로 돌려보냈다."; sgu._refresh()
	await snap("63_raven_road", 0.6)
	await close_modals()
	# stage E: combo path + family moment
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	Prof.register("hunter"); Prof.register("scholar")
	Incidents.new_game(); Incidents.river.state = "none"; Incidents.start(); Clock.from_dict({"t": 5.5 * 60.0}); w.refresh_river()
	pl.global_position = w.anchors.river_source + Vector2(0, 30); w.cam.reset_smoothing()
	Interact._source()
	await snap("70_combo_ecology", 0.8)
	await close_modals()
	for m2 in w.monsters.duplicate(): if is_instance_valid(m2) and m2.id == "slime_mut": m2._remove()
	Incidents.new_game(); WS.facts.erase("river_trouble"); w.refresh_river()
	Clock.from_dict({"t": 17.0 * 60.0})
	var ck := Children._add_kid(Clock.day() - 12, "human"); ck["news"] = "future"
	w.resync_npcs()
	var mk2 := Modal.new("", Vector2(300, 0)); G.hud.open_modal(mk2)
	Talk._child_moment(mk2, w.npcs[ck.id], "future")
	await snap("71_child_future", 0.6)
	await close_modals()
	for m in w.monsters.duplicate(): if is_instance_valid(m) and m.id == "slime_mut": m._remove()
	Incidents.new_game(); WS.facts.erase("river_trouble"); w.refresh_river(); Economy.price_mods.erase("food")
	pl.global_position = w.buildings.university.door + Vector2(0, 40); w.cam.reset_smoothing()
	await snap("03_university", 1.0)
	pl.global_position = w.buildings.mage.door + Vector2(0, 40); w.cam.reset_smoothing()
	await snap("04_mage_school", 1.0)
	pl.global_position = w.buildings.temple.door + Vector2(0, 40); w.cam.reset_smoothing()
	await snap("05_temple", 1.0)
	Clock.from_dict({"t": 21.5 * 60.0}); w.resync_npcs()
	pl.global_position = w.anchors.plaza + Vector2(-60, -20); w.cam.reset_smoothing()
	await snap("06_plaza_night", 1.2)
	Clock.from_dict({"t": 18.8 * 60.0})
	pl.global_position = Vector2(146 * 16, 86 * 16); w.cam.reset_smoothing()
	await snap("07_bridge_dusk", 1.0)
	Clock.from_dict({"t": 10.0 * 60.0}); w.resync_npcs()
	w.enter_building("inn", pl); w.cam.set_area_rect(w.area_rect("inn")); pl.area = "inn"; w.cam.reset_smoothing()
	await snap("08_inn", 1.0)
	w.exit_interior("inn", pl); pl.area = "outside"
	w.enter_building("library", pl); pl.area = "library"; w.cam.set_area_rect(w.area_rect("library")); w.cam.reset_smoothing()
	await snap("09_library", 1.0)
	w.exit_interior("library", pl); pl.area = "outside"
	w.cam.set_area_rect(w.area_rect("outside"))
	# forest fight
	pl.global_position = Vector2(108 * 16, 30 * 16); w.cam.reset_smoothing()
	for i in 3: w.spawn_monster("wolf", pl.global_position + Vector2(40 + i * 12, -10 + i * 14), "north_woods")
	w.spawn_monster("slime", pl.global_position + Vector2(-40, 20), "north_woods")
	await get_tree().create_timer(0.6).timeout
	pl.facing = Vector2.RIGHT; pl.try_attack()
	await snap("10_forest_combat", 0.15)
	pl.global_position = Vector2(176 * 16, 44 * 16); w.cam.reset_smoothing()
	w.spawn_monster("wolf_mut", pl.global_position + Vector2(60, 0), "dark_forest")
	await snap("11_dark_forest", 1.0)
	Prof.rank_["farmer"] = 2; Inv.add("seed", 4); Inv.add("seed_wheat", 4)
	for i in 4: Farming.plant(i, "seed"); Farming.plant(i + 4, "seed_wheat")
	for i in 8: Farming.plots[str(i)].grown = i % 4 * 2
	Farming.plots["1"].ready = true; Farming.plots["6"].ready = true; w.refresh_farm()
	Clock.weather = "rain"
	pl.global_position = Vector2(44 * 16, 130 * 16); w.cam.reset_smoothing()
	await snap("12_farm_rain", 1.2)
	Clock.weather = "clear"
	for sea in [2, 3]:
		Clock.from_dict({"t": (sea * 14 * 1440.0) + 11 * 60.0}); w.apply_season()
		if sea == 3: Clock.weather = "snow"
		Bus.season_changed.emit(sea)
		pl.global_position = w.anchors.plaza + Vector2(-60, 40); w.cam.reset_smoothing()
		await snap("17_season_%d" % sea, 1.0)
	Clock.weather = "clear"; Clock.from_dict({"t": 11 * 60.0}); w.apply_season()
	pl.global_position = w.anchors.plaza; w.cam.reset_smoothing()
	MenuUI.open(2)
	await snap("13_menu_prof", 0.6)
	await close_modals()
	Research.notes = 5; Prof.register("scholar")
	ResearchUI.open(); await get_tree().process_frame
	await snap("14_research", 0.6)
	await close_modals()
	Talk.open(w.npcs.odil if is_instance_valid(w.npcs.odil) else w.npcs.harald)
	await snap("15_dialog", 0.6)
	await close_modals()
	MapUI.open()
	await snap("16_map", 0.6)
	await close_modals()
	# soldier & thieves' guild
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	Prof.register("soldier"); Inv.add("armor_guard"); Inv.equip.armor = "armor_guard"; pl.refresh_look()
	Clock.from_dict({"t": 22.5 * 60.0}); w.resync_npcs()
	Duty.start_watch()
	pl.global_position = Duty.point_pos(Duty.job.spot) + Vector2(50, 10); w.cam.reset_smoothing()
	await snap("18_night_watch", 1.4)
	MapUI.open()
	await snap("21_map_duty", 0.6)
	await close_modals()
	Talk.open(w.npcs.bern)
	await snap("19_captain_talk", 0.6)
	await close_modals()
	Social.factions["underworld"] = 10; Prof.register("thief")
	Talk.open(w.npcs.mira)
	await snap("20_mira_talk", 0.6)
	await close_modals()
	# politician
	for sp in Prof.slots: if sp != "": Prof.abandon(sp)
	Duty.job = {}
	Prof.register("politician"); Politics.pledges = {"inga":true, "brun":true}; Politics.platform = "tax"
	Clock.from_dict({"t": 11.0 * 60.0}); w.resync_npcs()
	w.enter_building("townhall", pl); pl.area = "townhall"; w.cam.set_area_rect(w.area_rect("townhall")); w.cam.reset_smoothing()
	pl.global_position = w.anchors.hall_desk + Vector2(0, 30)
	await snap("22_townhall", 1.0)
	var mo := Modal.new("t", Vector2(300, 0)); G.hud.open_modal(mo)
	Talk._politics_status(mo, w.npcs.odil)
	await snap("23_election_status", 0.6)
	await close_modals()
	Prof.rank_["politician"] = 1
	var mb := Modal.new("오딜 의원", Vector2(300, 0)); G.hud.open_modal(mb)
	Talk._bill_detail(mb, w.npcs.odil, "equal_rights")
	await snap("24_bill_vote", 0.6)
	await close_modals()
	# romance
	w.exit_interior("townhall", pl); pl.area = "outside"; w.cam.set_area_rect(w.area_rect("outside"))
	Social.rels.astrid.aff = 60; Social.rels.astrid.trust = 30; Romance.dates.astrid = 2; Romance.stage.astrid = 1
	Romance.known.astrid = {"books": 1}
	var md := Modal.new("", Vector2(300, 0)); G.hud.open_modal(md)
	Talk._main(md, w.npcs.astrid)
	await snap("25_romance_talk", 0.6)
	Talk._date_topic(md, w.npcs.astrid, "walk")
	await snap("26_date_topics", 0.6)
	await close_modals()
	Housing.buy() if not Housing.owned else null
	Inv.gold += 300; Housing.owned = true; w.rebuild_house()
	Romance.stage.astrid = 3; Romance.wedding()
	Clock.from_dict({"t": 22.0 * 60.0}); w.resync_npcs()
	w.enter_building("house_player", pl); pl.area = "house_player"; w.cam.set_area_rect(w.area_rect("house_player")); w.cam.reset_smoothing()
	await snap("27_home_spouse", 1.2)
	# children
	var k1 := Children._add_kid(Clock.day() - 7, "elf")
	var k2 := Children._add_kid(Clock.day() - 1, "human")
	k1.edu = {"letters": 9, "sword": 4}; k1.bond = 62
	for k in [k1, k2]: w.npcs[k.id].vis.scale = Vector2.ONE * Children.scale_for(k.id)
	w.resync_npcs()
	pl.global_position = w.anchors.house_inside + Vector2(30, 0); w.cam.reset_smoothing()
	await snap("28_family_home", 1.2)
	var mk := Modal.new("", Vector2(300, 0)); G.hud.open_modal(mk)
	Talk._main(mk, w.npcs[k1.id])
	await snap("29_child_talk", 0.6)
	await close_modals()
	# succession
	k1.born = Clock.day() - 20; k1.career = "letters"; Children._inject(k1)
	Succession.last_cause = "굶주림으로 쓰러졌다"
	G.hud._final_death("굶주림으로 쓰러졌다")
	await snap("30_heir_choice", 0.6)
	await close_modals()
	Succession.succeed(k1.id, "retire")
	Clock.from_dict({"t": 21.0 * 60.0}); w.resync_npcs()
	pl.global_position = w.anchors.house_inside + Vector2(0, 14); w.cam.reset_smoothing()
	await snap("31_new_generation", 1.2)
	MenuUI.open(1)
	await snap("32_char_age", 0.6)
	await close_modals()

	# the walled city and its wilds (v0.14)
	await _city_tour()

func _goto(w: World, a: Variant, hour: float, weather := "clear") -> void:
	Clock.from_dict({"t": hour * 60.0}); Clock.weather = weather; w.resync_npcs()
	if G.player.area != "outside": w.exit_interior(G.player.area, G.player); await get_tree().create_timer(0.6).timeout
	G.player.global_position = (w.anchors.get(a, Vector2.ZERO) if a is String else a) as Vector2
	_snapcam(w)
	await get_tree().process_frame
	w._cull_trees()

func _city_tour() -> void:
	var w: World = G.world
	await _goto(w, "castle_gate", 10.0); G.player.global_position += Vector2(0, 40); w.cam.reset_smoothing()
	await snap("80_castle_ward", 1.2)
	await _goto(w, "noble_row", 17.5)
	await snap("81_noble_row_dusk", 1.2)
	await _goto(w, "west_market", 12.0)
	await snap("82_west_gate_market", 1.2)
	await _goto(w, "slums", 21.5, "rain")
	await snap("83_slums_rain_night", 1.4)
	await _goto(w, "gate_북문", 8.0); G.player.global_position += Vector2(0, 50); w.cam.reset_smoothing()
	await snap("84_north_gate", 1.0)
	await _goto(w, "gate_남문", 19.0); G.player.global_position += Vector2(0, 40); w.cam.reset_smoothing()
	await snap("85_south_gate_dusk", 1.0)
	await _goto(w, "gallows_hill", 23.0, "fog")
	await snap("86_gallows_hill_fog", 1.4)
	await _goto(w, "graveyard", 15.0)
	await snap("87_barrow_moor", 1.0)
	await _goto(w, "old_quarry", 13.0)
	await snap("88_old_quarry", 1.0)
	await _goto(w, Vector2(110, 30) * 16, 14.0)
	await snap("90_north_woods", 1.0)
	await _goto(w, Vector2(262, 150) * 16, 16.0)
	await snap("91_dark_forest_deep", 1.0)
	Clock.from_dict({"t": 3 * 14 * 1440.0 + 12 * 60.0}); w.apply_season(); Bus.season_changed.emit(3)
	await _goto(w, "west_market", 12.0, "snow")
	await snap("95_winter_market", 1.4)
	Clock.from_dict({"t": 11 * 60.0}); w.apply_season(); Bus.season_changed.emit(0)
	await _goto(w, "graveyard", 23.5)
	for k in [["ghoul", Vector2(-50, -10)], ["ghoul", Vector2(-30, 26)], ["drowned", Vector2(56, 0)], ["wight", Vector2(20, -46)]]:
		w.spawn_monster(k[0], G.player.global_position + k[1], "barrow_moor")
	await snap("94_undead_night", 0.5)
	for mo in w.monsters.duplicate():
		if is_instance_valid(mo) and mo.id in ["ghoul", "drowned", "wight"]: mo._remove()
	G.player.global_position = w.anchors.plaza
	P.hp = P.max_hp(); P.alive = true
	await _goto(w, "plaza", 12.0)
	var tm := Modal.new("", Vector2(300, 0)); tm.set_portrait(w.npcs.bern.def.look); G.hud.open_modal(tm); Talk._main(tm, w.npcs.bern)
	await snap("93_portrait_dialog", 0.6)
	await close_modals()
	MapUI._img = null; MapUI.open()
	await snap("92_world_map", 0.6)
	await close_modals()
	# character lineup, zoomed: outfits x races on the plaza
	await _goto(w, "plaza", 11.0)
	var looks := [["human","hunter","long","silver"],["human","guard","short","brown"],["human2","rags","spiky","black"],["elf","robe_mage","long","blond"],
		["dwarf","smith","beard","red"],["human","noble","short","black"],["human","dress_red","bun","brown"],["human","outlaw","hood","black"],["human","robe_priest","long","white"],["human","chain","bald_beard","gray"]]
	var holder := Node2D.new(); w.entities.add_child(holder)
	var base: Vector2 = w.anchors.plaza + Vector2(-110, 30)
	for i in looks.size():
		var cv := CharVisual.new(); holder.add_child(cv)
		cv.setup({"body":looks[i][0],"outfit":looks[i][1],"hair":looks[i][2],"hair_color":looks[i][3]})
		cv.position = base + Vector2(i * 24, (i % 2) * 6)
		cv.dir = [0, 2, 0, 2, 0, 3, 0, 2, 0, 3][i]
		cv.play("walk" if i % 2 else "idle")
	G.player.global_position = base + Vector2(110, -6); w.cam.reset_smoothing()
	w.cam.zoom = Vector2(2, 2)
	await snap("89_character_lineup", 0.8)
	w.cam.zoom = Vector2.ONE
	holder.queue_free()


# ---------------------------------------------------------------- beauty shots (HUD hidden, staged)
func _snapcam(w: World) -> void:
	w.cam.global_position = G.player.global_position + Vector2(0, -8); w.cam.reset_smoothing()
	w._cull_trees()

func _clean(w: World) -> void:
	for mo in w.monsters.duplicate():
		if is_instance_valid(mo): mo._remove()
	if Power.in_battle(): Power.battle = {}
	P.hp = P.max_hp(); P.alive = true; P.stamina = P.max_stamina()

func _strike(pl: Player, dir: Vector2, frame := 1) -> void:
	pl.facing = dir; pl.vis.set_dir_vec(dir); pl.vis.play("attack", true); pl.vis.t = frame / 14.0; pl.vis.set_process(false); pl.vis._apply()
	pl.vis.swing(dir.angle() - 1.2, dir.angle() + 0.6, 0.25)
	FX.slash(pl.global_position + Vector2(0, -12) + dir * 12, dir.angle(), true)

func _showcase() -> void:
	G.main.new_game("human", "무명", {"hair":"long","hair_color":"silver"})
	var w: World = G.world; var pl: Player = G.player
	pl.auto = true
	Inv.add("armor_hunter"); Inv.equip.armor = "armor_hunter"; Inv.add("sword_iron"); Inv.equip.weapon = "sword_iron"; pl.refresh_look()
	await get_tree().process_frame
	G.hud.visible = false
	pl.iframes = 9999.0
	var tb: Node = G.hud.get_parent()
	# 1. the walled city at dusk from outside the north gate
	await _goto(w, "gate_북문", 18.6); pl.global_position += Vector2(-40, -70); _snapcam(w); pl.vis.dir = 0; pl.vis._apply()
	await snap("s01_city_gate_dusk", 1.6)
	# 2. graveyard at night: the hunter against the moor's dead
	_clean(w)
	await _goto(w, "graveyard", 21.2)
	var gp := pl.global_position
	for bp in [Vector2(-70, -30), Vector2(70, 20)]:
		w._sprite(G.tex("env/brazier"), gp + bp); w._light(gp + bp + Vector2(0, -18), Color(1, 0.55, 0.25), 1.3, 1.3, true)
	for k in [["ghoul", Vector2(30, -4)], ["ghoul", Vector2(-34, 20)], ["wight", Vector2(10, -48)], ["drowned", Vector2(-52, -26)]]:
		var mo: Node = w.spawn_monster(k[0], gp + k[1], "barrow_moor"); mo.set_physics_process(false)
		mo.cv.set_dir_vec(gp - mo.global_position); mo.cv.play("walk")
	await get_tree().create_timer(0.3).timeout
	FX.blood(gp + Vector2(26, 2), true); FX.blood(gp + Vector2(-20, 14))
	_strike(pl, Vector2(1, 0))
	await snap("s02_graveyard_dead", 0.12)
	pl.vis.set_process(true)
	# 9. deep in the dark forest, wolves closing in
	_clean(w)
	await _goto(w, Vector2(262, 150) * 16, 17.0)
	var fp := pl.global_position
	for k in [Vector2(46, -10), Vector2(30, 34), Vector2(-50, 16)]:
		var mo: Node = w.spawn_monster("wolf", fp + k, "dark_forest"); mo.set_physics_process(false)
	_strike(pl, Vector2(1, 0))
	await snap("s09_dark_forest_wolves", 0.12)
	pl.vis.set_process(true)
	# 3. the revolt: torches in the square
	_clean(w)
	await _goto(w, "plaza", 20.3)
	Power.side = "gov"; Power.start_battle("revolt", "gov")
	await get_tree().create_timer(0.2).timeout
	var rk := 0
	for mo in w.monsters:
		if is_instance_valid(mo) and mo.id == "rebel":
			mo.set_physics_process(false); mo.set_process(false)
			mo.global_position = pl.global_position + Vector2(-60 - (rk % 2) * 22, -26 + rk * 18); rk += 1
			mo.cv.tint(0.0); mo.cv.play("walk"); mo.cv.set_dir_vec(Vector2(1, 0))
	for i in 4: w.ambient.add_smoke(pl.global_position + Vector2(-60 + i * 40, -30))
	for i in 6: w._light(pl.global_position + Vector2(randf_range(-90, 90), randf_range(-50, 40)), Color(1, 0.5, 0.2), 0.8, 1.2, true)
	_strike(pl, Vector2(-1, 0), 2)
	await snap("s03_revolt_square", 0.15)
	pl.vis.set_process(true)
	# 4. the invasion at the south road, morning mist
	_clean(w)
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 6.5 * 60.0}); Clock.weather = "fog"
	Power.start_invasion()
	await get_tree().create_timer(0.2).timeout
	var inv0: Vector2 = w.anchors["gate_남문"] + Vector2(0, 150)
	pl.global_position = inv0 + Vector2(0, -80); _snapcam(w)
	var ik := 0
	for mo in w.monsters:
		if is_instance_valid(mo) and mo.id == "invader":
			mo.global_position = inv0 + Vector2(-70 + (ik % 4) * 46, 10 + (ik / 4) * 26 + (ik % 2) * 6); ik += 1
			mo.set_physics_process(false); mo.cv.play("walk"); mo.cv.set_dir_vec(Vector2(0, -1))
	for i in 3:
		var p := Passerby.new(); p.setup(w, Rect2(inv0.x / 16 - 3, inv0.y / 16 - 6, 6, 2), "guard", 77 + i); w.entities.add_child(p)
		p.global_position = inv0 + Vector2(-40 + i * 40, -50); p.set_process(false); p.vis.dir = 0; p.vis.play("idle")
	await snap("s04_invasion_fog", 1.2)
	# 5. the slums in a thunderstorm
	_clean(w)
	await _goto(w, "slums", 22.3, "rain")
	await get_tree().create_timer(0.8).timeout
	G.hud._lightning()
	await snap("s05_slums_storm", 0.05)
	# 6. gallows hill, fog, wisps
	_clean(w)
	await _goto(w, "gallows_hill", 1.0, "fog"); pl.global_position += Vector2(-30, 40); _snapcam(w)
	await snap("s06_gallows_fog", 1.4)
	# 7. the castle ward, morning drill
	_clean(w)
	await _goto(w, "parade", 9.0); pl.global_position += Vector2(-60, 10); _snapcam(w)
	await snap("s07_castle_ward", 1.4)
	# 8. a winter market at the west gate
	Clock.from_dict({"t": 3 * 14 * 1440.0 + 12 * 60.0}); w.apply_season(); Bus.season_changed.emit(3)
	await _goto(w, "west_market", 12.0, "snow")
	await snap("s08_winter_market", 1.4)
	Clock.from_dict({"t": 11 * 60.0}); w.apply_season(); Bus.season_changed.emit(0)
	# 10. close-up: the people of Runheim (2x)
	_clean(w)
	await _goto(w, "noble_row", 16.5)
	var looks := [["human","hunter","long","silver"],["human","guard","short","brown"],["elf","robe_mage","long","blond"],["dwarf","smith","beard","red"],["human","noble","short","black"],["human","dress_red","bun","brown"],["human","outlaw","hood","black"],["human","robe_priest","long","white"]]
	for f in w.folk: f.visible = false; f.set_process(false)
	var holder := Node2D.new(); w.entities.add_child(holder)
	var base: Vector2 = pl.global_position + Vector2(-84, 16)
	for i in looks.size():
		var cv := CharVisual.new(); holder.add_child(cv)
		cv.setup({"body":looks[i][0],"outfit":looks[i][1],"hair":looks[i][2],"hair_color":looks[i][3]})
		cv.position = base + Vector2(i * 24, (i % 2) * 5); cv.dir = 0; cv.play("idle")
	pl.global_position = base + Vector2(84, -60); pl.visible = false; _snapcam(w)
	w.cam.zoom = Vector2(2.2, 2.2)
	await snap("s10_people_closeup", 0.8)


## Inside a building: walk the player in and frame the room.
func _inside(w: World, area: String, hour: float, anchor := "", day := -1) -> void:
	var d := Clock.day() if day < 0 else day
	Clock.from_dict({"t": float(d) * 1440.0 + hour * 60.0}); Clock.weather = "clear"
	if G.player.area != "outside": w.exit_interior(G.player.area, G.player); await get_tree().create_timer(0.3).timeout
	w.resync_npcs()
	G.player.global_position = w.anchors[anchor] if anchor != "" else w.interiors[area].entry
	G.player.area = area
	w.cam.set_area_rect(w.area_rect(area)); w.cam.global_position = G.player.global_position; w.cam.reset_smoothing()
	await get_tree().create_timer(0.7).timeout

func _expansion_tour() -> void:
	var w: World = G.world
	await _goto(w, "elf_fire", 13.0); G.player.global_position += Vector2(0, 30); _snapcam(w)
	await snap("100_elf_camp_day", 1.2)
	await _goto(w, "elf_well", 22.0); G.player.global_position += Vector2(-30, 20); _snapcam(w)
	await snap("101_elf_camp_night", 1.2)
	await _inside(w, "elf_hall", 14.0, "elf_hall_floor")
	await snap("102_elf_hall", 0.6)
	await _goto(w, "campus_quad", 12.5)
	await snap("103_campus_quad", 1.4)
	await _goto(w, Vector2(102, 50) * 16, 12.5)
	await snap("104_campus_colleges", 1.2)
	await _inside(w, "col_humanities", 9.5, "col_humanities_podium")
	G.player.global_position += Vector2(0, 90); w.cam.global_position = G.player.global_position; w.cam.reset_smoothing()
	await snap("105_lecture_hall", 1.0)
	var sd := Clock.day() + ((1 - Clock.day() % 3) + 3) % 3
	await _inside(w, "parliament", 11.0, "parl_floor", sd)
	await snap("106_parliament_session", 1.0)
	await _goto(w, Vector2(169, 126) * 16, 15.0)
	await snap("107_parliament_outside", 1.0)
	await _inside(w, "library", 15.0, "library_seat")
	await snap("108_library", 0.8)
	LibraryUI.open("tales"); await snap("109_library_shelf", 0.5); await close_modals()
	LibraryUI._read("lib_troll_bridge"); await get_tree().create_timer(1.0).timeout; await snap("110_book_page", 0.4); await close_modals()
	await _inside(w, "mage", 10.0, "mage_circle")
	await snap("111_magic_school_hall", 0.8)
	await _goto(w, Vector2(118, 128) * 16, 16.0)
	await snap("112_magic_school_outside", 1.0)
	await _goto(w, Vector2(152, 252) * 16, 10.0)
	await snap("113_coast_road", 1.0)
	await _goto(w, "harbor_square", 11.0); G.player.global_position += Vector2(60, 60); _snapcam(w)
	await snap("114_saltness_harbour", 1.4)
	await _goto(w, "harbor_pier", 19.0)
	await snap("115_ship_dusk", 1.2)
	await _goto(w, "isle_pier", 12.0); G.player.global_position += Vector2(0, 120); _snapcam(w)
	await snap("116_ringholm", 1.4)
	await _goto(w, "ringholm_green", 17.5)
	await snap("117_ringholm_green", 1.2)
	await _inside(w, "mead_hall", 20.0, "mead_floor")
	await snap("118_mead_hall", 0.8)
	var jm := Modal.new("", Vector2(300, 0)); jm.set_portrait(w.npcs.halfdan.def.look); G.hud.open_modal(jm); Talk._main(jm, w.npcs.halfdan)
	await snap("119_jarl_quest", 0.6); await close_modals()
	await _goto(w, "barrows", 23.0, "fog")
	for k in [["draugr", Vector2(-40, -10)], ["draugr", Vector2(40, 20)], ["draugr", Vector2(0, -50)]]: w.spawn_monster(k[0], G.player.global_position + k[1], "skeggen")
	await snap("120_skeggen_barrows_night", 1.0)
	await _goto(w, "troll_cave", 14.0); G.player.global_position += Vector2(-20, 60); _snapcam(w)
	w.spawn_monster("troll", G.player.global_position + Vector2(30, -50), "skeggen")
	await snap("121_troll_cave", 1.0)
	await _goto(w, "ravenrock", 16.0); G.player.global_position += Vector2(0, 40); _snapcam(w)
	await snap("122_ravenrock", 1.0)
	await _goto(w, Vector2(60, 268) * 16, 12.0)
	for k in [["giant_crab", Vector2(-40, 0)], ["giant_crab", Vector2(40, 10)]]: w.spawn_monster(k[0], G.player.global_position + k[1], "coast")
	await snap("123_crab_beach", 1.0)
	await _goto(w, Vector2(186, 30) * 16, 13.0)
	for k in [["spider", Vector2(-40, 0)], ["spider", Vector2(30, 20)], ["bear", Vector2(60, -40)]]: w.spawn_monster(k[0], G.player.global_position + k[1], "north_woods")
	await snap("124_spiders_bear", 1.0)
	# the wardrobe and the barber
	for id in ["cloth_doublet", "cloth_elf_ranger", "hat_feather", "hat_fur", "dye_crimson", "dye_sky"]: Inv.add(id)
	Inv.equip.hat = "hat_feather"; P.look["wear"] = "cloth_doublet"; G.player.refresh_look()
	await _goto(w, "west_market", 12.0)
	StyleUI.wardrobe(); await snap("125_wardrobe", 0.6); await close_modals()
	StyleUI.barber(); await snap("126_barber", 0.6); await close_modals()
	# a lineup of the new wardrobe
	await _goto(w, "plaza", 11.0)
	var looks := [["human","viking","viking","blond","horned_helm"],["human","jarl","long_beard","red","gold_crown"],["human","shieldmaiden","braid","red","headband"],["human2","skald","long","brown","feather_cap"],
		["elf","elf_ranger","ponytail","blond",""],["elf","elf_gown","braid","red","flower_crown"],["human","gown_scholar","bald_beard","gray","scholar_cap"],["human2","doublet","curly","black","beret"],
		["human","noble_gown","bun","blond","silver_circlet"],["dwarf","fur_coat","long_beard","red","fur_hat"],["human","festival","topknot","purple","straw_hat"],["human","black_coat","short","black","wide_hat"]]
	var holder := Node2D.new(); w.entities.add_child(holder)
	for i in looks.size():
		var cv := CharVisual.new(); holder.add_child(cv)
		var l: Array = looks[i]
		cv.setup({"body":l[0],"outfit":l[1],"hair":l[2],"hair_color":l[3],"hat":l[4]})
		cv.position = G.player.global_position + Vector2(-165 + (i % 6) * 66, -40 + (i / 6) * 70)
	G.player.visible = false
	w.cam.zoom = Vector2(2, 2)
	await snap("127_wardrobe_lineup", 0.8)
	w.cam.zoom = Vector2(1, 1); holder.queue_free(); G.player.visible = true
	RavenGameUI.open_with("einar"); await get_tree().process_frame
	var rgu: RavenGameUI = G.hud.modal_layer.get_child(G.hud.modal_layer.get_child_count() - 1)
	rgu._start(0); await get_tree().process_frame
	rgu._ai_t = -1.0; rgu.g.pos = [[6, 13], [9, 21]]; rgu.g.turn = 0; rgu.g.roll = 4; rgu._refresh()
	await snap("129_raven_road", 0.6)
	await close_modals()
	MapUI._img = null; MapUI.open()
	await snap("128_world_map_isles", 0.6)
	await close_modals()


## A dozen fixed scenes for judging the overall look (same framing every run, so before/after can be compared).
func _look_tour() -> void:
	G.main.to_title()
	await snap("L00_title", 1.0)
	G.main.new_game("human", "무명", {"hair":"long","hair_color":"silver"})
	var w: World = G.world; var pl: Player = G.player
	pl.auto = true; pl.iframes = 9999.0
	Inv.add("armor_hunter"); Inv.equip.armor = "armor_hunter"; pl.refresh_look()
	await _goto(w, "plaza", 12.0); pl.global_position += Vector2(0, 30); _snapcam(w)
	await snap("L01_plaza_noon", 1.5)
	await _goto(w, "plaza", 18.4); pl.global_position += Vector2(0, 30); _snapcam(w)
	await snap("L02_plaza_dusk", 1.5)
	await _goto(w, "plaza", 22.5); pl.global_position += Vector2(0, 30); _snapcam(w)
	await snap("L03_plaza_night", 1.5)
	await _goto(w, Vector2(176, 40) * 16, 9.0)
	await snap("L04_forest_morning", 1.2)
	await _goto(w, "riverside", 6.2)
	await snap("L05_river_dawn", 1.2)
	await _goto(w, "harbor_pier", 17.8); pl.global_position += Vector2(30, -60); _snapcam(w)
	await snap("L06_harbour_sunset", 1.4)
	await _goto(w, "ringholm_green", 13.0)
	await snap("L07_ringholm_day", 1.2)
	await _goto(w, "elf_well", 21.5); pl.global_position += Vector2(-30, 20); _snapcam(w)
	await snap("L08_elf_night", 1.2)
	await _goto(w, "slums", 15.0, "rain")
	await snap("L09_slums_rain", 1.4)
	await _goto(w, "farm_field", 14.0)
	await snap("L10_farm", 1.2)
	await _inside(w, "inn", 20.0, "inn_floor")
	await snap("L11_inn_evening", 0.8)
	await _goto(w, "plaza", 12.0)
	var tm := Modal.new("", Vector2(300, 0)); tm.set_portrait(w.npcs.harald.def.look); G.hud.open_modal(tm); Talk._main(tm, w.npcs.harald)
	await snap("L12_dialog", 0.6); await close_modals()
	MenuUI.open(0); await snap("L13_menu", 0.6); await close_modals()

extends Node
## Gameplay footage for trailers: a scripted tour of the core of the game, played live (real movement, real fights,
## real menus), for Godot's Movie Maker:
##   Godot --path . --write-movie /abs/frames/f.png --fixed-fps 60 -- --trailer
## Each part is a few seconds of continuous play; cuts happen behind a short fade to black. HUD vitals and hints are
## hidden for clean footage; dialogs, the satchel and the maps are shown as they are. Saves go to user://test_saves.
var w: World
var pl: Player
var _keep_alive := false

func is_test_runner() -> bool: return true

var _snap_dir := ""
var _snap_t := 0.0
var _snap_n := 0

func _ready() -> void:
	SaveGame.use_test_dir()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--snaps="): _snap_dir = a.substr(8); DirAccess.make_dir_recursive_absolute(_snap_dir)
	await _run()
	get_tree().quit()

func _process(_d: float) -> void:
	# quick check without recording: a frame every 4 seconds (--snaps=/abs/dir)
	if _snap_dir != "":
		_snap_t += _d
		if _snap_t >= 4.0:
			_snap_t = 0.0; _snap_n += 1
			get_viewport().get_texture().get_image().save_png("%s/c%03d.png" % [_snap_dir, _snap_n])
	if _keep_alive and G.player and is_instance_valid(G.player):
		P.hp = P.max_hp(); P.stamina = P.max_stamina(); P.mana = P.max_mana(); P.alive = true

# ---------------------------------------------------------------- helpers
func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func fade_out(s := 0.45) -> void:
	if G.hud == null: await wait(s); return
	G.hud.fade.visible = true
	var tw: Tween = G.hud.fade.create_tween(); tw.tween_property(G.hud.fade, "color:a", 1.0, s)
	await tw.finished

func fade_in(s := 0.6) -> void:
	if G.hud == null: return
	var tw: Tween = G.hud.fade.create_tween(); tw.tween_property(G.hud.fade, "color:a", 0.0, s)
	await tw.finished

func _unpause() -> void:
	get_tree().paused = false; G.paused_ui = 0

func close_modals() -> void:
	for i in 4:
		if G.hud and G.hud.modal_layer.get_child_count() > 0:
			for c in G.hud.modal_layer.get_children(): if c.has_method("close"): c.close()
		await get_tree().process_frame

func set_time(hour: float, weather := "clear") -> void:
	Clock.from_dict({"t": float(Clock.day()) * 1440.0 + hour * 60.0}); Clock.weather = weather
	w.resync_npcs(); w._update_light()

func place(at: Vector2, face := Vector2.DOWN) -> void:
	if pl.area != "outside": w.exit_interior(pl.area, pl)
	pl.global_position = at; pl.area = w.area_at(at); pl.facing = face; pl.vis.set_dir_vec(face)
	w.cam.set_area_rect(w.area_rect(pl.area)); w.cam.global_position = at + Vector2(0, -8); w.cam.reset_smoothing()
	w._cull_trees(); w.cull_far()

## Walk (or ride) toward `to` for at most `dur` seconds.
func walk(to: Vector2, dur: float, gallop := false) -> void:
	pl.gallop_override = gallop
	var t := 0.0
	while t < dur:
		var d := to - pl.global_position
		if d.length() < 6.0: break
		pl.input_override = d.normalized()
		if G.modal_open(): await close_modals(); _unpause()
		await get_tree().process_frame
		t += get_process_delta_time()
	pl.input_override = Vector2.ZERO; pl.gallop_override = false

## Walk through a list of points, `secs` per leg at most.
func route(pts: Array, secs := 4.0, gallop := false) -> void:
	for p in pts: await walk(p, secs, gallop)

## A real fight: close in on the nearest monster, combo it, sidestep now and then, throw spells.
func fight(dur: float, spells := true) -> void:
	var t := 0.0; var atk := 0.0; var dodge := 1.8; var cast := 0.9
	while t < dur:
		var dt := get_process_delta_time()
		t += dt; atk -= dt; dodge -= dt; cast -= dt
		if G.modal_open(): await close_modals(); _unpause()
		var best: Node = null; var bd := 1e9
		for m in w.monsters:
			if is_instance_valid(m) and not m.dead:
				var dd: float = m.global_position.distance_to(pl.global_position)
				if dd < bd: bd = dd; best = m
		if best == null: pl.input_override = Vector2.ZERO; await get_tree().process_frame; continue
		var dir: Vector2 = (best.global_position - pl.global_position).normalized()
		if spells and cast <= 0.0 and bd > 40.0 and bd < 170.0 and Magic.active != "":
			pl.input_override = Vector2.ZERO; pl.facing = dir; pl.try_cast(); cast = 1.6
		elif bd > 22.0:
			pl.input_override = dir
		else:
			pl.input_override = Vector2.ZERO
			if dodge <= 0.0:
				pl.input_override = dir.orthogonal() * (1 if randf() < 0.5 else -1); pl.try_dodge(); dodge = 2.2
			elif atk <= 0.0:
				pl.facing = dir; pl.try_attack(); atk = 0.24
		await get_tree().process_frame
	pl.input_override = Vector2.ZERO

func spawn_pack(kinds: Array, around: Vector2, zone: String, r := 70.0) -> void:
	for i in kinds.size():
		var a := TAU * i / kinds.size() + 0.4
		w.spawn_monster(kinds[i], around + Vector2(cos(a), sin(a) * 0.7) * r, zone)

func clear_monsters() -> void:
	for m in w.monsters.duplicate():
		if is_instance_valid(m): m._remove()

func refresh() -> void:
	w = G.world; pl = G.player; pl.auto = true
	G.hud.cinematic(true)

# ---------------------------------------------------------------- the tour
func _run() -> void:
	# 0. the title screen
	print("TRAILER 0 the title screen")
	await close_modals(); _unpause()
	G.main.to_title()
	await wait(4.5)
	# the hero: a hunter with a sword, fire and frost
	await G.main.new_game("human", "무명", {"hair":"long","hair_color":"silver","sex":"f"})
	G.hud.fade.color.a = 1.0; G.hud.cinematic(true)
	await get_tree().process_frame
	refresh(); _keep_alive = true
	WS.set_fact("story_in_tests"); WS.set_fact("free_mode")
	Inv.add("armor_hunter"); Inv.equip.armor = "armor_hunter"; Inv.add("sword_iron"); Inv.equip.weapon = "sword_iron"; pl.refresh_look()
	for sp in ["fire_bolt", "frost_nova", "fire_nova"]: Magic.learn_spell(sp)
	Magic.active = "fire_bolt"
	Inv.gold = 3000
	G.hud.fade.color.a = 1.0
	await close_modals()

	# 1. Runheim in the morning: the plaza and its market
	print("TRAILER 1 Runheim in the morning: the plaza and its market")
	await close_modals(); _unpause()
	set_time(9.0)
	place(w.anchors.well + Vector2(-120, -40), Vector2.RIGHT)
	await wait(0.4); await fade_in()
	await route([w.anchors.plaza + Vector2(-40, 0), w.anchors.market + Vector2(10, 30), w.anchors.plaza + Vector2(80, 50)], 3.5)
	# 2. a word with someone in the square (the dialogue window and its portrait)
	print("TRAILER 2 a word with someone in the square (the dialogue window and its portrait)")
	await close_modals(); _unpause()
	var who: Node = null; var wd := 1e9
	for n in w.npcs.values():
		if is_instance_valid(n) and n.area == "outside":
			var dd: float = n.global_position.distance_to(pl.global_position)
			if dd < wd: wd = dd; who = n
	if who and wd < 400.0:
		await walk(who.global_position + Vector2(0, 16), 3.0)
		Talk.open(who); await wait(2.6)
		await close_modals()
	# 3. small pleasures: shaking a tree, the satchel
	print("TRAILER 3 small pleasures: shaking a tree, the satchel")
	await close_modals(); _unpause()
	var tree: Sprite2D = null; var td := 1e9
	for t in w.prop_trees.values():
		for s in t:
			if is_instance_valid(s):
				var dd: float = s.global_position.distance_to(pl.global_position)
				if dd < td: td = dd; tree = s
	if tree and td < 900.0:
		await fade_out(0.3); place(tree.global_position + Vector2(-26, 14), Vector2.RIGHT); await fade_in(0.3)
		await wait(0.5); Life.shake(tree); await wait(2.2)
	BagUI.open(); await wait(2.6); await close_modals()
	await fade_out()

	# 4. the horse: a whistle, a gallop out of the west gate
	print("TRAILER 4 the horse: a whistle, a gallop out of the west gate")
	await close_modals(); _unpause()
	set_time(16.5)
	place(w.anchors.rh_stable_front + Vector2(0, 40), Vector2.LEFT)
	Stable.new_game(); Stable.buy("courser")
	await fade_in()
	Stable.whistle(); await wait(0.3); await close_modals(); _unpause(); await wait(2.1)
	if Stable.node and is_instance_valid(Stable.node) and Stable.node.global_position.distance_to(pl.global_position) > 30.0:
		Stable.node.global_position = pl.global_position + Vector2(28, 3)
	Stable.mount(); await close_modals(); _unpause(); await wait(0.6)
	await walk(pl.global_position + Vector2(-140, 0), 1.6)
	await walk(pl.global_position + Vector2(-900, 30), 4.5, true)
	await fade_out()
	Stable.dismount()
	if Stable.node and is_instance_valid(Stable.node): Stable.node.queue_free()
	Stable.node = null

	# 5. the dark forest at dusk: wolves
	print("TRAILER 5 the dark forest at dusk: wolves")
	await close_modals(); _unpause()
	set_time(15.5)
	var fp: Vector2 = w.anchors.old_oak + Vector2(-60, 60)
	place(fp, Vector2.RIGHT); clear_monsters()
	spawn_pack(["wolf", "wolf", "wolf_mut"], fp + Vector2(60, 0), "west_woods", 80.0)
	await fade_in()
	await fight(11.0)
	await fade_out(); clear_monsters()

	# 6. the graveyard at night: the dead rise
	print("TRAILER 6 the graveyard at night: the dead rise")
	await close_modals(); _unpause()
	set_time(18.3)
	var gp: Vector2 = w.anchors.graveyard
	place(gp + Vector2(-40, 30), Vector2.RIGHT)
	spawn_pack(["ghoul", "ghoul", "wight", "draugr"], gp + Vector2(30, 0), "barrow_moor", 70.0)
	Magic.active = "frost_nova"
	await fade_in()
	await fight(9.0)
	Magic.active = "fire_bolt"
	await fade_out(); clear_monsters()

	# 7. a storm over the slums
	print("TRAILER 7 a storm over the slums")
	await close_modals(); _unpause()
	set_time(17.2, "rain")
	place(w.anchors.slums + Vector2(-60, 20), Vector2.RIGHT)
	await fade_in(); G.hud._lightning()
	await walk(w.anchors.slums + Vector2(80, 30), 3.5)
	G.hud._lightning(); await wait(1.2)
	await fade_out()

	# 8. the harvest fair at night: lanterns and a crowd
	print("TRAILER 8 the harvest fair at night: lanterns and a crowd")
	await close_modals(); _unpause()
	set_time(19.2)
	Festivals._begin("harvest_fair"); w.resync_npcs()
	place(w.anchors.plaza + Vector2(-90, 60), Vector2.RIGHT)
	await fade_in()
	await route([w.anchors.plaza + Vector2(0, 20), w.anchors.plaza + Vector2(90, -30)], 3.5)
	await fade_out()
	Festivals._end()

	# 9. a winter market at the west gate
	print("TRAILER 9 a winter market at the west gate")
	await close_modals(); _unpause()
	Clock.from_dict({"t": 3 * 14 * 1440.0 + 12 * 60.0}); w.apply_season(); Bus.season_changed.emit(3); Clock.weather = "snow"; w.resync_npcs()
	place(w.anchors.west_market + Vector2(-60, 30), Vector2.RIGHT)
	await fade_in()
	await walk(w.anchors.west_market + Vector2(80, 10), 4.5)
	await fade_out()
	Clock.from_dict({"t": 4 * 14 * 1440.0 + 18.5 * 60.0}); w.apply_season(); Bus.season_changed.emit(0); Clock.weather = "clear"

	# 10. the harbour at sunset, then across the sea to Vespera
	print("TRAILER 10 the harbour at sunset, then across the sea to Vespera")
	await close_modals(); _unpause()
	set_time(18.6)
	place(w.anchors.harbor_pier + Vector2(-20, 70), Vector2.UP)
	await fade_in()
	await walk(w.anchors.harbor_pier + Vector2(0, 10), 3.0); await wait(0.8)
	await fade_out()
	await G.main.travel("vespera", "pier_gull_ves", 0.0)
	refresh(); await close_modals(); _unpause()
	set_time(18.4)
	G.hud.fade.color.a = 1.0
	place(w.anchors.ves_pier + Vector2(0, -20), Vector2.UP)
	await fade_in()
	await route([w.anchors.ves_plaza + Vector2(0, 40), w.anchors.ves_plaza + Vector2(60, -10)], 4.0)
	await fade_out()

	# 11. the Eternal City: the gate, the Via, the forum
	print("TRAILER 11 the Eternal City: the gate, the Via, the forum")
	await close_modals(); _unpause()
	await G.main.travel("aurelium", "border_west", 0.0)
	refresh(); await close_modals(); _unpause()
	set_time(10.5)
	G.hud.fade.color.a = 1.0
	place(w.anchors.au_c_gate + Vector2(-60, 0), Vector2.RIGHT)
	await fade_in()
	await walk(w.anchors.au_c_gate + Vector2(160, 0), 4.0)
	await fade_out(0.3)
	place(w.anchors.au_c_via + Vector2(-60, 4), Vector2.RIGHT)
	await fade_in(0.3)
	await walk(w.anchors.au_c_via + Vector2(260, 4), 5.0)
	await fade_out(0.3)
	place(w.anchors.au_forum + Vector2(-80, 40), Vector2.RIGHT)
	await fade_in(0.3)
	await route([w.anchors.au_forum + Vector2(0, -10), w.anchors.au_forum + Vector2(60, -60)], 3.5)
	await fade_out(0.3)
	# the gardens and the emperor on horseback, the colosseum
	place(w.anchors.au_c_gardens + Vector2(-80, 30), Vector2.RIGHT)
	await fade_in(0.3); await walk(w.anchors.au_c_gardens + Vector2(60, 20), 4.0); await fade_out(0.3)
	place(w.anchors.au_c_arena_front + Vector2(-90, 40), Vector2.RIGHT)
	await fade_in(0.3); await walk(w.anchors.au_c_arena_front + Vector2(0, 10), 3.5); await fade_out(0.3)

	# 12. the arena: a bout before the crowd
	print("TRAILER 12 the arena: a bout before the crowd")
	await close_modals(); _unpause()
	AureliumTalk.start_bout(1); await wait(0.2)
	pl = G.player; G.hud.cinematic(true)
	await fade_in()
	await fight(6.0)
	await fade_out()
	for m in w.monsters.duplicate(): if is_instance_valid(m): m._remove()
	await wait(0.3); await close_modals()
	if pl.area != "outside": w.exit_interior(pl.area, pl); pl.area = "outside"
	AureliumTalk.bout = {}

	# 13. a gallop down the Via at golden hour
	print("TRAILER 13 a gallop down the Via at golden hour")
	await close_modals(); _unpause()
	set_time(18.2)
	place(w.anchors.au_c_via + Vector2(-400, 4), Vector2.RIGHT)
	Stable.new_game(); Stable.buy("destrier"); Stable.mount(); await close_modals(); _unpause()
	await fade_in()
	await walk(w.anchors.au_c_via + Vector2(900, 4), 7.0, true)
	await fade_out()
	Stable.dismount()
	if Stable.node and is_instance_valid(Stable.node): Stable.node.queue_free()
	Stable.node = null

	# 14. the forum by night
	print("TRAILER 14 the forum by night")
	await close_modals(); _unpause()
	set_time(19.3)
	place(w.anchors.au_forum + Vector2(70, 50), Vector2.LEFT)
	await fade_in()
	await walk(w.anchors.au_forum + Vector2(-80, -10), 5.0)
	await fade_out()

	# 15. the maps: the city, then the continent
	print("TRAILER 15 the maps: the city, then the continent")
	await close_modals(); _unpause()
	await fade_in(0.3)
	MapUI._img = null; MapUI.zoom = 1.0; MapUI.open(); await wait(3.0); await close_modals()
	MapUI.c_zoom = 0.5; MapUI.open_continent(); await wait(4.0)
	await fade_out(1.0)
	await wait(0.6)

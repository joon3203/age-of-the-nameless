extends Node
## Root state machine: title -> game. Also hosts automated test/screenshot runners via cmdline flags.
var world: World
var hud: HUD
var player: Player
var title: Control
var ui_layer: CanvasLayer

func _ready() -> void:
	G.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	# machine settings (window, vsync, frame cap, light graphics); test runs keep the defaults
	if not ("--autotest" in args or "--shots" in args or "--bench" in args or "--trailer" in args or "--bake-world" in args or "--balance" in args): GameSettings.load_and_apply()
	if "--autotest" in args:
		G.test_mode = true
		var ts: Script = load("res://tests/AutoTest.gd")
		if ts == null or not ts.can_instantiate():
			push_error("AutoTest.gd failed to load"); get_tree().quit(2); return
		add_child(ts.new()); return
	if "--bake-world" in args:
		# writes res://assets/gen/world_cache.bin so release builds start fast (run after changing the map)
		G.test_mode = true
		new_game("human", "굽기", {"hair":"short","hair_color":"brown"})
		print("baked world cache: ", world.write_cache(World.CACHE_RES), " ", World.cache_key())
		get_tree().quit(); return
	if "--loadtime" in args:
		G.test_mode = true
		var t0 := Time.get_ticks_msec()
		new_game("human", "측정", {"hair":"short","hair_color":"brown"})
		print("load TOTAL new_game %d ms" % (Time.get_ticks_msec() - t0))
		if "--no-ground" in args: world.ground.visible = false
		if "--no-flat" in args: world.flat.visible = false
		if "--no-ent" in args: world.entities.visible = false
		if "--no-npc" in args:
			for n in world.npcs.values(): n.process_mode = Node.PROCESS_MODE_DISABLED
		if "--no-stuck" in args:
			var nst := 0
			for m in world.monsters + world.npcs.values():
				var c := Vector2i(int(m.global_position.x / 16), int(m.global_position.y / 16))
				if world.astar.is_in_boundsv(c) and world.astar.is_point_solid(c): m.process_mode = Node.PROCESS_MODE_DISABLED; nst += 1
			print("load stuck bodies disabled: %d of %d" % [nst, world.monsters.size() + world.npcs.size()])
		if "--no-script" in args:
			for m in world.monsters + world.npcs.values(): m.set_physics_process(false)
		if "--no-mask" in args:
			for m in world.monsters + world.npcs.values(): m.collision_mask = 0
		if "--no-layer" in args:
			for m in world.monsters + world.npcs.values(): m.collision_layer = 0
		if "--count" in args:
			var nc := 0; var nr := 0; var big := 0
			for b in world._bodies.values():
				for c in b.get_children():
					if c.shape is CircleShape2D: nc += 1
					else:
						nr += 1
						if c.shape.size.x > 400 or c.shape.size.y > 400: big += 1
			print("load shapes: circles %d, rects %d (big %d), bodies %d" % [nc, nr, big, world._bodies.size()])
		if "--no-big" in args:
			for b in world._bodies.values():
				for c in b.get_children():
					if c.shape is RectangleShape2D and (c.shape.size.x > 400 or c.shape.size.y > 400): c.disabled = true
		if "--no-circles" in args:
			for b in world._bodies.values():
				for c in b.get_children():
					if c.shape is CircleShape2D: c.disabled = true
		if "--no-mon" in args:
			for m in world.monsters: m.process_mode = Node.PROCESS_MODE_DISABLED
		if "--no-phys" in args:
			for b in world._bodies.values(): b.process_mode = Node.PROCESS_MODE_DISABLED
		for i in 8:
			var tf := Time.get_ticks_msec()
			await get_tree().process_frame
			print("load frame %d: %d ms (process %.0f ms, physics %.0f ms, nav %.0f)" % [i, Time.get_ticks_msec() - tf, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0])
		print("load TOTAL until 8 frames drawn %d ms" % (Time.get_ticks_msec() - t0))
		for spot in [Vector2(262, 150), Vector2(30, 160), Vector2(240, 345), Vector2(100, 30)]:
			player.global_position = spot * 16
			var worst := 0
			for i in 20:
				var tf := Time.get_ticks_msec(); await get_tree().process_frame; worst = max(worst, Time.get_ticks_msec() - tf)
			print("load teleport %s worst frame %d ms" % [str(spot), worst])
		get_tree().quit(); return
	if "--balance" in args:
		G.test_mode = true
		add_child(load("res://tests/BalanceSim.gd").new()); return
	if "--trailer" in args:
		G.test_mode = true
		add_child(load("res://tests/Trailer.gd").new()); return
	if "--bench" in args:
		G.test_mode = true
		add_child(load("res://tests/Bench.gd").new()); return
	if "--shots" in args:
		G.test_mode = true
		var ss: Script = load("res://tests/Shots.gd")
		if ss == null or not ss.can_instantiate():
			push_error("Shots.gd failed to load"); get_tree().quit(2); return
		add_child(ss.new()); return
	to_title()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: GameSettings.focus(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN: GameSettings.focus(true)

## F11 or Alt+Enter (Windows), Ctrl+Cmd+F (Mac): full screen and back.
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var k := e as InputEventKey
		if k.keycode == KEY_F11 or (k.keycode == KEY_ENTER and k.alt_pressed) or (k.keycode == KEY_F and k.ctrl_pressed and k.meta_pressed):
			GameSettings.toggle_fullscreen(); get_viewport().set_input_as_handled()

func _clear() -> void:
	G.in_game = false; Clock.running = false
	get_tree().paused = false; G.paused_ui = 0
	for c in get_children():
		if c is Timer: continue
		if c.has_method("is_test_runner"): continue
		c.queue_free()
	world = null; hud = null; player = null
	G.world = null; G.player = null; G.hud = null

func to_title() -> void:
	_clear()
	ui_layer = CanvasLayer.new(); ui_layer.scale = Vector2.ONE * G.UI_SCALE; add_child(ui_layer)
	title = TitleScreen.new(); ui_layer.add_child(title)

func _reset_systems() -> void:
	Prof.new_game(); Social.new_game(); Crime.new_game(); Economy.new_game(); Magic.new_game(); Research.new_game(); Housing.new_game(); WS.new_game(); Farming.new_game(); Duty.new_game(); Politics.new_game(); Romance.new_game(); Children.new_game(); Succession.new_game(); Fishing.new_game(); Incidents.new_game(); Bonds.new_game(); Goals.new_game(); Cases.new_game(); Festivals.new_game(); Power.new_game(); Court.new_game(); Science.new_game(); Letters.new_game(); Assassin.new_game(); Merchants.new_game(); Quests.new_game(); Encounters.new_game(); Regions.new_game(); Stable.new_game()

var _loading: LoadingScreen
## The loading screen is skipped in test runs so tests keep building the world synchronously.
func _begin_loading(what: String) -> void:
	if G.test_mode: return
	_loading = LoadingScreen.new(what); get_tree().root.add_child(_loading)
	await _loading.shown()

func _end_loading() -> void:
	if _loading and is_instance_valid(_loading): _loading.finish()
	_loading = null

func new_game(race: String, nm: String, look: Dictionary) -> void:
	await _begin_loading("이름 없는 삶을 준비하는 중")
	_clear()
	Clock.from_dict({"t": 8.0 * 60.0})
	P.new_game(race, nm, look)
	_reset_systems()
	Inv.new_game(DB.bal("start", {}))
	Contracts.new_game()
	_build_game()
	# humans are born anywhere in the city (the concept): the square, the slums, the docks, the west gate road
	var sk: String = DB.d.races[race].start
	if sk == "random": sk = "town" if G.test_mode else ["town", "slums", "dock", "gate"][randi() % 4]
	var start: Array = DB.d.world.starts[sk]
	player.global_position = Vector2(start[0] * 16 + 8, start[1] * 16 + 8)
	world._respawn(true)
	_after_spawn()
	Bus.say({"slums":"까마귀 골목, 젖은 지푸라기 위에서 눈을 떴다. 아무도 당신의 이름을 모른다.","dock":"물레목 부두의 그물 더미 옆. 아무도 당신의 이름을 모른다.",
		"gate":"서쪽 성문 밖 길가. 룬하임의 성벽이 보인다. 아무도 당신의 이름을 모른다."}.get(sk, "룬하임. 아무도 당신의 이름을 모른다."), "info")
	_end_loading()
	if not G.test_mode: get_tree().create_timer(1.2).timeout.connect(func(): if hud: OpeningUI.open())

func _build_game() -> void:
	world = World.new(); world.name = "World"; add_child(world)
	player = Player.new(); player.name = "Player"
	world.entities.add_child(player)
	var cam := Cam.new(); cam.target = player; world.add_child(cam); world.cam = cam
	cam.make_current()
	hud = HUD.new(); add_child(hud)
	world.apply_quality()
	G.in_game = true; Clock.running = true

func _after_spawn() -> void:
	player.area = world.area_at(player.global_position)
	world.cam.set_area_rect(world.area_rect(player.area))
	world.cam.global_position = player.global_position
	world.cam.reset_smoothing()
	world.resync_npcs()
	Sfx.music("music_town")
	Sfx.ambient("amb_day")

## Cross to another region: time passes on the way, the old region is put away, the new one is built around the
## arrival point. Everything the player carries (and every system's state) lives in the autoloads and is untouched.
func travel(region: String, anchor: String, minutes: float, msg := "", title := "%s(으)로 가는 뱃길") -> void:
	if not Regions.exists(region): return
	await _begin_loading(title % Regions.label(region))
	Clock.advance(minutes)
	_clear()
	Regions.switch_to(region)
	MapUI._img = null
	_build_game()
	var st: Array = DB.d.world.starts.get("town", [0, 0])
	var at: Vector2 = world.anchors.get(anchor, Vector2(st[0] * 16 + 8, st[1] * 16 + 8))
	player.global_position = at + (Vector2(0, -20) if world.anchors.has(anchor) else Vector2.ZERO)
	world._respawn(true)
	_after_spawn()
	WS.bump("voyages")
	Stable.node = null
	if Stable.riding: player.set_riding(true, Stable.horse())
	if msg != "": Bus.say(msg, "info")
	_end_loading()

func load_game(slot: String) -> void:
	var d := SaveGame.read(slot)
	if d.is_empty():
		Bus.say("저장 파일이 없다.", "bad"); return
	await _begin_loading("기억을 불러오는 중")
	_clear()
	_reset_systems()
	Contracts.new_game()
	SaveGame.apply(d)
	MapUI._img = null
	_build_game()
	var pp: Array = d.get("world", {}).get("player_pos", DB.d.world.starts.town)
	player.global_position = Vector2(pp[0], pp[1]) if d.get("world", {}).has("player_pos") else Vector2(pp[0] * 16, pp[1] * 16)
	world._respawn(true)
	_after_spawn()
	Bus.say("불러왔다.", "good")
	_end_loading()

func _unhandled_input(e: InputEvent) -> void:
	if not G.in_game or G.modal_open() or BuildMode.active != null: return
	if e.is_action_pressed("menu"): MenuUI.open(0); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pause"): MenuUI.open(6); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("map"): MapUI.open(); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("inventory"): BagUI.open(); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("tracker"):
		G.tracker_mode = (G.tracker_mode + 1) % 3; get_viewport().set_input_as_handled()
		Bus.say(["목표 창: 간단히", "목표 창: 자세히", "목표 창: 숨김 (T로 다시 연다)"][G.tracker_mode], "info")
	elif e.is_action_pressed("build"): BuildMode.start(); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("quicksave"):
		if SaveGame.save("slot1"): Bus.say("빠른 저장", "good")
	elif e.is_action_pressed("quickload"): load_game("slot1")

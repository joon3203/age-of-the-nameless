extends Node
## Rendered performance benchmark (windowed, vsync off): region load times and frame times while walking through the
## busiest places. Run with: Godot --path . -- --bench [--out=/abs/file.txt]   (prints a table; also writes it to --out)
var out := ""
var lines: PackedStringArray = []
var _dts: Array = []
var _rec := false

func is_test_runner() -> bool: return true

func _ready() -> void:
	SaveGame.use_test_dir()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_log("무명인의 시대 %s — %s, %s, %s" % [ProjectSettings.get_setting("application/config/version"), OS.get_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	var t0 := Time.get_ticks_msec()
	G.main.new_game("human", "측정", {"hair":"short","hair_color":"brown"})
	await get_tree().process_frame
	_log("load runheim (new game) %d ms" % (Time.get_ticks_msec() - t0))
	G.player.auto = true; await _settle()
	Clock.from_dict({"t": 11.0 * 60.0}); G.world.resync_npcs()
	await _scene("runheim plaza (day)", G.world.anchors.plaza, Vector2(1, 0.3))
	_census("runheim (day, after walking)")
	await _scene("runheim west woods", G.world.anchors.get("west_woods", G.world.anchors.plaza + Vector2(-900, 0)), Vector2(-1, 0.2))
	Clock.from_dict({"t": 22.0 * 60.0}); G.world.resync_npcs()
	await _scene("runheim plaza (night, lights)", G.world.anchors.plaza, Vector2(-1, 0.3))
	_census("runheim (night)")
	for reg in [["aurelium", "border_west", ["au_forum", "au_c_via", "au_c_docks", "au_c_arena_front"]], ["vespera", "pier_gull_ves", ["plaza"]], ["aurelia", "border_east", ["plaza"]], ["sylvaren", "border_east", ["plaza"]]]:
		var t1 := Time.get_ticks_msec()
		await G.main.travel(reg[0], reg[1], 0.0)
		await get_tree().process_frame
		_log("load %s %d ms" % [reg[0], Time.get_ticks_msec() - t1])
		G.player.auto = true
		Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 11.0 * 60.0}); G.world.resync_npcs()
		await _settle()
		for a in reg[2]:
			if G.world.anchors.has(a): await _scene("%s %s" % [reg[0], a], G.world.anchors[a], Vector2(1, 0.25))
		_census(reg[0])
		if reg[0] == "aurelium":
			Clock.from_dict({"t": float(Clock.day()) * 1440.0 + 21.5 * 60.0}); G.world.resync_npcs()
			await _scene("aurelium forum (night)", G.world.anchors.au_forum, Vector2(-1, 0.25))
			_census("aurelium (night)")
			Stable.new_game(); Stable.buy("courser"); Stable.mount(); G.player.gallop_override = true
			await _scene("aurelium gallop along the via", G.world.anchors.au_c_via, Vector2(1, 0))
			G.player.gallop_override = false; Stable.dismount()
	_log("static memory %.0f MB, video memory %.0f MB" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		if f: f.store_string("\n".join(lines)); f.close()
	get_tree().quit()

## What the scene is made of: node classes, how many run _process/_physics_process every frame, lights, materials.
func _census(label: String) -> void:
	var cls := {}; var proc := {}; var lon := {}; var lights := 0; var lights_on := 0; var shadowed := 0; var mats := 0
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		var k := n.get_class()
		var sc: Script = n.get_script()
		if sc and sc.resource_path != "": k = sc.resource_path.get_file()
		cls[k] = int(cls.get(k, 0)) + 1
		if (n.is_processing() or n.is_physics_processing()) and n.can_process(): proc[k] = int(proc.get(k, 0)) + 1
		if n is Light2D:
			lights += 1
			if (n as Light2D).enabled and (n as Light2D).is_visible_in_tree():
				lights_on += 1
				var pk := n.get_parent().get_class()
				var ps2: Script = n.get_parent().get_script()
				if ps2: pk = ps2.resource_path.get_file()
				lon[pk] = int(lon.get(pk, 0)) + 1
			if (n as Light2D).shadow_enabled: shadowed += 1
		if n is CanvasItem and (n as CanvasItem).material != null: mats += 1
	var top := cls.keys(); top.sort_custom(func(a, b): return cls[a] > cls[b])
	var ps := proc.keys(); ps.sort_custom(func(a, b): return proc[a] > proc[b])
	_log("census %s: lights %d (on %d %s, shadows %d), materials %d" % [label, lights, lights_on, str(lon), shadowed, mats])
	_log("  nodes: " + ", ".join(top.slice(0, 12).map(func(k): return "%s %d" % [k, cls[k]])))
	_log("  processing: " + ", ".join(ps.slice(0, 12).map(func(k): return "%s %d" % [k, proc[k]])))

func _log(s: String) -> void:
	print("BENCH ", s); lines.append(s)

func _settle() -> void:
	await close_modals()
	for i in 20: await get_tree().process_frame

func close_modals() -> void:
	for i in 4:
		if G.hud and G.hud.modal_layer.get_child_count() > 0:
			for c in G.hud.modal_layer.get_children(): if c.has_method("close"): c.close()
		await get_tree().process_frame

## Walks the player for 4 seconds from `at` (turning back halfway) and reports frame times and engine counters.
func _scene(label: String, at: Vector2, dir: Vector2) -> void:
	var pl := G.player
	pl.global_position = at; pl.area = "outside"
	G.world.cam.global_position = at; G.world.cam.reset_smoothing()
	await close_modals()
	for i in 30: await get_tree().process_frame       # let culling and spawns catch up
	_dts = []; _last_us = 0; _rec = true
	pl.input_override = dir.normalized()
	var t0 := Time.get_ticks_msec()
	var turned := false
	var dc := 0.0; var objs := 0.0; var n := 0; var cpu: Array = []; var phys: Array = []
	while Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
		if not turned and Time.get_ticks_msec() - t0 > 2000: pl.input_override = -dir.normalized(); turned = true
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME); objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		var tp := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0; var tf := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		cpu.append(tp + tf); phys.append(tf); n += 1
	_rec = false; pl.input_override = Vector2.ZERO
	var d: Array = _dts.duplicate(); d.sort()
	if d.is_empty(): return
	var avg := 0.0
	for x in d: avg += x
	avg /= d.size()
	var p95: float = d[min(d.size() - 1, int(d.size() * 0.95))]
	var p99: float = d[min(d.size() - 1, int(d.size() * 0.99))]
	cpu.sort(); phys.sort()
	var cm: float = cpu[cpu.size() / 2]; var c95: float = cpu[min(cpu.size() - 1, int(cpu.size() * 0.95))]
	_log("%-32s fps %4.0f p99 %5.1f ms | CPU med %5.2f p95 %5.2f max %6.1f (phys med %4.2f) | draw %3.0f items %5.0f nodes %5d" % [label, 1000.0 / avg, p99,
		cm, c95, cpu[-1], phys[phys.size() / 2], dc / max(1, n), objs / max(1, n), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])

var _last_us := 0
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _rec and _last_us > 0: _dts.append((now - _last_us) / 1000.0)
	_last_us = now

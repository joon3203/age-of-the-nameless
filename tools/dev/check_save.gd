extends SceneTree
## Dev tool: loads a save through the game's own Main.load_game and prints the key state.
## Run:  Godot --path . -s tools/dev/check_save.gd -- --slot=slot1
func _initialize() -> void:
	await process_frame
	var slot := "slot1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--slot="): slot = a.substr(7)
	var G = root.get_node("G"); var Q = root.get_node("Quests"); var Pr = root.get_node("Prof"); var I = root.get_node("Inv"); var S = root.get_node("Social"); var H = root.get_node("Housing"); var C = root.get_node("Clock")
	G.test_mode = true
	var main: Node = load("res://scripts/Main.gd").new(); main.name = "Main"; root.add_child(main)
	await process_frame
	main.load_game(slot)
	for i in 5: await process_frame
	print("check day %d gold %d fame %d hunter-rank %d house %s weapon %s story-done %s" % [C.day(), I.gold, S.fame, Pr.rank("hunter"), H.owned, I.equip.weapon, str(Q.done.keys())])
	quit()

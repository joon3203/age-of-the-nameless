extends Node
## Bot duels to sanity-check combat balance. Run: Godot --headless --path . -- --balance
func is_test_runner() -> bool: return true

func _ready() -> void:
	SaveGame.use_test_dir()
	await get_tree().process_frame
	var lines := []
	for setup in [["slime", 1, true], ["wolf", 1, true], ["wolf", 1, false], ["wolf", 3, true], ["boar", 1, true], ["goblin", 2, true]]:
		for weapon in ["sword_rust", "sword_iron"]:
			var r: Dictionary = await duel(setup[0], setup[1], setup[2], weapon)
			lines.append("%-7s x%d %-10s dodge=%-5s -> %s hp_left=%d time=%.1fs" % [setup[0], setup[1], weapon, setup[2], "WIN " if r.win else "LOSS", r.hp, r.t])
	print("\n".join(lines))
	get_tree().quit()

func duel(mid: String, n: int, dodge: bool, weapon: String) -> Dictionary:
	G.main.new_game("human", "봇", {"hair":"short","hair_color":"brown"})
	await get_tree().physics_frame
	var w: World = G.world; var pl: Player = G.player
	pl.auto = true
	Inv.add(weapon); Inv.equip.weapon = weapon
	pl.global_position = Vector2(100 * 16, 40 * 16)
	for m in w.monsters.duplicate(): m._remove()
	for npc in w.npcs.values(): npc.global_position = Vector2(10, 10)
	var foes := []
	for i in n: foes.append(w.spawn_monster(mid, pl.global_position + Vector2(70, -20 + i * 20), "test"))
	var t := 0.0
	while t < 60.0 and P.alive:
		var alive := foes.filter(func(f): return is_instance_valid(f) and not f.dead)
		if alive.is_empty(): break
		var tgt: Node = alive[0]
		for f in alive:
			if f.global_position.distance_to(pl.global_position) < tgt.global_position.distance_to(pl.global_position): tgt = f
		var to: Vector2 = tgt.global_position - pl.global_position
		pl.facing = to.normalized()
		var danger := alive.any(func(f): return f.state == "windup" and f.t > float(f.def.windup) * 0.55)
		if dodge and danger and pl.state == "move" and P.stamina > 20:
			pl.input_override = to.normalized().orthogonal(); pl.try_dodge()
		elif to.length() > 20:
			pl.input_override = to.normalized()
		else:
			pl.input_override = Vector2.ZERO
			if pl.state in ["move", "attack"] and P.stamina > 15: pl.try_attack()
			elif P.stamina <= 15: pl.input_override = -to.normalized()
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return {"win": P.alive, "hp": int(P.hp), "t": t}

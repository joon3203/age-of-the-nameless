extends CharacterBody2D
class_name NPC
## A citizen with a schedule, memory and opinions. Behaviour layers (highest wins):
## dead > fight > report crime > flee > approach player > chase (guards) > schedule.
var id := ""
var def: Dictionary
var vis: CharVisual
var hp := 40.0
var alive := true
var away := false
var asleep := false
var area := "outside"
var mode := "schedule"     # schedule, flee, report, approach, chase, fight, talk
var path := PackedVector2Array()
var path_i := 0
var goal_anchor := ""
var goal_pos := Vector2.ZERO
var legs: Array = []       # [{"to":Vector2} | {"tp":Vector2} | {"hide":true}]
var stuck_t := 0.0
var _stuck_n := 0
var last_pos := Vector2.ZERO
var think_t := 0.0
var bark_cd := 0.0
var bubble: Label
var at_counter := false
var patrol_i := 0
var crime_info := {}
var approach_topic := ""
var mode_t := 0.0
var atk_cd := 0.0
var speed := 42.0
var knock := Vector2.ZERO

func setup(npc_id: String) -> void:
	id = npc_id; def = DB.npc(id)
	hp = 90.0 if def.get("guard", false) else 40.0
	speed = 46.0 if def.get("guard", false) else randf_range(36, 44)

func _ready() -> void:
	collision_layer = 8; collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new(); var sh := CircleShape2D.new(); sh.radius = 4
	cs.shape = sh; cs.position = Vector2(0, -3); add_child(cs)
	vis = CharVisual.new(); add_child(vis); vis.setup(def.look)
	if def.get("child", false): vis.scale = Vector2.ONE * Children.scale_for(id)
	if def.get("guard", false): vis.set_weapon("w_sword_iron")
	bubble = Label.new(); bubble.z_index = 25; bubble.visible = false
	bubble.add_theme_font_override("font", UIKit.font_small()); bubble.add_theme_font_size_override("font_size", 10)
	bubble.add_theme_color_override("font_color", Color(0.17, 0.11, 0.16))
	var bsb := UIKit.box("bubble", 4); bsb.content_margin_left = 4; bsb.content_margin_right = 4; bsb.content_margin_top = 1; bsb.content_margin_bottom = 2
	bubble.add_theme_stylebox_override("normal", bsb)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.position = Vector2(-60, -54); bubble.size = Vector2(120, 12)
	add_child(bubble)

# ------------------------------------------------------------- schedule
func current_slot() -> Dictionary:
	if Duty.npc_jailed(id): return {"at":"jail_cell"}
	var ov := Bonds.slot_override(id)
	if ov.is_empty(): ov = Incidents.slot_override(id)
	if ov.is_empty(): ov = Cases.slot_override(id)
	if ov.is_empty(): ov = Festivals.slot_override(id)
	if ov.is_empty(): ov = Politics.slot_override(id)
	if not ov.is_empty(): return ov
	var h := Clock.hour()
	# someone living away from their own country (a spouse who crossed the sea) keeps a simpler day
	var sch: Array = def.schedule_away if def.has("schedule_away") and str(def.get("region", Regions.HOME)) != Regions.current else def.schedule
	for s in sch:
		var a := float(s.from); var b := float(s.to)
		if (a < b and h >= a and h < b) or (a > b and (h >= a or h < b)): return s
	return def.schedule[0]

func anchor_pos(name_: String) -> Vector2:
	var w := G.world
	if name_ == "home":
		if (Romance.is_spouse(id) or Children.is_child(id) or Succession.lives_home(id)) and Housing.owned and w.anchors.has("house_inside"): return w.anchors.house_inside + Children.home_offset(id)
		var hm: String = def.get("home", "")
		match hm:
			"inn": return w.anchors.get("inn_room", Vector2.ZERO)
			"mage": return w.anchors.get("mage_quarters", Vector2.ZERO)
			"temple": return w.anchors.get("temple_rest", Vector2.ZERO)
			"jail": return w.anchors.get("jail_cell", Vector2.ZERO)
			"alley": return w.anchors.get("alley", Vector2.ZERO)
		if w.buildings.has(hm) and str(w.buildings[hm].interior).begins_with("home_"):
			var late: bool = Clock.hour() >= 22 or Clock.hour() < 6
			var spot := ("homebed_%s" % hm) if late and w.anchors.has("homebed_%s" % hm) and _home_index(hm) == 0 else ("homein_%s_%d" % [hm, _home_index(hm)])
			if w.anchors.has(spot): return w.anchors[spot]
		if w.buildings.has(hm): return w.buildings[hm].door + Vector2(0, 6)
	if name_ == "patrol":
		var pl: Array = def.get("patrol", ["plaza"])
		return w.anchors.get(pl[patrol_i % pl.size()], w.anchors.plaza)
	return w.anchors.get(name_, w.anchors.get("plaza", Vector2.ZERO))

## Where in a shared home this person sits: 0, 1 or 2, in the order the household is listed.
func _home_index(hm: String) -> int:
	var who: Array = DB.d.interiors.get("home_" + hm, {}).get("home_of", [])
	return clamp(who.find(id), 0, 2)

func goes_hidden(name_: String) -> bool:
	if name_ == "home" and G.world.buildings.has(def.get("home", "")) and str(G.world.buildings[def.home].interior).begins_with("home_"): return false   # they are inside, visible
	if name_ != "home" or ((Romance.is_spouse(id) or Children.is_child(id) or Succession.lives_home(id)) and Housing.owned): return false
	return G.world.buildings.has(def.get("home", ""))

func schedule_target_pos() -> Vector2:
	return anchor_pos(current_slot().at)

func snap_to_schedule() -> void:
	if not alive: return
	var at: String = current_slot().at
	goal_anchor = at
	global_position = anchor_pos(at) + Vector2(randf_range(-6, 6), randf_range(-4, 4)) * (0.0 if _is_counter(at) else 1.0)
	if _is_counter(at): global_position = anchor_pos(at)
	legs.clear(); path = PackedVector2Array()
	_set_hidden(goes_hidden(at))
	asleep = at == "home"
	area = G.world.area_at(global_position)
	mode = "schedule"

func _is_counter(a: String) -> bool:
	return a.ends_with("_counter") or a.ends_with("_desk") or a in ["smithy_anvil", "temple_altar", "mage_office", "uni_podium", "mage_lectern"]

func _set_hidden(h: bool) -> void:
	away = h
	visible = not h
	collision_layer = 0 if h else 8

func on_hour(_h: int) -> void:
	pass

func plan_to(target: Vector2, hide_at_end := false) -> void:
	legs.clear()
	var w := G.world
	var a_from: String = w.area_at(global_position)
	var a_to: String = w.area_at(target)
	if a_from != a_to:
		if a_from != "outside":
			legs.append({"to": w.interiors[a_from].exit})
			legs.append({"tp": w.door_pos_for_area(a_from)})
		if a_to != "outside":
			var bid: String = w.interiors[a_to].building
			legs.append({"to": w.buildings[bid].door + Vector2(0, 10)})
			legs.append({"tp": w.interiors[a_to].entry})
	legs.append({"to": target})
	if hide_at_end: legs.append({"hide": true})
	_next_leg()

func _next_leg() -> void:
	path = PackedVector2Array(); path_i = 0
	while not legs.is_empty():
		var l: Dictionary = legs.pop_front()
		if l.has("tp"):
			global_position = l.tp; area = G.world.area_at(global_position)
			continue
		if l.has("hide"):
			_set_hidden(true); asleep = true
			continue
		path = G.world.find_path(global_position, l.to)
		path_i = 0
		return

func _walk(delta: float, spd: float) -> bool:
	## Follows current path; returns true when legs are exhausted.
	if path_i >= path.size():
		if legs.is_empty(): return true
		_next_leg()
		return false
	var p := path[path_i]
	var v := p - global_position
	if v.length() < 3.0:
		path_i += 1
		return false
	velocity = v.normalized() * spd
	vis.set_dir_vec(v); vis.play("walk"); vis.speed_scale = clamp(spd / 45.0, 0.6, 2.0)
	stuck_t += delta
	if stuck_t > 0.8:
		if global_position.distance_to(last_pos) < 3.0:
			_stuck_n += 1
			# blocked right next to where we are going (furniture, a crowd): count it as arrived instead of pacing forever
			if v.length() < 24.0 or _stuck_n >= 4:
				path_i += 1; _stuck_n = 0
			else:
				global_position = global_position.move_toward(p, 10.0)   # nudge through crowding
		else:
			_stuck_n = 0
		stuck_t = 0.0; last_pos = global_position
	return false

# ------------------------------------------------------------- tick
func _physics_process(delta: float) -> void:
	if not alive: return
	think_t -= delta; bark_cd -= delta; mode_t += delta; atk_cd -= delta
	if think_t <= 0.0:
		think_t = 0.5 + randf() * 0.2
		_think()
	if away:
		return
	velocity = Vector2.ZERO
	match mode:
		"schedule": _do_schedule(delta)
		"flee": _do_flee(delta)
		"report": _do_report(delta)
		"approach": _do_approach(delta)
		"chase": _do_chase(delta)
		"fight": _do_fight(delta)
		"follow": _do_follow(delta)
		"talk":
			vis.play("idle"); vis.speed_scale = 1.0
			if not G.modal_open(): mode = "schedule"
	velocity += knock; knock = knock.move_toward(Vector2.ZERO, 400 * delta)
	move_and_slide()
	area = G.world.area_at(global_position)

func _think() -> void:
	var slot := current_slot()
	if mode == "schedule" and slot.at != goal_anchor:
		goal_anchor = slot.at
		if away:
			_set_hidden(false); asleep = false
		plan_to(anchor_pos(slot.at), goes_hidden(slot.at))
		at_counter = false
	var pl := G.player
	if pl == null or not P.alive: return
	var d := global_position.distance_to(pl.global_position)
	var same_area: bool = pl.area == area and not away
	if not same_area: return
	# guards hunt wanted players they can see
	if def.get("guard", false) and Crime.is_wanted() and mode in ["schedule", "chase"] and d < 150:
		if mode != "chase": bark("wanted")
		mode = "chase"
		return
	if mode == "chase" and not Crime.is_wanted(): mode = "schedule"; plan_to(anchor_pos(goal_anchor))
	# civilians fear the notorious
	if not def.get("guard", false) and mode == "schedule" and d < 56:
		var att := Social.attitude(id)
		if att == "afraid" or (Crime.wanted_level() >= 2):
			mode = "flee"; mode_t = 0.0; bark("flee"); return
		if bark_cd <= 0.0 and randf() < 0.35: _ambient_bark(d)

func _ambient_bark(d: float) -> void:
	var kind := Social.reputation_kind()
	if kind in ["famous", "known"] and randf() < 0.6:
		var tag := Social.top_fame_tag()
		var lines: Array = DB.d.dialog.fame_lines.get(tag, DB.d.dialog.barks.greet_famous)
		bark_text(lines[randi() % lines.size()]); return
	if kind in ["notorious", "shady"]:
		var l2: Array = DB.d.dialog.fame_lines[kind]
		bark_text(l2[randi() % l2.size()]); return
	if P.race == "dwarf" and def.get("xenophobe", false) and randf() < 0.5:
		var l3: Array = DB.d.dialog.race_remarks.dwarf
		bark_text(l3[randi() % l3.size()]); return
	if Clock.weather == "rain": bark("rain")
	elif Clock.is_night(): bark("night")
	elif Clock.hour() < 10: bark("morning")

func bark(kind: String) -> void:
	var lines: Array = DB.d.dialog.barks.get(kind, [])
	if lines.is_empty(): return
	bark_text(lines[randi() % lines.size()])

func bark_text(t: String) -> void:
	if bark_cd > 0.0 and not t.ends_with("!"): return
	bark_cd = 9.0 + randf() * 6.0
	bubble.text = t; bubble.visible = true
	bubble.modulate.a = 1.0
	# the bubble hugs its text and sits centred over the head
	bubble.size = Vector2.ZERO; bubble.reset_size()
	bubble.position = Vector2(-bubble.size.x / 2.0, -58)
	var tw := create_tween(); tw.tween_interval(2.6); tw.tween_property(bubble, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): bubble.visible = false)

func _do_schedule(delta: float) -> void:
	if _walk(delta, speed):
		velocity = Vector2.ZERO
		at_counter = _is_counter(goal_anchor)
		if goal_anchor == "patrol":
			patrol_i += 1; plan_to(anchor_pos("patrol"))
			return
		vis.play("idle")
		if at_counter: vis.dir = 0
		# idle chatter between NPCs standing together
		if bark_cd <= 0.0 and randf() < 0.004:
			for o in G.world.npcs.values():
				if o != self and is_instance_valid(o) and not o.away and o.alive and o.global_position.distance_to(global_position) < 40:
					bark("chat"); o.bark_cd = 0.0; o.call_deferred("bark", "chat"); break

## Companion: keep a few steps behind the player, through doors too (legs handle portals).
var _follow_t := 0.0
func _do_follow(delta: float) -> void:
	var pl := G.player
	if pl == null or not alive or Bonds.companion != id:
		mode = "schedule"; return
	_follow_t -= delta
	var d := global_position.distance_to(pl.global_position)
	if d > 900.0:   # lost (e.g. player fast-travelled): give up gracefully
		Bonds.dismiss("길이 엇갈렸다"); return
	if pl.area == area and d < 260.0:
		# close by: steer straight at the player (smooth), path only when far or in another room
		if d > 30.0:
			var v := (pl.global_position + Vector2(-16, 6) - global_position).normalized() * speed * 1.35
			velocity = v; vis.play("walk"); vis.set_dir_vec(v); vis.speed_scale = clamp(v.length() / 45.0, 0.6, 2.0)
		else:
			vis.play("idle"); vis.set_dir_vec(pl.global_position - global_position)
		return
	if _follow_t <= 0.0:
		_follow_t = 0.8
		plan_to(pl.global_position + Vector2(-18, 6))
	_walk(delta, speed * 1.35)

func _do_flee(delta: float) -> void:
	var pl := G.player
	var v := global_position - pl.global_position
	velocity = v.normalized() * speed * 1.6
	vis.set_dir_vec(velocity); vis.play("walk"); vis.speed_scale = clamp(speed * 1.6 / 45.0, 0.6, 2.2)
	if mode_t > 3.0 or v.length() > 120:
		vis.speed_scale = 1.0
		mode = "report" if not crime_info.is_empty() else "schedule"
		mode_t = 0.0
		if mode == "schedule": plan_to(anchor_pos(goal_anchor))
		else: _plan_report()

# ------------------------------------------------------------- crime
func witness_crime(c: Dictionary) -> void:
	var d := global_position.distance_to(G.player.global_position)
	crime_info = {"id":int(c.id),"certainty":Crime.identity_certainty(id, d),"type":c.type}
	Social.change(id, {"aff":-15,"trust":-20}, "%s 현장을 목격했다" % Crime.crime_def(c.type).get("name", ""), "crime")
	bark("crime_seen")
	if def.get("guard", false):
		Crime.report(int(c.id), id, crime_info.certainty)
		crime_info = {}
		mode = "chase"
		return
	mode = "flee"; mode_t = 0.0

func _plan_report() -> void:
	var g = G.world.nearest_guard(global_position)
	if g == null or g == self:
		plan_to(G.world.anchors.get("door_jail", global_position))
	else:
		plan_to(g.global_position)

func _do_report(delta: float) -> void:
	var g = G.world.nearest_guard(global_position)
	if g and g.global_position.distance_to(global_position) < 26 or (g == null and _walk(delta, speed * 1.4)):
		Crime.report(int(crime_info.id), id, float(crime_info.certainty))
		crime_info = {}
		mode = "schedule"; plan_to(anchor_pos(goal_anchor))
		return
	if _walk(delta, speed * 1.4) or mode_t > 4.0:
		mode_t = 0.0; _plan_report()

# ------------------------------------------------------------- player-directed
func approach(topic: String) -> void:
	if not alive: return
	approach_topic = topic
	if away: _set_hidden(false); asleep = false; global_position = anchor_pos("plaza")
	mode = "approach"; mode_t = 0.0

func _do_approach(delta: float) -> void:
	var pl := G.player
	if pl.area != area:
		if mode_t > 1.0:
			mode_t = 0.0; plan_to(pl.global_position)
		_walk(delta, speed * 1.2); return
	var v := pl.global_position - global_position
	if v.length() < 22:
		if not G.modal_open():
			mode = "talk"
			G.hud.open_request(self, approach_topic)
		return
	velocity = v.normalized() * speed * 1.3
	vis.set_dir_vec(v); vis.play("walk"); vis.speed_scale = clamp(speed * 1.3 / 45.0, 0.6, 2.0)

func _do_chase(delta: float) -> void:
	var pl := G.player
	if not Crime.is_wanted() or not P.alive:
		mode = "schedule"; plan_to(anchor_pos(goal_anchor)); return
	if pl.area != area:
		if mode_t > 2.0: mode = "schedule"; plan_to(anchor_pos(goal_anchor))
		return
	var v := pl.global_position - global_position
	if v.length() < 20:
		if not G.modal_open():
			mode = "talk"
			G.hud.open_arrest(self)
		return
	mode_t = 0.0
	velocity = v.normalized() * speed * 1.75
	vis.set_dir_vec(v); vis.play("walk"); vis.speed_scale = clamp(speed * 1.75 / 45.0, 0.6, 2.2)

func start_fight() -> void:
	mode = "fight"; mode_t = 0.0

func _do_fight(delta: float) -> void:
	var pl := G.player
	if not P.alive:
		mode = "schedule"; return
	var v := pl.global_position - global_position
	if v.length() > 20:
		velocity = v.normalized() * speed * 1.6
		vis.set_dir_vec(v); vis.play("walk"); vis.speed_scale = clamp(speed * 1.6 / 45.0, 0.6, 2.2)
	elif atk_cd <= 0.0:
		atk_cd = 1.1
		vis.set_dir_vec(v)
		vis.play("attack", true); vis.swing(v.angle() - 1.4, v.angle() + 1.2, 0.15)
		vis.tint(0.4, Color(1, 0.2, 0.1))
		get_tree().create_timer(0.35).timeout.connect(func():
			if not is_instance_valid(self) or not alive: return
			vis.tint(0.0)
			if G.player.global_position.distance_to(global_position) < 26:
				G.player.receive_hit(12.0, (G.player.global_position - global_position).normalized(), self))

func stun(sec: float) -> void:
	atk_cd = sec

var _warned_at := -100.0
func take_hit(dmg: float, dir: Vector2) -> void:
	if not alive: return
	# First accidental graze is a warning, not a crime: predictable risk over random punishment.
	var now := Time.get_ticks_msec() / 1000.0
	if mode != "fight" and now - _warned_at > 6.0:
		_warned_at = now
		knock = dir * 60
		bark_text("어이! 조심해!")
		Social.change(id, {"aff":-3}, "", "")
		return
	hp -= dmg
	knock = dir * 100
	vis.flash()
	FX.number(global_position, str(int(dmg)), Color(1, 0.95, 0.7))
	FX.blood(global_position)
	Sfx.play("hit")
	var first := not Social.remembers(id, "attacked_" + str(Clock.day()))
	Social.change(id, {"aff":-30,"trust":-30,"fear":15}, "폭행당했다", "attacked_" + str(Clock.day()))
	if first and mode != "fight":
		Crime.commit("assault", id, global_position)
	if hp <= 0.0:
		_die(); return
	if def.get("guard", false):
		start_fight()
	elif mode != "flee":
		mode = "flee"; mode_t = 0.0; bark("flee")
		if crime_info.is_empty():
			crime_info = {"id":Crime._next_id - 1,"certainty":1.0,"type":"assault"}

func _die() -> void:
	alive = false
	vis.play("dead"); vis.tint(0.0)
	collision_layer = 0
	Social.dead_npcs[id] = true
	Crime.commit("murder", id, global_position)
	Crime.witness_silenced(id)
	P.log_history("%s을(를) 죽였다." % def.name)
	Bus.npc_died.emit(id)
	Social.add_faction(def.get("faction", "citizens"), -30)

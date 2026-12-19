extends CharacterBody2D
class_name Player
## The nameless one. Action combat with stamina, dodge i-frames, block/parry, magic, interaction.
const SPEED := 74.0
var vis: CharVisual
var state := "move"          # move attack dodge hurt cast dead
var facing := Vector2.DOWN
var area := "outside"
var atk_t := 0.0
var atk_dur := 0.36
var combo := 0
var combo_window := 0.0
var hit_done := false
var dodge_t := 0.0
var dodge_dir := Vector2.ZERO
var iframes := 0.0
var blocking := false
var block_since := 0.0
var hurt_t := 0.0
var knock := Vector2.ZERO
var ward := 0.0
var ward_t := 0.0
var ward_spell := {}
var haste := 1.0
var cast_cd := 0.0
var _mouse_aim := false
var _step_t := 0.0
var _regen_block := 0.0
var dead_t := 0.0
var ward_fx: Sprite2D
var input_override := Vector2.ZERO   # used by automated tests
var auto := false
var gallop_override := false   # tests and shots: gallop without the key

func _ready() -> void:
	G.player = self
	collision_layer = 2; collision_mask = 1
	Bus.player_hit.connect(_bleed)
	night_eye = PointLight2D.new(); night_eye.texture = G.tex("fx/light"); night_eye.texture_scale = 1.6
	night_eye.color = Color(0.75, 0.72, 0.8); night_eye.energy = 0.0; night_eye.position = Vector2(0, -10); add_child(night_eye)
	var cs := CollisionShape2D.new(); var sh := CircleShape2D.new(); sh.radius = 4.5
	cs.shape = sh; cs.position = Vector2(0, -3); add_child(cs)
	vis = CharVisual.new(); add_child(vis)
	ward_fx = Sprite2D.new(); ward_fx.texture = G.tex("fx/ward"); ward_fx.position = Vector2(0, -10); ward_fx.visible = false
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; ward_fx.material = m
	add_child(ward_fx)
	refresh_look()
	Bus.inventory_changed.connect(refresh_look)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

func refresh_look() -> void:
	vis.setup(current_look())
	vis.set_weapon(Inv.weapon().get("weapon", {}).get("sprite", ""))

## What the player looks like right now: armour (or a garment picked in the wardrobe), its dye, the hat, the hair.
static func dye_key() -> String:
	var wear: String = str(P.look.get("wear", ""))
	if wear != "" and Inv.has(wear) and DB.item(wear).has("armor"): return wear
	return str(Inv.equip.armor)

func current_look(override := {}) -> Dictionary:
	var outfit := "rags"
	var a := Inv.armor_item()
	if not a.is_empty(): outfit = a.armor.outfit
	var body := P.race
	if body == "human" and P.look.get("skin", 0) == 1: body = "human2"
	var key := dye_key()
	if key != "" and key != str(Inv.equip.armor): outfit = DB.item(key).armor.outfit
	var hat_item: String = str(Inv.equip.get("hat", ""))
	var hat: String = str(DB.item(hat_item).get("hat", "")) if hat_item != "" and Inv.has(hat_item) else ""
	var lk := {"body":body,"outfit":outfit,"hair":P.look.get("hair","short"),"hair_color":P.look.get("hair_color","brown"),"hat":hat,
		"dye":P.look.get("dyes", {}).get(key, [])}
	for k in ["sex", "eyes", "eye_color"]:
		if P.look.has(k): lk[k] = P.look[k]
	lk.merge(override, true)
	return lk

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: _mouse_aim = true
	elif e is InputEventKey and e.pressed and e.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D]: _mouse_aim = false

func aim_dir() -> Vector2:
	if _mouse_aim and not auto:
		var v := get_global_mouse_position() - (global_position + Vector2(0, -10))
		if v.length() > 4: return v.normalized()
	return facing

func move_input() -> Vector2:
	if auto: return input_override
	if G.modal_open(): return Vector2.ZERO
	return Input.get_vector("left", "right", "up", "down")

func _physics_process(delta: float) -> void:
	if not P.alive:
		if state != "dead": _enter_dead()
		dead_t += delta
		velocity = Vector2.ZERO
		return
	_tick_timers(delta)
	match state:
		"move": _st_move(delta)
		"attack": _st_attack(delta)
		"dodge": _st_dodge(delta)
		"hurt": _st_hurt(delta)
		"cast": _st_cast(delta)
	velocity += knock
	knock = knock.move_toward(Vector2.ZERO, 600 * delta)
	move_and_slide()
	var a: String = G.world.area_at(global_position) if G.world else "outside"
	if a != area:
		area = a
		if area != "outside" and Stable.riding: Stable.dismount()
		Bus.area_changed.emit(area)

## Riding: the horse is drawn behind you, you sit in the saddle (the "sit" frame), and the horse's _fg overlay —
## its body below the saddle, and from the front its head — is drawn over your legs. The saddle bobs with the gait and
## the horse speeds up and slows down instead of starting and stopping dead.
var _horse_spr: Sprite2D
var _horse_fg: Sprite2D
var _horse_shadow: Sprite2D
var _horse_coat := ""
var _ride_anim := 0.0
var _ride_vel := Vector2.ZERO
var _ride_heading := Vector2.RIGHT
var _ride_step := 0
func set_riding(on: bool, h: Dictionary) -> void:
	if on:
		_horse_coat = Horse.coat_of(h)
		if _horse_spr == null:
			_horse_shadow = Sprite2D.new(); _horse_shadow.texture = G.tex("fx/shadow_big"); _horse_shadow.position = Vector2(0, -1); _horse_shadow.scale = Vector2(1.1, 0.8); _horse_shadow.modulate.a = 0.55; _horse_shadow.show_behind_parent = true
			add_child(_horse_shadow); move_child(_horse_shadow, 0)
			_horse_spr = Sprite2D.new(); _horse_spr.show_behind_parent = true; _horse_spr.offset = Vector2(0, -20); add_child(_horse_spr); move_child(_horse_spr, 1)
			_horse_fg = Sprite2D.new(); _horse_fg.offset = Vector2(0, -20); add_child(_horse_fg)
		_horse_spr.visible = true; _horse_fg.visible = true; _horse_shadow.visible = true
		vis.shadow.visible = false; vis.cast_on = false
		_ride_vel = Vector2.ZERO
		_ride_heading = Vector2(1 if facing.x >= 0 else -1, 0) if absf(facing.x) >= absf(facing.y) else facing
		_ride_pose("stand")
	else:
		if _horse_spr: _horse_spr.visible = false; _horse_fg.visible = false; _horse_shadow.visible = false
		vis.position = Vector2.ZERO; vis.cast_on = true; vis.shadow.visible = true; vis.play("idle")

func _ride_pose(gait: String) -> void:
	if _horse_spr == null: return
	var p := Horse.pose(_ride_heading, gait, _ride_anim)
	_horse_spr.texture = Horse.atlas(_horse_coat, p.cell); _horse_spr.flip_h = p.flip
	_horse_fg.texture = Horse.atlas(_horse_coat, p.cell, true); _horse_fg.flip_h = p.flip
	# the rider faces the way the horse does, sits on the saddle and rises and falls with it
	if p.side: vis.set_dir_vec(Vector2(-1 if p.flip else 1, 0))
	else: vis.set_dir_vec(Vector2(0, 1 if p.cell.y == 1 else -1))
	vis.play("sit"); vis.speed_scale = 1.0
	var rx := 0.0
	if p.side: rx = 2.0 if p.flip else -2.0
	vis.position = Vector2(rx, -15 + int(p.bob))
	_horse_shadow.scale = Vector2(1.25, 0.8) if p.side else Vector2(0.8, 1.0)

## One physics step on horseback. Returns nothing; sets velocity.
func _ride_step_move(v: Vector2, delta: float) -> void:
	var gallop: bool = ((Input.is_action_pressed("run") and not auto) or gallop_override) and v != Vector2.ZERO and Stable.stamina > 1.0
	var top: float = SPEED * Stable.speed_mul(gallop)
	var want := v * top
	var acc := 170.0 if gallop else 140.0
	if v == Vector2.ZERO: acc = 220.0
	_ride_vel = _ride_vel.move_toward(want, acc * delta)
	# turning: the horse swings round rather than snapping (a little drift into the new heading)
	if v != Vector2.ZERO and _ride_vel.length() > 10.0 and _ride_vel.normalized().dot(v) < -0.2: _ride_vel *= 0.9
	velocity = _ride_vel
	var spd := _ride_vel.length()
	Stable.tick_ride(delta, spd > 8.0, gallop)
	if spd > 4.0:
		var hd := _ride_vel if v == Vector2.ZERO else v
		_ride_heading = hd.normalized(); facing = _ride_heading
	var gait := "stand"
	var walk_top: float = SPEED * Stable.speed_mul(false)
	if spd > walk_top * 1.08: gait = "gallop"
	elif spd > 6.0: gait = "walk"
	var rate := 0.0
	if gait == "gallop": rate = clampf(spd / 150.0, 0.6, 1.4) * 12.0
	elif gait == "walk": rate = clampf(spd / walk_top, 0.35, 1.2) * 8.0
	var before := int(_ride_anim)
	_ride_anim += delta * rate
	if int(_ride_anim) != before and gait != "stand":
		_ride_step += 1
		if gait == "gallop" or _ride_step % 2 == 0: Sfx.play("step", 0.2, -9.0 if gait == "gallop" else -13.0)
		if gait == "gallop" and area == "outside" and int(_ride_anim) % 2 == 0:
			var wet: bool = Clock.weather == "rain"
			FX.particles(global_position + Vector2(-_ride_heading.x * 12.0, -1), Color(0.55, 0.6, 0.7, 0.8) if wet else Color(0.45, 0.38, 0.3, 0.7), 4, 26.0, 0.4)
	_ride_pose(gait)

func _tick_timers(delta: float) -> void:
	iframes = max(0.0, iframes - delta)
	cast_cd = max(0.0, cast_cd - delta)
	combo_window = max(0.0, combo_window - delta)
	_regen_block = max(0.0, _regen_block - delta)
	if ward_t > 0.0:
		ward_t -= delta
		ward_fx.visible = true; ward_fx.rotation += delta * 2
		if ward_t <= 0.0 or ward <= 0.0:
			ward = 0.0; ward_t = 0.0; ward_fx.visible = false; haste = 1.0
	if _regen_block <= 0.0 and state != "dodge":
		var r := P.stamina_regen() * (0.35 if blocking else 1.0)
		P.stamina = min(P.max_stamina(), P.stamina + r * delta)
	if P.hp < P.max_hp() and not Clock.is_night():
		P.hp = min(P.max_hp(), P.hp + 0.15 * delta * (1.0 + P.stat("con") * 0.05))

func _st_move(delta: float) -> void:
	var v := move_input()
	blocking = (Input.is_action_pressed("block") and not G.modal_open()) if not auto else blocking
	var spd := SPEED * P.move_mul() * haste
	if Stable.riding:
		_ride_step_move(v, delta)
		return
	var running := (Input.is_action_pressed("run") and not auto) and v != Vector2.ZERO and P.stamina > 1.0 and not blocking
	if running:
		spd *= 1.6
		P.stamina -= 9.0 * delta
		_regen_block = 0.4
	if blocking: spd *= 0.45
	velocity = v * spd
	if v != Vector2.ZERO:
		facing = v.normalized()
		vis.set_dir_vec(v)
		vis.play("walk")
		# gait tied to ground speed so feet don't skate: 8 frames ≈ two strides
		vis.speed_scale = clamp(spd / 60.0, 0.6, 2.2)
		_step_t -= delta * vis.speed_scale
		if _step_t <= 0.0:
			_step_t = 4.0 / 12.0
			Sfx.play("step", 0.15, -14.0)
			if (running or Clock.weather == "rain") and area == "outside":
				var wet: bool = Clock.weather == "rain"
				FX.particles(global_position + Vector2(randf_range(-2, 2), -1), Color(0.55, 0.6, 0.7, 0.8) if wet else Color(0.45, 0.38, 0.3, 0.7), 3 if not wet else 4, 22.0, 0.35)
	else:
		vis.play("idle"); vis.speed_scale = 1.0
	if blocking:
		vis.set_dir_vec(aim_dir())
		vis.tint(0.25, Color(0.6, 0.8, 1.0))
	elif vis.mat.get_shader_parameter("flash") == 0.25:
		vis.tint(0.0)

func _input_actions() -> void:
	pass

func _unhandled_key_input(_e: InputEvent) -> void:
	pass

func _process(_delta: float) -> void:
	_update_night_eye()
	if not P.alive or G.modal_open() or auto: return
	if Input.is_action_just_pressed("block"):
		block_since = Time.get_ticks_msec() / 1000.0
	if not Input.is_action_pressed("block") and blocking:
		blocking = false; vis.tint(0.0)
	if Input.is_action_just_pressed("horse"): Stable.whistle()
	if Input.is_action_just_pressed("senses"): Life.senses()
	if Stable.riding and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("cast")): Stable.dismount(); return
	if Input.is_action_just_pressed("attack") and not (get_viewport().gui_get_hovered_control() != null and get_viewport().gui_get_hovered_control().mouse_filter == Control.MOUSE_FILTER_STOP):
		try_attack()
	if Input.is_action_just_pressed("dodge"): try_dodge()
	if Input.is_action_just_pressed("cast"): try_cast()
	if Input.is_action_just_pressed("next_spell"): Magic.cycle()
	if Input.is_action_just_pressed("interact"): try_interact()
	if Input.is_action_just_pressed("drink"): try_drink()
	if Input.is_action_just_pressed("fish"): FishingUI.open()
	for i in 4:
		if Input.is_action_just_pressed("q%d" % (i + 1)): use_quick(i)

# ---------------------------------------------------------------- combat
func try_attack() -> void:
	if state == "attack" and combo_window <= 0.0 and atk_t < atk_dur * 0.65: return
	if state not in ["move", "attack"]: return
	var w := Inv.weapon().get("weapon", {"dmg":2,"speed":1.2,"reach":16,"stamina":8})
	var cost := float(w.get("stamina", 10))
	if P.stamina < cost * 0.5:
		Bus.say("스태미나 부족", "bad"); return
	P.stamina -= cost; _regen_block = 0.6
	combo = (combo + 1) if (state == "attack" or combo_window > 0.0) and combo < 3 else 1
	state = "attack"; atk_t = 0.0; hit_done = false
	atk_dur = 0.34 / float(w.get("speed", 1.0)) * (1.25 if combo == 3 else 1.0)
	facing = aim_dir()
	vis.set_dir_vec(facing)
	vis.play("attack", true); vis.speed_scale = 0.36 / atk_dur
	var ang := facing.angle()
	var s := -1.0 if combo % 2 == 1 else 1.0
	vis.swing(ang - 1.6 * s, ang + 1.2 * s, atk_dur * 0.5)
	Sfx.play("swing")
	velocity = facing * 50.0

func _st_attack(delta: float) -> void:
	atk_t += delta
	velocity = velocity.move_toward(Vector2.ZERO, 400 * delta)
	if not hit_done and atk_t >= atk_dur * 0.35:
		hit_done = true
		_do_hit()
	if atk_t >= atk_dur:
		state = "move"; combo_window = 0.28
		vis.speed_scale = 1.0

func _do_hit() -> void:
	var w := Inv.weapon().get("weapon", {"dmg":2,"reach":16})
	var reach := float(w.get("reach", 18)) + (4.0 if combo == 3 else 0.0)
	var origin := global_position + Vector2(0, -8)
	var dmg := P.melee_power() * (1.6 if combo == 3 else 1.0)
	FX.slash(origin + facing * 10, facing.angle(), combo == 3)
	var hit_any := false
	for m in G.world.monsters:
		if not is_instance_valid(m) or m.dead: continue
		var to: Vector2 = (m.global_position + Vector2(0, -6)) - origin
		if to.length() <= reach + m.radius and (to.length() < 8 or facing.angle_to(to) < 1.25 and facing.angle_to(to) > -1.25):
			m.take_hit(dmg * randf_range(0.9, 1.1), facing, 120.0 if combo < 3 else 220.0)
			hit_any = true
			Inv.wear(Inv.equip.weapon, 0.5)
	for n in G.world.npcs.values():
		if not is_instance_valid(n) or not n.alive or n.away: continue
		var to2: Vector2 = (n.global_position + Vector2(0, -6)) - origin
		if to2.length() <= reach + 5 and abs(facing.angle_to(to2)) < 1.1:
			n.take_hit(dmg, facing)
			hit_any = true
	for e in G.world.interactables:
		if e.kind == "practice" and e.area == area and origin.distance_to(e.pos + Vector2(0, -10)) < reach + 10:
			Prof.add_xp("hunter", 0.15, "str")
			FX.particles(e.pos + Vector2(0, -12), Color(0.9, 0.8, 0.5), 5)
			if is_instance_valid(e.get("node")):
				var nd: Node2D = e.node
				var tw := nd.create_tween(); tw.tween_property(nd, "rotation", 0.15, 0.05); tw.tween_property(nd, "rotation", 0.0, 0.15)
			hit_any = true
	if hit_any:
		G.hitstop(0.045 if combo < 3 else 0.08)
		FX.shake(1.5 if combo < 3 else 3.0, 0.1)

func try_dodge() -> void:
	if state not in ["move", "attack"]: return
	if P.stamina < 16:
		Bus.say("스태미나 부족", "bad"); return
	P.stamina -= 18; _regen_block = 0.5
	var v := move_input()
	dodge_dir = v.normalized() if v != Vector2.ZERO else facing
	state = "dodge"; dodge_t = 0.0; iframes = 0.26
	vis.play("walk", true); vis.speed_scale = 2.5
	vis.modulate.a = 0.7
	Sfx.play("dodge")
	FX.particles(global_position, Color(0.8, 0.75, 0.6), 4, 30, 0.3)

func _st_dodge(delta: float) -> void:
	dodge_t += delta
	var k: float = 1.0 - dodge_t / 0.32
	velocity = dodge_dir * 210.0 * max(0.2, k) * P.move_mul()
	if dodge_t >= 0.32:
		state = "move"; vis.modulate.a = 1.0; vis.speed_scale = 1.0

func try_cast() -> void:
	if state != "move" or cast_cd > 0.0: return
	if Magic.active == "":
		Bus.say("아는 마법이 없다. 도서관의 기초 마법서를 읽어보자.", "info"); return
	var s := Magic.spell(Magic.active)
	var cost := float(s.cost)
	if P.mana < cost:
		Bus.say("마력 부족", "bad"); return
	P.mana -= cost
	cast_cd = 0.45
	state = "cast"; atk_t = 0.0
	facing = aim_dir(); vis.set_dir_vec(facing); vis.play("attack", true)
	var power := P.spell_power() * float(Inv.weapon().get("weapon", {}).get("spell_mul", 1.0))
	var el: String = s.element
	Prof.add_xp("mage", 0.6 + float(s.level) * 0.03, "wil")
	Social.add_fame(0, "mage")
	Social.fame_tags["mage"] = float(Social.fame_tags.get("mage", 0)) + 0.02
	match s.form:
		"bolt":
			var b := Projectile.new()
			b.setup(true, facing, float(s.speed), float(s.dmg) * power, el, s)
			G.world.entities.add_child(b)
			b.global_position = global_position + Vector2(0, -10) + facing * 8
			Sfx.play("magic")
		"nova":
			FX.burst(global_position + Vector2(0, -8), el, float(s.radius) / 16.0)
			Sfx.play("nova")
			FX.shake(2.5, 0.15)
			for m in G.world.monsters:
				if is_instance_valid(m) and not m.dead and m.global_position.distance_to(global_position) <= float(s.radius):
					m.take_hit(float(s.dmg) * power, (m.global_position - global_position).normalized(), float(s.get("knock", 120)), s)
		"ward":
			ward = float(s.absorb) * power; ward_t = float(s.time); ward_spell = s
			haste = float(s.get("haste", 1.0))
			ward_fx.modulate = {"arcane":Color(0.7,0.6,1),"fire":Color(1,0.6,0.3),"frost":Color(0.6,0.9,1),"wind":Color(0.6,1,0.7)}.get(el, Color.WHITE)
			Sfx.play("ward")

func _st_cast(delta: float) -> void:
	atk_t += delta; velocity = Vector2.ZERO
	if atk_t > 0.25: state = "move"

## Called by monsters/NPCs. Returns true if the hit landed.
func receive_hit(dmg: float, from_dir: Vector2, attacker: Node = null) -> bool:
	if not P.alive or iframes > 0.0 or state == "dodge": return false
	var to_att := -from_dir
	if blocking and P.stamina > 0.0 and abs(aim_dir().angle_to(to_att)) < 1.3:
		var now := Time.get_ticks_msec() / 1000.0
		if now - block_since <= 0.2:
			# parry: perfect timing negates and staggers
			Bus.say("패링!", "good")
			Sfx.play("parry")
			FX.burst(global_position + Vector2(0, -10) + to_att * 8, "frost", 0.6)
			G.hitstop(0.12); FX.shake(3, 0.12)
			if attacker and attacker.has_method("stun"): attacker.stun(1.4)
			Prof.add_xp("hunter", 0.8, "dex")
			return false
		P.stamina -= dmg * 1.6; _regen_block = 0.6
		Sfx.play("block")
		FX.particles(global_position + Vector2(0, -10) + to_att * 6, Color(1, 0.9, 0.5), 5)
		knock = from_dir * 80
		dmg *= 0.25
		if P.stamina <= 0.0:
			blocking = false; Bus.say("가드 붕괴!", "bad")
			dmg *= 3.0
	if ward > 0.0:
		var ab: float = min(ward, dmg); ward -= ab; dmg -= ab
		FX.burst(global_position + Vector2(0, -10), ward_spell.get("element", "magic"), 0.5)
		if ward_spell.get("slow_attackers", false) and attacker and attacker.has_method("slow"): attacker.slow(0.5, 2.0)
		if ward_spell.get("burn_attackers", false) and attacker and attacker.has_method("burn"): attacker.burn(3.0)
		if dmg <= 0.0: return true
	var dealt := P.damage(dmg)
	FX.number(global_position, str(int(round(dealt))), Color(1, 0.4, 0.35))
	vis.flash(Color(1, 0.3, 0.3), 0.18)
	Sfx.play("hurt")
	FX.shake(3.5, 0.18)
	G.hitstop(0.06)
	FX.particles(global_position + Vector2(0, -8), Color(0.7, 0.1, 0.15), 6)
	knock = from_dir * 160
	iframes = 0.45
	if P.alive and state != "dodge":
		state = "hurt"; hurt_t = 0.0; vis.play("hurt", true)
	return true

func _st_hurt(delta: float) -> void:
	hurt_t += delta; velocity = Vector2.ZERO
	if hurt_t > 0.22: state = "move"

func _enter_dead() -> void:
	state = "dead"; dead_t = 0.0
	vis.play("dead", true)
	Sfx.play("die")
	blocking = false

# ---------------------------------------------------------------- interaction
func nearest_interactable() -> Dictionary:
	var best := {}; var bd := 1e9
	var me := global_position
	for e in G.world.interactables:
		if e.area != area: continue
		var d: float = me.distance_to(e.pos)
		if d <= float(e.get("r", 18)) + 6 and d < bd:
			bd = d; best = e
	for n in G.world.npcs.values():
		if not is_instance_valid(n) or not n.alive or n.away or n.area != area: continue
		var d2: float = me.distance_to(n.global_position)
		var r := 54.0 if n.at_counter else 22.0
		if d2 <= r and d2 < bd + 4:
			bd = d2; best = {"kind":"npc","npc":n,"label":n.def.name,"pos":n.global_position}
	for m in G.world.monsters:
		if is_instance_valid(m) and m.dead and m.observable and me.distance_to(m.global_position) < 22 and m.global_position.distance_to(me) < bd:
			bd = me.distance_to(m.global_position); best = {"kind":"observe","mon":m,"label":"%s 사체 관찰" % m.def.name,"pos":m.global_position}
	if best.is_empty() and area == "outside":
		var tr := Life.tree_near(me)
		if tr: best = {"kind":"shake","node":tr,"label":"나무를 흔든다","pos":tr.position}
	return best

func try_interact() -> void:
	if state != "move": return
	var e := nearest_interactable()
	if e.is_empty(): return
	Interact.run(e)

func try_drink() -> void:
	var water: bool = G.world.is_water_near(global_position, 22)
	if not water:
		for e in G.world.interactables:
			if e.kind == "well" and e.area == area and e.pos.distance_to(global_position) < 30: water = true
	if water:
		P.drink(24)
		Sfx.play("drink")
		Bus.say("물을 마셨다. 목이 시원하다.", "good")
		if Inv.has("waterskin"): pass
		return
	if Inv.has("waterskin"):
		Inv.use("waterskin")
	else:
		Bus.say("근처에 물이 없다. 강이나 우물을 찾자.", "info")

func use_quick(i: int) -> void:
	var id: String = Inv.quick[i]
	if id == "" or not Inv.has(id): return
	Inv.use(id)

var night_eye: PointLight2D
## Eyes adjust to the dark: a faint radius of sight outdoors at night so fights stay readable.
func _update_night_eye() -> void:
	var nf := Clock.night_factor() if area == "outside" else 0.0
	night_eye.enabled = nf > 0.05
	night_eye.energy = nf * (0.62 if Science.has_invention("lantern") else 0.42)

func _bleed(amount: float) -> void:
	if amount >= 4.0 and is_inside_tree(): FX.blood(global_position, amount >= 12.0)

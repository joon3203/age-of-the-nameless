extends CharacterBody2D
class_name Monster
## Data-driven monster. AI styles: hop (slime), lunge (wolf), charge (boar), fighter (goblin), caster (wisp), drift (practice).
## Every attack is telegraphed (red tint + windup pose) so deaths are readable, not random.
var id := ""
var def: Dictionary
var zone := ""
var hp := 10.0
var max_hp := 10.0
var dead := false
var state := "idle"
var t := 0.0
var cool := 0.0
var home := Vector2.ZERO
var wander_to := Vector2.ZERO
var target_pos := Vector2.ZERO
var atk_dir := Vector2.ZERO
var knock := Vector2.ZERO
var stun_t := 0.0
var slow_mul := 1.0
var slow_t := 0.0
var burn_t := 0.0
var aggro := false
var radius := 6.0
var observable := false
var observed := false
var spr: Sprite2D
var cv: CharVisual
var mat: ShaderMaterial
var hpbar: Node2D
var size_ := 32
var frame_t := 0.0
var _hit_this_attack := false
var corpse_t := 0.0
var _orbit := 1.0
var poise_dmg := 0.0

func setup(mid: String, z: String) -> void:
	id = mid; def = DB.mon(mid); zone = z
	max_hp = float(def.hp) * (1.0 + WS.danger() * 0.03); hp = max_hp
	size_ = int(def.get("size", 32))
	radius = float(def.get("radius", 5.0 if size_ <= 32 else 10.0))   # hitbox is data, not sprite size
	_orbit = 1.0 if randf() < 0.5 else -1.0

func _ready() -> void:
	collision_layer = 4; collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new(); var sh := CircleShape2D.new(); sh.radius = radius * 0.8
	cs.shape = sh; cs.position = Vector2(0, -3); add_child(cs)
	mat = ShaderMaterial.new(); mat.shader = preload("res://assets/shaders/flash.gdshader")
	if def.sheet == "humanoid":
		cv = CharVisual.new(); add_child(cv); cv.setup(def.look); cv.set_weapon(def.get("weapon", ""))
		if def.has("scale"): cv.scale = Vector2.ONE * float(def.scale)
		mat = cv.mat
	else:
		var sh2 := Sprite2D.new(); sh2.texture = G.tex("fx/shadow_big" if size_ > 32 else "fx/shadow"); sh2.position = Vector2(0, -1)
		if def.get("fly", false): sh2.scale = Vector2(0.6, 0.6)
		add_child(sh2)
		spr = Sprite2D.new(); spr.texture = G.tex(def.sheet); spr.hframes = 8; spr.vframes = 2
		spr.offset = Vector2(0, -size_ / 2.0 + 4); spr.material = mat
		if def.get("fly", false):
			spr.offset.y -= 6
			var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			spr.material = m
			var l := PointLight2D.new(); l.texture = G.tex("fx/light"); l.texture_scale = 0.35; l.color = Color(0.6, 0.5, 1); l.energy = 0.9; l.position = Vector2(0, -16)
			add_child(l)
		add_child(spr)
	hpbar = Node2D.new(); hpbar.position = Vector2(0, -size_ + 6 if size_ > 32 else -24); hpbar.visible = false; hpbar.z_index = 8
	add_child(hpbar)
	hpbar.draw.connect(_draw_hp)
	wander_to = global_position

func _draw_hp() -> void:
	var w := 18.0 if size_ <= 32 else 30.0
	hpbar.draw_rect(Rect2(-w / 2 - 1, -1, w + 2, 4), Color(0.05, 0.03, 0.08))
	hpbar.draw_rect(Rect2(-w / 2, 0, w * clamp(hp / max_hp, 0, 1), 2), Color(0.85, 0.25, 0.25) if not def.get("boss", false) else Color(0.8, 0.3, 0.9))

func _set_frame(f: int) -> void:
	if spr: spr.frame = f

func _face(v: Vector2) -> void:
	if spr and abs(v.x) > 0.1: spr.flip_h = v.x < 0
	if cv: cv.set_dir_vec(v)

func player_dist() -> float:
	if G.player == null or not P.alive or G.player.area != "outside": return 1e9
	return global_position.distance_to(G.player.global_position)

func _physics_process(delta: float) -> void:
	if dead:
		corpse_t += delta
		if corpse_t > 90.0: _remove()
		return
	t += delta; frame_t += delta
	cool = max(0.0, cool - delta)
	if slow_t > 0.0:
		slow_t -= delta
		if slow_t <= 0.0: slow_mul = 1.0
	if burn_t > 0.0:
		burn_t -= delta
		if int(burn_t * 2) != int((burn_t + delta) * 2):
			_apply_dmg(1.5, Vector2.ZERO, 0, true)
			FX.particles(global_position + Vector2(0, -8), Color(1, 0.5, 0.2), 3, 30, 0.4)
	if stun_t > 0.0:
		stun_t -= delta
		velocity = knock; knock = knock.move_toward(Vector2.ZERO, 500 * delta)
		_set_frame(8)
		move_and_slide()
		return
	var spd := float(def.speed) * slow_mul
	var pd := player_dist()
	var pp: Vector2 = G.player.global_position if G.player else global_position
	if def.get("practice", false):
		_drift(delta, spd); return
	if not aggro:
		var ag := float(def.aggro) * (0.6 if Clock.is_night() and not def.get("fly", false) else 1.0)
		if def.get("neutral", false): ag = 46.0
		if pd < ag: _aggro()
	elif pd > float(def.aggro) * 2.4 or global_position.distance_to(home) > 520:
		aggro = false; state = "idle"
	match state:
		"idle": _idle(delta, spd)
		"chase": _chase(delta, spd, pd, pp)
		"windup": _windup(delta, pp)
		"attack": _attack(delta, spd)
		"recover":
			velocity = velocity.move_toward(Vector2.ZERO, 300 * delta)
			_anim_idle()
			if t > 0.5: state = "chase"; t = 0.0
		"flee":
			velocity = (global_position - pp).normalized() * spd * 1.1
			_face(velocity); _anim_move()
			if pd > 220: _remove()
	velocity += knock
	knock = knock.move_toward(Vector2.ZERO, 500 * delta)
	move_and_slide()
	if hpbar.visible: hpbar.queue_redraw()

func _aggro() -> void:
	aggro = true; state = "chase"; t = 0.0
	if def.get("pack", false):
		for m in G.world.monsters:
			if is_instance_valid(m) and m != self and not m.dead and m.id == id and m.global_position.distance_to(global_position) < 160:
				if not m.aggro: m.aggro = true; m.state = "chase"
		if randf() < 0.5: Sfx.play("howl", 0.1, -6)

func _anim_idle() -> void:
	if cv: cv.play("idle"); return
	_set_frame(int(frame_t * 3) % 2)
func _anim_move() -> void:
	if cv: cv.play("walk"); return
	_set_frame(2 + int(frame_t * 9) % 4)

func _idle(delta: float, spd: float) -> void:
	if global_position.distance_to(wander_to) < 4 or t > 4.0:
		t = 0.0
		wander_to = home + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		if randf() < 0.5: wander_to = global_position
	var v := wander_to - global_position
	if v.length() > 4:
		velocity = v.normalized() * spd * 0.35; _face(v); _anim_move()
	else:
		velocity = Vector2.ZERO; _anim_idle()

func _drift(delta: float, spd: float) -> void:
	if global_position.distance_to(wander_to) < 4 or t > 2.0:
		t = 0.0; wander_to = home + Vector2(randf_range(-50, 50), randf_range(-30, 30))
	velocity = (wander_to - global_position).normalized() * spd
	_anim_move(); move_and_slide()

func _chase(delta: float, spd: float, pd: float, pp: Vector2) -> void:
	var to := pp - global_position
	var reach := float(def.reach)
	if float(hp) / max_hp < float(def.get("flee_hp", 0.0)):
		state = "flee"; return
	match def.ai:
		"caster":
			# keep mid range and strafe
			var want := 90.0
			var v := to.normalized() * (1.0 if pd > want + 20 else (-1.0 if pd < want - 20 else 0.0))
			v += to.normalized().orthogonal() * 0.6 * _orbit
			velocity = v.normalized() * spd
			_face(to); _anim_move()
			if cool <= 0.0 and pd < reach + 20: _start_windup(pp)
		_:
			if pd > reach:
				velocity = to.normalized() * spd
				if def.ai == "lunge" and pd < reach * 1.8:
					velocity = (to.normalized() + to.normalized().orthogonal() * 0.7 * _orbit).normalized() * spd * 0.7
			else:
				velocity = velocity.move_toward(Vector2.ZERO, 400 * delta)
				if cool <= 0.0: _start_windup(pp)
			_face(to); _anim_move()
	if def.ai == "hop":
		# slimes move in bursts
		var ph := fmod(frame_t, 0.9)
		if ph > 0.45: velocity *= 0.1
		_set_frame(3 if ph < 0.45 else 0)

func _start_windup(pp: Vector2) -> void:
	state = "windup"; t = 0.0; poise_dmg = 0.0
	target_pos = pp
	atk_dir = (pp - global_position).normalized()
	_face(atk_dir)
	if cv: cv.play("idle")
	else: _set_frame(6)
	Sfx.play("growl" if def.ai in ["lunge", "charge"] else "windup", 0.15, -8)

func _windup(delta: float, pp: Vector2) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 500 * delta)
	var w := float(def.windup)
	# track the player for the first half; commit for the second half (readable dodge window)
	if t < w * 0.5:
		target_pos = pp; atk_dir = (pp - global_position).normalized(); _face(atk_dir)
	var pulse := 0.25 + 0.35 * (0.5 + 0.5 * sin(t * 30.0))
	if cv: cv.tint(pulse, Color(1, 0.15, 0.1))
	else: mat.set_shader_parameter("flash_color", Color(1, 0.15, 0.1)); mat.set_shader_parameter("flash", pulse)
	if t >= w:
		if cv: cv.tint(0.0)
		else: mat.set_shader_parameter("flash", 0.0)
		state = "attack"; t = 0.0; _hit_this_attack = false
		match def.ai:
			"caster":
				var b := Projectile.new()
				b.setup(false, atk_dir, 120.0, float(def.dmg), "magic")
				G.world.entities.add_child(b)
				b.global_position = global_position + Vector2(0, -14)
				Sfx.play("magic", 0.2, -6)
			"fighter":
				if cv:
					cv.play("attack", true); cv.swing(atk_dir.angle() - 1.4, atk_dir.angle() + 1.2, 0.15)
				Sfx.play("swing")

func _attack(delta: float, spd: float) -> void:
	var dur := 0.3
	match def.ai:
		"lunge":
			dur = 0.38
			velocity = atk_dir * 250.0 * (1.0 - t / dur * 0.5) * slow_mul
			_set_frame(7)
		"charge":
			dur = 0.85
			velocity = atk_dir * 235.0 * slow_mul
			_set_frame(2 + int(frame_t * 14) % 4)
			if get_slide_collision_count() > 0 and t > 0.1:
				# rammed a wall/tree: stunned, punishable
				stun(1.3); FX.shake(2, 0.1); Sfx.play("hit"); return
		"hop":
			dur = 0.42
			velocity = atk_dir * 150.0 * slow_mul
			_set_frame(7)
		"fighter":
			dur = 0.3
			velocity = atk_dir * 40.0
		"caster":
			dur = 0.2
			velocity = Vector2.ZERO
	# contact damage during the active part
	if not _hit_this_attack and def.ai != "caster" and G.player and P.alive:
		var hr := 14.0 + radius if def.ai != "fighter" else 22.0
		var to := (G.player.global_position - global_position)
		var in_arc = def.ai != "fighter" or to.normalized().dot(atk_dir) > 0.3
		if to.length() < hr and in_arc and (def.ai != "fighter" or t > 0.08):
			_hit_this_attack = true
			G.player.receive_hit(float(def.dmg) * (1.0 + WS.danger() * 0.02), atk_dir, self)
	if t >= dur:
		state = "recover"; t = 0.0; cool = float(def.cool) * randf_range(0.8, 1.3)
		velocity = velocity * 0.3

func stun(sec: float) -> void:
	if dead: return
	stun_t = sec; state = "chase"; t = 0.0
	if cv: cv.tint(0.0)
	else: mat.set_shader_parameter("flash", 0.0)
	FX.number(global_position, "기절", Color(1, 1, 0.5))

func slow(mul: float, sec: float) -> void:
	slow_mul = mul; slow_t = sec
func burn(sec: float) -> void:
	burn_t = max(burn_t, sec)

func take_hit(dmg: float, dir: Vector2, kb := 120.0, spell := {}) -> void:
	if dead: return
	if not aggro: _aggro()
	_apply_dmg(dmg, dir, kb)
	if spell.has("slow"): slow(float(spell.slow), 3.0)
	if spell.has("burn"): burn(float(spell.burn))
	# poise: damage taken during a windup accumulates; only a real burst (or a finisher) breaks it
	if state == "windup" and not def.get("boss", false):
		poise_dmg += dmg
		if poise_dmg > max_hp * float(def.get("poise", 0.45)):
			stun(0.5)

func _apply_dmg(dmg: float, dir: Vector2, kb: float, silent := false) -> void:
	hp -= dmg
	hpbar.visible = true; hpbar.queue_redraw()
	if not silent:
		knock = dir * kb * (0.4 if def.get("boss", false) else 1.0)
		if cv: cv.flash()
		else:
			mat.set_shader_parameter("flash_color", Color.WHITE); mat.set_shader_parameter("flash", 0.9)
			var tw := create_tween(); tw.tween_method(func(v): mat.set_shader_parameter("flash", v), 0.9, 0.0, 0.12)
		Sfx.play("hit")
		FX.particles(global_position + Vector2(0, -8), Color(0.5, 0.9, 0.5) if id.begins_with("slime") else Color(0.7, 0.12, 0.15), 6)
		if not id.begins_with("wisp") and randf() < 0.7: FX.blood(global_position, false, id.begins_with("slime"))
	FX.number(global_position, str(int(round(dmg))), Color(1, 0.95, 0.7))
	if hp <= 0.0: _die()

func _die() -> void:
	dead = true; state = "dead"
	collision_layer = 0
	hpbar.visible = false
	if cv: cv.play("dead"); cv.tint(0.0)
	elif spr: spr.frame = 10 if spr.vframes > 1 else 0
	if def.get("practice", false):
		FX.burst(global_position + Vector2(0, -10), "magic", 0.6); _remove(); return
	Sfx.play("kill")
	FX.particles(global_position + Vector2(0, -6), Color(0.9, 0.85, 0.7), 10, 80)
	if not id.begins_with("wisp"): FX.blood(global_position, true, id.begins_with("slime"))
	for l in def.loot:
		if randf() <= float(l[2]):
			var p := Pickup.new(); p.setup(l[0], int(l[1]))
			G.world.entities.add_child(p); p.global_position = global_position + Vector2(randf_range(-6, 6), randf_range(-4, 4))
	Prof.add_xp("hunter", float(def.xp), "str")
	if def.get("boss", false): Prof.bump("boss_kills"); Social.add_fame(4, "hero")
	observable = def.has("observe")
	Bus.monster_killed.emit(id, zone, global_position)
	if spr:
		var tw := create_tween(); tw.tween_property(spr, "modulate", Color(0.6, 0.6, 0.7), 1.0)

func _remove() -> void:
	G.world.monsters.erase(self)
	queue_free()

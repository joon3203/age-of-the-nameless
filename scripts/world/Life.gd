extends RefCounted
class_name Life
## Small pleasures of the day, in the spirit of a village life game: shake a tree and see what falls, dig where the
## ground is cracked, sit on a bench, make friends with the town's cats and dogs — plus the little bits of feedback
## that make it feel good (hearts, floating words, an "I got it!" banner with the thing's picture).

# ---------------------------------------------------------------- feedback
static var _banner_q: Array = []
static var _banner_busy := false

## A banner under the clock: the thing's icon and what you got, one after another.
static func got(id: String, n := 1, text := "") -> void:
	if G.hud == null: return
	_banner_q.append([id, n, text])
	if not _banner_busy: _next_banner()

static func _next_banner() -> void:
	if _banner_q.is_empty(): _banner_busy = false; return
	_banner_busy = true
	var b: Array = _banner_q.pop_front()
	var id: String = b[0]
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UIKit.box("pill_gold", 5)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UIKit.hbox(4); p.add_child(h)
	if id != "": h.add_child(UIKit.icon(id, 16))
	var t: String = b[2] if str(b[2]) != "" else ("%s%s을(를) 손에 넣었다!" % [DB.item_name(id), (" ×%d" % int(b[1])) if int(b[1]) > 1 else ""])
	h.add_child(UIKit.label(t, 11, Color(0.95, 0.88, 0.7)))
	G.hud.add_child(p)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	await G.hud.get_tree().process_frame
	if not is_instance_valid(p): _banner_busy = false; return
	p.position = Vector2((480 - p.size.x) / 2.0, 30); p.modulate.a = 0.0
	var tw := p.create_tween(); tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(p, "modulate:a", 1.0, 0.15); tw.parallel().tween_property(p, "position:y", 38.0, 0.15)
	tw.tween_interval(1.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): p.queue_free(); _next_banner())

## Words that float up from a spot in the world and fade.
static func pop(pos: Vector2, text: String, color := Color(1, 0.92, 0.7)) -> void:
	if G.world == null: return
	var l := UIKit.outlined(UIKit.label(text, 10, color, true)); l.position = pos + Vector2(-text.length() * 2.5, -30); l.z_index = 40
	G.world.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14, 0.9); tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.tween_callback(l.queue_free)

## A few hearts rising over someone.
static func hearts(pos: Vector2, n := 3) -> void:
	if G.world == null: return
	for i in n:
		var s := Sprite2D.new(); s.texture = G.tex("fx/heart"); s.position = pos + Vector2(randf_range(-8, 8), -24); s.z_index = 40; s.modulate.a = 0.0
		G.world.add_child(s)
		var tw := s.create_tween()
		tw.tween_interval(i * 0.15)
		tw.tween_property(s, "modulate:a", 1.0, 0.1)
		tw.parallel().tween_property(s, "position", s.position + Vector2(randf_range(-6, 6), -18), 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "modulate:a", 0.0, 0.25)
		tw.tween_callback(s.queue_free)

## Something drops from above to the player's feet, then the banner.
static func drop(from: Vector2, id: String, n := 1) -> void:
	Inv.add(id, n)
	if G.world == null: got(id, n); return
	var s := Sprite2D.new(); s.texture = G.icon(id); s.position = from; s.z_index = 30
	G.world.add_child(s)
	var to := G.player.global_position + Vector2(randf_range(-6, 6), -6)
	var tw := s.create_tween()
	tw.tween_property(s, "position", to, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(s, "position:y", to.y - 5, 0.1); tw.tween_property(s, "position:y", to.y, 0.1)
	tw.tween_property(s, "modulate:a", 0.0, 0.2)
	tw.tween_callback(s.queue_free)
	got(id, n)

# ---------------------------------------------------------------- dirt (Kingdom Come): the road leaves its mark
## 0 clean .. 100 filthy. Rises with time on the road and with fighting; a wash at a well or the river takes some off,
## a proper bath all of it. Dirty people are greeted coldly and their gifts count for less.
static func dirt() -> float: return float(WS.counter("dirt_x10")) / 10.0
static func add_dirt(d: float) -> void: WS.set_counter("dirt_x10", int(clamp(dirt() + d, 0.0, 100.0) * 10.0))
static func wash(to: float) -> void: WS.set_counter("dirt_x10", int(min(dirt(), to) * 10.0))
static func dirt_label() -> String:
	var d := dirt()
	return "" if d < 35 else ("꾀죄죄함" if d < 65 else "악취")
static func on_hour() -> void:
	if G.player == null: return
	if G.player.area == "outside": add_dirt(1.2 if Clock.weather != "rain" else 0.6)
	else: add_dirt(0.3)
## The social cost of dirt: how warmly people take what you say and give.
static func charm_mul() -> float:
	var d := dirt()
	return 1.0 if d < 35 else (0.8 if d < 65 else 0.55)

# ---------------------------------------------------------------- hunter's senses (the Witcher)
static var _senses_until := 0.0
## V: for a few seconds the world drains of colour and what matters glows — beasts in red, things to pick, dig or open
## in amber, the next goal in gold.
static func senses() -> void:
	if G.world == null or G.player == null: return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _senses_until: return
	_senses_until = now + 5.0
	Sfx.play("open", 0.0, -10)
	var sm: ShaderMaterial = G.hud.screen_fx.material
	var tw0 := G.hud.create_tween(); tw0.tween_method(func(v): sm.set_shader_parameter("grim", v), 1.0, 2.2, 0.25); tw0.tween_interval(4.0); tw0.tween_method(func(v): sm.set_shader_parameter("grim", v), 2.2, 1.0, 0.6)
	var me: Vector2 = G.player.global_position
	var marks := []
	for m in G.world.monsters:
		if is_instance_valid(m) and not m.dead and me.distance_to(m.global_position) < 520: marks.append([m.global_position + Vector2(0, -22), "◆", Color(1, 0.3, 0.25)])
	for e in G.world.interactables:
		if e.area != G.player.area or me.distance_to(e.pos) > 360: continue
		match str(e.kind):
			"gather", "dig": marks.append([e.pos + Vector2(0, -14), "✦", Color(1, 0.78, 0.35)])
			"steal", "inspect": marks.append([e.pos + Vector2(0, -16), "◇", Color(0.8, 0.8, 0.85)])
			"pet", "horse": marks.append([e.pos + Vector2(0, -20), "♥", Color(1, 0.6, 0.7)])
	var qt: Variant = Quests.target_pos("", false)
	if qt != null: marks.append([(qt as Vector2) + Vector2(0, -26), "★", Color(1, 0.88, 0.4)])
	for mk in marks:
		var l := UIKit.outlined(UIKit.label(mk[1], 13, mk[2])); l.position = mk[0] - Vector2(5, 8); l.z_index = 45; l.modulate.a = 0.0
		G.world.add_child(l)
		var tw := l.create_tween()
		tw.tween_property(l, "modulate:a", 1.0, 0.2); tw.tween_property(l, "position:y", l.position.y - 3, 0.6).set_trans(Tween.TRANS_SINE)
		tw.tween_property(l, "position:y", l.position.y, 0.6).set_trans(Tween.TRANS_SINE); tw.tween_interval(3.0); tw.tween_property(l, "modulate:a", 0.0, 0.5); tw.tween_callback(l.queue_free)
	var beasts := marks.filter(func(x): return x[1] == "◆").size()
	Bus.say("감각을 곤두세운다. %s" % ("짐승의 기척 %d — 붉은 표시." % beasts if beasts > 0 else "가까이 짐승의 기척은 없다."), "info")

# ---------------------------------------------------------------- shaking trees
static var shaken := {}   # tree instance id -> day it was shaken
const FRUIT := {"oak": "acorn", "pine": "pinecone", "birch": "cicada_shell", "olive": "olives", "palm": "feather", "poplar": "feather", "syl_tree": "wildflower", "cypress": "pinecone", "oak_dark": "acorn"}

## The tree (forest tree or a planted one) within reach of `pos`, if any.
static func tree_near(pos: Vector2) -> Sprite2D:
	var w := G.world
	if w == null: return null
	var bk := Vector2i(int(pos.x / 64), int(pos.y / 64))
	var best: Sprite2D = null; var bd := 15.0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for s in w.tree_buckets.get(bk + Vector2i(dx, dy), []) + w.prop_trees.get(bk + Vector2i(dx, dy), []):
				if not is_instance_valid(s) or s.has_meta("bush"): continue
				var d: float = pos.distance_to(s.position + Vector2(0, -2))
				if d < bd: bd = d; best = s
	return best

static func tree_kind(s: Sprite2D) -> String:
	var f := s.texture.resource_path.get_file().get_basename() if s.texture else ""
	for k in ["syl_tree", "oak_dark", "olive", "palm", "poplar", "cypress", "birch", "pine", "oak"]:
		if f.begins_with(k): return k
	return "oak"

static func shake(s: Sprite2D) -> void:
	var tw := s.create_tween()
	for k in [0.10, -0.09, 0.06, -0.03, 0.0]: tw.tween_property(s, "skew", k, 0.07)
	Sfx.play("pick", 0.15, -4)
	var key := s.get_instance_id()
	if int(shaken.get(key, -1)) == Clock.day():
		pop(s.position, "...", Color(0.7, 0.7, 0.7)); return
	shaken[key] = Clock.day()
	WS.bump("trees_shaken")
	var top := s.position + Vector2(randf_range(-8, 8), -float(s.texture.get_height()) * 0.6)
	var kind := tree_kind(s)
	var r := randf()
	if r < 0.22:
		pop(s.position, "바스락...", Color(0.75, 0.8, 0.7)); return
	elif r < 0.38: drop(top, "branch")
	elif r < 0.58:
		var f: String = FRUIT.get(kind, "acorn")
		if kind == "oak" and Regions.at_home() and randf() < 0.5: f = "apple"
		if kind == "olive" and randf() < 0.4: f = "figs"
		drop(top, f)
	elif r < 0.78:
		var pool := ["beetle_stag", "ladybug", "cicada_shell", "snail"]
		if Clock.is_night(): pool = ["moth_moon", "moth_moon", "beetle_stag", "firefly_jar"]
		if Regions.current == "sylvaren": pool.append("beetle_jewel")
		if Regions.current == "vespera": pool.append("cicada_shell")
		drop(top, pool[randi() % pool.size()])
	elif r < 0.86:
		var g := randi_range(2, 9); Inv.add_gold(g); Sfx.play("coin")
		got("coin_pouch", 1, "동전 %d닢이 떨어졌다!" % g)
	elif r < 0.93:
		drop(top, "wasp_nest")
		P.hp = max(1.0, P.hp - 8.0); P.stamina = max(0.0, P.stamina - 15.0)
		pop(G.player.global_position, "말벌이다!", Color(1, 0.5, 0.4)); Bus.say("말벌 떼가 쏟아져 나왔다! 따끔따끔하다.", "bad")
	else:
		drop(top, ["glass_bead", "old_coin", "feather", "ribbon_silk"][randi() % 4])
		Bus.say("새 둥지에서 반짝이는 것이 떨어졌다.", "good")

# ---------------------------------------------------------------- digging
const DIG := {
	"runheim": ["rune_shard", "arrowhead", "broken_amulet", "bone_dice", "old_coin", "fossil_shell"],
	"vespera": ["sea_glass", "glass_bead", "old_coin", "fossil_shell", "shell_pink", "ancient_key"],
	"aurelia": ["imperial_seal", "old_coin", "clay_idol", "arrowhead", "fossil_fern", "bone_dice"],
	"sylvaren": ["rune_shard", "fossil_fern", "broken_amulet", "glass_bead", "arrowhead"],
}

## Fresh cracks in the ground each morning, scattered round the town.
static func spawn_digs(w: Node) -> void:
	for e in w.interactables.filter(func(e): return e.kind == "dig"): w.remove_interactable(e)
	var tc := Vector2(w.wd.town.center[0], w.wd.town.center[1]); var tr := Vector2(w.wd.town.radii[0], w.wd.town.radii[1]) * 1.3
	var placed := 0; var tries := 0
	while placed < 6 and tries < 400:
		tries += 1
		var c := Vector2i(int(tc.x + w.rng.randf_range(-tr.x, tr.x)), int(tc.y + w.rng.randf_range(-tr.y, tr.y)))
		if not w._in(c.x, c.y) or w._blocked.has(c): continue
		var i: int = w._idx(c.x, c.y)
		if w.terr.water[i] or w.terr.cobble[i] or w.terr.dirt[i] or w.terr.farm[i]: continue
		var pos := Vector2(c.x * 16 + 8, c.y * 16 + 12)
		var s: Sprite2D = w._sprite(G.tex("env/dig_spot"), pos, w.flat)
		w.interactables.append({"kind": "dig", "pos": pos, "area": "outside", "label": "갈라진 땅", "node": s, "r": 14})
		placed += 1

static func dig(e: Dictionary) -> void:
	if not Inv.has("shovel"):
		Bus.say("땅이 갈라져 있다. 삽이 있으면 파 볼 수 있을 것 같다. (잡화점)", "info"); return
	Sfx.play("pick", 0.1, -2); Clock.advance(10); P.stamina = max(0.0, P.stamina - 8.0)
	G.world.remove_interactable(e)
	WS.bump("holes_dug")
	var r := randf()
	var pool: Array = DIG.get(Regions.current, DIG.runheim)
	if r < 0.58: drop(e.pos + Vector2(0, -10), pool[randi() % pool.size()])
	elif r < 0.72: drop(e.pos + Vector2(0, -10), "worm", 2)
	elif r < 0.86:
		var g := randi_range(4, 14); Inv.add_gold(g); Sfx.play("coin"); got("coin_pouch", 1, "누군가 묻어 둔 동전 %d닢!" % g)
	elif r < 0.95: pop(e.pos, "돌멩이뿐...", Color(0.7, 0.7, 0.7))
	else: drop(e.pos + Vector2(0, -10), ["ancient_key", "imperial_seal", "locket"][randi() % 3]); Bus.say("삽 끝에 무언가 단단한 것이 걸렸다!", "good")

# ---------------------------------------------------------------- benches
const BENCH_LINES := ["비둘기가 발치에서 부스러기를 찾는다.", "지나가는 사람들의 발소리가 일정하다.", "바람이 머리카락을 흩뜨린다.", "아이 둘이 뛰어가며 웃는다.",
	"어디선가 빵 굽는 냄새가 난다.", "구름이 천천히 지나간다.", "멀리서 종이 울린다.", "고양이가 옆에 앉았다가 금세 가 버린다."]
static func sit(_e: Dictionary) -> void:
	G.hud.fade_out_in(func():
		Clock.advance(30)
		P.stamina = min(P.max_stamina(), P.stamina + P.max_stamina() * 0.4); P.hp = min(P.max_hp(), P.hp + 4.0)
		WS.bump("bench_rests")
		Bus.say("잠시 벤치에 앉아 쉬었다. " + BENCH_LINES[randi() % BENCH_LINES.size()], "info"))

# ---------------------------------------------------------------- town animals
const PETS := {
	"runheim": [["cat_ginger", "plaza", "치즈"], ["cat_black", "market", "그을음"], ["dog_brown", "dock_square", "도토리"], ["cat_white", "harbor_square", "소금"]],
	"vespera": [["cat_ginger", "ves_plaza", "피코"], ["cat_white", "ves_quay", "스푸마"], ["cat_black", "ves_quay_east", "노테"]],
	"aurelia": [["dog_brown", "au_plaza", "루푸"], ["cat_ginger", "au_granary_front", "밀이"]],
	"sylvaren": [["fox_white", "syl_glade", "은방울"]],
}
static func spawn_pets(w: Node) -> void:
	for p in PETS.get(Regions.current, []):
		var at: Vector2 = w.anchors.get(p[1], w.anchors.get("plaza", Vector2.ZERO))
		var pet := Pet.new(); pet.setup(w, str(p[0]), str(p[2]), "%s_%s" % [Regions.current, p[2]], at)

static func pet_menu(e: Dictionary) -> void:
	var pet: Node = e.pet
	if not is_instance_valid(pet): return
	var food := ""
	for id in Inv.items:
		if str(id).begins_with("fish_") or id in ["meat", "meat_cooked", "crab_meat", "fish_dried", "sausage", "ham", "cheese"]: food = id; break
	if food == "":
		pat(pet); return
	var m := Modal.new(pet.pet_name, Vector2(220, 0)); G.hud.open_modal(m)
	m.text("%s이(가) 당신을 올려다본다." % pet.pet_name)
	m.option("쓰다듬는다", func(): m.close(); pat(pet))
	m.option("%s을(를) 준다" % DB.item_name(food), func(): m.close(); feed(pet, food))
	m.option("그만둔다", m.close)

static func pat(pet: Node) -> void:
	var key: String = "pet_day_" + str(pet.key)
	pet.react()
	if WS.counter(key) == Clock.day() + 1:
		pop(pet.global_position, "♪", Color(1, 0.8, 0.85)); return
	WS.set_counter(key, Clock.day() + 1)
	WS.bump("pet_" + pet.key)
	hearts(pet.global_position, 3)
	P.stamina = min(P.max_stamina(), P.stamina + 15.0)
	var aff: int = WS.counter("pet_" + str(pet.key))
	Bus.say("%s을(를) 쓰다듬었다. %s" % [pet.pet_name, pet.purr()], "good")
	# an old friend sometimes brings you something it found
	if aff >= 6 and randf() < 0.5:
		var gift: String = ["feather", "beetle_stag", "shell_pink", "old_coin", "ladybug", "acorn"][randi() % 6]
		drop(pet.global_position + Vector2(0, -12), gift)
		Bus.say("%s이(가) 무언가를 물어다 발치에 놓았다." % pet.pet_name, "good")

static func feed(pet: Node, food: String) -> void:
	Inv.remove(food)
	WS.bump("pet_" + pet.key); WS.bump("pet_" + pet.key)
	hearts(pet.global_position, 5)
	pet.follow(180.0)
	Bus.say("%s이(가) %s을(를) 맛있게 먹고 당신을 졸졸 따라온다." % [pet.pet_name, DB.item_name(food)], "good")

extends Node2D
class_name World
## Builds the town, forests and interiors from data/world.json + interiors.json, owns actors,
## pathfinding, portals, day/night lighting and spawners.
const T := 16
var W := 200
var H := 150
var IY0 := 0             # first tile row of the interiors band
var HT := 0              # total grid height incl. interiors
var IW := 0              # grid width needed by the interiors band
var wd: Dictionary
var terr := {}           # name -> PackedByteArray
var solid: PackedByteArray
var astar := AStarGrid2D.new()
var meta: Dictionary
var rng := RandomNumberGenerator.new()

var ground: Node2D
var flat: Node2D
var entities: Node2D
var fx_layer: Node2D
var static_body: StaticBody2D
var sight_body: StaticBody2D
var cmod: CanvasModulate
var cam: Camera2D
var weather_fx: Node2D

var buildings := {}      # id -> {door:Vector2, interior, rect:Rect2, name}
var interiors := {}      # id -> {rect:Rect2i (tiles), entry:Vector2, exit:Vector2, building, def}
var anchors := {}        # name -> Vector2 (world px)
var interactables: Array = []
var npcs := {}
var monsters: Array = []
var spawners: Array = []
var night_lights: Array = []
var steady_lights: Array = []    # lit day and night (room lamps, glow stones, festival lanterns): still only near the screen
var gather_nodes: Array = []
var approach_queue: Array = []
var house_props: Array = []
var trees: Array = []
var sway: ShaderMaterial
var snow_cover: ColorRect
var tree_buckets := {}
var prop_trees := {}       # planted trees (props), bucketed like the forest so they can be shaken
var _faded: Array = []

func _ready() -> void:
	G.world = self
	wd = DB.d.world
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/gen/world_meta.json"))
	DB.d["_icons"] = meta.icons
	W = int(wd.size[0]); H = int(wd.size[1])
	rng.seed = int(wd.seed)
	var prof := "--loadtime" in OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	for step in ["_make_layers", "_load_cache", "_paint_terrain", "_layout_interiors", "_build_tiles", "_build_buildings", "apply_home", "_build_props", "_build_walls", "_build_forest", "_save_cache", "_build_interiors", "_build_collision", "_setup_astar", "_setup_spawners", "_spawn_gatherables", "_spawn_npcs", "_spawn_folk", "_spawn_life", "_build_farm", "refresh_river", "apply_season"]:
		call(step)
		if prof:
			print("load %-20s %5d ms" % [step, Time.get_ticks_msec() - t0]); t0 = Time.get_ticks_msec()
	Bus.season_changed.connect(func(_s): apply_season())
	Bus.hour_passed.connect(_on_hour)
	Bus.day_passed.connect(_on_day)

# ------------------------------------------------------------------ layers
var shadow_mat: ShaderMaterial      # cast shadows of trees, props and people
var shadow_mat_b: ShaderMaterial    # buildings: shorter, so streets are not swallowed
var water_mat: ShaderMaterial
var wind_mat: ShaderMaterial
func _make_materials() -> void:
	shadow_mat = ShaderMaterial.new(); shadow_mat.shader = preload("res://assets/shaders/shadow.gdshader")
	shadow_mat_b = ShaderMaterial.new(); shadow_mat_b.shader = preload("res://assets/shaders/shadow.gdshader")
	water_mat = ShaderMaterial.new(); water_mat.shader = preload("res://assets/shaders/water.gdshader")
	wind_mat = ShaderMaterial.new(); wind_mat.shader = preload("res://assets/shaders/ground_wind.gdshader")

## A sprite's silhouette as its shadow on the ground (the sprite must be bottom-anchored like _sprite makes them).
func _cast(tex: Texture2D, pos: Vector2, building := false) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = tex; s.centered = false
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	s.position = pos; s.material = shadow_mat_b if building else shadow_mat
	flat.add_child(s)
	return s

func _make_layers() -> void:
	_make_materials()
	ground = Node2D.new(); ground.name = "Ground"; add_child(ground)
	flat = Node2D.new(); flat.name = "Flat"; add_child(flat)
	entities = Node2D.new(); entities.name = "Entities"; entities.y_sort_enabled = true; add_child(entities)
	fx_layer = Node2D.new(); fx_layer.name = "FX"; fx_layer.z_index = 10; add_child(fx_layer)
	static_body = StaticBody2D.new(); static_body.collision_layer = 1; static_body.collision_mask = 0; add_child(static_body)
	sight_body = StaticBody2D.new(); sight_body.collision_layer = 1 | 16; sight_body.collision_mask = 0; add_child(sight_body)
	cmod = CanvasModulate.new(); add_child(cmod)
	weather_fx = Node2D.new(); weather_fx.z_index = 30; add_child(weather_fx)

func _idx(x: int, y: int) -> int: return y * W + x
func _in(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < W and y < H

func _stamp(name_: String, cx: float, cy: float, r: float, v := 1) -> void:
	var a: PackedByteArray = terr[name_]
	for y in range(int(cy - r - 1), int(cy + r + 2)):
		for x in range(int(cx - r - 1), int(cx + r + 2)):
			if _in(x, y) and Vector2(x - cx, y - cy).length() <= r:
				a[_idx(x, y)] = v

func _stamp_line(name_: String, pts: Array, r: float) -> void:
	for i in range(pts.size() - 1):
		var a := Vector2(pts[i][0], pts[i][1]); var b := Vector2(pts[i + 1][0], pts[i + 1][1])
		var n := int(a.distance_to(b) * 2) + 1
		for k in range(n + 1):
			var p := a.lerp(b, float(k) / n)
			_stamp(name_, p.x, p.y, r)

func _paint_terrain() -> void:
	if not _cache.is_empty():
		terr = _cache.terr; return
	for n in ["forest", "dirt", "cobble", "sand", "farm", "water", "bridge", "dark", "isle"]:
		var a := PackedByteArray(); a.resize(W * H); terr[n] = a
	var noise := FastNoiseLite.new(); noise.seed = int(wd.seed); noise.frequency = 0.06
	var tc := Vector2(wd.town.center[0], wd.town.center[1]); var tr := Vector2(wd.town.radii[0], wd.town.radii[1])
	var dark_x := int(wd.forest.dark_from_x)
	var nof: Array = wd.get("no_forest", [])
	var opn: Array = wd.get("open", [])
	var moors: Array = wd.get("moors", [])
	for y in H:
		for x in W:
			var d := Vector2((x - tc.x) / tr.x, (y - tc.y) / tr.y).length()
			var n := noise.get_noise_2d(x, y)
			# the city and a ring of cleared fields around its walls stay open
			if d > 1.0 + n * 0.25 and not _in_rects(x, y, nof, 7.0 + n * 7.0) and not _in_rects(x, y, moors, n * 3.0) and not _in_rects(x, y, opn, 2.0 + n * 3.0):
				terr.forest[_idx(x, y)] = 1
			if x >= dark_x + int(n * 4): terr.dark[_idx(x, y)] = 1
			if _in_rects(x, y, moors, n * 3.0):
				terr.dark[_idx(x, y)] = 1
				# heath and bog: patches of bare black earth between the tussocks
				if noise.get_noise_2d(x * 2.3 + 40, y * 2.3) > 0.12: terr.dirt[_idx(x, y)] = 1
	_paint_sea(noise, nof + opn)
	var ec := Vector2(wd.elf_camp.center[0], wd.elf_camp.center[1])
	_stamp("forest", ec.x, ec.y, float(wd.elf_camp.r) + 1, 0)
	for cl in wd.get("clearings", []): _stamp("forest", float(cl[0]), float(cl[1]), float(cl[2]), 0)
	for f in wd.farm:
		for y in range(int(f[1]), int(f[1] + f[3])):
			for x in range(int(f[0]), int(f[0] + f[2])):
				terr.farm[_idx(x, y)] = 1
				terr.forest[_idx(x, y)] = 0
		_stamp("forest", f[0] + f[2] / 2.0, f[1] + f[3] / 2.0, max(f[2], f[3]) * 0.7, 0)
	# roads: dirt everywhere, cobble inside town bounds
	var cb: Array = wd.cobble_bounds
	var cobble_rect := Rect2i(cb[0], cb[1], cb[2], cb[3])
	for r in wd.roads:
		_stamp_line("dirt", r.pts, float(r.w) + 0.6)
	for r in wd.roads:
		_stamp_line("cobble", r.pts, float(r.w) - 0.2)
	var pz: Array = wd.plaza
	for y in range(int(pz[1]) - 1, int(pz[1] + pz[3]) + 1):
		for x in range(int(pz[0]) - 1, int(pz[0] + pz[2]) + 1):
			terr.dirt[_idx(x, y)] = 1
	for y in range(int(pz[1]), int(pz[1] + pz[3])):
		for x in range(int(pz[0]), int(pz[0] + pz[2])):
			terr.cobble[_idx(x, y)] = 1
	# fully paved town core (dense streets between building rows)
	for pr in wd.get("paved", []):
		for y in range(int(pr[1]), int(pr[1] + pr[3])):
			for x in range(int(pr[0]), int(pr[0] + pr[2])):
				terr.cobble[_idx(x, y)] = 1; terr.dirt[_idx(x, y)] = 1; terr.forest[_idx(x, y)] = 0
	for y in H:
		for x in W:
			var i := _idx(x, y)
			if terr.cobble[i] and not cobble_rect.has_point(Vector2i(x, y)): terr.cobble[i] = 0
			if terr.dirt[i]: terr.forest[i] = 0 if terr.forest[i] and _near_road(x, y) else terr.forest[i]
	# inside the walls the ground is trodden earth with a few stubborn patches of grass
	for r in wd.get("no_forest", []):
		for y in range(int(r[1]) + 1, int(r[1] + r[3]) - 1):
			for x in range(int(r[0]) + 1, int(r[0] + r[2]) - 1):
				if not _in(x, y): continue
				var i := _idx(x, y)
				if terr.farm[i]: continue
				if noise.get_noise_2d(x * 1.7, y * 1.7) < 0.22: terr.dirt[i] = 1
				terr.forest[i] = 0
	# water
	_stamp_line("sand", wd.river.pts, float(wd.river.bank))
	_stamp_line("water", wd.river.pts, float(wd.river.w))
	for p in wd.ponds:
		_stamp("sand", p[0], p[1], p[2] + 1.8); _stamp("water", p[0], p[1], p[2])
	for b in wd.bridges:
		for y in range(int(b.y), int(b.y + b.h)):
			for x in range(int(b.x), int(b.x + b.w)):
				terr.bridge[_idx(x, y)] = 1
	for y in H:
		for x in W:
			var i := _idx(x, y)
			if terr.water[i] or terr.sand[i]:
				terr.forest[i] = 0
			if terr.water[i]:
				terr.dirt[i] = 0; terr.cobble[i] = 0

## The southern sea and the Heimskar Isles: open water below a ragged coast, islands as noisy ellipses
## with sandy rims and patchy pine woods.
func _paint_sea(noise: FastNoiseLite, nof: Array) -> void:
	var sea: Dictionary = wd.get("sea", {})
	if sea.is_empty(): return
	var isles: Array = wd.get("isles", [])
	var calm: Array = sea.get("calm", [0, 0])
	var y0 := float(sea.y0)
	for y in range(max(0, int(y0) - 6), H):
		for x in W:
			var i := _idx(x, y)
			var n := noise.get_noise_2d(x * 0.7, y * 0.7)
			var coast := y0 + (0.0 if (x >= int(calm[0]) and x <= int(calm[1])) else n * 3.0)
			if y < coast:
				if y >= coast - 2.5: terr.sand[i] = 1
				continue
			var iv := 9.0
			for il in isles:
				var u := (x - float(il.c[0])) / float(il.r[0]); var v := (y - float(il.c[1])) / float(il.r[1])
				iv = min(iv, u * u + v * v)
			var edge := 1.0 + n * 0.22
			terr.forest[i] = 0; terr.dirt[i] = 0
			if iv < edge:
				terr.isle[i] = 1
				if iv > edge - 0.17: terr.sand[i] = 1
				elif noise.get_noise_2d(x * 1.3 + 90, y * 1.3) > 0.1 and not _in_rects(x, y, nof): terr.forest[i] = 1
				continue
			terr.water[i] = 1

func _near_road(x: int, y: int) -> bool:
	return true

func _in_rects(x: int, y: int, rects: Array, margin := 0.0) -> bool:
	for r in rects:
		if x >= float(r[0]) - margin and y >= float(r[1]) - margin and x < float(r[0]) + float(r[2]) + margin and y < float(r[1]) + float(r[3]) + margin: return true
	return false

# ------------------------------------------------------------------ interiors layout
func _layout_interiors() -> void:
	IY0 = H + 30   # well below the map so the 25-tile-tall view never shows the outside
	var cx := 2
	var cy := IY0 + 2
	var maxh := 0
	var rowh := 0
	for id in DB.d.interiors:
		var d: Dictionary = DB.d.interiors[id]
		if not Regions.here(d): continue          # another country's rooms are not built here
		if cx + int(d.w) > max(W, 240) - 2:
			# wrap: rows stay further apart than the 25-tile view
			cx = 2; cy += rowh + 30; rowh = 0
		var r := Rect2i(cx, cy, int(d.w), int(d.h))
		var door := Vector2((r.position.x + int(d.w) / 2) * T + 8, (r.end.y - 1) * T + 8)
		interiors[id] = {"rect":r,"entry":door + Vector2(0, -12),"exit":door,"def":d,"building":""}
		for a in d.anchors:
			anchors[a] = Vector2((r.position.x + d.anchors[a][0]) * T + 8, (r.position.y + d.anchors[a][1]) * T + 8)
		cx += int(d.w) + 48   # wider than the 45-tile view so neighbours never show
		rowh = max(rowh, int(d.h))
		maxh = max(maxh, cy + int(d.h) - IY0)
		IW = max(IW, cx + 2)
	HT = IY0 + maxh + 6
	for a in wd.anchors:
		anchors[a] = Vector2(wd.anchors[a][0] * T + 8, wd.anchors[a][1] * T + 8)

func area_at(pos: Vector2) -> String:
	if pos.y < IY0 * T: return "outside"
	var c := Vector2i(int(pos.x / T), int(pos.y / T))
	for id in interiors:
		if interiors[id].rect.grow(1).has_point(c): return id
	return "outside"

func area_rect(area: String) -> Rect2:
	if area == "outside": return Rect2(0, 0, int(wd.size[0]) * T, H * T)
	var r: Rect2i = interiors[area].rect
	return Rect2(r.position * T, r.size * T).grow(8)

# ------------------------------------------------------------------ load cache
## Terrain, ground tiles and the forest layout never change between runs of the same world, so they are computed
## once and stored: res://assets/gen/world_cache.bin is baked for release builds (`-- --bake-world`), and a copy in
## user:// covers anything else. Bump CACHE_VER whenever terrain/tile/forest generation code changes.
const CACHE_VER := 1
const CACHE_RES := "res://assets/gen/world_cache.bin"
const CACHE_USER := "user://world_cache.bin"
var _cache := {}
var _tile_layers: Array = []
var _forest_plan_used: Array = []
var use_cache := true

## Each region has its own key and its own file, so one country's terrain is never shown in another.
static func cache_key() -> String:
	var k := "%d|%s|%s|%s" % [CACHE_VER, FileAccess.get_md5(Regions.world_file()), FileAccess.get_md5("res://assets/gen/world_meta.json"), FileAccess.get_md5("res://assets/gen/tiles_meta.json")]
	return k if Regions.at_home() else k + "|" + Regions.current
static func cache_user() -> String:
	return CACHE_USER if Regions.at_home() else "user://world_cache_%s.bin" % Regions.current
static func cache_paths() -> Array:
	return [CACHE_RES, CACHE_USER] if Regions.at_home() else [cache_user()]

func _load_cache() -> void:
	_cache = {}
	if not use_cache or (G.test_mode and not "--use-cache" in OS.get_cmdline_user_args()): return
	var key := cache_key()
	for p in cache_paths():
		if not FileAccess.file_exists(p): continue
		var f := FileAccess.open_compressed(p, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if f == null: continue
		var d = f.get_var()
		if d is Dictionary and str(d.get("key", "")) == key:
			_cache = d; return

func cache_blob() -> Dictionary:
	var layers: Array = []
	for l in _tile_layers: layers.append(l.get_tile_map_data_as_array())
	return {"key": cache_key(), "terr": terr, "layers": layers, "plan": _forest_plan_used, "rng": rng.state}

func write_cache(path: String) -> bool:
	if _tile_layers.is_empty(): return false
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null: return false
	f.store_var(cache_blob()); f.close()
	return true

func _save_cache() -> void:
	if _cache.is_empty() and not G.test_mode and use_cache: write_cache(cache_user())
	_cache = {}

# ------------------------------------------------------------------ tiles
func _atlas(tex: Texture2D) -> TileSetAtlasSource:
	var s := TileSetAtlasSource.new(); s.texture = tex; s.texture_region_size = Vector2i(T, T)
	return s

func _new_layer(src: TileSetAtlasSource, offset := Vector2.ZERO) -> TileMapLayer:
	var ts := TileSet.new(); ts.tile_size = Vector2i(T, T)
	ts.add_source(src, 0)
	var l := TileMapLayer.new(); l.tile_set = ts; l.position = offset
	ground.add_child(l)
	return l

func _build_tiles() -> void:
	var gtex := G.tex("tiles_ground")
	var cached := not _cache.is_empty()
	var made: Array = []
	# base grass
	var gs := _atlas(gtex)
	for v in 8: gs.create_tile(Vector2i(v, 0))
	var base := _new_layer(gs); made.append(base)
	base.material = wind_mat
	for y in (0 if cached else H):
		for x in int(wd.size[0]):
			var v := 0 if rng.randf() < 0.55 else rng.randi_range(1, 7)
			base.set_cell(Vector2i(x, y), 0, Vector2i(v, 0))
	# dual-grid overlays, drawn in order
	var tm: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/gen/tiles_meta.json"))
	for name_ in ["forest", "farm", "dirt", "cobble", "sand"]:
		var row := int(tm.terrains[name_].row)
		var src := _atlas(gtex)
		for m in range(1, 20): src.create_tile(Vector2i(m, row))
		var l := _new_layer(src, Vector2(-8, -8)); made.append(l)
		if name_ in ["forest", "farm"]: l.material = wind_mat
		if not cached: _fill_dual(l, terr[name_], row)
	# water: 4-frame animation per mask
	var ws := _atlas(gtex)
	for m in range(1, 16):
		var c := Vector2i(m * 4, 6)
		ws.create_tile(c)
		ws.set_tile_animation_frames_count(c, 4)
		for f in 4: ws.set_tile_animation_frame_duration(c, f, 0.32)
	var wl := _new_layer(ws, Vector2(-8, -8)); made.append(wl)
	wl.material = water_mat
	for y in range(0 if cached else H + 1):
		for x in range(int(wd.size[0]) + 1):
			var m := _mask(terr.water, x, y)
			if m > 0: wl.set_cell(Vector2i(x, y), 0, Vector2i(m * 4, 6))
	# dark forest tint layer: darker grass via a separate modulated base
	# decor (flowers, tufts, pebbles) on plain grass
	var ds := _atlas(G.tex("tiles_decor"))
	for c in [Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(3,0),Vector2i(4,0),Vector2i(5,0),Vector2i(6,0),Vector2i(7,0),Vector2i(0,1),Vector2i(1,1),Vector2i(2,1),Vector2i(3,1),Vector2i(4,1),Vector2i(5,1)]:
		ds.create_tile(c)
	for k in 8: ds.create_tile(Vector2i(k, 2))
	var dl := _new_layer(ds); made.append(dl)
	for y in (0 if cached else H):
		for x in int(wd.size[0]):
			var i := _idx(x, y)
			if terr.cobble[i] and not terr.water[i]:
				var rc := rng.randf()
				if rc < 0.045:
					var dk := rng.randi_range(0, 7)
					if dk == 3 and rng.randf() < 0.7: dk = 4   # puddles are rare
					dl.set_cell(Vector2i(x, y), 0, Vector2i(dk, 2))
				continue
			if terr.water[i] or terr.cobble[i] or terr.dirt[i] or terr.farm[i] or terr.sand[i]: continue
			var r := rng.randf()
			if terr.forest[i]:
				if r < 0.05: dl.set_cell(Vector2i(x, y), 0, Vector2i(6 + rng.randi_range(0, 1), 0))
				elif r < 0.08: dl.set_cell(Vector2i(x, y), 0, Vector2i(2 + rng.randi_range(0, 1), 1))
				elif r < 0.095: dl.set_cell(Vector2i(x, y), 0, Vector2i(4 + rng.randi_range(0, 1), 1))
			else:
				if r < 0.035: dl.set_cell(Vector2i(x, y), 0, Vector2i(rng.randi_range(0, 3), 0))
				elif r < 0.10: dl.set_cell(Vector2i(x, y), 0, Vector2i(4 + rng.randi_range(0, 1), 0))
				elif r < 0.115: dl.set_cell(Vector2i(x, y), 0, Vector2i(rng.randi_range(0, 1), 1))
	if cached:
		for k in made.size(): made[k].set_tile_map_data_from_array(_cache.layers[k])
	else:
		_tile_layers = made
	# darken the far side of the river
	var shade := Polygon2D.new()
	var dx := float(wd.forest.dark_from_x) * T
	shade.polygon = PackedVector2Array([Vector2(dx, 0), Vector2(int(wd.size[0]) * T, 0), Vector2(int(wd.size[0]) * T, H * T), Vector2(dx, H * T)])
	shade.color = Color(0.1, 0.05, 0.2, 0.28)
	ground.add_child(shade)
	if wd.has("sea"):
		var cold := Polygon2D.new(); var cy0 := (float(wd.sea.y0) + 22.0) * T
		cold.polygon = PackedVector2Array([Vector2(0, cy0), Vector2(int(wd.size[0]) * T, cy0), Vector2(int(wd.size[0]) * T, H * T), Vector2(0, H * T)])
		cold.color = Color(0.55, 0.68, 0.95, 0.13)
		ground.add_child(cold)

func _mask(a: PackedByteArray, x: int, y: int) -> int:
	var m := 0
	if _on(a, x - 1, y - 1): m |= 1
	if _on(a, x, y - 1): m |= 2
	if _on(a, x - 1, y): m |= 4
	if _on(a, x, y): m |= 8
	return m

func _on(a: PackedByteArray, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= int(wd.size[0]) or y >= H: return false
	return a[_idx(x, y)] != 0

func _fill_dual(l: TileMapLayer, a: PackedByteArray, row: int) -> void:
	for y in range(H + 1):
		# rows with nothing above or below them have no edges to draw
		var r0 := (y - 1) * W; var r1 := y * W
		var e0 := y == 0 or a.slice(r0, r0 + W).count(1) == 0
		var e1 := y == H or a.slice(r1, r1 + W).count(1) == 0
		if e0 and e1: continue
		for x in range(W + 1):
			var m := 0
			if not e0:
				if x > 0 and a[r0 + x - 1]: m |= 1
				if x < W and a[r0 + x]: m |= 2
			if not e1:
				if x > 0 and a[r1 + x - 1]: m |= 4
				if x < W and a[r1 + x]: m |= 8
			if m == 0: continue
			var col := m
			if m == 15 and rng.randf() < 0.4: col = 16 + rng.randi_range(0, 3)
			l.set_cell(Vector2i(x, y), 0, Vector2i(col, row))

# ------------------------------------------------------------------ static objects
var _blocked := {}   # Vector2i -> true for astar

## Collision shapes are spread over one static body per 32x32-tile chunk: a single body holding thousands of
## shapes (every tree, the whole sea) made the physics engine's first step take tens of seconds.
var _bodies := {}
func _body_at(p: Vector2, sight: bool) -> StaticBody2D:
	var k := Vector3i(int(floor(p.x / 512.0)), int(floor(p.y / 512.0)), 1 if sight else 0)
	var b: StaticBody2D = _bodies.get(k)
	if b == null:
		b = StaticBody2D.new(); b.collision_mask = 0
		b.collision_layer = (1 | 16) if sight else 1
		add_child(b); _bodies[k] = b
	return b

## Tree trunks get their own per-chunk bodies, kept out of the physics space unless the player is near:
## thousands of trunk circles in the space made the first physics step take seconds. Far-away NPCs and monsters
## follow A* paths that already avoid trunks.
var _tree_bodies := {}
func _tree_body_at(p: Vector2) -> StaticBody2D:
	var k := Vector2i(int(floor(p.x / 512.0)), int(floor(p.y / 512.0)))
	var b: StaticBody2D = _tree_bodies.get(k)
	if b == null:
		b = StaticBody2D.new(); b.collision_mask = 0; b.collision_layer = 1
		b.process_mode = Node.PROCESS_MODE_DISABLED
		b.disable_mode = CollisionObject2D.DISABLE_MODE_REMOVE
		add_child(b); _tree_bodies[k] = b
	return b

var _trees_on := {}
func _stream_tree_bodies() -> void:
	var c: Vector2 = G.player.global_position if G.player else Vector2.ZERO
	var ck := Vector2i(int(floor(c.x / 512.0)), int(floor(c.y / 512.0)))
	var want := {}
	if G.player and G.player.area == "outside":
		for dy in range(-1, 2):
			for dx in range(-2, 3):
				var k := ck + Vector2i(dx, dy)
				if _tree_bodies.has(k): want[k] = true
	for k in _trees_on.keys():
		if not want.has(k):
			_tree_bodies[k].process_mode = Node.PROCESS_MODE_DISABLED; _trees_on.erase(k)
	for k in want:
		if not _trees_on.has(k):
			_tree_bodies[k].process_mode = Node.PROCESS_MODE_INHERIT; _trees_on[k] = true

func _block_rect_px(r: Rect2, sight := false) -> void:
	## sight=true also blocks witnesses' line of sight (walls, buildings); furniture does not.
	var cs := CollisionShape2D.new(); var sh := RectangleShape2D.new()
	sh.size = r.size; cs.shape = sh; cs.position = r.get_center()
	_body_at(cs.position, sight).add_child(cs)
	for y in range(int(floor(r.position.y / T)), int(ceil(r.end.y / T))):
		for x in range(int(floor(r.position.x / T)), int(ceil(r.end.x / T))):
			# only block cells mostly covered
			var cell := Rect2(x * T, y * T, T, T)
			var inter := cell.intersection(r)
			if inter.get_area() >= T * T * 0.4: _blocked[Vector2i(x, y)] = true

var _circles := {}   # radius -> one shared CircleShape2D
func _block_circle(p: Vector2, r: float) -> void:
	var cs := CollisionShape2D.new()
	if not _circles.has(r):
		var sh := CircleShape2D.new(); sh.radius = r; _circles[r] = sh
	cs.shape = _circles[r]; cs.position = p
	_tree_body_at(p).add_child(cs)
	_blocked[Vector2i(int(p.x / T), int(p.y / T))] = true

func _sprite(tex: Texture2D, pos: Vector2, parent: Node = null) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = tex; s.centered = false
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	s.position = pos
	(parent if parent else entities).add_child(s)
	return s

func _light(pos: Vector2, color: Color, scale_ := 1.0, energy := 1.0, always := false) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = G.tex("fx/light"); l.texture_scale = scale_; l.color = color; l.energy = energy
	l.position = pos
	l.set_meta("base", energy)
	add_child(l)
	if not always: night_lights.append(l)
	else: steady_lights.append(l)
	return l

var ambient: Ambient

func _build_buildings() -> void:
	ambient = Ambient.new(); add_child(ambient)
	for b in wd.buildings:
		var m: Dictionary = meta.buildings[b.sprite]
		var bottom := Vector2(float(b.x) * T + 8, (float(b.y) + 1) * T)
		var s := _sprite(G.tex("bld/" + b.sprite), bottom)
		var left: float = bottom.x - m.w / 2.0
		var top: float = bottom.y - m.h
		var depth: float = max(28.0, m.h * 0.55)
		_block_rect_px(Rect2(left + 4, bottom.y - depth, m.w - 8, depth - 2), true)
		var door := Vector2(left + float(m.door_x), bottom.y + 2)
		var inner: String = b.interior
		if inner == "" and interiors.has("home_" + b.id): inner = "home_" + b.id       # v0.23: a home you may (or may not) be let into
		buildings[b.id] = {"door":door,"interior":inner,"rect":Rect2(left, top, m.w, m.h),"name":b.name,"buyable":b.get("buyable", false),"sprite":s}
		if inner != "" and interiors.has(inner):
			interiors[inner].building = b.id
		anchors["door_" + b.id] = door + Vector2(0, 8)
		for sp in m.get("smoke", []): ambient.add_smoke(Vector2(left + float(sp[0]), top + float(sp[1])))
		_cast(s.texture, bottom + Vector2(0, -3), true)
		for i in range(min(3, m.lights.size())):
			var lp: Array = m.lights[i]
			var col := Color(1.0, 0.75, 0.45) if lp.size() < 3 else Color(0.6, 0.5, 1.0)
			_light(Vector2(left + lp[0], top + lp[1]), col, 0.8, 0.9)
		interactables.append({"kind":"door","pos":door + Vector2(0, 4),"building":b.id,"area":"outside","label":b.name,"r":14})
		if b.sprite == "barracks":
			interactables.append({"kind":"barracks_bed","pos":door + Vector2(18, 4),"building":b.id,"area":"outside","label":"병영 침상 (군인)","r":14})
		if b.get("buyable", false) or b.has("sale"):
			interactables.append({"kind":"buy_house","pos":door + Vector2(18, 6),"building":b.id,"area":"outside","label":"매물 안내문","r":14})

func _build_props() -> void:
	for p in wd.props:
		var name_: String = p[0]
		var m: Dictionary = meta.props.get(name_, {})
		if m.is_empty(): continue
		var pos := Vector2(float(p[1]) * T + 8, (float(p[2]) + 1) * T)
		var s := _sprite(G.tex("env/" + name_), pos)
		var r := float(m.get("r", 4))
		if r > 0: _block_circle(pos + Vector2(0, -4), r)
		if float(m.get("h", 0)) >= 14.0 and not m.get("flat", false) and not (name_ in ["bridge", "moonwell", "fountain", "longship", "ship"]): _cast(s.texture, pos + Vector2(0, -1))
		if m.has("light"):
			_light(Vector2(pos.x - m.w / 2.0 + m.light[0], pos.y - m.h + m.light[1]), Color(1, 0.8, 0.5), 1.5, 1.1)
		match name_:
			"well": interactables.append({"kind":"well","pos":pos,"area":"outside","label":"우물 (물 마시기)","r":22})
			"board": interactables.append({"kind":"board","pos":pos,"area":"outside","label":"의뢰 게시판","r":20})
			"dummy", "target": interactables.append({"kind":"practice","pos":pos,"area":"outside","label":"훈련용 허수아비","r":18,"node":s})
			"stall_red", "stall_blue": interactables.append({"kind":"steal","pos":pos,"area":"outside","label":"노점 물건","owner":"solveig","loot":[["apple",2],["bread",1]],"r":20})
			"ruin", "nest", "runestone", "barrow", "cave", "idol", "elf_statue": interactables.append({"kind":"inspect","pos":pos,"area":"outside","label":"살펴보기","what":name_,"r":24})
			"moonwell":
				interactables.append({"kind":"moonwell","pos":pos,"area":"outside","label":"달샘","r":26})
				_light(pos + Vector2(0, -8), Color(0.55, 0.8, 1.0), 0.9, 1.0, true)
			"fountain": interactables.append({"kind":"well","pos":pos,"area":"outside","label":"분수 (물 마시기)","r":26})
			"bench": interactables.append({"kind":"sit","pos":pos,"area":"outside","label":"벤치에 앉는다","r":16})
			"oak1", "oak2", "oak3", "birch", "olive", "palm", "poplar", "syl_tree", "cypress":
				# planted trees can be shaken like forest ones
				var bk := Vector2i(int(pos.x / 64), int(pos.y / 64))
				if not prop_trees.has(bk): prop_trees[bk] = []
				prop_trees[bk].append(s)
			"elf_lantern": _light(pos + Vector2(0, -22), Color(0.6, 1.0, 0.8), 0.6, 1.0)
			"bridge": pass
	# places of weight where a humanist can meditate
	for pl in DB.d.get("letters", {}).get("places", {}):
		if anchors.has(pl): interactables.append({"kind":"meditate","pos":anchors[pl],"area":"outside","label":"사색한다","r":26})
	# crows on the places of death
	var ci := 0
	for p in wd.props:
		var nm: String = p[0]
		if not (nm in ["gallows", "gibbet", "tree_dead"]): continue
		ci += 1
		if nm == "tree_dead" and ci % 3 != 0: continue
		var top: float = {"gallows": 52.0, "gibbet": 50.0, "tree_dead": 44.0}[nm]
		for k in (2 if nm == "gallows" else 1):
			var cr := Crow.new(); cr.position = Vector2(float(p[1]) * T + 8 + k * 14 - 6, (float(p[2]) + 1) * T - top)
			cr.z_index = 1; entities.add_child(cr)
	# bridge as flat sprite
	for b in wd.bridges:
		var bs := Sprite2D.new(); bs.texture = G.tex("env/bridge"); bs.centered = false
		bs.position = Vector2(float(b.x) * T, float(b.y) * T - 4)
		bs.scale = Vector2(float(b.w) * T / 96.0, (float(b.h) * T + 8) / 40.0)
		flat.add_child(bs)
	# elf camp: tents ~ use haystack/runestone/campfire light
	var ec := Vector2(wd.elf_camp.center[0], wd.elf_camp.center[1]) * T
	_light(ec, Color(1, 0.6, 0.3), 1.2, 1.0)
	_build_ships()
	_build_borders()
	interactables.append({"kind":"campfire","pos":ec,"area":"outside","label":"모닥불 (요리·휴식)","r":20})
	var fire := CPUParticles2D.new(); fire.position = ec; fire.amount = 16; fire.lifetime = 0.8
	fire.direction = Vector2(0, -1); fire.spread = 20; fire.initial_velocity_min = 10; fire.initial_velocity_max = 22
	fire.gravity = Vector2.ZERO; fire.color = Color(1, 0.6, 0.2); fire.texture = G.tex("fx/px")
	fire.color_ramp = Gradient.new(); fire.color_ramp.set_color(0, Color(1, 0.85, 0.3)); fire.color_ramp.set_color(1, Color(0.8, 0.2, 0.1, 0))
	entities.add_child(fire)
	# river edges: drink points are found procedurally (see near_water)

## Border stones where a road leaves the country (world.borders): a signpost, a place to arrive, a way to set out.
func _build_borders() -> void:
	for b in wd.get("borders", []):
		var pp := Vector2(float(b.x) * T + 8, float(b.y) * T + 8)
		_sprite(G.tex("env/signpost"), pp + Vector2(22, 10))
		anchors["border_" + str(b.id)] = pp + Vector2(0, 24)
		interactables.append({"kind":"border","pos":pp + Vector2(0, 8),"area":"outside","label":str(b.name),"route":str(b.route),"routes":b.get("routes", [b.route]),"r":22})

## Ships moored at the harbour piers: a sprite on the water and a boarding point at the pier's end.
func _build_ships() -> void:
	for sh in wd.get("ships", []):
		var bottom := Vector2(float(sh.x) * T + 8, (float(sh.y) + 1) * T)
		var s := _sprite(G.tex("env/%s" % str(sh.get("sprite", "ship"))), bottom)
		var bob := s.create_tween().set_loops()
		bob.tween_property(s, "position:y", bottom.y + 2.0, 1.6).set_trans(Tween.TRANS_SINE)
		bob.tween_property(s, "position:y", bottom.y, 1.6).set_trans(Tween.TRANS_SINE)
		_light(bottom + Vector2(-30, -70), Color(1, 0.75, 0.45), 0.8, 1.0)
		var pp := Vector2(float(sh.pier[0]) * T + 8, float(sh.pier[1]) * T + 8)
		anchors["pier_" + str(sh.id)] = pp
		interactables.append({"kind":"ship","pos":pp,"area":"outside","label":"%s에 오른다" % sh.name,"to":sh.to,"ship":sh.id,"route":str(sh.get("route", "")),"r":24})

## City walls from world.json: crenellated runs, round towers, gatehouses. Gates stay open to walk through.
func _build_walls() -> void:
	var wl: Dictionary = wd.get("walls", {})
	if wl.is_empty(): return
	var gates: Array = wl.get("gates", [])
	for sg in wl.segments:
		var a := Vector2(sg[0][0], sg[0][1]); var b := Vector2(sg[1][0], sg[1][1])
		var horiz: bool = abs(b.y - a.y) < 0.1
		var n := int(abs(b.x - a.x)) if horiz else int(abs(b.y - a.y))
		var i := 0
		while i < n:
			var p := a + (Vector2(i, 0) if horiz else Vector2(0, i))
			var in_gate := false
			for g in gates:
				var gp := Vector2(g.pos[0], g.pos[1])
				if horiz and g.side == "h" and abs(gp.y - p.y) < 0.5 and p.x + 2 > gp.x - 3.5 and p.x < gp.x + 3.5: in_gate = true
				if not horiz and g.side == "v" and abs(gp.x - p.x) < 0.5 and p.y + 2 > gp.y - 2.5 and p.y < gp.y + 2.5: in_gate = true
			if not in_gate:
				if horiz:
					var bottom := Vector2(p.x * T + 16, (p.y + 1) * T)
					_sprite(G.tex("env/wall_h"), bottom)
					_block_rect_px(Rect2(p.x * T, bottom.y - 22, 32, 22), true)
				else:
					var bottom := Vector2(p.x * T + 8, (p.y + 2) * T)
					var s := _sprite(G.tex("env/wall_v"), bottom)
					_block_rect_px(Rect2(p.x * T - 2, p.y * T, 20, 32), true)
			i += 2
	for g in gates:
		var gp := Vector2(g.pos[0], g.pos[1])
		if g.side == "h":
			var bottom := Vector2(gp.x * T + 8, (gp.y + 1) * T)
			_sprite(G.tex("env/gatehouse"), bottom)
			_block_rect_px(Rect2(bottom.x - 56, bottom.y - 30, 34, 30), true)
			_block_rect_px(Rect2(bottom.x + 22, bottom.y - 30, 34, 30), true)
			_light(bottom + Vector2(0, -60), Color(1, 0.7, 0.4), 1.2, 1.0)
		else:
			for dy in [-3.5, 3.5]:
				var tb := Vector2(gp.x * T + 8, (gp.y + dy + 1) * T)
				_sprite(G.tex("env/tower"), tb); _block_circle(tb + Vector2(0, -8), 16)
			_light(Vector2(gp.x * T + 8, gp.y * T), Color(1, 0.7, 0.4), 1.2, 1.0)
		anchors["gate_" + str(g.name)] = Vector2(gp.x * T + 8, gp.y * T + 8)
	for tw in wl.get("towers", []):
		var tb := Vector2(float(tw[0]) * T + 8, (float(tw[1]) + 1.5) * T)
		_sprite(G.tex("env/tower"), tb); _block_circle(tb + Vector2(0, -8), 16)
		_light(tb + Vector2(0, -38), Color(1, 0.7, 0.4), 0.7, 0.8)

func _build_forest() -> void:
	sway = ShaderMaterial.new(); sway.shader = preload("res://assets/shaders/sway.gdshader")
	var plan: Array = _cache.plan if not _cache.is_empty() else _forest_plan()
	if not _cache.is_empty(): rng.state = int(_cache.rng)
	_forest_plan_used = plan
	for t_ in plan:
		var kind: String = t_[0]
		var pos := Vector2(t_[1], t_[2])
		var sh := _cast(G.tex("env/" + kind), pos + Vector2(0, -2))
		var s := _sprite(G.tex("env/" + kind), pos)
		s.material = sway
		trees.append(s)
		var bk := Vector2i(int(pos.x / 64), int(pos.y / 64))
		if not tree_buckets.has(bk): tree_buckets[bk] = []
		tree_buckets[bk].append(s)
		s.set_meta("shadow", sh)
		if kind.begins_with("bush"): s.set_meta("bush", true)
		else: _block_circle(pos + Vector2(0, -3), 4.5)
		if t_.size() > 3:
			var rk := _sprite(G.tex("env/" + str(t_[3])), Vector2(t_[4], t_[5]))
			_block_circle(rk.position + Vector2(0, -3), 4)

## Where trees, bushes and the odd rock or log go: [kind, x, y] or [kind, x, y, rock, rx, ry]. Deterministic (seeded rng).
func _forest_plan() -> Array:
	var plan: Array = []
	var occ := {}
	for b in buildings.values():
		var r: Rect2 = b.rect
		for y in range(int(r.position.y / T) - 1, int(r.end.y / T) + 2):
			for x in range(int(r.position.x / T) - 1, int(r.end.x / T) + 1):
				occ[Vector2i(x, y)] = true
	var tc := Vector2(wd.town.center[0], wd.town.center[1])
	var moors: Array = wd.get("moors", [])
	# cells within two tiles of a road (computed once instead of a 5x5 scan per cell)
	var near_road := PackedByteArray(); near_road.resize(W * H)
	for y in H:
		var r := y * W
		if terr.dirt.slice(r, r + W).count(1) == 0: continue
		for x in W:
			if not terr.dirt[r + x]: continue
			for dy in range(-2, 3):
				var yy := y + dy
				if yy < 0 or yy >= H: continue
				for dx in range(-2, 3):
					var xx := x + dx
					if xx >= 0 and xx < W: near_road[yy * W + xx] = 1
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var i := y * W + x
			if terr.water[i] or terr.sand[i] or terr.dirt[i] or terr.farm[i] or terr.cobble[i] or near_road[i]: continue
			var c := Vector2i(x, y)
			if occ.has(c) or _blocked.has(c): continue
			var in_forest: bool = terr.forest[i] == 1
			if not in_forest and _in_rects(x, y, moors): continue
			var p := 0.0
			if in_forest:
				var d := Vector2(x, y).distance_to(tc)
				p = clamp(0.06 + d * 0.0014, 0.06, 0.16)
			else:
				p = 0.008
			if rng.randf() > p: continue
			var ok := true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if occ.has(Vector2i(x + dx, y + dy)): ok = false
			if not ok: continue
			occ[c] = true
			var dark: bool = terr.dark[i] == 1
			var kind: String
			var r2 := rng.randf()
			if terr.isle[i] == 1: kind = ("pine_dark" if dark else "pine1") if r2 < 0.62 else (("pine_dark" if r2 < 0.8 else "birch") if r2 < 0.9 else "bush1")
			elif dark: kind = "oak_dark" if r2 < 0.45 else ("oak_dark2" if r2 < 0.75 else ("pine_dark" if r2 < 0.9 else "bush_dark"))
			elif in_forest: kind = ["oak1","oak2","oak3","pine1","pine1","pine1","pine_dark","birch","bush1","bush2","oak1","bush_berry"][rng.randi_range(0, 11)]
			else: kind = ["oak1","bush1","bush2","birch"][rng.randi_range(0, 3)]
			var pos := Vector2(x * T + 8 + rng.randi_range(-4, 4), y * T + 14)
			var entry: Array = [kind, pos.x, pos.y]
			if in_forest and rng.randf() < 0.06 and not kind.begins_with("bush"):
				entry.append_array([["rock1","rock_moss","log","stump"][rng.randi_range(0, 3)], pos.x + rng.randi_range(-10, 10), pos.y + 14])
			plan.append(entry)
	return plan

	for k in tree_buckets:
		for t in tree_buckets[k]:
			t.visible = false
			var shd: Node2D = t.get_meta("shadow", null)
			if shd: shd.visible = false
	# map edge walls
	var mw := int(wd.size[0]) * T
	_block_rect_px(Rect2(-32, -32, mw + 64, 32)); _block_rect_px(Rect2(-32, H * T, mw + 64, 32))
	_block_rect_px(Rect2(-32, 0, 32, H * T)); _block_rect_px(Rect2(mw, 0, 32, H * T))

func _build_interiors() -> void:
	var src := _atlas(G.tex("tiles_interior"))
	for y in range(0, 1):
		for x in range(0, 9): src.create_tile(Vector2i(x, y))
	for x in range(0, 6):
		src.create_tile(Vector2i(x, 1)); src.create_tile(Vector2i(x, 2))
	var l := _new_layer(src)
	for id in interiors:
		var it: Dictionary = interiors[id]
		var d: Dictionary = it.def
		var r: Rect2i = it.rect
		for y in range(r.size.y):
			for x in range(r.size.x):
				var cell := r.position + Vector2i(x, y)
				if y < 2:
					l.set_cell(cell, 0, Vector2i(int(d.wall), 1 + y))
				else:
					var f: Array = d.floor if (x + y) % 2 == 0 or d.floor == d.floor_alt else d.floor_alt
					l.set_cell(cell, 0, Vector2i(int(f[0]), int(f[1])))
		var px := Rect2(r.position * T, r.size * T)
		# walls: top two rows + frame around
		_block_rect_px(Rect2(px.position.x, px.position.y, px.size.x, T * 2 - 4), true)
		_block_rect_px(Rect2(px.position.x - T, px.position.y - T, T, px.size.y + 2 * T), true)
		_block_rect_px(Rect2(px.end.x, px.position.y - T, T, px.size.y + 2 * T), true)
		var dx: float = it.exit.x
		_block_rect_px(Rect2(px.position.x - T, px.end.y, dx - 12 - (px.position.x - T), T))
		_block_rect_px(Rect2(dx + 12, px.end.y, px.end.x + T - dx - 12, T))
		_block_rect_px(Rect2(dx - 12, px.end.y + T, 24, T))
		# the room is boxed in by the tops of its side and front walls, so it reads as a room and not a floating floor
		var wall_top := Color(0.13, 0.10, 0.13); var wall_lip := Color(0.30, 0.24, 0.24); var wall_dark := Color(0.05, 0.03, 0.07)
		var wt := 6.0
		for rc in [Rect2(px.position.x - wt, px.position.y - wt, wt, px.size.y + 2 * wt), Rect2(px.end.x, px.position.y - wt, wt, px.size.y + 2 * wt),
				Rect2(px.position.x - wt, px.position.y - wt, px.size.x + 2 * wt, wt), Rect2(px.position.x - wt, px.end.y, px.size.x + 2 * wt, wt)]:
			var cr := ColorRect.new(); cr.color = wall_top; cr.position = rc.position; cr.size = rc.size; ground.add_child(cr)
		for rc in [Rect2(px.position.x - 1, px.position.y, 1, px.size.y), Rect2(px.end.x, px.position.y, 1, px.size.y), Rect2(px.position.x - 1, px.end.y, px.size.x + 2, 1)]:
			var lp := ColorRect.new(); lp.color = wall_lip; lp.position = rc.position; lp.size = rc.size; ground.add_child(lp)
		var frame := Line2D.new(); frame.width = 1; frame.default_color = wall_dark
		var o := Vector2(wt, wt)
		frame.points = PackedVector2Array([px.position - o, Vector2(px.end.x + wt, px.position.y - wt), px.end + o, Vector2(px.position.x - wt, px.end.y + wt), px.position - o])
		ground.add_child(frame)
		# soft shade where the floor meets the walls (deepest under the back wall)
		for k in 4:
			var sh := ColorRect.new(); sh.color = Color(0.05, 0.02, 0.08, [0.34, 0.22, 0.12, 0.06][k]); sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sh.position = Vector2(px.position.x, px.position.y + T * 2 + k * 2); sh.size = Vector2(px.size.x, 2); ground.add_child(sh)
		for k in 3:
			for sx in [px.position.x + k * 2, px.end.x - 2 - k * 2]:
				var sd := ColorRect.new(); sd.color = Color(0.05, 0.02, 0.08, [0.22, 0.12, 0.06][k]); sd.mouse_filter = Control.MOUSE_FILTER_IGNORE
				sd.position = Vector2(sx, px.position.y + T * 2); sd.size = Vector2(2, px.size.y - T * 2); ground.add_child(sd)
		# doormat
		var mat := ColorRect.new(); mat.color = Color(0.45, 0.28, 0.2); mat.size = Vector2(20, 6); mat.position = Vector2(dx - 10, px.end.y - 7)
		ground.add_child(mat)
		for p in d.props: _place_interior_prop(id, p[0], int(p[1]), int(p[2]))
		for st in d.get("seated", []):
			var sit := Sitter.new()
			sit.setup(id, Vector2((r.position.x + float(st[0])) * T + 8, (r.position.y + float(st[1])) * T + 12), str(st[2]), int(st[3]), str(st[4]) if st.size() > 4 else "day", rng.randi())
			entities.add_child(sit)
		for u in d.use:
			var up := Vector2((r.position.x + int(u.x)) * T + 8, (r.position.y + int(u.y)) * T + 8)
			var e: Dictionary = u.duplicate(); e.pos = up; e.area = id; e.r = 20
			e.label = u.label if u.has("label") else {"bed":"침대","cook":"불가에서 요리","steal":"보관함","board":"의뢰 게시판","lecture":"강의 듣기","podium":"연단 (논문 발표)","research":"연구 책상","study":"자료 열람","runes":"룬 서클 (조합 실험)","exam_hall":"시험장","pray":"제단","stone_table":"까마귀 길 놀이판"}.get(u.kind, u.kind)
			interactables.append(e)
		interactables.append({"kind":"exit","pos":it.exit,"area":id,"label":"밖으로","r":16})
		var lc: Array = d.get("light", [1, 1, 1])
		it.light = Color(lc[0], lc[1], lc[2])
	rebuild_house()

func _place_interior_prop(area: String, name_: String, tx: int, ty: int, parent: Node = null) -> Node2D:
	var r: Rect2i = interiors[area].rect
	var m: Dictionary = meta.props.get(name_, {})
	if m.is_empty():
		push_warning("prop missing " + name_); return null
	var tex := G.tex("env/" + name_)
	var tl := Vector2((r.position.x + tx) * T, (r.position.y + ty) * T)
	var s := Sprite2D.new(); s.texture = tex; s.centered = false
	s.position = tl + Vector2(0, m.h); s.offset = Vector2(0, -m.h)
	var flat_prop: bool = m.get("flat", false) or name_.begins_with("rug") or name_ == "runecircle"
	if flat_prop:
		s.position = tl; s.offset = Vector2.ZERO
		(parent if parent else flat).add_child(s)
	else:
		(parent if parent else entities).add_child(s)
	if m.has("solid"):
		var so: Array = m.solid
		_block_rect_px(Rect2(tl.x, tl.y + m.h - so[1], so[0], so[1]))
	if m.has("light"):
		_light(tl + Vector2(m.light[0], m.light[1]), Color(1, 0.7, 0.4), 0.7, 0.9, true)
	return s

## Player home furniture is rebuilt from Housing data whenever it changes.
func rebuild_house() -> void:
	for n in house_props:
		if is_instance_valid(n): n.queue_free()
	house_props.clear()
	interactables = interactables.filter(func(e): return not e.get("house", false))
	if not interiors.has("house_player"): return
	var hp_parent := Node2D.new(); hp_parent.y_sort_enabled = true; entities.add_child(hp_parent); house_props.append(hp_parent)
	var hflat := Node2D.new(); flat.add_child(hflat); house_props.append(hflat)
	var r: Rect2i = interiors.house_player.rect
	anchors["house_inside"] = Vector2((r.position.x + r.size.x / 2 - 2) * T + 8, (r.position.y + r.size.y - 3) * T + 8)
	interactables.append({"kind":"family_table","pos":anchors.house_inside + Vector2(28, -20),"area":"house_player","label":"식탁","r":20,"house":true})
	for f in Housing.furniture:
		var def: Dictionary = DB.d.furniture.items.get(f.id, {})
		if def.is_empty(): continue
		var m: Dictionary = meta.props.get(def.prop, {})
		var tex := G.tex("env/" + def.prop)
		var tl := Vector2((r.position.x + int(f.x)) * T, (r.position.y + int(f.y)) * T)
		var s := Sprite2D.new(); s.texture = tex; s.centered = false
		if def.get("flat", false):
			s.position = tl; hflat.add_child(s)
		else:
			s.position = tl + Vector2(0, m.h); s.offset = Vector2(0, -m.h); hp_parent.add_child(s)
		var center := tl + Vector2(m.w / 2.0, m.h - 6)
		if def.get("bed", false): interactables.append({"kind":"bed","pos":center,"area":"house_player","label":"내 침대","r":20,"house":true,"own":true})
		if def.get("study", false): interactables.append({"kind":"study","pos":center,"area":"house_player","label":"내 책장","r":20,"house":true})
		if def.get("research", false): interactables.append({"kind":"research","pos":center,"area":"house_player","label":"내 연구 책상","r":20,"house":true})
		if def.get("stash", false): interactables.append({"kind":"stash","pos":center,"area":"house_player","label":"보관함","r":20,"house":true})
		if def.get("wardrobe", false): interactables.append({"kind":"wardrobe","pos":center,"area":"house_player","label":"거울과 옷장","r":20,"house":true})
	# v0.24 extensions: a ledger to order them, and whatever has been built
	var at := func(dx: float, dy: float) -> Vector2: return Vector2((r.position.x + dx) * T + 8, (r.position.y + dy) * T + 8)
	interactables.append({"kind":"house_ledger","pos":at.call(1, r.size.y - 2),"area":"house_player","label":"증축 장부 (목수)","r":16,"house":true})
	var put := func(prop: String, p: Vector2, parent: Node) -> void:
		var spr := _sprite(G.tex("env/" + prop), p, parent)
	if Housing.has_ext("bath"):
		put.call("washtub", at.call(r.size.x - 2, 1) + Vector2(0, 8), hp_parent)
		interactables.append({"kind":"bath","pos":at.call(r.size.x - 2, 1),"area":"house_player","label":"욕조","r":18,"house":true})
	if Housing.has_ext("garden"):
		put.call("flowerbox", at.call(3, 0) + Vector2(0, 10), hp_parent); put.call("flowerbox", at.call(5, 0) + Vector2(0, 10), hp_parent)
		interactables.append({"kind":"house_garden","pos":at.call(4, 1),"area":"house_player","label":"창가 텃밭","r":18,"house":true})
	for ex in [["upstairs", "house_upstairs", "house_up_in", "계단 (위층 침실)", 7], ["cellar", "house_cellar", "house_cellar_in", "지하 저장고 문", 1], ["workshop", "house_workshop", "house_ws_in", "작업실 문", 4]]:
		if Housing.has_ext(ex[0]) and interiors.has(ex[1]):
			put.call({"upstairs": "stair_up", "cellar": "trapdoor", "workshop": "door_in"}[ex[0]], at.call(ex[4], 0) + Vector2(0, 14 if ex[0] != "cellar" else 22), hp_parent)
			interactables.append({"kind":"house_room","pos":at.call(ex[4], 1),"area":"house_player","label":ex[3],"to":ex[2],"r":16,"house":true})
			interactables.append({"kind":"house_room","pos":interiors[ex[1]].exit + Vector2(0, -6),"area":ex[1],"label":"아래층으로","to":"house_inside","r":16,"house":true})
	if Housing.has_ext("upstairs") and interiors.has("house_upstairs"):
		interactables.append({"kind":"bed","pos":anchors.house_up_in + Vector2(32, -24),"area":"house_upstairs","label":"넓은 침대","r":22,"house":true,"own":true})
	if Housing.has_ext("cellar") and interiors.has("house_cellar"):
		interactables.append({"kind":"stash","pos":anchors.house_cellar_in + Vector2(40, -20),"area":"house_cellar","label":"저장고 궤짝","r":20,"house":true})
	if Housing.has_ext("workshop") and interiors.has("house_workshop"):
		interactables.append({"kind":"workbench","pos":anchors.house_ws_in + Vector2(-32, -24),"area":"house_workshop","label":"모루와 작업대","r":22,"house":true})
	if Housing.has_ext("stable") and buildings.has(interiors.house_player.building):
		var door: Vector2 = buildings[interiors.house_player.building].door
		var sp: Vector2 = door + Vector2(46, 10)
		put.call("hay", sp + Vector2(-6, 0), hp_parent); put.call("trough", sp + Vector2(10, 4), hp_parent)
		interactables.append({"kind":"home_stable","pos":sp,"area":"outside","label":"집 마굿간","r":20,"house":true})

func _build_collision() -> void:
	# water cells (except bridges) are solid; merge horizontal runs
	for y in H:
		var x := 0
		while x < int(wd.size[0]):
			var i := _idx(x, y)
			if terr.water[i] and not terr.bridge[i]:
				var x0 := x
				while x < int(wd.size[0]) and terr.water[_idx(x, y)] and not terr.bridge[_idx(x, y)]: x += 1
				var cs := CollisionShape2D.new(); var sh := RectangleShape2D.new()
				sh.size = Vector2((x - x0) * T, T); cs.shape = sh
				cs.position = Vector2(x0 * T + (x - x0) * T / 2.0, y * T + T / 2.0)
				_body_at(cs.position, false).add_child(cs)
				for k in range(x0, x): _blocked[Vector2i(k, y)] = true
			else:
				x += 1

func _setup_astar() -> void:
	astar.region = Rect2i(0, 0, max(W, IW), HT)
	astar.cell_size = Vector2(T, T)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	# everything in the interior band except rooms is solid
	astar.fill_solid_region(Rect2i(0, IY0, astar.region.size.x, HT - IY0), true)
	for id in interiors:
		var r: Rect2i = interiors[id].rect
		astar.fill_solid_region(Rect2i(r.position.x, r.position.y + 2, r.size.x, r.size.y - 2), false)
	for c in _blocked:
		if astar.is_in_boundsv(c): astar.set_point_solid(c, true)
	# keep doors walkable
	for b in buildings.values():
		var c := Vector2i(int(b.door.x / T), int((b.door.y + 6) / T))
		if astar.is_in_boundsv(c): astar.set_point_solid(c, false)

func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := _nearest_free(Vector2i(int(from.x / T), int(from.y / T)))
	var b := _nearest_free(Vector2i(int(to.x / T), int(to.y / T)))
	if a.x < 0 or b.x < 0: return PackedVector2Array([to])
	var p := astar.get_point_path(a, b)
	var out := PackedVector2Array()
	for q in p: out.append(q + Vector2(T / 2.0, T / 2.0))
	if out.size() > 0: out[out.size() - 1] = to
	return out

func _nearest_free(c: Vector2i) -> Vector2i:
	if astar.is_in_boundsv(c) and not astar.is_point_solid(c): return c
	for r in range(1, 4):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if astar.is_in_boundsv(q) and not astar.is_point_solid(q): return q
	return Vector2i(-1, -1)

func is_water_near(pos: Vector2, r := 20.0) -> bool:
	for dy in [-r, 0.0, r]:
		for dx in [-r, 0.0, r]:
			var c := Vector2i(int((pos.x + dx) / T), int((pos.y + dy) / T))
			if _in(c.x, c.y) and terr.water[_idx(c.x, c.y)] and not terr.bridge[_idx(c.x, c.y)]: return true
	return false

func zone_at(pos: Vector2) -> Dictionary:
	var c := Vector2(pos.x / T, pos.y / T)
	if pos.y >= IY0 * T: return {"id":"town","safe":true}
	for z in wd.zones:
		var r := Rect2(z.rect[0], z.rect[1], z.rect[2], z.rect[3])
		if r.has_point(c): return z
	return {"id":"wild"}

# ------------------------------------------------------------------ farm
var farm_sprites := {}
func _build_farm() -> void:
	var pl: Array = DB.bal("farm", {}).get("plots", [])
	for i in pl.size():
		var pos := Vector2(float(pl[i][0]) * T + 8, (float(pl[i][1]) + 1) * T)
		var s := _sprite(G.tex("env/crop_turnip_0"), pos, flat)
		farm_sprites[i] = s
		interactables.append({"kind":"plot","pos":pos + Vector2(0, -6),"area":"outside","label":"밭","plot":i,"r":12})
	refresh_farm()

# ---------------------------------------------------------------- river incident visuals
var _river_fx: Array = []
func refresh_river() -> void:
	for n in _river_fx:
		if is_instance_valid(n): n.queue_free()
	_river_fx.clear()
	interactables = interactables.filter(func(e): return not e.get("river", false))
	interactables.append({"kind":"dock_work","pos":anchors.get("dock_crates", Vector2.ZERO),"area":"outside","label":"부두 짐 더미 (하역 일)","r":22,"river":true})
	interactables.append({"kind":"ferry_back","pos":anchors.get("far_bank", Vector2.ZERO),"area":"outside","label":"건너편 나루터","r":20,"river":true})
	if Cases.done("toll") and Cases.s.toll.by in ["support", "lapsed", "compromise"]:
		_river_fx.append(_sprite(G.tex("env/signpost"), anchors.get("dock_square", Vector2.ZERO) + Vector2(24, -12)))
	var oak_p: Vector2 = anchors.get("old_oak", Vector2.ZERO)
	interactables.append({"kind":"oak","pos":oak_p,"area":"outside","label":"오래된 참나무","r":22,"river":true})
	var bp: Vector2 = anchors.get("old_boat", Vector2.ZERO)
	interactables.append({"kind":"old_boat","pos":bp,"area":"outside","label":"강가의 낡은 배","r":22,"river":true})
	var hull := Polygon2D.new()
	hull.polygon = PackedVector2Array([bp + Vector2(-20, -4), bp + Vector2(20, -4), bp + Vector2(14, 5), bp + Vector2(-14, 5)])
	hull.color = Color(0.45, 0.3, 0.2) if WS.fact("boat_fixed") else Color(0.3, 0.22, 0.18)
	flat.add_child(hull); _river_fx.append(hull)
	var rim := Line2D.new(); rim.width = 2; rim.default_color = Color(0.6, 0.42, 0.28) if WS.fact("boat_fixed") else Color(0.22, 0.16, 0.13)
	rim.points = PackedVector2Array([bp + Vector2(-20, -4), bp + Vector2(20, -4)]); flat.add_child(rim); _river_fx.append(rim)
	if not WS.fact("boat_fixed"):
		for k in 3:
			var hole := Polygon2D.new(); var hc: Vector2 = bp + Vector2(-10 + k * 9, 0)
			hole.polygon = PackedVector2Array([hc + Vector2(-2, -1), hc + Vector2(2, -2), hc + Vector2(1, 2)]); hole.color = Color(0.08, 0.05, 0.06)
			flat.add_child(hole); _river_fx.append(hole)
	var rs: Vector2 = anchors.get("riverside", Vector2.ZERO)
	var src: Vector2 = anchors.get("river_source", Vector2.ZERO)
	interactables.append({"kind":"source","pos":src,"area":"outside","label":"상류의 웅덩이","r":22,"river":true})
	if not Incidents.active(): return
	interactables.append({"kind":"sludge","pos":rs + Vector2(16, 0),"area":"outside","label":"검게 변한 강가","r":20,"river":true})
	var r := RandomNumberGenerator.new(); r.seed = 77
	for base in [rs, src]:
		for i in 7:
			var p := Polygon2D.new()
			var c: Vector2 = base + Vector2(r.randf_range(-10, 44), r.randf_range(-40, 40))
			var pts := PackedVector2Array()
			var rad := r.randf_range(5, 11)
			for k in 9: pts.append(c + Vector2(cos(k * TAU / 9), sin(k * TAU / 9) * 0.55) * rad * r.randf_range(0.7, 1.2))
			p.polygon = pts; p.color = Color(0.13, 0.05, 0.18, 0.78)
			flat.add_child(p); _river_fx.append(p)
			var hl := Polygon2D.new(); hl.polygon = PackedVector2Array([c + Vector2(-2, -1), c + Vector2(1, -2), c + Vector2(2, 0)]); hl.color = Color(0.6, 0.3, 0.7, 0.6)
			flat.add_child(hl); _river_fx.append(hl)
	var nest := _sprite(G.tex("env/nest"), src + Vector2(0, 4)); nest.modulate = Color(0.75, 0.4, 0.9)
	_river_fx.append(nest)

# ---------------------------------------------------------------- festivals
var _fest_nodes: Array = []
func festival_decor(id: String, on: bool) -> void:
	for n in _fest_nodes:
		if is_instance_valid(n): n.queue_free()
	_fest_nodes.clear()
	interactables = interactables.filter(func(e): return not e.get("fest", false))
	if not on or not Regions.at_home(): return       # Runheim's festivals dress Runheim's streets only
	var add_booth := func(kind: String, label: String, pos: Vector2, sprite := ""):
		interactables.append({"kind":"fest","act":kind,"pos":pos,"area":"outside","label":label,"r":20,"fest":true})
		if sprite != "": _fest_nodes.append(_sprite(G.tex("env/" + sprite), pos + Vector2(0, 6)))
	var cols := [Color(1, 0.5, 0.4), Color(1, 0.85, 0.4), Color(0.5, 0.8, 1), Color(0.7, 1, 0.6)]
	if id == "river_festival":
		var rs: Vector2 = anchors.riverside; var eb: Vector2 = anchors.east_road
		# string lights along the bank
		for k in 12:
			var p: Vector2 = rs + Vector2(-60 + (k % 6) * 14, -70 + (k / 6) * 120 + (k % 2) * 6)
			var lr := ColorRect.new(); lr.color = cols[k % 4]; lr.size = Vector2(3, 4); lr.position = p; entities.add_child(lr); _fest_nodes.append(lr)
			_fest_nodes.append(_light(p, cols[k % 4], 0.35, 0.8, true))
		add_booth.call("lantern", "등불 노점", rs + Vector2(-40, -26), "stall_red")
		add_booth.call("contest", "낚시 대회 접수대", rs + Vector2(-44, 34), "stall_blue")
		add_booth.call("table", "나눔 식탁", anchors.old_boat + Vector2(-40, -20), "bench")
		add_booth.call("stage", "음유시인의 무대", eb + Vector2(0, -24), "")
		var stage := Polygon2D.new(); stage.polygon = PackedVector2Array([eb + Vector2(-26, -34), eb + Vector2(26, -34), eb + Vector2(26, -16), eb + Vector2(-26, -16)]); stage.color = Color(0.45, 0.3, 0.22)
		flat.add_child(stage); _fest_nodes.append(stage)
	else:
		var pz: Vector2 = anchors.plaza; var mk: Vector2 = anchors.market
		for k in 10:
			var a := Line2D.new(); a.width = 1; a.default_color = cols[k % 4]
			a.points = PackedVector2Array([pz + Vector2(-90 + k * 18, -40), pz + Vector2(-81 + k * 18, -34), pz + Vector2(-72 + k * 18, -40)])
			entities.add_child(a); _fest_nodes.append(a)
		add_booth.call("stall", "빈 가판 (대여)", pz + Vector2(-70, 20), "stall_red")
		add_booth.call("pie", "요리 대회 탁자", pz + Vector2(70, 20), "stall_blue")
		add_booth.call("suspect", "수상한 사람", mk + Vector2(30, 8), "")
		var sus := Sprite2D.new(); sus.texture = G.tex("chars/hair_hood_black"); sus.hframes = 16; sus.vframes = 3; sus.position = mk + Vector2(30, -12)
		entities.add_child(sus); _fest_nodes.append(sus)
		if not WS.fact("geir_lost_farm"): add_booth.call("geir", "게이르의 순무 가판", pz + Vector2(-20, 36), "stall_blue")
		else: add_booth.call("solveig_stall", "솔베이그의 농산물 가판", pz + Vector2(-20, 36), "stall_red")

func refresh_farm() -> void:
	for i in farm_sprites:
		var p := Farming.plot(i)
		var s: Sprite2D = farm_sprites[i]
		s.texture = G.tex("env/crop_%s_%d" % [p.crop, Farming.stage(i)]) if not p.is_empty() else G.tex("env/crop_turnip_0")
		s.modulate = Color(1, 1, 1) if Farming.can_use(i) else Color(0.75, 0.7, 0.65)
	for e in interactables:
		if e.kind == "plot":
			var p2 := Farming.plot(e.plot)
			e.label = "밭" if p2.is_empty() else ("수확하기" if p2.ready else "%s 물주기" % DB.item_name(DB.bal("farm").crops[p2.crop].item))

# ------------------------------------------------------------------ actors
func _spawn_npcs() -> void:
	for id in DB.d.npcs:
		if Social.dead_npcs.get(id, false): continue
		if not Regions.is_local_npc(id): continue  # people live in their own country
		var n := NPC.new()
		n.setup(id)
		entities.add_child(n)
		npcs[id] = n
		n.global_position = n.schedule_target_pos()
	resync_npcs()

## Spawn an NPC whose def was added at runtime (children).
var folk: Array = []
## Nameless passersby who make the districts feel inhabited. Purely visual, cheap, asleep when far away.
func _spawn_folk() -> void:
	for f in wd.get("folk", []):
		for i in int(f.n):
			var p := Passerby.new()
			p.setup(self, Rect2(f.area[0], f.area[1], f.area[2], f.area[3]), str(f.kind), rng.randi())
			entities.add_child(p)
			folk.append(p)

func spawn_npc(id: String) -> Node:
	if npcs.has(id) and is_instance_valid(npcs[id]): return npcs[id]
	if not Regions.is_local_npc(id): return null
	var n := NPC.new()
	n.setup(id)
	entities.add_child(n)
	npcs[id] = n
	n.global_position = n.schedule_target_pos()
	n.snap_to_schedule()
	return n

func resync_npcs() -> void:
	## After time skips (sleep/jail), teleport NPCs to where their schedules say.
	for n in npcs.values():
		if is_instance_valid(n): n.snap_to_schedule()

func _setup_spawners() -> void:
	for s in wd.spawners:
		spawners.append({"def":s,"alive":[]})

func _respawn(force := false, only_night := false) -> void:
	if G.player == null: return
	for sp in spawners:
		var d: Dictionary = sp.def
		if only_night and not d.get("night_only", false): continue
		sp.alive = sp.alive.filter(func(m): return is_instance_valid(m) and not m.dead)
		var want := int(round(float(d.n) * clamp(0.5 + WS.danger() / 6.0, 0.5, 1.6)))
		var c := Vector2(d.pos[0], d.pos[1]) * T
		if d.get("night_only", false) and not Clock.is_night():
			# the dead go back under the earth at dawn (unless someone is watching)
			for m in sp.alive:
				if is_instance_valid(m) and not m.dead and m.global_position.distance_to(G.player.global_position) > 300: m._remove()
			sp.alive = sp.alive.filter(func(m): return is_instance_valid(m) and not m.dead and not m.is_queued_for_deletion())
			continue
		if not force and G.player.global_position.distance_to(c) < 260: continue
		while sp.alive.size() < want:
			var p := c + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(d.r) * T
			var m := spawn_monster(d.mon, p, d.zone)
			if m == null: break
			sp.alive.append(m)

func spawn_monster(mid: String, pos: Vector2, zone := "") -> Node:
	if DB.mon(mid).is_empty(): return null
	var m := Monster.new()
	m.setup(mid, zone)
	entities.add_child(m)
	m.global_position = pos
	m.home = pos
	monsters.append(m)
	return m

func _spawn_gatherables() -> void:
	for n in gather_nodes:
		if is_instance_valid(n.get("node")): n.node.queue_free()
	interactables = interactables.filter(func(e): return e.kind != "gather")
	gather_nodes.clear()
	for g in wd.gather:
		var z: Dictionary = {}
		for zz in wd.zones: if zz.id == g.zone: z = zz
		if z.is_empty(): continue
		var placed := 0; var tries := 0
		while placed < int(g.n) and tries < 200:
			tries += 1
			var c := Vector2i(rng.randi_range(z.rect[0], z.rect[0] + z.rect[2] - 1), rng.randi_range(z.rect[1], z.rect[1] + z.rect[3] - 1))
			if not _in(c.x, c.y) or _blocked.has(c) or terr.water[_idx(c.x, c.y)]: continue
			var pos := Vector2(c.x * T + 8, c.y * T + 12)
			var spr := "herb" if g.item == "herb" else ("glowcap" if g.item == "glowcap" else "bush_berry")
			var s := _sprite(G.tex("env/" + spr), pos)
			var e := {"kind":"gather","pos":pos,"area":"outside","label":DB.item_name(g.item) + " 채집","item":g.item,"tag":g.tag,"node":s,"r":16}
			if spr == "glowcap": _light(pos + Vector2(0, -6), Color(0.4, 1, 0.9), 0.25, 0.8)
			gather_nodes.append(e); interactables.append(e)
			placed += 1

func remove_interactable(e: Dictionary) -> void:
	interactables.erase(e)
	if e.has("node") and is_instance_valid(e.node): e.node.queue_free()

func find_witnesses(pos: Vector2, victim := "") -> Array:
	var out := []
	var area := area_at(pos)
	var space := get_world_2d().direct_space_state
	for n in npcs.values():
		if not is_instance_valid(n) or not n.alive or n.away or n.asleep: continue
		if n.area != area: continue
		var d: float = n.global_position.distance_to(pos)
		if d > (170.0 if area != "outside" else 140.0): continue
		if Clock.is_night() and area == "outside" and d > 70.0 and n.id != victim: continue
		var q := PhysicsRayQueryParameters2D.create(n.global_position + Vector2(0, -10), pos + Vector2(0, -10), 16)
		if not space.intersect_ray(q).is_empty(): continue
		out.append(n)
	return out

func nearest_guard(pos: Vector2) -> Node:
	var best: Node = null; var bd := 1e9
	for n in npcs.values():
		if not is_instance_valid(n) or not n.alive or not n.def.get("guard", false) or n.away: continue
		var d: float = n.global_position.distance_to(pos)
		if d < bd: bd = d; best = n
	return best

func queue_approach(npc_id: String, topic: String) -> void:
	if npcs.has(npc_id) and is_instance_valid(npcs[npc_id]):
		npcs[npc_id].approach(topic)

# ------------------------------------------------------------------ portals
func enter_building(bid: String, who: Node2D) -> bool:
	var b: Dictionary = buildings.get(bid, {})
	var area: String = "house_player" if (Housing.owned and bid == Housing.home) else str(b.get("interior", ""))
	if b.is_empty() or area == "" or not interiors.has(area): return false
	who.global_position = interiors[area].entry
	return true

## The player's interior belongs to whichever listed building they own; its door leads there.
func apply_home() -> void:
	if not interiors.has("house_player"): return
	var bid: String = Housing.home if Housing.owned and buildings.has(Housing.home) else "house_player"
	if buildings.has(bid):
		interiors.house_player.building = bid
		for ex in ["house_upstairs", "house_cellar", "house_workshop"]:
			if interiors.has(ex): interiors[ex].building = bid

func exit_interior(area: String, who: Node2D) -> void:
	var bid: String = interiors[area].building
	who.global_position = buildings[bid].door + Vector2(0, 12)

func door_pos_for_area(area: String) -> Vector2:
	return buildings[interiors[area].building].door + Vector2(0, 10)

# ------------------------------------------------------------------ time & light
var _track_t := 0.0
var _light_t := 0.0
var _far_t := 0.0
var _last_area := ""
func _process(d: float) -> void:
	# the light changes slowly: ten times a second is plenty (and at once when you step in or out of a room)
	_light_t -= d
	var ar: String = G.player.area if G.player else "outside"
	if _light_t <= 0.0 or ar != _last_area:
		_light_t = 0.1; _last_area = ar
		_update_light()
	_far_t -= d
	if _far_t <= 0.0:
		_far_t = 0.25
		cull_far()
	_cull_t -= d
	if _cull_t <= 0.0:
		_cull_t = 0.2
		_cull_trees()
		_stream_tree_bodies()
	_fade_trees()
	_track_t -= d
	if _track_t <= 0.0:
		_track_t = 2.5
		_leave_tracks()

## Light graphics (GameSettings.light): no drifting motes, leaves, birds or chimney smoke, no cast shadows, and only
## the lamps right on screen are lit.
func apply_quality() -> void:
	var lt := GameSettings.light
	CharVisual.casts_enabled = not lt
	if ambient:
		ambient.visible = not lt
		ambient.process_mode = Node.PROCESS_MODE_DISABLED if lt else Node.PROCESS_MODE_INHERIT
	_light_t = 0.0

## The world rectangle the camera shows, grown by `margin` on every side.
func _view_rect(margin: float) -> Rect2:
	var c: Vector2 = cam.global_position if cam else (G.player.global_position if G.player else Vector2.ZERO)
	var half := get_viewport_rect().size / (cam.zoom if cam else Vector2.ONE) / 2.0
	return Rect2(c - half - Vector2(margin, margin), (half + Vector2(margin, margin)) * 2.0)

## Far from the camera nothing needs to move or animate: monsters that are not hunting you sleep, people's sprites
## stop animating (their schedules go on), chimney smoke stops. Everything wakes as soon as it nears the screen.
func cull_far() -> void:
	var vr := _view_rect(360.0)
	for m in monsters:
		if not is_instance_valid(m): continue
		var sleep: bool = not vr.has_point(m.global_position) and not m.dead and not m.aggro
		if sleep != (m.process_mode == Node.PROCESS_MODE_DISABLED):
			m.process_mode = Node.PROCESS_MODE_DISABLED if sleep else Node.PROCESS_MODE_INHERIT
			m.visible = not sleep
	var vn := _view_rect(120.0)
	for n in npcs.values():
		if not is_instance_valid(n) or n.vis == null: continue
		var show: bool = vn.has_point(n.global_position)
		if n.vis.is_processing() != show: n.vis.set_process(show); n.vis.visible = show
	if ambient:
		for p in ambient.smokes:
			var on: bool = vn.has_point(p.global_position)
			if p.emitting != on: p.emitting = on; p.visible = on

var _cull_t := 0.0
var _shown_buckets := {}
## Only trees near the camera stay visible: the wilds hold thousands, the screen shows a few dozen.
func _cull_trees() -> void:
	# the camera's own position, not the smoothed screen centre: that one lags (or goes stale) after teleports
	var c: Vector2 = cam.global_position if cam else (G.player.global_position if G.player else Vector2.ZERO)
	var want := {}
	var bx0 := int((c.x - 460) / 64); var bx1 := int((c.x + 460) / 64)
	var by0 := int((c.y - 260) / 64); var by1 := int((c.y + 340) / 64)
	for by in range(by0, by1 + 1):
		for bx in range(bx0, bx1 + 1):
			var k := Vector2i(bx, by)
			if tree_buckets.has(k): want[k] = true
	for k in _shown_buckets.keys():
		if not want.has(k):
			for t in tree_buckets[k]:
				t.visible = false
				var sh: Node2D = t.get_meta("shadow", null)
				if sh: sh.visible = false
			_shown_buckets.erase(k)
	for k in want:
		if _shown_buckets.has(k): continue
		for t in tree_buckets[k]:
			t.visible = true
			var sh: Node2D = t.get_meta("shadow", null)
			if sh: sh.visible = true
		_shown_buckets[k] = true

## Canopies that would hide an actor standing behind them turn see-through.
func _fade_trees() -> void:
	for t in _faded:
		if is_instance_valid(t): t.modulate.a = 1.0
	_faded.clear()
	var who: Array = [G.player] if G.player else []
	for m in monsters:
		if is_instance_valid(m) and not m.dead and G.player and m.global_position.distance_to(G.player.global_position) < 120: who.append(m)
	for a in who:
		var p: Vector2 = a.global_position
		var b := Vector2i(int(p.x / 64), int(p.y / 64))
		var near: Array = []
		for dy in range(0, 3):
			for dx in range(-1, 2): near.append_array(tree_buckets.get(b + Vector2i(dx, dy), []))
		for t in near:
			var tp: Vector2 = t.position
			if tp.y > p.y and tp.y - p.y < 70 and abs(tp.x - p.x) < 26:
				t.modulate.a = 0.45; _faded.append(t)

## Hunter tracking: with an active contract in this zone, fresh prints point toward the nearest target.
## Higher hunter skill = prints start further out and appear for further targets.
func _leave_tracks() -> void:
	if G.player == null or G.player.area != "outside" or Contracts.active.is_empty(): return
	var pp: Vector2 = G.player.global_position
	var zid: String = zone_at(pp).get("id", "")
	var lv := Prof.level("hunter")
	var best: Node = null; var bd := 220.0 + lv * 8.0
	for c in Contracts.active:
		if c.zone != zid or int(c.have) >= int(c.need): continue
		for m in monsters:
			if is_instance_valid(m) and not m.dead and m.id == c.target:
				var d: float = m.global_position.distance_to(pp)
				if d < bd and d > 40: bd = d; best = m
	if best == null: return
	var dir: Vector2 = (best.global_position - pp).normalized()
	var at := AtlasTexture.new(); at.atlas = G.tex("tiles_decor"); at.region = Rect2(6 * 16, 16, 16, 16)
	for k in range(3):
		var s := Sprite2D.new(); s.texture = at
		s.position = pp + dir * (22.0 + k * 18.0) + dir.orthogonal() * (3.0 if k % 2 == 0 else -3.0)
		s.rotation = dir.angle() + PI / 2
		flat.add_child(s)
		var tw := s.create_tween(); tw.tween_interval(2.0 + k * 0.3); tw.tween_property(s, "modulate:a", 0.0, 1.0); tw.tween_callback(s.queue_free)
	Prof.add_xp("hunter", 0.05)

var _sky := Gradient.new()
## Where shadows fall and what the water glints with, by the hour and the weather.
func _update_sun(indoors: bool) -> void:
	var h := Clock.hour()
	var dir := Vector2(0.3, 0.22); var a := 0.2
	if not indoors:
		var day := 1.0 - Clock.night_factor()
		var t: float = clamp((h - 5.5) / 14.0, 0.0, 1.0)
		var sx: float = lerp(-1.25, 1.25, t)
		if abs(sx) < 0.22: sx = 0.22 * (1.0 if sx >= 0.0 else -1.0)
		var moon := Vector2(0.55, 0.3)
		dir = moon.lerp(Vector2(sx, 0.3), day)
		a = lerp(0.2, 0.36, day)
		if Clock.weather in ["rain", "snow", "fog"]: a *= 0.45
	shadow_mat.set_shader_parameter("sun", dir); shadow_mat.set_shader_parameter("alpha", a)
	shadow_mat_b.set_shader_parameter("sun", dir * Vector2(0.5, 0.6)); shadow_mat_b.set_shader_parameter("alpha", a * 0.95)
	var golden: float = max(exp(-pow(h - 6.4, 2.0)), exp(-pow((h - 18.7) / 1.3, 2.0)))
	var g := Color(1.0, 0.98, 0.92).lerp(Color(1.0, 0.72, 0.38), golden).lerp(Color(0.7, 0.82, 1.0), Clock.night_factor())
	water_mat.set_shader_parameter("glint", g)
	water_mat.set_shader_parameter("glint_amt", (1.0 + golden * 0.8) * (0.5 if Clock.weather in ["rain", "snow", "fog"] else 1.0))
	wind_mat.set_shader_parameter("wind", float(SEASON_LOOK[Clock.season()].wind) * (1.5 if Clock.weather == "rain" else 1.0))

func _update_light() -> void:
	var area: String = G.player.area if G.player else "outside"
	_update_sun(area != "outside")
	var vr := _view_rect(60.0 if GameSettings.light else 220.0)
	for l in steady_lights:
		if not is_instance_valid(l): continue
		var son: bool = vr.has_point(l.position)
		if l.enabled != son: l.enabled = son
	if area != "outside":
		cmod.color = interiors[area].get("light", Color.WHITE)
		for l in night_lights: if l.enabled: l.enabled = false
		return
	var h := Clock.hour()
	var c := Color(1, 1, 1)
	var keys := [[0.0, Color(0.3,0.32,0.52)],[4.5, Color(0.32,0.34,0.54)],[6.0, Color(0.75,0.6,0.7)],[7.5, Color(1.0,0.95,0.9)],[12.0, Color(1,1,1)],[17.0, Color(1.0,0.96,0.88)],[19.0, Color(0.98,0.8,0.7)],[20.5, Color(0.42,0.38,0.6)],[22.0, Color(0.32,0.34,0.54)],[24.0, Color(0.3,0.32,0.52)]]
	for i in range(keys.size() - 1):
		if h >= keys[i][0] and h <= keys[i + 1][0]:
			c = (keys[i][1] as Color).lerp(keys[i + 1][1], (h - keys[i][0]) / (keys[i + 1][0] - keys[i][0]))
	if Clock.weather == "rain" or Clock.weather == "snow": c = c * Color(0.82, 0.85, 0.92)
	match Clock.season():
		2: c = c * Color(1.0, 0.95, 0.88)
		3: c = c * Color(0.92, 0.95, 1.05)
	cmod.color = c * Regions.tone()
	var nf := Clock.night_factor()
	# only the lamps and windows near the screen are lit: a city has hundreds, each one costs a pass on the GPU
	for l in night_lights:
		var on: bool = nf > 0.02 and vr.has_point(l.position)
		if l.enabled != on: l.enabled = on
		if on: l.energy = float(l.get_meta("base")) * nf

const SEASON_LOOK := [
	{"tree":Color(1.0, 1.0, 1.0), "ground":Color(1.0, 1.0, 1.0), "snow":0.0, "wind":1.0},
	{"tree":Color(0.95, 1.05, 0.9), "ground":Color(1.0, 1.03, 0.92), "snow":0.0, "wind":0.7},
	{"tree":Color(1.25, 0.85, 0.5), "ground":Color(1.08, 0.94, 0.72), "snow":0.0, "wind":1.4},
	{"tree":Color(0.85, 0.9, 1.0), "ground":Color(1.15, 1.2, 1.35), "snow":0.55, "wind":1.6},
]
func apply_season() -> void:
	var l: Dictionary = SEASON_LOOK[Clock.season()]
	sway.set_shader_parameter("tint", l.tree)
	sway.set_shader_parameter("snow", l.snow)
	sway.set_shader_parameter("wind", l.wind)
	for c in ground.get_children():
		if c is TileMapLayer: c.modulate = l.ground
	if snow_cover == null:
		snow_cover = ColorRect.new(); snow_cover.color = Color(0.92, 0.95, 1.0, 0.0)
		snow_cover.position = Vector2.ZERO; snow_cover.size = Vector2(int(wd.size[0]) * T, H * T)
		snow_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ground.add_child(snow_cover)
	snow_cover.color.a = 0.42 if Clock.season() == 3 else 0.0

func _on_hour(h: int) -> void:
	Life.on_hour()
	for n in npcs.values():
		if is_instance_valid(n): n.on_hour(h)
	_respawn(false, true)   # the night's dead rise at dusk and sink at dawn

func _on_day(_d: int) -> void:
	_respawn()
	_spawn_gatherables()
	Life.spawn_digs(self)

## v0.23: cracks to dig and the town's animals.
func _spawn_life() -> void:
	Life.spawn_digs(self)
	Life.spawn_pets(self)

func to_dict() -> Dictionary:
	var pp := G.player.global_position if G.player else Vector2.ZERO
	return {"player_pos":[pp.x, pp.y],"region":Regions.current}

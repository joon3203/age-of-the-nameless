extends Node
## Read-only game data, loaded once from res://data/*.json. All design values live here, not in code.
var d := {}

func _ready() -> void:
	reload()

func reload() -> void:
	d.clear()
	for f in ["items","monsters","npcs","professions","spells","contracts","research","races","world","interiors","dialog","shops","balance","events","furniture","politics","romance","children","succession","fishing","cooking","goals","cases","ravengame","festivals","power","science","letters","quests","books","style","encounters","portraits","regions","continent","lore"]:
		d[f] = _load("res://data/%s.json" % f)
	# Runheim's map is always kept as world_runheim; d.world is whichever region is live (see Regions)
	d["world_runheim"] = d.world
	for rid in d.regions.get("regions", {}):
		var wk := str(d.regions.regions[rid].get("world", "world"))
		if wk != "world": d[wk] = _load("res://data/%s.json" % wk)
	if has_node("/root/Regions"): get_node("/root/Regions")._apply_world()

func _load(path: String):
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		push_error("DB: missing data file " + path)
		return {}
	var j := JSON.new()
	if j.parse(fa.get_as_text()) != OK:
		push_error("DB: %s line %d: %s" % [path, j.get_error_line(), j.get_error_message()])
		return {}
	return j.data

func item(id: String) -> Dictionary: return d.items.get(id, {})
func mon(id: String) -> Dictionary: return d.monsters.get(id, {})
func npc(id: String) -> Dictionary: return d.npcs.get(id, {})
func bal(key: String, def = 0): return d.balance.get(key, def)
func item_name(id: String) -> String: return tr(item(id).get("name", id))

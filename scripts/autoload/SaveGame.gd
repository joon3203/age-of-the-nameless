extends Node
## Versioned JSON saves. Bump VERSION and extend _migrate when the format changes.
const VERSION := 2
const DIR := "user://saves"
## Test runs write to their own folder so they can never touch a player's saves (incl. autosave).
var dir := DIR
var last_error := OK

func use_test_dir() -> void: dir = "user://test_saves"

func path(slot: String) -> String: return "%s/%s.json" % [dir, slot]
func has_save(slot := "slot1") -> bool: return FileAccess.file_exists(path(slot))

func save(slot := "slot1") -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var data := {
		"version":VERSION,"time":Time.get_datetime_string_from_system(),
		"clock":Clock.to_dict(),"player":P.to_dict(),"inv":Inv.to_dict(),"prof":Prof.to_dict(),"social":Social.to_dict(),
		"crime":Crime.to_dict(),"econ":Economy.to_dict(),"contracts":Contracts.to_dict(),"magic":Magic.to_dict(),
		"research":Research.to_dict(),"housing":Housing.to_dict(),"farm":Farming.to_dict(),"ws":WS.to_dict(),"duty":Duty.to_dict(),"pol":Politics.to_dict(),"rom":Romance.to_dict(),"kids":Children.to_dict(),"suc":Succession.to_dict(),"fish":Fishing.to_dict(),"inc":Incidents.to_dict(),"bond":Bonds.to_dict(),"goal":Goals.to_dict(),"case":Cases.to_dict(),"fest":Festivals.to_dict(),"pow":Power.to_dict(),"court":Court.to_dict(),"sci":Science.to_dict(),"let":Letters.to_dict(),"hit":Assassin.to_dict(),"mer":Merchants.to_dict(),"quest":Quests.to_dict(),"region":Regions.to_dict(),"stable":Stable.to_dict(),
		"world":G.world.to_dict() if G.world else {},
	}
	# write to a temp file first, then swap, so a failed write never corrupts the previous save
	var tmp := path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = FileAccess.get_open_error()
		push_error("save failed: %s" % last_error); return false
	f.store_string(JSON.stringify(data))
	f.close()
	if FileAccess.file_exists(path(slot)): DirAccess.remove_absolute(path(slot))
	last_error = DirAccess.rename_absolute(tmp, path(slot))
	if last_error != OK:
		push_error("save rename failed: %s" % last_error); return false
	return true

func read(slot := "slot1") -> Dictionary:
	if not has_save(slot): return {}
	var f := FileAccess.open(path(slot), FileAccess.READ)
	var j := JSON.new()
	if f == null or j.parse(f.get_as_text()) != OK:
		push_error("corrupt save " + slot); return {}
	return _migrate(j.data)

func _migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 0))
	if v > VERSION: push_warning("save newer than game")
	if v < 2:
		# v1 had one country: everything in it happened in Runheim
		d["region"] = {"cur": "runheim", "k": {}, "v": {"runheim": true}}
		d["version"] = 2
	return d

func apply(d: Dictionary) -> void:
	for pair in [[Clock,"clock"],[P,"player"],[Inv,"inv"],[Prof,"prof"],[Social,"social"],[Crime,"crime"],[Economy,"econ"],[Contracts,"contracts"],[Magic,"magic"],[Research,"research"],[Housing,"housing"],[WS,"ws"],[Farming,"farm"],[Duty,"duty"],[Politics,"pol"],[Romance,"rom"],[Children,"kids"],[Succession,"suc"],[Fishing,"fish"],[Incidents,"inc"],[Bonds,"bond"],[Goals,"goal"],[Cases,"case"],[Festivals,"fest"],[Power,"pow"],[Court,"court"],[Science,"sci"],[Letters,"let"],[Assassin,"hit"],[Merchants,"mer"],[Quests,"quest"],[Regions,"region"],[Stable,"stable"]]:
		if d.has(pair[1]): pair[0].from_dict(d[pair[1]])

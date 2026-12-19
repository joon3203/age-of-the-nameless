extends Node
## Items, equipment, money. Counts by id; no per-item instance state yet.
var items := {}           # id -> count
var gold := 0
var equip := {"weapon":"", "armor":"", "hat":""}
var quick := ["", "", "", ""]
var stolen := {}          # id -> count flagged as stolen (fence only / confiscated on arrest)
var cond := {}            # id -> 0..100: how worn a weapon or piece of armour is (missing = like new)
var found := {}           # id -> day first held: the collector's book (curios, critters, fish)
const MAX_WEIGHT_BASE := 40.0

func new_game(start: Dictionary) -> void:
	items = {}; stolen = {}; found = {}; cond = {}; gold = int(start.get("gold", 0))
	equip = {"weapon":"", "armor":"", "hat":""}; quick = ["","","",""]
	for id in start.get("items", {}): items[id] = int(start.items[id])
	for slot in start.get("equip", {}): equip[slot] = start.equip[slot]
	var q: Array = start.get("quick", [])
	for i in range(min(4, q.size())): quick[i] = q[i]
	Bus.inventory_changed.emit()

func count(id: String) -> int: return int(items.get(id, 0))
func has(id: String, n := 1) -> bool: return count(id) >= n

func add(id: String, n := 1, is_stolen := false) -> void:
	if DB.item(id).is_empty():
		push_warning("unknown item " + id); return
	items[id] = count(id) + n
	if not found.has(id) and (str(DB.item(id).get("type", "")) in ["curio", "critter"] or id.begins_with("fish_")):
		found[id] = Clock.day()
		Bus.say("수집 도감에 「%s」이(가) 새로 올랐다." % DB.item_name(id), "good")
	if is_stolen: stolen[id] = int(stolen.get(id, 0)) + n
	Bus.inventory_changed.emit()

func remove(id: String, n := 1) -> bool:
	if count(id) < n: return false
	items[id] = count(id) - n
	if items[id] <= 0:
		items.erase(id)
		if equip.weapon == id: equip.weapon = ""
		if equip.armor == id: equip.armor = ""
		if equip.get("hat", "") == id: equip.hat = ""
	if stolen.has(id):
		stolen[id] = min(int(stolen[id]), count(id))
		if stolen[id] <= 0: stolen.erase(id)
	Bus.inventory_changed.emit()
	return true

func add_gold(delta: int) -> void:
	gold = max(0, gold + delta)
	Bus.gold_changed.emit(delta)

func condition(id: String) -> float: return float(cond.get(id, 100.0))
## How much of an item's strength is left: worn gear hits and holds for less (never below 55%).
func cond_mul(id: String) -> float: return 0.55 + 0.45 * condition(id) / 100.0 if id != "" else 1.0
func wear(id: String, amount: float) -> void:
	if id == "": return
	var before := condition(id)
	cond[id] = max(0.0, before - amount)
	if before >= 25.0 and float(cond[id]) < 25.0: Bus.say("%s이(가) 많이 상했다. 대장간에서 손볼 때다." % DB.item_name(id), "bad")
func repair(id: String, to := 100.0) -> void:
	if id != "": cond[id] = max(condition(id), to)
	Bus.stats_changed.emit()

func weapon() -> Dictionary: return DB.item(equip.weapon) if equip.weapon != "" else {}
func armor_item() -> Dictionary: return DB.item(equip.armor) if equip.armor != "" else {}

func weight() -> float:
	var w := 0.0
	for id in items: w += float(DB.item(id).get("weight", 0.2)) * count(id)
	return w
func max_weight() -> float: return MAX_WEIGHT_BASE + P.stat("str") * 3.0 + Stable.bag_bonus()     # a horse carries saddlebags
func encumbrance_mul() -> float:
	var over := weight() / max_weight()
	return 1.0 if over <= 1.0 else max(0.45, 1.0 - (over - 1.0) * 1.5)

func use(id: String) -> bool:
	var it := DB.item(id)
	if it.is_empty() or not has(id): return false
	match it.get("type", ""):
		"weapon": _toggle("weapon", id); return true
		"armor": _toggle("armor", id); return true
		"hat": _toggle("hat", id); return true
		"dye": return StyleUI.apply_dye(id)
		"food", "drink", "potion":
			var f: Dictionary = it.get("use", {})
			if f.has("food_h"): P.eat(float(f.food_h))
			if f.has("water_h"): P.drink(float(f.water_h))
			if f.has("hp"): P.hp = min(P.max_hp(), P.hp + float(f.hp))
			if f.has("st"): P.stamina = min(P.max_stamina(), P.stamina + float(f.st))
			if f.has("mp"): P.mana = min(P.max_mana(), P.mana + float(f.mp))
			if f.get("heal_injury", false): P.heal_injuries()
			if it.get("reusable", false):
				pass
			else:
				remove(id)
			Sfx.play("eat" if it.type != "potion" else "potion")
			Bus.stats_changed.emit()
			return true
		"book":
			return Research.read_book_item(id)
		"camp":
			# RDR2-style camp: a fire to cook at and a bedroll that sleeps nearly as well as an inn
			if G.player == null or G.player.area != "outside": Bus.say("야영은 바깥에서만 할 수 있다.", "info"); return false
			if G.world.interactables.any(func(x): return x.get("camp", false)): Bus.say("이미 야영지를 차렸다.", "info"); return false
			var cp: Vector2 = G.player.global_position + Vector2(0, -2)
			var fire: Sprite2D = G.world._sprite(G.tex("env/fire_pit"), cp + Vector2(14, 6))
			var roll: Sprite2D = G.world._sprite(G.tex("env/bed_plain"), cp + Vector2(-14, 8))
			var lt: Node = G.world._light(cp + Vector2(14, -2), Color(1, 0.6, 0.3), 1.0, 1.0, true)
			G.world.interactables.append({"kind":"campfire","pos":cp + Vector2(14, 4),"area":"outside","label":"모닥불 (요리·휴식)","r":18,"camp":true,"node":fire})
			G.world.interactables.append({"kind":"bed","pos":cp + Vector2(-14, 6),"area":"outside","label":"침낭","r":18,"camp":true,"own":true,"node":roll})
			lt.set_meta("camp", true); roll.set_meta("light", lt)
			Clock.advance(15); Sfx.play("door", 0.1, -6)
			Bus.say("모닥불을 피우고 침낭을 폈다. 오늘 밤은 여기서 묵는다.", "good")
			return true
		"kit":
			# a whetstone and oil for blades, needle and rivets for armour: patch up what you wear
			var tgt: String = str(equip.weapon if str(it.get("kit", "")) == "weapon" else equip.armor)
			if tgt == "" or condition(tgt) >= 99.0: Bus.say("손볼 장비가 없다.", "info"); return false
			repair(tgt, min(100.0, condition(tgt) + float(it.get("restore", 40))))
			remove(id); Clock.advance(20); Sfx.play("equip")
			Bus.say("%s을(를) 손봤다. (상태 %d%%)" % [DB.item_name(tgt), int(condition(tgt))], "good")
			return true
	return false

func _toggle(slot: String, id: String) -> void:
	equip[slot] = "" if equip[slot] == id else id
	Sfx.play("equip")
	Bus.inventory_changed.emit(); Bus.stats_changed.emit()

func to_dict() -> Dictionary: return {"items":items,"gold":gold,"equip":equip,"quick":quick,"stolen":stolen,"found":found,"cond":cond}
func from_dict(o: Dictionary) -> void:
	items = {}; for k in o.items: items[k] = int(o.items[k])
	gold = int(o.gold); equip = o.equip; quick = o.quick
	if not equip.has("hat"): equip["hat"] = ""
	stolen = {}; for k in o.get("stolen",{}): stolen[k] = int(o.stolen[k])
	found = o.get("found", {})
	cond = o.get("cond", {})
	for k in items: if not found.has(k) and (str(DB.item(k).get("type", "")) in ["curio", "critter"] or str(k).begins_with("fish_")): found[k] = 0
	Bus.inventory_changed.emit()

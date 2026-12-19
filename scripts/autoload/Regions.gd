extends Node
## The world beyond Runheim: which region is loaded, how to cross between them, and the state each kingdom keeps
## for itself (its warrants and bounties do not follow you across the sea).
##
## One region is live at a time. Data that belongs to a region carries `"region": "<id>"` (interiors, people) or lives
## in that region's own world file; anything without the tag is Runheim's, so old data and old saves need no changes.
const HOME := "runheim"
var current := HOME
var kstate := {}      # kingdom id -> {"crime": {...}} for kingdoms the player is not in right now
var visited := {}

func _ready() -> void:
	_apply_world()

func new_game() -> void:
	current = HOME; kstate = {}; visited = {HOME: true}
	_apply_world()

func cfg() -> Dictionary: return DB.d.get("regions", {})
func def(region := "") -> Dictionary: return cfg().get("regions", {}).get(region if region != "" else current, {})
func route(id: String) -> Dictionary: return cfg().get("routes", {}).get(id, {})
func kingdom(region := "") -> String: return str(def(region).get("kingdom", HOME))
func kingdom_name(region := "") -> String: return str(cfg().get("kingdoms", {}).get(kingdom(region), {}).get("name", "룬하임"))
func label(region := "") -> String: return str(def(region).get("name", "룬하임"))
func at_home() -> bool: return current == HOME
func exists(region: String) -> bool: return cfg().get("regions", {}).has(region)

## True when a tagged piece of data (an interior, a person) belongs to the region that is loaded.
func here(o: Dictionary) -> bool: return str(o.get("region", HOME)) == current
func is_local_npc(id: String) -> bool:
	# a spouse from abroad moves into the player's house, which stands in Runheim
	if id != "" and Romance.spouse == id and Housing.owned: return current == HOME
	return here(DB.npc(id))

## The kingdom's own words for things (who marries you, whose court tries you).
func kinfo(key: String, fallback: Variant = "") -> Variant: return cfg().get("kingdoms", {}).get(kingdom(), {}).get(key, fallback)

## What a passage costs today: the harbour's politics can add a levy or take one off.
func fee(route_id: String) -> int:
	var r := route(route_id)
	var f := int(r.get("fee", 0))
	if "vespera" in [str(r.get("from", "")), str(r.get("to", ""))]:
		if WS.fact("ves_levy"): f += 10
		if WS.fact("ves_fund"): f -= 10
	return max(0, f)

func world_key(region := "") -> String: return str(def(region).get("world", "world"))
func world_file(region := "") -> String: return "res://data/%s.json" % world_key(region)
func world_data(region := "") -> Dictionary:
	var k := world_key(region)
	return DB.d.get("world_runheim" if k == "world" else k, {})

func tone() -> Color:
	var t: Array = def().get("tone", [1, 1, 1])
	return Color(float(t[0]), float(t[1]), float(t[2]))

func _apply_world() -> void:
	var wd := world_data()
	if not wd.is_empty(): DB.d["world"] = wd

## Change which region is live. Only bookkeeping happens here; Main.travel rebuilds the world around it.
func switch_to(region: String) -> void:
	if not exists(region): return
	var from_k := kingdom()
	current = region
	var to_k := kingdom()
	if from_k != to_k:
		kstate[from_k] = {"crime": Crime.local_dict()}
		Crime.set_local(kstate.get(to_k, {}).get("crime", {}))
		kstate.erase(to_k)
	visited[region] = true
	_apply_world()

## What a kingdom the player is away from still holds against them.
func bounty_in(k: String) -> int:
	if k == kingdom(): return Crime.bounty
	return int(kstate.get(k, {}).get("crime", {}).get("b", 0))

## "" when the voyage can start, otherwise why not.
func sail_block(route_id: String) -> String:
	var r := route(route_id)
	if r.is_empty() or str(r.get("from", "")) != current: return "이 배는 여기서 떠나지 않는다"
	if Inv.gold < fee(route_id): return "뱃삯이 모자란다 (%dG)" % fee(route_id)
	return ""

func sail(route_id: String) -> bool:
	if sail_block(route_id) != "": return false
	var r := route(route_id)
	Inv.add_gold(-fee(route_id))
	Sfx.play("door")
	G.main.travel(str(r.to), str(r.arrive), float(r.hours) * 60.0, "%d시간의 뱃길 끝에 %s에 닿았다." % [int(r.hours), str(r.dest)])
	return true

## "" when the road can be taken (on foot, or by coach), otherwise why not.
func road_block(route_id: String, coach: bool) -> String:
	var r := route(route_id)
	if r.is_empty() or str(r.get("from", "")) != current: return "이 길은 여기서 떠나지 않는다"
	if coach:
		if Inv.gold < int(r.coach_fee): return "삯이 모자란다"
		if Clock.hour() < 6 or Clock.hour() >= 20: return "역마차는 6시~20시에만 선다"
	return ""

## Overland to the next country. On foot: days of walking — it hardens you, and you arrive hungry, thirsty and short of
## sleep. By coach: paid, about a day, and you arrive fed. Either way the journey itself is not played.
func take_road(route_id: String, coach: bool) -> bool:
	if road_block(route_id, coach) != "": return false
	var r := route(route_id)
	var hours := float(r.coach_hours if coach else r.hours)
	if coach: Inv.add_gold(-int(r.coach_fee))
	Sfx.play("door")
	var msg := ("%d시간을 역마차에서 흔들린 끝에 %s에 닿았다." % [int(hours), str(r.dest)]) if coach else ("%d일을 걸어 %s에 닿았다. 발이 부르트고 배가 고프다." % [int(ceil(hours / 24.0)), str(r.dest)])
	await G.main.travel(str(r.to), str(r.arrive), hours * 60.0, msg, "%s(으)로 가는 길")
	# the road feeds and rests you after its own fashion, whatever the clock says
	P.since_food = (6.0 if coach else 15.0) * 60.0; P.since_water = (4.0 if coach else 9.0) * 60.0; P.since_sleep = (5.0 if coach else 13.0) * 60.0
	if not coach:
		P.train_stat("con", 6.0)
		P.stamina = P.max_stamina() * 0.4
	return true

func to_dict() -> Dictionary: return {"cur": current, "k": kstate, "v": visited}
func from_dict(o: Dictionary) -> void:
	current = str(o.get("cur", HOME)); kstate = o.get("k", {}); visited = o.get("v", {HOME: true})
	if not exists(current): current = HOME
	_apply_world()

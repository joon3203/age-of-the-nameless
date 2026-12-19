extends Node
## Home ownership + furniture placement (grid cells inside the player's interior).
var owned := false
var furniture: Array = []     # {id, x, y} in interior tile offsets
var stash := {}
var home := "house_player"    # building id of the home the player owns (any listed property)
var upgrades := {}            # v0.24 extensions built: id -> day finished
var orders := {}              # extensions being built: id -> day they will be ready
const EXT := {
	"bath": {"name": "욕실", "gold": 160, "mats": {"plank": 3}, "comfort": 3, "desc": "나무 욕조. 집에서 언제든 씻는다."},
	"garden": {"name": "창가 텃밭", "gold": 120, "mats": {"seed": 4, "plank": 2}, "comfort": 2, "desc": "아침마다 채소와 약초를 거둔다."},
	"cellar": {"name": "지하 저장고", "gold": 220, "mats": {"plank": 6}, "comfort": 3, "desc": "술통과 궤짝이 들어가는 지하실. 보관함을 둔다."},
	"workshop": {"name": "작업실", "gold": 300, "mats": {"plank": 8, "nails": 4}, "comfort": 2, "desc": "모루와 화덕. 무기와 갑옷을 직접 손본다."},
	"stable": {"name": "집 마굿간", "gold": 260, "mats": {"plank": 10, "nails": 4}, "comfort": 2, "desc": "집 옆 마굿간. 집에서 자면 말이 쉬고 유대가 깊어진다. 맡긴 말을 바꿀 수 있다."},
	"upstairs": {"name": "위층 침실", "gold": 450, "mats": {"plank": 12, "nails": 6}, "comfort": 15, "desc": "계단을 올리고 방을 하나 더. 넓은 침대와 옷장."},
}
func has_ext(id: String) -> bool: return upgrades.has(id)
## "" when the extension can be ordered now, otherwise what is missing.
func ext_block(id: String) -> String:
	var d: Dictionary = EXT[id]
	if not owned: return "집이 있어야 한다"
	if upgrades.has(id): return "이미 지었다"
	if orders.has(id): return "짓는 중"
	if Inv.gold < int(d.gold): return "%dG 필요" % int(d.gold)
	for k in d.mats:
		if not Inv.has(k, int(d.mats[k])): return "%s %d개 필요" % [DB.item_name(k), int(d.mats[k])]
	return ""
func order_ext(id: String) -> bool:
	if ext_block(id) != "": return false
	var d: Dictionary = EXT[id]
	Inv.add_gold(-int(d.gold))
	for k in d.mats: Inv.remove(k, int(d.mats[k]))
	orders[id] = Clock.day() + 1
	Bus.say("목수에게 %s을(를) 맡겼다. 내일 아침이면 다 된다." % d.name, "good")
	return true
func _on_day(_d: int) -> void:
	for id in orders.keys():
		if Clock.day() >= int(orders[id]):
			orders.erase(id); upgrades[id] = Clock.day()
			Bus.say("집의 %s이(가) 완성됐다!" % EXT[id].name, "good")
			P.log_history("집에 %s을(를) 들였다." % EXT[id].name)
			if G.world: G.world.rebuild_house()

func new_game() -> void:
	owned = false; furniture = []; stash = {}; home = "house_player"; upgrades = {}; orders = {}
	if not Bus.day_passed.is_connected(_on_day): Bus.day_passed.connect(_on_day)

## Every listed property: the old cottage plus shacks, townhouses and manors from world.json ("sale").
func listing(bid: String) -> Dictionary:
	if bid == "house_player": return {"price":int(DB.d.furniture.house_price),"tier":"변두리 초가집","comfort":0,"tax":1.0,"fame":1}
	for b in DB.d.world_runheim.buildings:
		if b.id == bid: return b.get("sale", {})
	return {}

func listings() -> Array:
	var out := ["house_player"]
	for b in DB.d.world_runheim.buildings:
		if b.has("sale"): out.append(b.id)
	return out

func price(bid := "house_player") -> int: return int(listing(bid).get("price", 0))

## Moving sells the old place back for 60% of its price; furniture and the stash move with you.
func trade_in() -> int: return int(price(home) * 0.6) if owned else 0

func can_buy(bid: String) -> bool:
	return not listing(bid).is_empty() and not (owned and home == bid) and Inv.gold + trade_in() >= price(bid)

func buy(bid := "house_player") -> bool:
	if not can_buy(bid): return false
	var first := not owned
	if owned: Inv.add_gold(trade_in())
	Inv.add_gold(-price(bid))
	home = bid
	owned = true
	if first: furniture = DB.d.furniture.starter.duplicate(true)
	var L := listing(bid)
	P.log_history("%s을(를) 샀다%s." % [L.get("tier", "집"), "" if not first else ". 처음으로 내 집이 생겼다"])
	Social.add_faction("citizens", 3 if int(L.price) < 1000 else 0)
	Social.add_fame(int(L.get("fame", 1)))
	if int(L.price) >= 1000: Social.add_faction("council", 6)
	WS.set_fact("owns_house")
	if G.world: G.world.apply_home()
	Bus.say("%s을(를) 구입했다! 집 안에서 B키로 가구를 배치할 수 있다." % L.get("tier", "집"), "good")
	Sfx.play("level")
	return true

func tax_mul() -> float: return float(listing(home).get("tax", 1.0))

func comfort() -> int:
	var c := int(listing(home).get("comfort", 0)) if owned else 0
	for u in upgrades: c += int(EXT.get(u, {}).get("comfort", 0))
	for f in furniture:
		c += int(DB.d.furniture.items.get(f.id, {}).get("comfort", 0))
	return c

func sleep_quality() -> float:
	return clamp(0.85 + comfort() * 0.01, 0.85, 1.0)

func place(id: String, x: int, y: int) -> bool:
	var def: Dictionary = DB.d.furniture.items.get(id, {})
	if def.is_empty(): return false
	if not Inv.has(def.item): return false
	Inv.remove(def.item)
	furniture.append({"id":id,"x":x,"y":y})
	return true

func remove_at(x: int, y: int) -> bool:
	for f in furniture:
		var def: Dictionary = DB.d.furniture.items.get(f.id, {})
		if int(f.x) == x and int(f.y) == y:
			Inv.add(def.item)
			furniture.erase(f)
			return true
	return false

func to_dict() -> Dictionary: return {"o":owned,"f":furniture,"s":stash,"h":home,"u":upgrades,"or":orders}
func from_dict(o: Dictionary) -> void:
	owned=bool(o.o); furniture=o.f; stash=o.get("s",{}); home=o.get("h","house_player"); upgrades=o.get("u",{}); orders=o.get("or",{})
	if not Bus.day_passed.is_connected(_on_day): Bus.day_passed.connect(_on_day)

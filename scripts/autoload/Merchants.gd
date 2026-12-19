extends Node
## Merchants compete (the concept: players can't be merchants, but merchants win and lose).
## Each shop has a fortune: the player's custom raises it, buying the player's goods costs it, the market
## swings it. Weekly, rivals in the same trade fight a price war: the stronger undercuts, the weaker marks up;
## a shop deep in the red shuts its doors for a few days. The factory's deliveries prop up the general store.
const RIVALS := {"goods": ["solveig", "bardo"], "drink": ["harald", "grim"], "clothes": ["elin", "solveig"]}
var fortune := {}      # shop_id -> int
var mods := {}         # shop_id -> price multiplier from the last price war
var closed := {}       # shop_id -> reopen day

func new_game() -> void:
	fortune = {}; mods = {}; closed = {}
	if not Bus.day_passed.is_connected(_on_day): Bus.day_passed.connect(_on_day)

func mod(shop: String) -> float: return float(mods.get(shop, 1.0))
func is_closed(shop: String) -> bool: return int(closed.get(shop, -1)) > Clock.day()

func bought(shop: String, price: int) -> void: fortune[shop] = int(fortune.get(shop, 0)) + max(1, price / 8)
func sold_to(shop: String, price: int) -> void: fortune[shop] = int(fortune.get(shop, 0)) - max(0, price / 20)
func supply(shop: String, n: int) -> void: fortune[shop] = int(fortune.get(shop, 0)) + n

func _on_day(d: int) -> void:
	if d % 7 != 3: return
	for trade in RIVALS:
		var a: String = RIVALS[trade][0]; var b: String = RIVALS[trade][1]
		for s in [a, b]: fortune[s] = int(round(int(fortune.get(s, 0)) * 0.7)) + randi_range(-8, 8)
		var fa := int(fortune.get(a, 0)); var fb := int(fortune.get(b, 0))
		if abs(fa - fb) < 6: continue
		var win := a if fa > fb else b; var lose := b if win == a else a
		mods[win] = 0.92; mods[lose] = 1.1
		fortune[win] = int(fortune.get(win, 0)) - 4
		WS.post_news("%s이(가) 값을 내려 %s의 손님을 빼앗고 있다." % [DB.d.shops[win].name, DB.d.shops[lose].name])
	for s in fortune:
		if int(fortune[s]) < -40 and not is_closed(s):
			closed[s] = Clock.day() + 3; fortune[s] = -10
			WS.post_news("%s이(가) 빚에 몰려 사흘간 문을 닫았다." % DB.d.shops.get(s, {}).get("name", s))

func to_dict() -> Dictionary: return {"f":fortune,"m":mods,"c":closed}
func from_dict(o: Dictionary) -> void: fortune = o.get("f", {}); mods = o.get("m", {}); closed = o.get("c", {})

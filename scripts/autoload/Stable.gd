extends Node
## Horses (after Red Dead Redemption 2): buy one at a stable, whistle for it (H), ride it, and grow a bond — brush it,
## feed it, ride it — that makes it faster and steadier. Its saddlebags carry more. Several can be kept at stables;
## one is with you. The horse in the world is a Horse node (scripts/actors/Horse.gd).
const BREEDS := {
	"pony": {"name": "북방 조랑말", "sprite": "palomino", "price": 140, "speed": 1.45, "stamina": 120.0, "bag": 15, "where": ["runheim", "vespera", "aurelia"],
		"desc": "작고 끈질기다. 빠르지는 않지만 지치지 않는다."},
	"draft": {"name": "룬하임 짐말", "sprite": "bay", "price": 240, "speed": 1.55, "stamina": 100.0, "bag": 35, "where": ["runheim", "aurelia"],
		"desc": "넓은 등에 안장 가방이 둘. 짐을 많이 싣는다."},
	"courser": {"name": "아우렐리아 경주마", "sprite": "grey", "price": 520, "speed": 1.9, "stamina": 80.0, "bag": 12, "where": ["aurelia", "aurelium"],
		"desc": "제국 가도의 전령마 혈통. 바람처럼 달리지만 금세 숨이 찬다."},
	"destrier": {"name": "제국 군마", "sprite": "black", "price": 900, "speed": 1.8, "stamina": 140.0, "bag": 20, "where": ["aurelium"],
		"desc": "군단의 검은 말. 겁이 없고, 오래 달린다."},
}
const NAMES := ["바람", "밤", "재", "모래", "서리", "별", "도토리", "호박", "그림자", "솔", "새벽", "구름"]
const BOND_AT := [0, 6, 16, 32, 56]
var horses: Array = []      # [{breed, name, bond}]
var active := -1            # index into horses, the one that comes when you whistle (-1: none)
var riding := false
var stamina := 100.0
var node: Node = null       # the Horse in the current world, if any

func new_game() -> void:
	horses = []; active = -1; riding = false; stamina = 100.0; node = null

func has_horse() -> bool: return active >= 0 and active < horses.size()
func horse() -> Dictionary: return horses[active] if has_horse() else {}
func breed() -> Dictionary: return BREEDS.get(str(horse().get("breed", "")), {})
func bond_level(h := {}) -> int:
	var b := int((h if not h.is_empty() else horse()).get("bond", 0)); var lv := 0
	for i in BOND_AT.size(): if b >= BOND_AT[i]: lv = i
	return lv
func max_stamina() -> float: return float(breed().get("stamina", 100.0)) * (1.0 + bond_level() * 0.1)
func speed_mul(gallop: bool) -> float:
	var s := float(breed().get("speed", 1.4)) * (1.0 + bond_level() * 0.04)
	return s * (1.35 if gallop and stamina > 1.0 else 1.0)
func bag_bonus() -> float: return float(breed().get("bag", 0)) if has_horse() else 0.0

func add_bond(n: int, why := "") -> void:
	if not has_horse(): return
	var before := bond_level()
	horses[active].bond = int(horses[active].get("bond", 0)) + n
	if bond_level() > before:
		Bus.say("%s와(과)의 유대가 깊어졌다. (유대 %d단계 — 더 빠르고 오래 달린다)" % [horse().name, bond_level()], "good")
		if node and is_instance_valid(node): Life.hearts(node.global_position, 4)
	elif why != "": Bus.say(why, "info")

func buy(breed_id: String) -> bool:
	var b: Dictionary = BREEDS.get(breed_id, {})
	if b.is_empty() or Inv.gold < int(b.price): return false
	Inv.add_gold(-int(b.price))
	horses.append({"breed": breed_id, "name": NAMES[(horses.size() * 5 + Clock.day()) % NAMES.size()], "bond": 0})
	active = horses.size() - 1
	stamina = max_stamina()
	WS.bump("horses_bought")
	return true

## Whistle (H): mount if your horse stands beside you, otherwise call it to you.
func whistle() -> void:
	if G.player == null or G.world == null: return
	if riding: dismount(); return
	if not has_horse(): Bus.say("휘파람을 불었지만 아무것도 오지 않는다. (마굿간에서 말을 살 수 있다)", "info"); return
	if G.player.area != "outside": Bus.say("건물 안에서는 말을 부를 수 없다.", "info"); return
	Sfx.play("pick", 0.0, -2)
	if node and is_instance_valid(node) and node.global_position.distance_to(G.player.global_position) < 30.0:
		mount(); return
	if node == null or not is_instance_valid(node):
		node = Horse.new(); node.setup(G.world, horse())
	node.call_to(G.player.global_position)
	Life.pop(G.player.global_position, "♪ 휘익—", Color(0.9, 0.9, 0.8))

func mount() -> void:
	if not has_horse() or riding or G.player.area != "outside": return
	riding = true
	if node and is_instance_valid(node): node.queue_free()
	node = null
	G.player.set_riding(true, horse())
	Sfx.play("door", 0.1, -6)

func dismount() -> void:
	if not riding: return
	riding = false
	G.player.set_riding(false, {})
	if G.world and G.player.area == "outside":
		node = Horse.new(); node.setup(G.world, horse()); node.global_position = G.player.global_position + Vector2(30, 4)

## Called every frame while riding: galloping spends the horse's breath, trotting gives it back; riding builds the bond.
func tick_ride(delta: float, moving: bool, gallop: bool) -> void:
	if gallop and moving: stamina = max(0.0, stamina - 12.0 * delta)
	else: stamina = min(max_stamina(), stamina + (6.0 if moving else 14.0) * delta)
	if moving:
		var k := "ride_m"; WS.bump(k)
		if WS.counter(k) % 1800 == 0: add_bond(1)     # about every half minute of riding

func groom() -> void:
	var key := "groom_day"
	if WS.counter(key) == Clock.day() + 1: Bus.say("오늘은 이미 빗질했다. 말이 기분 좋게 콧김을 분다.", "info"); return
	WS.set_counter(key, Clock.day() + 1)
	add_bond(2, "%s의 털을 빗겨 주었다. 윤기가 돈다." % horse().get("name", "말"))
	stamina = max_stamina()

func feed() -> bool:
	for id in ["carrot", "apple", "wheat", "hay_bale"]:
		if Inv.has(id):
			Inv.remove(id); stamina = max_stamina(); add_bond(1, "%s이(가) %s을(를) 아삭아삭 먹는다." % [horse().get("name", "말"), DB.item_name(id)]); return true
	Bus.say("말에게 줄 당근이나 사과가 없다.", "info"); return false

func to_dict() -> Dictionary: return {"h": horses, "a": active, "s": stamina}
func from_dict(o: Dictionary) -> void:
	horses = o.get("h", []); active = int(o.get("a", -1)); stamina = float(o.get("s", 100.0)); riding = false; node = null

# ---------------------------------------------------------------- the stable keeper's menu
func options(m: Modal, npc: Node) -> void:
	var here: Array = BREEDS.keys().filter(func(k): return Regions.current in BREEDS[k].where)
	m.text("[color=#9a90a0]말을 사면 H로 부르고, 곁에서 H를 누르면 올라탄다. Shift로 질주. 빗질하고 먹이면 유대가 깊어진다.[/color]")
	for k in here:
		var bk: String = k
		var b: Dictionary = BREEDS[k]
		m.option("%s 사기 — %dG (속도 %.2f · 가방 +%d)" % [b.name, int(b.price), float(b.speed), int(b.bag)], func():
			if buy(bk):
				await m.clear_body(false)
				m.text("%s\n[color=#9ad0a0]이름은 '%s'. H를 눌러 불러 보자.[/color]" % [b.desc, horse().name])
				m.option("돌아가기", func(): Talk._group(m, npc, "work"))
			else: Bus.say("돈이 부족하다", "bad"), Inv.gold < int(b.price))
	if has_horse():
		m.option("%s을(를) 씻기고 먹인다 (5G)" % horse().name, func():
			if Inv.gold < 5: return
			Inv.add_gold(-5); groom(); stamina = max_stamina()
			Bus.say("마굿간지기가 %s에게 귀리를 한 바가지 준다." % horse().name, "good"), Inv.gold < 5)
	if horses.size() > 1:
		for i in horses.size():
			if i == active: continue
			var ii: int = i
			m.option("맡겨 둔 %s(%s)을(를) 데리고 간다" % [horses[i].name, BREEDS[horses[i].breed].name], func():
				active = ii; stamina = max_stamina()
				if node and is_instance_valid(node): node.queue_free()
				node = null
				Bus.say("%s을(를) 데리고 나왔다." % horses[ii].name, "good"); Talk._group(m, npc, "work"))

func status_line() -> String:
	if not has_horse(): return ""
	return "%s · %s · 유대 %d단계 · 숨 %d/%d" % [horse().name, breed().get("name", ""), bond_level(), int(stamina), int(max_stamina())]

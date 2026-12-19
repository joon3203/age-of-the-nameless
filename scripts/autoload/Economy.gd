extends Node
## Dynamic prices, taxes and supply. Prices respond to what the player does (selling floods supply; danger raises prices).
var supply := {}          # item_id -> float pressure (+ = glut, lowers buy price)
var tax_due := 0
var tax_overdue_days := 0
var income_since_tax := 0
var last_tax_day := 0
var fines := 0
var price_mods := {}      # tag -> multiplier set by world events

func new_game() -> void:
	supply = {}; tax_due = 0; tax_overdue_days = 0; income_since_tax = 0; last_tax_day = 0; fines = 0; price_mods = {}
	if not Bus.day_passed.is_connected(_on_day):
		Bus.day_passed.connect(_on_day)
	if not Bus.gold_changed.is_connected(_on_gold):
		Bus.gold_changed.connect(_on_gold)

func _on_gold(delta: int) -> void:
	if delta > 0: income_since_tax += delta

func _on_day(d: int) -> void:
	if WS.fact("patron") and d % 7 == 0:
		Inv.add_gold(40); Bus.say("후원자 레기나의 주간 연구비 40G가 도착했다.", "good")
	for k in supply.keys():
		supply[k] = float(supply[k]) * 0.8
		if abs(supply[k]) < 0.1: supply.erase(k)
	var period := int(DB.bal("tax_period_days", 7))
	if d - last_tax_day >= period:
		_assess_tax(d)
	if tax_due > 0 and Regions.at_home():      # the tax office cannot dun someone who is overseas
		tax_overdue_days += 1
		if tax_overdue_days == int(DB.bal("tax_warn_days", 7)):
			Bus.say("세무 관리의 독촉장이 왔다: 세금 %dG 체납!" % tax_due, "bad")
		if tax_overdue_days == int(DB.bal("tax_warrant_days", 21)):
			Bus.say("장기 체납으로 체포 영장이 발부되었다!", "crime")
			Crime.bounty += tax_due + 20
			Bus.wanted_changed.emit(Crime.wanted_level())
			P.log_history("세금 체납으로 수배되었다.")

func _assess_tax(d: int) -> void:
	last_tax_day = d
	if Prof.is_tax_exempt():
		income_since_tax = 0
		Bus.say("이번 주 세금 면제 (학생·성직자).", "info")
		return
	var amt := int((int(DB.bal("tax_base", 5)) + int(income_since_tax * float(WS.tax_rate()))) * Power.tax_mul())
	var rel := Power.relief()
	if rel > 0:
		Inv.add_gold(rel); Bus.say("고세율 구휼금 %dG를 받았다 (%s)." % [rel, "농민" if Power.tax_class() == "farmer" else "서민"], "good")
	if Housing.owned: amt += int(round(float(DB.bal("property_tax", 8)) * Housing.tax_mul()))
	tax_due += amt
	income_since_tax = 0
	Bus.say("세금 %dG가 부과되었다. 시청에서 납부하자." % amt, "info")

func pay_tax() -> bool:
	var total := tax_due + fines
	if Inv.gold < total: return false
	Inv.add_gold(-total)
	income_since_tax = max(0, income_since_tax)
	tax_due = 0; fines = 0; tax_overdue_days = 0
	WS.bump("taxes_paid")
	Social.add_faction("council", 1)
	return true

func danger_mul() -> float: return 1.0 + float(WS.danger()) * 0.04

func buy_price(item_id: String, npc_id: String, markup := 1.0) -> int:
	var it := DB.item(item_id); var base := float(it.get("price", 1))
	var m := markup * danger_mul()
	m *= _relation_mod(npc_id, true)
	m *= float(price_mods.get(it.get("type",""), 1.0))
	for k in price_mods:
		if str(k).begins_with("g_"): m *= float(price_mods[k])   # city-wide event modifiers
	return max(1, int(ceil(base * m)))

func sell_price(item_id: String, npc_id: String, markdown := 0.5) -> int:
	var it := DB.item(item_id); var base := float(it.get("price", 1))
	var m := markdown
	m /= _relation_mod(npc_id, true)
	m *= max(0.3, 1.0 - float(supply.get(item_id, 0.0)) * 0.05)
	m *= float(price_mods.get("sell_" + item_id, 1.0))
	return max(1, int(floor(base * m)))

func _relation_mod(npc_id: String, _b: bool) -> float:
	var r := Social.rel(npc_id)
	var x: float = 1.0 - clamp(float(r.aff) * 0.002 + float(P.stat("cha") - 5) * 0.008, -0.2, 0.25)
	if Social.fame >= 40: x -= 0.05
	if P.race == "dwarf" and DB.npc(npc_id).get("xenophobe", false): x += float(DB.bal("dwarf_price_penalty", 0.15)) * (0.0 if WS.fact("equal_rights") else (0.4 if WS.fact("tolerance") else 1.0))
	return max(0.6, x)

func sold(item_id: String, n := 1) -> void:
	supply[item_id] = float(supply.get(item_id, 0.0)) + n

func to_dict() -> Dictionary: return {"s":supply,"t":tax_due,"o":tax_overdue_days,"i":income_since_tax,"l":last_tax_day,"f":fines,"pm":price_mods}
func from_dict(o: Dictionary) -> void:
	supply=o.s; tax_due=int(o.t); tax_overdue_days=int(o.o); income_since_tax=int(o.i); last_tax_day=int(o.l); fines=int(o.f); price_mods=o.get("pm",{})

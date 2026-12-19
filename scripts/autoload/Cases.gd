extends Node
## Personal problems of core NPCs, each solvable in several ways with different aftermaths.
##  debt    (Geir owes Solveig): work it off / negotiate / pay / forge the ledger / let it lapse → Geir loses his farm
##  dispute (Harald vs Brun):    inspect the hearth (truth) / propose a split / take a side / ignore → lasting feud
##  pendant (Helga's relic):     find it via Pia's clue at the old oak → return it / sell it to Mira (and maybe be found out)
##  boat    (Sten's father's):   gather planks + nails and work with Sten / pay Orm → deep-water fishing
##  thief   (market at night):   stake out → hand Orm to Bern / let him go / settle his debt with Mira / ignore
var s := {}

const DEFAULT := {
	"debt": {"state":"none","day":-1,"paid":0,"by":""},
	"dispute": {"state":"none","day":-1,"by":"","inspected":false},
	"pendant": {"state":"none","day":-1,"by":"","clue":false,"sold_day":-1},
	"boat": {"state":"none","planks":0,"nails":false,"work":0,"by":""},
	"thief": {"state":"none","day":-1,"by":"","caught":false},
	"toll": {"state":"none","day":-1,"by":"","sigs":[]},
}

func new_game() -> void:
	s = DEFAULT.duplicate(true)
	if not Bus.hour_passed.is_connected(_on_hour): Bus.hour_passed.connect(_on_hour)

func c(id: String) -> Dictionary: return DB.d.get("cases", {}).get(id, {})
func st(id: String) -> String: return str(s[id].state)
func active(id: String) -> bool: return st(id) == "active"
func done(id: String) -> bool: return st(id) == "resolved"

func _open(id: String, news := "") -> void:
	if st(id) != "none": return
	s[id].state = "active"; s[id].day = Clock.day()
	if news != "": WS.post_news(news)
	if G.world: G.world.resync_npcs()

func _close(id: String, by: String) -> void:
	if not active(id): return
	s[id].state = "resolved"; s[id].by = by
	WS.set_fact("case_%s_%s" % [id, by]); WS.bump("cases_resolved")
	if G.world: G.world.resync_npcs()

func _on_hour(h: int) -> void:
	var d := Clock.day()
	if st("debt") == "none" and d >= int(c("debt").start_day) and h >= 8:
		_open("debt", "농부 게이르가 빚 독촉을 받았다는 소문이 돈다.")
	if st("dispute") == "none" and d >= int(c("dispute").start_day) and h >= 18:
		_open("dispute", "여관에서 하랄드와 브룬이 언성을 높였다. 화덕 수리비 문제라고.")
	if st("pendant") == "none" and d >= int(c("pendant").start_day) and h >= 7:
		_open("pendant", "신전의 세계수 펜던트가 사라졌다. 헬가 사제가 근심에 잠겼다.")
	if st("thief") == "none" and d >= int(c("thief").start_day) and h >= 9:
		_open("thief", "시장 노점에서 밤마다 물건이 없어진다. 베른 대장이 목격자를 찾는다.")
	if st("toll") == "none" and d >= int(c("toll").start_day) and h >= 10:
		_open("toll", "오딜 의원이 물레목 부두에 통행세를 매기자고 제안했다. 부두 사람들이 술렁인다.")
	if active("toll") and d - int(s.toll.day) >= int(c("toll").days): _toll_set("lapsed")
	if st("boat") == "none" and (int(Social.rel("sten").trust) >= int(c("boat").trust) or Social.remembers("sten", "story")):
		_open("boat")
	# deadlines: the world moves on without you
	if active("debt") and d - int(s.debt.day) >= int(c("debt").days): _debt_lapse()
	if active("dispute") and d - int(s.dispute.day) >= int(c("dispute").days): _close("dispute", "feud"); WS.post_news("하랄드와 브룬은 끝내 화해하지 않았다. 브룬은 이제 여관에 발길을 끊었다.")
	# a sold relic surfaces
	if done("pendant") and s.pendant.by == "sold" and int(s.pendant.sold_day) >= 0 and d - int(s.pendant.sold_day) >= 3 and not WS.fact("pendant_found_out"):
		WS.set_fact("pendant_found_out")
		if int(Social.rel("mira").trust) < 20:
			Social.change("helga", {"aff":-30,"trust":-40}, "성물을 장물아비에게 팔았다", "betrayed"); Social.add_faction("temple", -15)
			WS.post_news("세계수 펜던트가 뒷골목에서 발견됐다. 미라는 누가 팔았는지 입을 다물지 않았다.")
		else:
			WS.post_news("세계수 펜던트가 뒷골목에서 발견됐다. 미라는 판 사람에 대해 입을 다물었다.")
			Social.change("mira", {"trust":5}, "입을 다물어 줬다", "")
	# thefts keep happening while the thief is free
	if active("thief") and h == 3: WS.bump("thefts_total"); WS.bump("market_thefts")

# ---------------------------------------------------------------- debt (Geir)
func debt_left() -> int: return max(0, int(c("debt").amount) - int(s.debt.paid))

func debt_work() -> bool:
	if not active("debt"): return false
	Clock.advance(240)
	s.debt.paid = int(s.debt.paid) + int(c("debt").amount) / int(c("debt").work_shifts)
	Prof.add_xp("farmer", 2.0, "con"); P.since_food += 60
	Social.change("farmer", {"trust":4,"aff":3}, "빚 갚을 돈을 벌려고 함께 일했다", "")
	if debt_left() <= 0: _debt_paid("work")
	return true

func can_negotiate() -> bool:
	return int(Social.rel("solveig").trust) >= int(c("debt").negotiate_trust) or P.stat("cha") >= int(c("debt").negotiate_cha) \
		or Social.faction("council") >= 20 or Politics.rank() >= 1

func debt_negotiate() -> bool:
	if not active("debt"): return false
	if WS.fact("debt_nego_%d" % Clock.day()): return false
	WS.set_fact("debt_nego_%d" % Clock.day())
	if can_negotiate():
		Social.change("solveig", {"trust":-3}, "게이르의 빚을 나눠 갚게 해 달라고 설득당했다", "")
		_debt_paid("negotiate")
		return true
	Social.change("solveig", {"aff":-5}, "남의 빚에 끼어들었다", "")
	return false

func debt_pay() -> bool:
	if not active("debt") or Inv.gold < debt_left(): return false
	Inv.add_gold(-debt_left())
	_debt_paid("paid")
	return true

## Forging the ledger in Solveig's strongbox: a crime with witnesses, and the merchant's books stay a mess.
func debt_forge(pos: Vector2) -> bool:
	if not active("debt"): return false
	Crime.commit("theft", "solveig", pos)
	Economy.price_mods["g_ledger_mess"] = 1.08
	WS.set_fact("ledger_forged")
	_close("debt", "forged")
	Social.change("farmer", {"trust":6}, "빚 장부가 사라졌다고 기뻐했다", "")
	WS.post_news("솔베이그의 장부가 엉망이 됐다. 그녀는 모든 손님에게 값을 올려 받기 시작했다.")
	return true

func _debt_paid(by: String) -> void:
	_close("debt", by)
	var msg := {"work":"땀으로 빚을 함께 갚아 줬다","negotiate":"채권자를 설득해 숨통을 틔워 줬다","paid":"내 빚을 대신 갚아 줬다"}.get(by, "")
	Social.change("farmer", {"trust":15,"aff":10}, msg, "lifesaver")
	WS.post_news("농부 게이르가 밭을 지켰다.")

func _debt_lapse() -> void:
	_close("debt", "lapsed")
	WS.set_fact("geir_lost_farm")
	Social.change("farmer", {"aff":-5}, "", "")
	WS.post_news("게이르가 빚을 못 갚아 밭이 솔베이그에게 넘어갔다. 게이르는 이제 여관에서 술로 하루를 보낸다.")

# ---------------------------------------------------------------- dispute (Harald vs Brun)
func inspect_hearth() -> void:
	if not active("dispute"): return
	s.dispute.inspected = true
	WS.set_fact("hearth_truth")

func dispute_truth() -> bool:
	if not active("dispute") or not s.dispute.inspected: return false
	_close("dispute", "truth")
	Social.change("harald", {"trust":8,"respect":6}, "화덕 문제의 진짜 원인을 찾아 줬다", "")
	Social.change("brun", {"trust":10,"aff":8}, "내 솜씨의 억울함을 풀어 줬다", "")
	WS.post_news("하랄드가 굴뚝 청소를 하고 브룬에게 맥주를 샀다. 둘은 다시 웃으며 술잔을 부딪친다.")
	return true

func dispute_split() -> bool:
	if not active("dispute"): return false
	var both_trust: bool = int(Social.rel("harald").trust) >= 10 and int(Social.rel("brun").trust) >= 10
	if not both_trust:
		if Inv.gold < int(c("dispute").split_cost): return false
		Inv.add_gold(-int(c("dispute").split_cost))
	_close("dispute", "split")
	Social.change("harald", {"aff":4}, "수리비를 반씩 내자는 안을 냈다", ""); Social.change("brun", {"aff":3}, "수리비를 반씩 내자는 안을 냈다", "")
	return true

func dispute_side(who: String) -> void:
	if not active("dispute"): return
	var other := "brun" if who == "harald" else "harald"
	_close("dispute", "side_" + who)
	Social.change(who, {"trust":10,"aff":6}, "화덕 다툼에서 내 편을 들어 줬다", "")
	Social.change(other, {"aff":-15,"trust":-10}, "화덕 다툼에서 상대 편을 들었다", "")
	Economy.price_mods["g_grudge_" + other] = 1.0   # marker; actual effect via relations (prices use affection)

## Brun avoids the inn while the feud lasts (or forever if it ended badly).
func slot_override(id: String) -> Dictionary:
	var h := Clock.hour()
	if id == "brun" and h >= 19 and h < 22:
		if active("dispute") or (done("dispute") and s.dispute.by in ["feud", "side_harald"]): return {"at":"door_smithy"}
	if id == "farmer" and WS.fact("geir_lost_farm") and h >= 7 and h < 22: return {"at":"inn_floor"}
	if id == "orm" and active("thief") and not s.thief.caught and (h >= 22.0 or h < 2.0): return {"at":"market"}   # the night thief
	return {}

var _t := 0.0
func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5 or G.world == null or G.player == null or G.modal_open(): return
	_t = 0.0
	if stakeout_possible() and G.player.area == "outside" and G.player.global_position.distance_to(G.world.anchors.get("market", Vector2.ZERO)) < 72:
		catch_thief()
		CaseTalk.thief_scene()

# ---------------------------------------------------------------- pendant (Helga)
func learn_pendant_clue() -> void:
	if active("pendant"): s.pendant.clue = true

func search_oak() -> bool:
	if not active("pendant") or Inv.has("pendant") or WS.fact("pendant_taken"): return false
	WS.set_fact("pendant_taken"); Inv.add("pendant")
	return true

func pendant_return() -> bool:
	if not active("pendant") or not Inv.has("pendant"): return false
	Inv.remove("pendant")
	_close("pendant", "returned")
	Social.change("helga", {"trust":15,"aff":10}, "잃어버린 세계수 펜던트를 찾아 줬다", "lifesaver")
	Social.add_faction("temple", 8, true)
	WS.set_fact("helga_blessing")
	return true

func pendant_sell() -> bool:
	if not active("pendant") or not Inv.has("pendant"): return false
	Inv.remove("pendant"); Inv.add_gold(int(c("pendant").mira_pays))
	_close("pendant", "sold"); s.pendant.sold_day = Clock.day()
	Social.add_faction("underworld", 5)
	return true

# ---------------------------------------------------------------- boat (Sten)
func boat_add_planks() -> int:
	if not active("boat"): return 0
	var n := 0
	while Inv.has("plank") and int(s.boat.planks) < int(c("boat").planks):
		Inv.remove("plank"); s.boat.planks = int(s.boat.planks) + 1; n += 1
	return n

func boat_add_nails() -> bool:
	if not active("boat") or s.boat.nails or not Inv.has("nails"): return false
	Inv.remove("nails"); s.boat.nails = true
	return true

func boat_ready_to_work() -> bool:
	return active("boat") and int(s.boat.planks) >= int(c("boat").planks) and s.boat.nails

func boat_work() -> bool:
	if not boat_ready_to_work(): return false
	Clock.advance(180)
	s.boat.work = int(s.boat.work) + 1
	Social.change("sten", {"aff":4,"trust":4}, "", "")
	if int(s.boat.work) >= int(c("boat").work): _boat_done("together")
	return true

func boat_pay_orm() -> bool:
	if not active("boat") or Inv.gold < int(c("boat").orm_price): return false
	Inv.add_gold(-int(c("boat").orm_price))
	Social.change("orm", {"aff":8,"trust":4}, "큰 일감을 줬다", "")
	_boat_done("orm")
	return true

func _boat_done(by: String) -> void:
	_close("boat", by)
	if by == "together":
		Social.change("sten", {"trust":15,"aff":12}, "아버지의 배를 함께 고쳤다", "lifesaver")
	else:
		Social.change("sten", {"trust":6,"aff":6}, "아버지의 배를 고쳐 줬다 (목수에게 맡겨서)", "")
	WS.set_fact("boat_fixed")
	if G.world: G.world.refresh_river()
	WS.post_news("강가의 낡은 배가 다시 물에 떴다. 스텐이 새벽마다 깊은 물로 노를 젓는다.")

# ---------------------------------------------------------------- thief (Bern, Orm, Mira)
func stakeout_possible() -> bool:
	var h := Clock.hour()
	return active("thief") and not s.thief.caught and (h >= float(c("thief").watch_from) or h < float(c("thief").watch_to))

## Called when the player watches the market at night: Orm is caught in the act.
func catch_thief() -> bool:
	if not stakeout_possible(): return false
	s.thief.caught = true
	return true

func thief_to_guard() -> void:
	if not active("thief") or not s.thief.caught: return
	_close("thief", "jail")
	WS.set_counter("jailed_orm_until", Clock.day() + int(c("thief").jail_days))
	Inv.add_gold(int(c("thief").reward))
	Social.change("bern", {"trust":15,"respect":8}, "시장 도둑을 잡아 넘겼다", "")
	Social.change("orm", {"aff":-30,"trust":-30}, "나를 경비대에 넘겼다", "betrayed")
	Social.change("mira", {"aff":-5}, "내 빚쟁이를 감옥에 보냈다", "")
	WS.post_news("시장 도둑은 수습 목수 오름이었다. 노름빚 때문이라는 말이 돈다.")

func thief_release() -> void:
	if not active("thief") or not s.thief.caught: return
	s.thief["released"] = true
	Social.change("orm", {"aff":15,"trust":10}, "도둑질을 하다 걸렸는데 놓아줬다", "")

func can_settle_with_mira() -> bool:
	return s.thief.get("released", false) and (Social.faction("underworld") >= 10 or Prof.rank("thief") >= 0 or Inv.gold >= int(c("thief").orm_debt))

func thief_settle() -> bool:
	if not active("thief") or not can_settle_with_mira(): return false
	if Social.faction("underworld") < 10 and Prof.rank("thief") < 0: Inv.add_gold(-int(c("thief").orm_debt))
	_close("thief", "settled")
	Social.change("orm", {"trust":20,"aff":15}, "미라에게 진 빚을 정리해 줬다", "lifesaver")
	Social.change("mira", {"trust":3}, "빚 문제를 깔끔하게 정리했다", "")
	WS.post_news("밤마다 사라지던 시장 물건이 더는 없어지지 않는다. 베른 대장은 영문을 모른다.")
	return true

## Only problems you have actually heard about from someone go on the tracker.
func mark_seen(id: String) -> void:
	if s.has(id) and active(id): s[id]["seen"] = true

func seen(id: String) -> bool: return s[id].get("seen", false)

# ---------------------------------------------------------------- toll (Odil vs the dock)
func toll_sign(id: String) -> bool:
	if not active("toll") or id in s.toll.sigs or int(Social.rel(id).aff) < 0: return false
	s.toll.sigs.append(id)
	Social.change(id, {"trust":3}, "통행세 반대 서명을 함께 모았다", "")
	return true

func toll_petition() -> bool:
	if not active("toll") or s.toll.sigs.size() < c("toll").signatures.size(): return false
	_close("toll", "petition")
	for id in c("toll").signatures: Social.change(id, {"trust":8,"aff":6}, "부두를 통행세에서 지켜 냈다", "dock_hero")
	Social.change("odil", {"aff":-8}, "부두 사람들 편에 서서 내 안을 꺾었다", ""); Social.add_faction("council", -3)
	WS.set_fact("ferry_free")
	WS.post_news("서명 청원으로 부두 통행세가 철회됐다. 아스비에른은 당신에게 뱃삯을 받지 않겠다고 한다.")
	if G.world: G.world.refresh_river()
	return true

func can_compromise() -> bool:
	return Social.faction("council") >= int(c("toll").compromise_council) or Politics.rank() >= 1

func toll_compromise() -> bool:
	if not active("toll") or not can_compromise(): return false
	_close("toll", "compromise")
	Social.add_faction("council", 3)
	Social.change("bardo", {"aff":-6}, "외지 상인만 통행세를 내게 만들었다", "")
	Social.change("odil", {"trust":4}, "타협안을 냈다", "")
	for id in ["asbjorn", "gunhild"]: Social.change(id, {"aff":3}, "", "")
	Economy.price_mods["g_trader_toll"] = 1.03
	WS.post_news("부두 통행세는 외지 상인에게만 걷기로 했다. 바르도는 물건값을 올렸다.")
	if G.world: G.world.refresh_river()
	return true

func toll_support() -> bool:
	if not active("toll"): return false
	_toll_set("support")
	Social.add_faction("council", 8); Social.change("odil", {"trust":8,"aff":4}, "통행세 안을 지지했다", "")
	return true

func _toll_set(by: String) -> void:
	_close("toll", by)
	for id in ["asbjorn", "gunhild", "bardo"]: Social.change(id, {"aff":-10 if by == "support" else -3}, "통행세를 막지 못했다" if by == "lapsed" else "통행세에 찬성했다", "")
	Economy.price_mods["g_toll"] = 1.05
	WS.post_news("부두에 통행세가 생겼다. 생선과 외지 물건 값이 조금씩 올랐다.")
	if G.world: G.world.refresh_river()

func status_lines() -> Array:
	var out := []
	if active("debt") and seen("debt"): out.append("게이르의 빚: %dG 남음 (%d일)" % [debt_left(), int(c("debt").days) - (Clock.day() - int(s.debt.day))])
	if active("dispute") and seen("dispute"): out.append("하랄드·브룬 다툼" + (" (원인 파악)" if s.dispute.inspected else ""))
	if active("pendant") and seen("pendant"): out.append("헬가의 펜던트" + (" — 오래된 참나무?" if s.pendant.clue else ""))
	if active("boat") and seen("boat"): out.append("스텐의 배: 널빤지 %d/%d, 못 %s" % [int(s.boat.planks), int(c("boat").planks), "○" if s.boat.nails else "×"])
	if active("toll") and seen("toll"): out.append("부두 통행세: 반대 서명 %d/%d (%d일 남음)" % [s.toll.sigs.size(), c("toll").signatures.size(), int(c("toll").days) - (Clock.day() - int(s.toll.day))])
	if active("thief") and seen("thief"): out.append("시장 밤도둑" + (" (범인: 오름)" if s.thief.caught else " — 밤 22~2시 시장"))
	return out

func to_dict() -> Dictionary: return s.duplicate(true)
func from_dict(o: Dictionary) -> void:
	new_game()
	for k in o:
		if s.has(k):
			for kk in o[k]: s[k][kk] = o[k][kk]

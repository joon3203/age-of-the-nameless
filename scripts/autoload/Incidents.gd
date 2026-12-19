extends Node
## Multi-solution town incidents. First (and representative) one: the river turns black and the fish vanish.
## Ways it can end — each leaves a different town behind:
##   nest     : you track the cause upstream and destroy the mutant nest      (guild/fishers grateful, fast)
##   purify   : you bring a sample to Prof. Einar; his purifier cleans it     (university, research, no fight)
##   (supply) : you keep the inn fed from the pond — the town copes, the river stays sick for now
##   sigrid   : nobody acts → after a few days the hunter Sigrid burns the nest and takes the credit
## Visible aftermath: sludge on the banks, Sten's daily route, inn prices and menu, who people thank.
var river := {"state":"none","day":-1,"by":"","supply":0,"purifier_day":-1,"spawned_day":-1,"sample_taken":-1}

func new_game() -> void:
	river = {"state":"none","day":-1,"by":"","supply":0,"purifier_day":-1,"spawned_day":-1,"sample_taken":-1}
	if not Bus.hour_passed.is_connected(_on_hour):
		Bus.hour_passed.connect(_on_hour)
		Bus.fish_caught.connect(func(_f): _maybe_start())

var _t := 0.0
func _process(delta: float) -> void:
	_t += delta
	if _t < 1.0 or G.player == null or not active(): return
	_t = 0.0
	if G.player.area == "outside": near_source(G.player.global_position)

func active() -> bool: return river.state == "active"
func resolved() -> bool: return river.state == "resolved"

func _maybe_start() -> void:
	if river.state == "none" and (WS.counter("fish_caught") >= 3 or Clock.day() >= 2): start()

func _on_hour(h: int) -> void:
	if river.state == "none" and Clock.day() >= 1 and h >= 8: _maybe_start()
	if not active(): return
	var age := Clock.day() - int(river.day)
	if age >= 4 and not WS.fact("river_contract_posted"):
		WS.set_fact("river_contract_posted"); Contracts.inject("c_river_nest")
		WS.post_news("길드 게시판: '상류의 검은 점액 원인을 제거할 사람 구함.'")
	if age >= 6 and h >= 10: resolve("sigrid")

func start() -> void:
	if river.state != "none": return
	river.state = "active"; river.day = Clock.day()
	WS.set_fact("river_trouble")
	Economy.price_mods["food"] = 1.15
	WS.post_news("강물이 탁하게 변했다. 어부들이 빈 그물만 걷어 올린다. 여관의 생선 요리 값이 올랐다.")
	if G.world: G.world.refresh_river()

## A cause can be learnt by looking (upstream), by talking (Sten, when he trusts you) or by science (Einar).
func learn_cause(how: String) -> void:
	if WS.fact("river_cause_known"): return
	WS.set_fact("river_cause_known")
	Bus.say("원인을 알았다: 상류 강변의 변이 슬라임 둥지에서 검은 점액이 흘러나온다.", "info")
	P.log_history("강이 검게 변한 원인을 알아냈다 (%s)." % how)

func take_sample() -> bool:
	if not active() or int(river.sample_taken) == Clock.day(): return false
	river.sample_taken = Clock.day()
	Inv.add("river_sample")
	return true

func give_sample_to_einar() -> bool:
	var item := "river_sample" if Inv.has("river_sample") else ("fish_blackscale" if Inv.has("fish_blackscale") else "")
	if item == "" or not active(): return false
	Inv.remove(item)
	learn_cause("에이나르 교수의 분석")
	river.purifier_day = Clock.day() + 2
	Social.change("einar", {"respect":8,"trust":6}, "흥미로운 강물 시료를 가져왔다", "river")
	Research.observe("mutation")
	return true

func purifier_ready() -> bool: return int(river.purifier_day) >= 0 and Clock.day() >= int(river.purifier_day) and not Inv.has("purifier") and active()

func take_purifier() -> void:
	river.purifier_day = 9999
	Inv.add("purifier")

func pour_purifier() -> bool:
	if not Inv.has("purifier") or not active(): return false
	Inv.remove("purifier")
	resolve("purify")
	return true

## The supply route: deliver pond fish to the inn. Calms prices; the river itself stays sick.
func deliver_fish() -> int:
	var fish: Array = Inv.items.keys().filter(func(i): return "fish" in DB.item(i).get("tags", []) and i != "fish_blackscale")
	if fish.is_empty(): return 0
	var n := 0
	for f in fish:
		while Inv.has(f) and int(river.supply) + n < 5:
			Inv.remove(f); n += 1
	river.supply = int(river.supply) + n
	Inv.add_gold(n * 7)
	WS.bump("fish_delivered", n)
	if int(river.supply) >= 5 and not WS.fact("inn_supply_ok"):
		WS.set_fact("inn_supply_ok")
		Economy.price_mods["food"] = 1.0
		Social.change("harald", {"trust":12,"aff":8}, "생선이 끊겼을 때 여관을 먹여 살렸다", "river_hero")
		Social.change("liv", {"aff":-10}, "생선 장사를 가로챘다", "rival")
		WS.post_news("붉은 사슴 여관에 다시 생선이 들어온다. 연못 생선이지만 손님들은 반긴다.")
	return n

func can_destroy_nest() -> bool:
	if not active() or G.world == null: return false
	var src: Vector2 = G.world.anchors.get("river_source", Vector2.ZERO)
	for m in G.world.monsters:
		if is_instance_valid(m) and not m.dead and m.id == "slime_mut" and m.global_position.distance_to(src) < 170: return false
	return true

func destroy_nest() -> bool:
	if not can_destroy_nest(): return false
	resolve("nest")
	return true

## Spawn the nest's guardians when the player first comes close each day.
func near_source(pos: Vector2) -> void:
	if not active() or int(river.spawned_day) == Clock.day() or G.world == null: return
	var src: Vector2 = G.world.anchors.get("river_source", Vector2.ZERO)
	if pos.distance_to(src) > 220: return
	river.spawned_day = Clock.day()
	for i in 3:
		G.world.spawn_monster("slime_mut", src + Vector2(40, 0).rotated(i * 2.1), "north_woods")
	Bus.say("검은 점액이 꿈틀거리며 일어난다!", "crime")

func resolve(by: String) -> void:
	if not active(): return
	river.state = "resolved"; river.by = by
	WS.set_fact("river_clean"); WS.set_fact("river_by_" + by)
	if not WS.fact("inn_supply_ok"): Economy.price_mods["food"] = 1.0
	Economy.price_mods["sell_fish_trout"] = 1.2      # the inn wants river fish again
	match by:
		"nest":
			Social.change("sten", {"trust":20,"aff":15,"respect":10}, "강을 되살린 은인", "river_hero")
			Social.change("harald", {"trust":10,"aff":6}, "강을 되살렸다", "river_hero")
			Social.add_faction("guild", 5); Social.add_fame(3, "hero")
			WS.post_news("누군가 상류의 변이 둥지를 부쉈다. 강물이 다시 맑아진다. 어부 스텐이 동네방네 자랑하고 다닌다.")
			P.log_history("상류의 변이 둥지를 부숴 강을 되살렸다.")
		"purify":
			Social.change("sten", {"trust":15,"aff":10}, "학자를 데려와 강을 고쳤다", "river_hero")
			Social.change("einar", {"respect":10,"trust":8}, "정화제 실험을 함께 성공시켰다", "river_hero")
			Social.add_faction("university", 8); Social.add_fame(2, "scholar")
			Research.notes += 3.0
			WS.post_news("대학의 정화제가 강을 맑혔다. 에이나르 교수는 '공동 연구자'의 이름을 빼놓지 않았다.")
			P.log_history("에이나르 교수와 정화제로 강을 되살렸다.")
		"sigrid":
			Social.change("sten", {"aff":-3}, "강이 죽어갈 때 남의 일처럼 굴었다", "")
			Social.change("sigrid", {"respect":-5}, "", "")
			WS.set_fact("sigrid_river_hero")
			WS.post_news("헌터 시그리드가 상류의 둥지를 불태웠다. 사람들이 그녀의 이름을 연호한다.")
	if G.world: G.world.refresh_river()

## Where Sten should be: the incident moves him (complaining in the plaza, or fishing the pond on contract).
func slot_override(npc_id: String) -> Dictionary:
	if npc_id != "sten": return {}
	if active():
		if WS.fact("inn_supply_ok"): return {"at":"pond_bank"} if Clock.hour() >= 6 and Clock.hour() < 18 else {}
		if Clock.hour() >= 8 and Clock.hour() < 18: return {"at":"plaza"}
	return {}

func status_lines() -> Array:
	if river.state == "none": return []
	if resolved():
		return ["강: 맑음 (%s)" % {"nest":"당신이 둥지를 부숨","purify":"정화제","sigrid":"시그리드가 해결","ecology":"생태 조사로 봉인"}.get(river.by, river.by)]
	var t := ["강: 검게 오염됨 (%d일째)" % (Clock.day() - int(river.day))]
	if WS.fact("river_cause_known"): t.append("원인: 상류 변이 둥지")
	if int(river.purifier_day) >= 0 and int(river.purifier_day) < 9999: t.append("에이나르의 정화제: %s" % ("준비됨" if Clock.day() >= int(river.purifier_day) else "%d일 뒤" % (int(river.purifier_day) - Clock.day())))
	if WS.fact("inn_supply_deal") and not WS.fact("inn_supply_ok"): t.append("여관 납품 %d/5" % int(river.supply))
	return t

func to_dict() -> Dictionary: return river.duplicate()
func from_dict(o: Dictionary) -> void:
	new_game()
	for k in o: river[k] = o[k]

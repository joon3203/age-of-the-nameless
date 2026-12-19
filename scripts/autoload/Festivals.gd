extends Node
## Recurring town events (every season, so missing one is never final). While one runs, people gather,
## the place is decorated, demand shifts and there are several roles: compete, sell, share, watch, keep watch.
## The river festival is sombre and has no contest while the river is still sick — the incident matters.
var today := ""        # festival id announced for today
var state := {}        # per-run state: {best_cm, entered, lantern, table, stall_sold, pie, suspect, judged}
var running := ""

func new_game() -> void:
	today = ""; state = {}; running = ""
	if not Bus.hour_passed.is_connected(_on_hour):
		Bus.hour_passed.connect(_on_hour)
		Bus.fish_caught.connect(_on_fish)

func cfg() -> Dictionary: return DB.d.get("festivals", {})
func f(id: String) -> Dictionary: return cfg().get(id, {})

func scheduled_today() -> String:
	var sd := Clock.day() % 14
	for id in cfg():
		var d: Dictionary = cfg()[id]
		if int(d.season_day) == sd and d.seasons.any(func(x): return int(x) == Clock.season()): return id
	return ""

func is_running(id := "") -> bool:
	return running != "" and (id == "" or running == id)

func somber() -> bool: return running == "river_festival" and Incidents.active()

func _on_hour(h: int) -> void:
	var id := scheduled_today()
	if id != today:
		today = id
		if id != "": WS.post_news("오늘 %s! (%d~%d시, %s)" % [f(id).name, int(f(id).from), int(f(id).to), {"river_festival":"강변","harvest_fair":"광장"}.get(id, "")])
	if running == "" and id != "" and h >= int(f(id).from) and h < int(f(id).to): _begin(id)
	elif running != "" and (id != running or h >= int(f(running).to) or h < int(f(running).from)): _end()

func _begin(id: String) -> void:
	running = id
	state = {"best_cm":0,"entered":false,"lantern":false,"table":false,"stall_sold":0,"stall":false,"pie":false,"suspect":true,"judged":false}
	if id == "river_festival":
		Economy.price_mods["g_festival"] = 1.05
		if somber(): WS.post_news("강물이 검어 축제가 쓸쓸하다. 낚시 대회는 열리지 않는다.")
	else:
		Economy.price_mods["sell_turnip"] = 1.3; Economy.price_mods["sell_wheat"] = 1.3
	WS.bump("festivals_seen")
	if G.world: G.world.festival_decor(id, true); G.world.resync_npcs()

func _end() -> void:
	var id := running
	if id == "river_festival" and state.get("entered", false) and not somber() and not state.get("judged", false): judge_contest()
	running = ""
	Economy.price_mods.erase("g_festival"); Economy.price_mods.erase("sell_turnip"); Economy.price_mods.erase("sell_wheat")
	if G.world: G.world.festival_decor(id, false); G.world.resync_npcs()

## Attendees drift to the festival spots.
func slot_override(id: String) -> Dictionary:
	if running == "" or Social.dead_npcs.has(id): return {}
	var d := f(running)
	if not (id in d.attend): return {}
	if somber() and hash(id) % 3 != 0: return {}   # most people stay home when the river is black
	var spots: Array = d.spots
	return {"at": spots[abs(hash(id)) % spots.size()]}

# ---------------------------------------------------------------- river festival
func enter_contest() -> bool:
	if not is_running("river_festival") or somber() or state.entered: return false
	state.entered = true; return true

func _on_fish(id: String) -> void:
	if is_running("river_festival") and state.get("entered", false) and Fishing.journal.has(id):
		state.best_cm = max(int(state.best_cm), int(Fishing.last_size))

func judge_contest() -> bool:
	if state.is_empty(): return false
	state.judged = true
	var d := f("river_festival")
	var bar := int(d.contest_cm) + (4 if WS.fact("boat_fixed") else 0)   # Sten fishes deeper once his boat floats
	var won := int(state.best_cm) > bar
	if won:
		Inv.add_gold(int(d.prize)); Social.add_fame(2)
		Social.change(d.contest_npc, {"respect":8,"aff":4}, "강가 축제 낚시 대회에서 나를 이겼다", "contest")
		WS.post_news("강가 축제 낚시 대회 우승: 이름 없던 이방인! (%dcm)" % int(state.best_cm))
	else:
		WS.post_news("강가 축제 낚시 대회는 올해도 %s의 차지였다. (%dcm)" % [DB.npc(d.contest_npc).name, bar])
	return won

func float_lantern(with_id := "") -> bool:
	if not is_running("river_festival") or state.lantern or Inv.gold < int(f("river_festival").lantern_price): return false
	Inv.add_gold(-int(f("river_festival").lantern_price)); state.lantern = true
	P.train_stat("wil", 1.0)
	if with_id != "": Social.change(with_id, {"aff":6,"trust":3}, "강가 축제에서 함께 등불을 띄웠다", "lantern")
	return true

func share_at_table(dish: String) -> bool:
	if running == "" or state.table or not Inv.has(dish): return false
	Inv.remove(dish); state.table = true
	Social.add_faction("citizens", 3); Social.change("harald", {"aff":2}, "", "")
	return true

# ---------------------------------------------------------------- harvest fair
func rent_stall() -> bool:
	if not is_running("harvest_fair") or state.stall or Inv.gold < int(f("harvest_fair").stall_fee): return false
	Inv.add_gold(-int(f("harvest_fair").stall_fee)); state.stall = true; return true

## Sell produce, fish and dishes at a festival premium (capped so it can't become an infinite money tap).
func stall_sell() -> int:
	if not is_running("harvest_fair") or not state.stall: return 0
	var d := f("harvest_fair"); var got := 0
	for i in Inv.items.keys():
		var it := DB.item(i)
		if not (i in ["turnip", "wheat"] or "fish" in it.get("tags", []) or "dish" in it.get("tags", [])) or i == "fish_blackscale": continue
		while Inv.has(i) and int(state.stall_sold) < int(d.stall_max):
			Inv.remove(i); state.stall_sold = int(state.stall_sold) + 1
			got += max(1, int(float(it.price) * float(d.stall_mul)))
	if got > 0: Inv.add_gold(got); Fishing.add_hobby("cooking", 0.5)
	return got

func enter_pie(dish: String) -> Dictionary:
	if not is_running("harvest_fair") or state.pie or not Inv.has(dish): return {}
	Inv.remove(dish); state.pie = true
	var sc := int(DB.item(dish).price) + Fishing.level("cooking")
	var won := sc > int(f("harvest_fair").pie_bar)
	if won:
		Inv.add_gold(int(f("harvest_fair").pie_prize)); Social.add_fame(1)
		Social.change("harald", {"respect":5}, "장터 요리 대회에서 1등을 했다", "contest")
	return {"score":sc,"won":won}

## A pickpocket works the crowd; stopping him depends on your hands (dex) or your uniform.
func catch_suspect() -> bool:
	if not is_running("harvest_fair") or not state.suspect: return false
	state.suspect = false
	var ok: bool = P.stat("dex") >= 6 or Prof.rank("soldier") >= 0 or Inv.equip.armor == "armor_guard"
	if ok:
		Social.change("bern", {"trust":6}, "장터 소매치기를 잡았다", ""); Social.add_faction("citizens", 4)
	else:
		Social.add_faction("citizens", -1)
		WS.post_news("장터에서 소매치기가 레기나 부인의 지갑을 털어 달아났다.")
	return ok

func to_dict() -> Dictionary: return {"t":today,"s":state,"r":running}
func from_dict(o: Dictionary) -> void:
	today = o.get("t", ""); state = o.get("s", {}); running = o.get("r", "")

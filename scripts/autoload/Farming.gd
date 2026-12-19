extends Node
## Plots near the farmhouse. Plant seeds, water daily (rain waters for you), harvest when grown.
## Winter halts growth; high forest danger lets pests eat unattended crops. Ties farming to hunting and seasons.
var plots := {}     # "i" -> {crop, grown(float days), watered_day, ready}

var famine := false   # this season's harvest failed (blight, drought or rot)

func new_game() -> void:
	plots = {}; famine = false
	if not Bus.day_passed.is_connected(_on_day):
		Bus.day_passed.connect(_on_day)
		Bus.season_changed.connect(_on_season)

## Bad years come: one season in five (never the first spring or winter) the fields fail.
## Crops barely grow and yield little, food costs more, and hungry people turn on the rulers.
func _on_season(sea: int) -> void:
	var year_season := Clock.day() / Clock.DAYS_PER_SEASON
	var was := famine
	famine = sea != 3 and year_season > 0 and (hash(str(year_season * 7919 + 13)) % 100) < int(cfg().get("famine_chance", 20))
	if famine:
		Economy.price_mods["food"] = 1.45; Economy.price_mods["meat"] = 1.3
		WS.set_fact("famine"); WS.post_news("흉년이다. 밭마다 이삭이 검게 말라 간다. 빵값이 뛴다.")
		P.log_history("흉년이 들었다.")
	elif was:
		Economy.price_mods.erase("food"); Economy.price_mods.erase("meat")
		WS.facts.erase("famine"); WS.post_news("흉년이 끝났다. 새 철의 씨앗이 뿌려진다.")

func cfg() -> Dictionary: return DB.bal("farm", {})

func allowed_plots() -> int:
	var r := Prof.rank("farmer")
	return int(cfg().plots_per_rank.get(str(r), 8 if r >= 2 else 0))

func plot(i: int) -> Dictionary: return plots.get(str(i), {})

func can_use(i: int) -> bool: return i < allowed_plots()

func plant(i: int, seed_id: String) -> bool:
	if not can_use(i) or not plot(i).is_empty() or not Inv.has(seed_id): return false
	var crop: String = DB.item(seed_id).get("crop", "")
	if crop == "": return false
	Inv.remove(seed_id)
	plots[str(i)] = {"crop":crop,"grown":0.0,"watered":Clock.day(),"ready":false}
	Prof.add_xp("farmer", 0.5, "con")
	return true

func water(i: int) -> void:
	var p := plot(i)
	if p.is_empty(): return
	p.watered = Clock.day()
	Prof.add_xp("farmer", 0.3)

func stage(i: int) -> int:
	var p := plot(i)
	if p.is_empty(): return -1
	var days := float(cfg().crops[p.crop].days)
	return 3 if p.ready else int(clamp(float(p.grown) / days * 3.0, 0, 2))

func harvest(i: int) -> int:
	var p := plot(i)
	if p.is_empty() or not p.ready: return 0
	var c: Dictionary = cfg().crops[p.crop]
	var n := randi_range(int(c.yield[0]), int(c.yield[1])) + int(Prof.level("farmer") / 20.0)
	if Combos.soil_tired(): n = max(1, n - 1)
	if famine: n = max(1, n / 2)
	if Science.has_invention("waterwheel"): n += 1
	Inv.add(c.item, n)
	plots.erase(str(i))
	Prof.bump("harvests"); WS.bump("harvests")
	Prof.add_xp("farmer", float(c.xp), "con")
	return n

func _on_day(_d: int) -> void:
	var winter := Clock.season() == 3
	for k in plots.keys():
		var p: Dictionary = plots[k]
		if p.ready: continue
		var wet := int(p.watered) >= Clock.day() - 1 or Clock.weather == "rain"
		if wet and not winter: p.grown = float(p.grown) + (0.4 if famine else 1.0)
		if float(p.grown) >= float(cfg().crops[p.crop].days): p.ready = true
		if WS.danger() >= float(cfg().pest_danger) and randf() < 0.25:
			plots.erase(k)
			Bus.say("밤사이 몬스터가 밭 하나를 망쳐 놓았다!", "bad")
	if famine: Power.add_unrest(0.8)
	if G.world: G.world.refresh_farm()

func to_dict() -> Dictionary: return {"p":plots,"fam":famine}
func from_dict(o: Dictionary) -> void: plots = o.get("p", {}); famine = bool(o.get("fam", false))

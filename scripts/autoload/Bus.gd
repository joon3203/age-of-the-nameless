extends Node
## Global signal hub. Systems talk through here so they stay decoupled.
signal toast(text: String, kind: String)            # kind: info/good/bad/crime/news
signal hour_passed(hour: int)
signal day_passed(day: int)
signal season_changed(season: int)
signal stats_changed
signal inventory_changed
signal gold_changed(delta: int)
signal monster_killed(monster_id: String, zone: String, pos: Vector2)
signal contract_changed
signal profession_changed(pid: String)
signal rank_up(pid: String, rank_name: String)
signal crime_committed(crime: Dictionary)
signal crime_reported(crime: Dictionary)
signal wanted_changed(level: int)
signal news(text: String)
signal area_changed(area_id: String)
signal player_hit(amount: float)
signal player_died
signal npc_died(npc_id: String)
signal relation_changed(npc_id: String)
signal open_menu(tab: String)
signal fact_set(fact: String)
signal fish_caught(fish_id: String)
signal dish_cooked(dish_id: String)

func say(text: String, kind := "info") -> void:
	toast.emit(text, kind)

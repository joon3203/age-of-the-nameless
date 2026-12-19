extends Node
## The nameless one's body and mind: stats, vitals, needs, injuries, history. Scene-independent.
var pname := "무명인"
var race := "human"
var look := {"hair":"short","hair_color":"brown"}
var stats := {"str":5,"dex":5,"int":5,"wil":5,"cha":5,"con":5}
var hp := 40.0; var stamina := 60.0; var mana := 10.0
# needs in game-minutes since last satisfied
var since_food := 0.0; var since_water := 0.0; var since_sleep := 0.0
var injuries: Array = []       # ids from balance.injuries
var deaths := 0
var history: Array = []        # permanent chronicle [{day,text}]
var alive := true
var kills := {}
var stat_xp := {}

func new_game(race_id: String, nm: String, lk: Dictionary) -> void:
	race = race_id; pname = nm; look = lk
	stats = DB.d.races[race].stats.duplicate()
	since_food = 0.0; since_water = 0.0; since_sleep = 0.0
	injuries = []; deaths = 0; history = []; alive = true; kills = {}; stat_xp = {}
	hp = max_hp(); stamina = max_stamina(); mana = max_mana()
	log_history("%s이(가) 룬하임 땅에 이름 없이 발을 들였다." % race_label())

func race_label() -> String: return DB.d.races[race].name
func log_history(t: String) -> void:
	history.append({"day": Clock.day(), "date": Clock.date_str(), "text": t})

func stat(k: String) -> int: return int(stats.get(k, 5))

func train_stat(k: String, amt: float) -> void:
	## Stats grow slowly from use; cost rises with level.
	stat_xp[k] = float(stat_xp.get(k, 0.0)) + amt
	var need := 18.0 + stat(k) * stat(k) * 1.2
	if stat_xp[k] >= need and stat(k) < 30:
		stat_xp[k] -= need
		stats[k] = stat(k) + 1
		Bus.say("%s 상승! (%d)" % [stat_label(k), stats[k]], "good")
		Sfx.play("level")
		Bus.stats_changed.emit()

func stat_label(k: String) -> String:
	return {"str":"힘","dex":"민첩","int":"지능","wil":"정신","cha":"매력","con":"체력"}.get(k, k)

# ---- derived ---
func injury_list() -> Array:
	var out := []
	for i in injuries:
		out.append(DB.bal("injuries", {}).get(i, {}))
	return out

func _stage(kind: String) -> Dictionary:
	var t := since_food if kind == "hunger" else since_water
	var result := {}
	for s in DB.bal(kind + "_stages", []):
		if t >= float(s.days) * 1440.0: result = s
	return result

func hunger_stage() -> Dictionary: return _stage("hunger")
func thirst_stage() -> Dictionary: return _stage("thirst")
func sleep_stage() -> Dictionary:
	var result := {}
	for s in DB.bal("sleep_stages", []):
		if since_sleep >= float(s.hours) * 60.0: result = s
	return result

func _mul(key: String) -> float:
	var m := 1.0
	for st in [hunger_stage(), thirst_stage(), sleep_stage()]:
		m *= float(st.get(key, 1.0))
	for inj in injury_list():
		m *= float(inj.get(key, 1.0))
	return m

func max_hp() -> float:
	return (30.0 + stat("con") * 4.0 + stat("str")) * _mul("hp_mul") * Succession.hp_mul()
func max_stamina() -> float:
	return (50.0 + stat("con") * 3.0 + stat("dex") * 2.0) * _mul("st_mul")
func max_mana() -> float:
	var base := 6.0 + stat("wil") * 1.5 + stat("int") * 0.5
	base += float(Prof.level("mage")) * 1.6 if Prof.in_slot("mage") else float(Prof.level("mage")) * 0.4
	return base
func stamina_regen() -> float: return 16.0 * _mul("regen_mul")
func move_mul() -> float: return _mul("move_mul") * Inv.encumbrance_mul()
func learn_mul() -> float: return _mul("learn_mul")

func melee_power() -> float:
	var w := Inv.weapon()
	var base := float(w.get("weapon", {}).get("dmg", 3)) * Inv.cond_mul(Inv.equip.weapon)
	var skill: float = 1.0 + stat("str") * 0.06 + stat("dex") * 0.02
	if DB.d.races[race].has("melee_mul"): skill *= float(DB.d.races[race].melee_mul)
	skill *= 1.0 + float(Prof.level("hunter")) * 0.006
	return base * skill
func spell_power() -> float:
	var m := 1.0 + stat("int") * 0.05 + stat("wil") * 0.04 + float(Prof.level("mage")) * 0.012
	if DB.d.races[race].has("magic_mul"): m *= float(DB.d.races[race].magic_mul)
	return m * Magic.power_mul()
func armor() -> float:
	return float(Inv.armor_item().get("armor", {}).get("def", 0)) * Inv.cond_mul(Inv.equip.armor)

# ---- needs ---
func tick_needs(mins: float) -> void:
	if not G.in_game or not alive: return
	since_food += mins; since_water += mins; since_sleep += mins
	if since_water >= float(DB.bal("death_no_water_days", 10)) * 1440.0:
		die("갈증으로 쓰러졌다"); return
	if since_food >= float(DB.bal("death_no_food_days", 20)) * 1440.0:
		die("굶주림으로 쓰러졌다"); return
	hp = min(hp, max_hp()); stamina = min(stamina, max_stamina()); mana = min(mana, max_mana())
	mana = min(max_mana(), mana + mins * 0.05 * (1.0 + stat("wil") * 0.1))

func eat(hours: float) -> void:
	since_food = max(-float(DB.bal("max_food_buffer_h", 8)) * 60.0, since_food - hours * 60.0)
	Bus.stats_changed.emit()
func drink(hours: float) -> void:
	since_water = max(-float(DB.bal("max_water_buffer_h", 8)) * 60.0, since_water - hours * 60.0)
	Bus.stats_changed.emit()

func add_injury(id: String) -> void:
	if id in injuries: return
	injuries.append(id)
	var inj: Dictionary = DB.bal("injuries", {}).get(id, {})
	Bus.say("부상: %s" % inj.get("name", id), "bad")
	Bus.stats_changed.emit()
func heal_injuries() -> void:
	injuries.clear(); Bus.stats_changed.emit()

func sleep(hours: float, quality: float) -> void:
	## quality 0..1: restores vitals proportional to hours*quality. Outdoors is poor.
	Clock.advance(hours * 60.0)
	var r: float = clamp(hours / 8.0, 0.0, 1.0) * quality
	since_sleep = max(0.0, since_sleep - hours * 60.0 * (1.0 + 2.0 * quality))
	hp = min(max_hp(), hp + max_hp() * r)
	stamina = max_stamina(); mana = min(max_mana(), mana + max_mana() * r)
	Bus.stats_changed.emit()

func damage(amount: float) -> float:
	if not alive: return 0.0
	var a: float = max(1.0, amount - armor())
	Inv.wear(Inv.equip.armor, 1.2)
	Life.add_dirt(2.0)
	hp -= a
	if a >= max_hp() * float(DB.bal("injury_threshold", 0.4)) and hp > 0.0:
		add_injury("deep_wound" if G.rng.randf() < 0.6 else "fracture")
	Bus.player_hit.emit(a); Bus.stats_changed.emit()
	if hp <= 0.0:
		hp = 0.0; die("쓰러졌다")
	return a

func die(reason: String) -> void:
	if not alive: return
	alive = false
	deaths += 1
	Succession.last_cause = reason
	log_history("죽음의 문턱에 섰다 (%s)." % reason)
	Bus.say(reason, "bad")
	Bus.player_died.emit()

func revive() -> void:
	## The temple's charity: survival with a price. See balance.death_*.
	alive = true
	hp = max_hp() * 0.5; stamina = max_stamina() * 0.5
	since_food = min(since_food, 300.0); since_water = min(since_water, 300.0)
	var loss := int(Inv.gold * float(DB.bal("death_gold_loss", 0.4)))
	Inv.add_gold(-loss)
	add_injury("deep_wound")
	Bus.say("신전에서 눈을 떴다. 치료비로 %d골드를 잃었다." % loss, "bad")
	Bus.stats_changed.emit()

func to_dict() -> Dictionary:
	return {"name":pname,"race":race,"look":look,"stats":stats,"hp":hp,"st":stamina,"mp":mana,"food":since_food,"water":since_water,"sleep":since_sleep,"inj":injuries,"deaths":deaths,"hist":history,"alive":alive,"kills":kills,"sxp":stat_xp}
func from_dict(o: Dictionary) -> void:
	pname=o.name; race=o.race; look=o.look; stats=o.stats; hp=float(o.hp); stamina=float(o.st); mana=float(o.mp)
	since_food=float(o.food); since_water=float(o.water); since_sleep=float(o.sleep); injuries=o.inj; deaths=int(o.deaths)
	history=o.hist; alive=bool(o.get("alive",true)); kills=o.get("kills",{}); stat_xp=o.get("sxp",{})

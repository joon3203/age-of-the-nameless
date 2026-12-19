extends Node
## Family: children are real NPCs (runtime defs injected into DB.d.npcs) living in the player's house.
## 1 game day = 1 year of a child's life. What you teach and how much time you give decides who they become.
var kids: Array = []      # {id, name, born, race, bond, edu:{subject:pts}, last_seen, spoiled, career, left}
var expecting := -1       # day the baby arrives, -1 = none
var _n := 0

func new_game() -> void:
	_strip_defs()
	kids = []; expecting = -1; _n = 0
	if not Bus.day_passed.is_connected(_on_day):
		Bus.day_passed.connect(_on_day)

func cfg() -> Dictionary: return DB.d.get("children", {})
func kid(id: String) -> Dictionary:
	for k in kids: if k.id == id: return k
	return {}
func is_child(id: String) -> bool: return not kid(id).is_empty()
func living_home() -> Array: return kids.filter(func(k): return k.career == "" and not k.left)
func age(k: Dictionary) -> int: return Clock.day() - int(k.born)
func stage_idx(k: Dictionary) -> int:
	var st: Array = cfg().stages
	var i := 0
	for j in st.size(): if age(k) >= int(st[j].from): i = j
	return i
func stage_name(k: Dictionary) -> String: return cfg().stages[stage_idx(k)].name
func is_adult(k: Dictionary) -> bool: return stage_idx(k) >= cfg().stages.size() - 1

# ---------------------------------------------------------------- getting a family
func conceive_missing() -> Array:
	var miss := []
	if Romance.spouse == "": miss.append("배우자 필요")
	elif int(Social.rel(Romance.spouse).aff) < int(cfg().conceive_aff): miss.append("배우자 호감 %d/%d" % [Social.rel(Romance.spouse).aff, cfg().conceive_aff])
	if not Housing.owned: miss.append("집 필요")
	if expecting >= 0: miss.append("이미 새 식구를 기다리는 중")
	if kids.size() >= int(cfg().max): miss.append("아이는 %d명까지" % int(cfg().max))
	return miss

func conceive() -> bool:
	if not conceive_missing().is_empty(): return false
	expecting = Clock.day() + int(cfg().expect_days)
	Social.change(Romance.spouse, {"aff":5}, "함께 아이를 갖기로 했다", "family")
	P.log_history("%s와(과) 아이를 갖기로 했다." % DB.npc(Romance.spouse).name)
	return true

func adopt_missing() -> Array:
	var miss := []
	if not Housing.owned: miss.append("집 필요")
	if Social.faction("temple") < int(cfg().adopt_temple): miss.append("신전 평판 %d 필요" % int(cfg().adopt_temple))
	if Crime.is_wanted(): miss.append("수배자")
	if Social.infamy >= int(cfg().infamy_limit): miss.append("악명이 높다")
	if Inv.gold < int(cfg().adopt_fee): miss.append("헌금 %dG" % int(cfg().adopt_fee))
	if kids.size() >= int(cfg().max): miss.append("아이는 %d명까지" % int(cfg().max))
	return miss

func adopt() -> Dictionary:
	if not adopt_missing().is_empty(): return {}
	Inv.add_gold(-int(cfg().adopt_fee))
	Social.add_faction("temple", 3); Social.add_faction("citizens", 2)
	var k := _add_kid(Clock.day() - int(cfg().adopt_age), "human" if randf() < 0.6 else ["elf", "dwarf"][randi() % 2], true)
	P.log_history("신전의 고아 %s을(를) 입양했다." % k.name)
	return k

func _add_kid(born: int, race: String, adopted := false) -> Dictionary:
	_n += 1
	var names: Array = cfg().names
	var k := {"id":"child_%d" % _n,"name":names[(_n * 3 + Clock.day()) % names.size()],"born":born,"race":race,
		"bond":20 if adopted else 40,"edu":{},"last_seen":Clock.day(),"spoiled":0,"career":"","left":false,
		"hair":["short","bob","long","spiky"][_n % 4],"hair_color":P.look.get("hair_color","brown") if _n % 2 == 1 else "brown"}
	kids.append(k)
	_inject(k)
	if G.world: G.world.spawn_npc(k.id)
	Social.rel(k.id).met = true
	Social.change(k.id, {"aff":30 if not adopted else 10,"trust":20 if not adopted else 5}, "", "")
	WS.set_fact("parent")
	Bus.say("새 식구 %s이(가) 생겼다!" % k.name, "good")
	Sfx.play("level")
	return k

# ---------------------------------------------------------------- runtime NPC defs
func _def_for(k: Dictionary) -> Dictionary:
	var st := stage_idx(k)
	var body: String = k.race if k.race != "human" else "human"
	var sched: Array
	var job := stage_name(k)
	var faction := "citizens"
	var outfit := "tunic_blue" if int(k.bond) >= 40 else "tunic_gray"
	if k.career != "":
		var c: Dictionary = cfg().careers[k.career]
		job = c.job; faction = c.faction; outfit = c.outfit
		sched = [{"from":7,"to":19,"at":c.anchor},{"from":19,"to":7,"at":"home"}]
	elif st == 0:
		sched = [{"from":0,"to":24,"at":"home"}]
	elif st == 1:
		sched = [{"from":9,"to":14,"at":"library_seat"},{"from":14,"to":18,"at":"plaza"},{"from":18,"to":9,"at":"home"}]
	else:
		var top := top_subject(k)
		var anchor: String = cfg().careers.get(top, {}).get("anchor", "plaza") if top != "" else "plaza"
		sched = [{"from":8,"to":17,"at":anchor},{"from":17,"to":8,"at":"home"}]
	return {"name":k.name,"race":k.race,"job":job,"role":"child","faction":faction,"child":true,
		"look":{"body":body,"outfit":outfit,"hair":k.hair,"hair_color":k.hair_color},
		"home":"house_player","personality":"curious","likes":["apple","flower","bread"],"dislikes":[],"wealth":2,"schedule":sched}

func _inject(k: Dictionary) -> void:
	var d := _def_for(k)
	if DB.d.npcs.has(k.id):
		var cur: Dictionary = DB.d.npcs[k.id]
		for key in d: cur[key] = d[key]   # in place: the live NPC holds this dict
	else:
		DB.d.npcs[k.id] = d

func _strip_defs() -> void:
	for id in DB.d.npcs.keys():
		if str(id).begins_with("child_"): DB.d.npcs.erase(id)

## Spread family members around the room instead of stacking them on one tile.
func home_offset(id: String) -> Vector2:
	if id == Romance.spouse: return Vector2.ZERO
	var hi := Succession.household.find(id)
	if hi >= 0: return [Vector2(28, 4), Vector2(-30, 4)][hi % 2]
	for i in kids.size():
		if kids[i].id == id: return [Vector2(-18, -6), Vector2(16, -10), Vector2(0, -22)][i % 3]
	return Vector2.ZERO

func scale_for(id: String) -> float:
	var k := kid(id)
	return 1.0 if k.is_empty() else float(cfg().stages[stage_idx(k)].scale)

# ---------------------------------------------------------------- upbringing
func top_subject(k: Dictionary) -> String:
	var best := ""; var bv := 0
	for s in k.edu:
		if int(k.edu[s]) > bv: bv = int(k.edu[s]); best = s
	return best

func can_play(k: Dictionary) -> bool: return not is_adult(k) and not WS.fact("play_%s_%d" % [k.id, Clock.day()])
func can_teach(k: Dictionary, subj: String) -> bool:
	return not is_adult(k) and age(k) >= int(cfg().subjects[subj].min_age) and not WS.fact("teach_%s_%d" % [k.id, Clock.day()])

func play(id: String) -> void:
	var k := kid(id)
	WS.set_fact("play_%s_%d" % [id, Clock.day()])
	Clock.advance(60)
	k.bond = min(100, int(k.bond) + 6); k.last_seen = Clock.day()
	Social.change(id, {"aff":4}, "", "")
	P.since_sleep = max(0.0, P.since_sleep - 30.0)   # it's restful
	if Romance.spouse != "": Social.change(Romance.spouse, {"aff":1}, "", "")

## Teaching gain depends on your own stat and whether you practise that profession.
func teach_gain(subj: String) -> int:
	var s: Dictionary = cfg().subjects[subj]
	var g := 2 + P.stat(s.stat) / 3
	if s.prof != "" and Prof.rank(s.prof) >= 0: g += 2 + int(Prof.level(s.prof) / 20.0)
	return g

func teach(id: String, subj: String) -> int:
	var k := kid(id)
	WS.set_fact("teach_%s_%d" % [id, Clock.day()])
	Clock.advance(120)
	var g := teach_gain(subj)
	k.edu[subj] = int(k.edu.get(subj, 0)) + g
	k.bond = min(100, int(k.bond) + 2); k.last_seen = Clock.day()
	P.train_stat(cfg().subjects[subj].stat, 1.0)
	return g

func allowance(id: String) -> void:
	var k := kid(id)
	Inv.add_gold(-10)
	k.bond = min(100, int(k.bond) + 2); k.spoiled = int(k.spoiled) + 1; k.last_seen = Clock.day()

# ---------------------------------------------------------------- moments & requests
## Stage moments: at 6 a child wants to learn to fish with you; at 12 they ask what to become.
func news(k: Dictionary) -> String: return str(k.get("news", ""))

func _moments(k: Dictionary) -> void:
	var a := age(k)
	if a >= 6 and not k.get("m6", false) and news(k) == "": k["m6"] = true; k["news"] = "fish"; Bus.say("%s이(가) 낚싯대를 만지작거린다. 할 말이 있는 것 같다." % k.name, "info")
	elif a >= 12 and not k.get("m12", false) and news(k) == "": k["m12"] = true; k["news"] = "future"; Bus.say("%s이(가) 진지한 얼굴로 당신을 기다린다." % k.name, "info")
	elif is_adult(k) and k.career != "" and not k.left and int(k.bond) >= 40 and Clock.day() % 7 == 3 and news(k) == "": k["news"] = "ask"

func fish_with_child(id: String) -> Dictionary:
	var k := kid(id)
	if k.is_empty() or age(k) < 5: return {}
	Clock.advance(90)
	k.bond = min(100, int(k.bond) + 8); k.last_seen = Clock.day()
	k.edu["soil"] = int(k.edu.get("soil", 0)) + 1
	var f := Fishing.roll("river", "worm")
	if f != "" and f != "blackscale": Fishing.land(f)
	Social.change(id, {"aff":6}, "같이 낚시하러 갔다", "family")
	if news(k) == "fish": k["news"] = ""
	return {"fish":f}

func advise_future(id: String, subj: String) -> void:
	var k := kid(id)
	if k.is_empty(): return
	k.edu[subj] = int(k.edu.get(subj, 0)) + 6
	k.bond = min(100, int(k.bond) + 5); k["news"] = ""
	Social.remember(id, "열두 살에 %s의 길을 권해 줬다" % cfg().subjects[subj].name, "family")

## Grown children ask for help now and then; helping is an investment that comes back (or doesn't, if refused).
func ask_text(k: Dictionary) -> String:
	match k.career:
		"sword": return "새 활과 화살을 맞추려는데 20G만 빌려줄 수 있어? 사냥하면 갚을게."
		"trade": return "가게를 넓힐 기회야. 30G 투자하면 다음 주에 50G로 돌려줄게."
		"rogue": return "…30G만. 묻지 말고."
	return "다음에 같이 밥 한번 먹자. 요즘 통 못 봤잖아."

func ask_amount(k: Dictionary) -> int: return {"sword":20,"trade":30,"rogue":30}.get(k.career, 0)

func answer_ask(id: String, yes: bool) -> void:
	var k := kid(id)
	if k.is_empty(): return
	k["news"] = ""
	var amt := ask_amount(k)
	if not yes:
		k.bond = max(0, int(k.bond) - 3); return
	if amt > 0:
		Inv.add_gold(-amt)
		k["repay"] = {"sword":35,"trade":50,"rogue":0}.get(k.career, 0); k["repay_day"] = Clock.day() + 7
	k.bond = min(100, int(k.bond) + 6)
	Social.change(id, {"trust":5}, "어려울 때 도와줬다", "family")

func family_dinner(dish: String) -> int:
	if WS.fact("family_dinner_%d" % Clock.day()) or not Inv.has(dish): return 0
	WS.set_fact("family_dinner_%d" % Clock.day())
	Inv.remove(dish); P.eat(12.0); Clock.advance(60)
	var n := 0
	for k in living_home():
		k.bond = min(100, int(k.bond) + 5); k.last_seen = Clock.day(); n += 1
	if Romance.spouse != "": Social.change(Romance.spouse, {"aff":4}, "온 가족이 둘러앉아 저녁을 먹었다", "family"); n += 1
	for h in Succession.household: Social.change(h, {"aff":3}, "", ""); n += 1
	return n

func _on_day(_d: int) -> void:
	if expecting >= 0 and Clock.day() >= expecting:
		expecting = -1
		var race: String = P.race if randf() < 0.5 or Romance.spouse == "" else DB.npc(Romance.spouse).get("race", "human")
		if race == "human2": race = "human"
		var k := _add_kid(Clock.day(), race)
		WS.post_news("%s의 집에 아기 %s이(가) 태어났다." % [P.pname, k.name])
		P.log_history("아기 %s이(가) 태어났다." % k.name)
	var home := living_home()
	var upkeep := int(cfg().upkeep_per_day) * home.filter(func(k): return not is_adult(k)).size()
	if upkeep > 0:
		if Inv.gold >= upkeep: Inv.add_gold(-upkeep)
		else:
			for k in home: k.bond = max(0, int(k.bond) - 5)
			Social.add_faction("citizens", -1)
			Bus.say("아이들이 배를 곯았다. 양육비 %dG가 모자란다." % upkeep, "bad")
	for k in kids:
		if int(k.get("repay_day", -1)) >= 0 and Clock.day() >= int(k.repay_day):
			if int(k.repay) > 0: Inv.add_gold(int(k.repay)); Bus.say("%s이(가) 빌린 돈을 갚았다. +%dG" % [k.name, int(k.repay)], "good")
			else: Bus.say("%s에게 빌려준 돈은… 돌아오지 않았다." % k.name, "bad")
			k["repay_day"] = -1
		if not k.left: _moments(k)
	for k in home:
		if Clock.day() - int(k.last_seen) > int(cfg().neglect_days):
			k.bond = max(0, int(k.bond) + int(cfg().neglect_bond))
		if Social.infamy >= int(cfg().infamy_limit) and age(k) >= 6:
			k.bond = max(0, int(k.bond) - 2)
		if is_adult(k) and k.career == "": _come_of_age(k)
		else: _inject(k)
	# grown children who love you send help home
	for k in kids:
		if k.career != "" and not k.left and int(k.bond) >= 40 and Clock.day() % 7 == 0:
			var g := int(cfg().careers[k.career].gift)
			if g > 0: Inv.add_gold(g); Bus.say("%s이(가) 집에 %dG를 보내왔다." % [k.name, g], "good")
	if G.world:
		for k in kids:
			var n: Node = G.world.npcs.get(k.id)
			if is_instance_valid(n): n.vis.scale = Vector2.ONE * scale_for(k.id)

## Adulthood: education + bond (+ spoiling, your infamy) decide the path. Shown in the family tab beforehand.
func predicted_career(k: Dictionary) -> String:
	if int(k.bond) < int(cfg().bond_leave): return "leave"
	if int(k.spoiled) >= 6 or (Social.infamy >= int(cfg().infamy_limit) and int(k.bond) < 50): return "rogue"
	var top := top_subject(k)
	if top == "" or int(k.edu[top]) < int(cfg().career_min): return "none"
	return top

func _come_of_age(k: Dictionary) -> void:
	var c := predicted_career(k)
	if c == "leave":
		k.left = true; k.career = "none"
		P.log_history("%s은(는) 성인이 되자 말없이 룬하임을 떠났다." % k.name)
		WS.post_news("%s이(가) 짐을 싸서 마을을 떠났다. 부모와는 말도 섞지 않았다고." % k.name)
		if G.world and G.world.npcs.has(k.id) and is_instance_valid(G.world.npcs[k.id]):
			G.world.npcs[k.id].queue_free(); G.world.npcs.erase(k.id)
		return
	k.career = c
	var cd: Dictionary = cfg().careers[c]
	_inject(k)
	Social.add_faction(cd.faction, 5)
	if cd.fame != "": Social.add_fame(3, cd.fame)
	if c == "rogue": Social.add_infamy(3)
	P.log_history("%s이(가) 성인이 되어 %s의 길을 걷는다." % [k.name, cd.job])
	WS.post_news("%s, 성인이 되다: %s" % [k.name, cd.job])
	WS.bump("children_grown")

func career_label(c: String) -> String:
	if c == "leave": return "집을 떠날 것"
	return cfg().careers.get(c, {}).get("job", "?")

func to_dict() -> Dictionary: return {"k":kids,"e":expecting,"n":_n}
func from_dict(o: Dictionary) -> void:
	_strip_defs()
	kids = o.get("k", []); expecting = int(o.get("e", -1)); _n = int(o.get("n", 0))
	for k in kids:
		k.born = int(k.born); k.bond = int(k.bond); k.last_seen = int(k.last_seen); k.spoiled = int(k.spoiled)
		if not k.left: _inject(k)

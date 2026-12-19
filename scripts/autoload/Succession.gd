extends Node
## Mortality and the family line. The temple can pull you back only so many times; thirst, hunger and old age
## are final. When a life ends (or you retire), an adult child takes over: house, land, half the family's
## standing — but not your skills, your crimes, or your marriage.
var generation := 1
var dynasty: Array = []     # [{gen,name,race,from,to,cause,titles,fame,infamy}]
var start_day := 0
var start_age := 20.0
var household: Array = []   # npc ids who live in the player's house (widowed parent, retired elder)
var elders: Array = []      # runtime NPC defs for retired ancestors {id, def}
var ended := false
var last_cause := ""

func new_game() -> void:
	_strip()
	generation = 1; dynasty = []; start_day = Clock.day(); start_age = float(cfg().get("start_age", 20))
	household = []; elders = []; ended = false; last_cause = ""
	if not Bus.day_passed.is_connected(_on_day):
		Bus.day_passed.connect(_on_day)

func cfg() -> Dictionary: return DB.d.get("succession", {})

# ---------------------------------------------------------------- age & death
func age() -> float: return start_age + (Clock.day() - start_day) * float(cfg().aging.get(P.race, 0.5))
func lifespan() -> int: return int(cfg().lifespan.get(P.race, 75))
func is_elder() -> bool: return age() >= float(cfg().elder_age.get(P.race, 55))
func falls_left() -> int: return max(0, int(cfg().falls_allowed) - P.deaths)
func hp_mul() -> float: return float(cfg().elder_hp_mul) if is_elder() else 1.0

## Called after P.die: is this the end of this life?
func is_final(cause: String) -> bool:
	return cause in cfg().final_causes or P.deaths > int(cfg().falls_allowed)

func _on_day(_d: int) -> void:
	if ended or not G.in_game or not P.alive: return
	var a := age()
	if a >= lifespan():
		P.die("노환")
	elif a >= lifespan() - 5 and int(a) != int(a - float(cfg().aging.get(P.race, 0.5))):
		Bus.say("몸이 예전 같지 않다. (나이 %d / 수명 %d) 가업을 물려줄 때가 다가온다." % [int(a), lifespan()], "bad")

func heirs() -> Array:
	return Children.kids.filter(func(k): return not k.left and Children.age(k) >= int(cfg().heir_age))

# ---------------------------------------------------------------- the handover
func succeed(heir_id: String, cause: String) -> bool:
	var k := Children.kid(heir_id)
	if k.is_empty() or k.left or Children.age(k) < int(cfg().heir_age): return false
	var c := cfg()
	var old_name := P.pname
	# 1) record the life that ends
	var titles := []
	for pid in Prof.slots:
		if pid != "" and Prof.rank(pid) >= 0: titles.append("%s %s" % [Prof.def(pid).name, Prof.rank_name(pid)])
	for t in Prof.titles_past: titles.append("(전) %s %s" % [Prof.def(t.pid).name, t.rank])
	dynasty.append({"gen":generation,"name":P.pname,"race":P.race,"from":start_day,"to":Clock.day(),"age":int(age()),
		"cause":cause,"titles":titles,"fame":Social.fame,"infamy":Social.infamy,"deeds":deeds_now()})
	P.log_history("%s의 생이 끝났다 (%s, %d세). 이야기는 %s에게 이어진다." % [P.pname, "은퇴" if cause == "retire" else cause, int(age()), k.name])
	# 2) the estate: gold taxed, stolen goods seized; house, land and stash stay in the family
	var tax := int(Inv.gold * float(c.inheritance_tax))
	Inv.add_gold(-tax)
	for id in Inv.stolen.keys(): Inv.remove(id, int(Inv.stolen[id]))
	Inv.stolen.clear()
	# 3) reputation is half-inherited; memories become "your parent's"
	var rc := float(c.carry.relation)
	for id in Social.rels.keys():
		var r: Dictionary = Social.rels[id]
		var strong: bool = abs(int(r.aff)) >= 20 or abs(int(r.trust)) >= 20
		for f in ["aff", "trust", "respect", "fear"]: r[f] = int(round(float(r[f]) * rc))
		r.mem = []
		if strong: Social.remember(id, "%s의 자식" % old_name, "heir")
	for f in Social.factions.keys(): Social.factions[f] = int(round(float(Social.factions[f]) * float(c.carry.faction)))
	Social.fame = int(Social.fame * float(c.carry.fame)); Social.infamy = int(Social.infamy * float(c.carry.infamy))
	for t in Social.fame_tags.keys(): Social.fame_tags[t] = int(float(Social.fame_tags[t]) * float(c.carry.fame))
	# 4) the parent stays home: widowed spouse and/or retired elder
	var sp := Romance.spouse
	if cause == "retire": _make_elder(k)
	if sp != "" and not Social.dead_npcs.has(sp):
		household.append(sp)
		Social.rels[sp].aff = 60; Social.rels[sp].trust = 60
		Social.remember(sp, "내 아이 %s" % k.name, "family")
	# 5) personal systems belong to the person, not the house
	Crime.new_game(); Duty.new_game(); Politics.new_game(); Romance.new_game(); Magic.new_game(); Research.new_game()
	Contracts.active.clear()
	for f in c.personal_facts: WS.facts.erase(f)
	Prof.new_game()
	var career: String = k.career
	var prof: String = c.career_prof.get(career, "")
	if prof != "":
		Prof.register(prof)
		Prof.level_[prof] = float(c.career_level)
	# 6) the heir's body: race stats + what they were taught
	var nm: String = k.name
	P.race = k.race; P.pname = nm
	P.look = {"hair":k.hair,"hair_color":k.hair_color}
	P.stats = DB.d.races[P.race].stats.duplicate()
	for subj in k.edu:
		var st: String = Children.cfg().subjects[subj].stat
		P.stats[st] = int(P.stats[st]) + min(int(c.edu_stat_cap), int(k.edu[subj]) / int(c.edu_per_stat))
	P.injuries = []; P.deaths = 0; P.alive = true; P.kills = {}; P.stat_xp = {}
	P.since_food = 0.0; P.since_water = 0.0; P.since_sleep = 0.0
	P.hp = P.max_hp(); P.stamina = P.max_stamina(); P.mana = P.max_mana()
	# 7) the heir leaves the children list; siblings stay as household
	Children.kids.erase(k)
	DB.d.npcs.erase(heir_id)
	if G.world and G.world.npcs.has(heir_id):
		var n: Node = G.world.npcs[heir_id]
		if is_instance_valid(n): n.queue_free()
		G.world.npcs.erase(heir_id)
	Children.expecting = -1
	generation += 1
	start_day = Clock.day(); start_age = float(c.heir_age) + max(0, Children.age(k) - int(c.heir_age))
	P.log_history("— %d대 %s의 이야기가 시작된다 —" % [generation, nm])
	WS.post_news("%s 가문의 %d대, %s이(가) 집안을 이었다." % [dynasty[0].name, generation, nm])
	if G.world and G.player:
		G.player.refresh_look()
		if G.world.anchors.has("house_inside"):
			var home: Vector2 = G.world.anchors.house_inside
			G.player.global_position = home + Vector2(0, 16)
			G.player.area = G.world.area_at(G.player.global_position)
		G.world.resync_npcs()
	Bus.profession_changed.emit(""); Bus.stats_changed.emit(); Bus.inventory_changed.emit(); Bus.wanted_changed.emit(0)
	return true

## Retired ancestor becomes an NPC who lives at home and remembers everything.
func _make_elder(heir: Dictionary) -> void:
	var id := "elder_%d" % generation
	var a := Inv.armor_item()
	var d := {"name":"%s (은퇴)" % P.pname,"race":P.race,"job":"은퇴한 %d대" % generation,"role":"elder","faction":"citizens","elder":true,
		"look":{"body":P.race,"outfit":a.get("armor", {}).get("outfit", "tunic_gray"),"hair":P.look.get("hair","short"),"hair_color":"gray" if P.race != "elf" else P.look.get("hair_color","silver")},
		"home":"house_player","personality":"kind","likes":["stew","bread"],"dislikes":[],"wealth":0,
		"schedule":[{"from":9,"to":16,"at":"plaza"},{"from":16,"to":9,"at":"home"}]}
	elders.append({"id":id,"def":d})
	DB.d.npcs[id] = d
	household.append(id)
	Social.rels[id] = {"aff":80,"trust":80,"respect":40,"fear":0,"met":true,"mem":[]}
	Social.remember(id, "내 아이 %s" % heir.name, "family")
	if G.world: G.world.spawn_npc(id)

## What the town will remember about this life (only things that actually happened).
const DEED_FACTS := {
	"river_by_nest":"상류의 변이 둥지를 부숴 강을 살렸다", "river_by_purify":"정화제로 강을 되살렸다", "river_by_ecology":"강의 둥지를 학자처럼 봉인했다",
	"case_debt_work":"게이르의 밭을 땀으로 지켜 줬다", "case_debt_paid":"게이르의 빚을 대신 갚았다", "case_debt_negotiate":"게이르의 빚을 협상으로 풀었다",
	"case_dispute_truth":"하랄드와 브룬을 화해시켰다", "case_pendant_returned":"신전의 펜던트를 찾아 줬다", "case_pendant_sold":"신전의 펜던트를 팔아넘겼다",
	"case_boat_together":"스텐 아버지의 배를 함께 고쳤다", "case_thief_settled":"오름의 빚을 정리해 줬다", "case_thief_jail":"시장 도둑을 잡았다",
	"case_toll_petition":"부두를 통행세에서 지켰다", "guild_raided":"도둑 길드를 고발했다", "married":"세계수 아래에서 혼인했다",
	"forbidden_published":"금서의 내용을 세상에 알렸다", "ledger_forged":"솔베이그의 장부를 조작했다는 소문이 있다"}

func deeds_now() -> Array:
	var out := []
	for f in DEED_FACTS:
		if WS.fact(f): out.append(DEED_FACTS[f])
	if Politics.rank() >= 1: out.append("시의원을 지냈다")
	return out

## A line some townsfolk say to the heir about the previous generation.
func remembered_line(npc_id: String) -> String:
	if generation < 2 or dynasty.is_empty() or not Social.remembers(npc_id, "heir"): return ""
	var last: Dictionary = dynasty[-1]
	var ds: Array = last.get("deeds", [])
	if ds.is_empty(): return ""
	return "\"네 부모 %s 말이야… %s. 이 마을은 그걸 잊지 않았어.\"" % [last.name, ds[(Clock.day() + npc_id.length()) % ds.size()]]

func lives_home(id: String) -> bool: return id in household

func end_line(cause: String) -> void:
	ended = true
	dynasty.append({"gen":generation,"name":P.pname,"race":P.race,"from":start_day,"to":Clock.day(),"age":int(age()),"cause":cause,"titles":[],"fame":Social.fame,"infamy":Social.infamy})
	P.log_history("%s의 생이 끝났다. 뒤를 이을 이가 없다." % P.pname)

func dynasty_text() -> String:
	var t := ""
	for d in dynasty:
		t += "[color=#f0c860]%d대 %s[/color] (%s, %d세, %s)\n" % [int(d.gen), d.name, DB.d.races.get(d.race, {}).get("name", d.race), int(d.age), "은퇴" if d.cause == "retire" else d.cause]
		if not d.titles.is_empty(): t += "  [color=#8a8078]%s[/color]\n" % ", ".join(d.titles)
		if not d.get("deeds", []).is_empty(): t += "  [color=#c8b8a0]%s[/color]\n" % " · ".join(d.deeds)
	return t

func _strip() -> void:
	for id in DB.d.npcs.keys():
		if str(id).begins_with("elder_"): DB.d.npcs.erase(id)

func to_dict() -> Dictionary:
	return {"g":generation,"dy":dynasty,"sd":start_day,"sa":start_age,"hh":household,"el":elders,"en":ended}
func from_dict(o: Dictionary) -> void:
	_strip()
	generation = int(o.get("g", 1)); dynasty = o.get("dy", []); start_day = int(o.get("sd", 0)); start_age = float(o.get("sa", 20))
	household = o.get("hh", []); elders = o.get("el", []); ended = bool(o.get("en", false))
	for e in elders: DB.d.npcs[e.id] = e.def

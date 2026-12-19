extends Node
## The four sciences of the university (the concept's scientist profession). A scholar picks one discipline
## from 학사 on; each has its own daily work and way of earning. From 석사 the university can appoint them professor.
##  medicine    -> clinic shifts (patients cured by skill), self-treatment of wounds with herbs
##  natural     -> fixed inventions that change the city and bring the crown's weekly patronage
##  biology     -> the creature pens: mutations, rarely a legendary one
##  mathematics -> proofs (sequence puzzles) submitted to the society for prizes
var discipline := ""
var inventions: Array = []     # invention ids completed
var mutations := 0
var legendary := false
var professor := false
var proofs := 0
var _q := {}                   # current proof puzzle

func cfg() -> Dictionary: return DB.d.get("science", {})
func dname(d := "") -> String: return str(cfg().disciplines.get(discipline if d == "" else d, {}).get("name", "미정"))

func new_game() -> void:
	discipline = ""; inventions = []; mutations = 0; legendary = false; professor = false; proofs = 0; _q = {}
	if not Bus.day_passed.is_connected(_on_day): Bus.day_passed.connect(_on_day)

func can_choose() -> bool: return discipline == "" and Prof.rank("scholar") >= 1

func choose(d: String) -> bool:
	if not can_choose() or not cfg().disciplines.has(d): return false
	discipline = d
	P.log_history("전공을 %s(으)로 정했다." % dname())
	Bus.say("전공: %s" % dname(), "good")
	return true

func did_today(what: String) -> bool: return WS.fact("sci_%s_%d" % [what, Clock.day()])
func _mark(what: String) -> void: WS.set_fact("sci_%s_%d" % [what, Clock.day()])

## Papers in your own discipline are worth more at the society.
func grant_mul(field_name: String) -> float:
	return 1.5 if discipline != "" and field_name == str(cfg().disciplines[discipline].field) else 1.0

# ---------------------------------------------------------------- medicine
func cure_chance() -> float:
	var c: Dictionary = cfg().clinic
	return clamp(float(c.base_success) + Prof.level("scholar") * float(c.level_mul) + (P.stat("int") - 5) * float(c.int_mul), 0.2, 0.95)

func clinic_shift() -> Dictionary:
	if discipline != "medicine" or did_today("clinic"): return {}
	_mark("clinic")
	var c: Dictionary = cfg().clinic
	Clock.advance(float(c.hours) * 60.0)
	var n := randi_range(int(c.patients[0]), int(c.patients[1]))
	var cured := 0
	for i in n: if randf() < cure_chance(): cured += 1
	var pay := cured * (int(c.pay) + int(c.pay_per_rank) * Prof.rank("scholar"))
	Inv.add_gold(pay)
	Prof.add_xp("scholar", 2.0 + cured, "int")
	Social.add_faction("citizens", cured - (n - cured))
	if cured > 0: Social.add_fame(1, "scholar")
	WS.bump("patients_cured", cured)
	return {"patients":n,"cured":cured,"pay":pay}

func can_self_treat() -> bool: return discipline == "medicine" and not P.injuries.is_empty() and Inv.has("herb")

func self_treat() -> bool:
	if not can_self_treat(): return false
	Inv.remove("herb"); P.heal_injuries(); Clock.advance(30)
	Prof.add_xp("scholar", 1.0, "int")
	return true

# ---------------------------------------------------------------- natural philosophy
func invention(id: String) -> Dictionary:
	for v in cfg().inventions: if v.id == id: return v
	return {}

func next_invention() -> Dictionary:
	for v in cfg().inventions:
		if not (v.id in inventions): return v
	return {}

func invent_missing(id: String) -> Array:
	var v := invention(id); var miss := []
	if discipline != "natural": miss.append("자연철학 전공만")
	if Prof.level("scholar") < float(v.level): miss.append("숙련도 %d 필요" % int(v.level))
	if Inv.gold < int(v.gold): miss.append("재료비 %dG" % int(v.gold))
	for it in v.items:
		if Inv.count(it) < int(v.items[it]): miss.append("%s ×%d" % [DB.item_name(it), int(v.items[it])])
	if id in inventions: miss.append("이미 완성")
	return miss

func invent(id: String) -> bool:
	if not invent_missing(id).is_empty(): return false
	var v := invention(id)
	Inv.add_gold(-int(v.gold))
	for it in v.items: Inv.remove(it, int(v.items[it]))
	inventions.append(id)
	Clock.advance(240)
	Social.add_fame(int(v.fame), "scholar"); Social.add_faction("university", 6)
	Prof.add_xp("scholar", 12.0, "int")
	match id:
		"powder": Social.add_faction("mages", -12); WS.set_fact("black_powder")
		"press": Economy.price_mods["book"] = 0.6
		"telescope": Social.add_faction("university", 8)
	WS.set_fact("invention_" + id)
	WS.post_news("대학의 %s이(가) '%s'을(를) 완성했다! %s" % [P.pname, v.name, v.desc])
	P.log_history("발명: %s" % v.name)
	return true

func has_invention(id: String) -> bool: return id in inventions

# ---------------------------------------------------------------- biology
func tend_pens() -> Dictionary:
	if discipline != "biology" or did_today("pens"): return {}
	_mark("pens")
	var c: Dictionary = cfg().pens
	Clock.advance(float(c.hours) * 60.0)
	Prof.add_xp("scholar", 3.0, "int"); Research.add_notes(1.0)
	var r := randf()
	var bonus := Prof.level("scholar") * 0.0004
	if not legendary and r < float(c.legendary) + bonus:
		legendary = true; mutations += 1
		Inv.add_gold(int(c.legendary_prize))
		Social.add_fame(30, "scholar")
		WS.post_news("대학 사육장에서 전설로만 전해지던 변이가 발견되었다! 발견자: %s." % P.pname)
		P.log_history("전설급 돌연변이를 발견했다.")
		return {"found":"legendary","prize":int(c.legendary_prize)}
	if r < float(c.mutation) + bonus * 4.0:
		mutations += 1
		Inv.add_gold(int(c.prize)); Social.add_fame(3, "scholar")
		Inv.add("gel_mut")
		return {"found":"mutation","prize":int(c.prize)}
	return {"found":""}

# ---------------------------------------------------------------- mathematics
## A sequence to complete; four choices. Arithmetic, geometric, square, or Fibonacci-like, harder at higher ranks.
func new_proof() -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = hash(str(Clock.day()) + str(proofs))
	var kind := r.randi_range(0, 2 + min(1, Prof.rank("scholar") - 1))
	var seq: Array = []; var ans := 0
	match kind:
		0:
			var a := r.randi_range(2, 9); var d := r.randi_range(3, 11)
			for i in 5: seq.append(a + d * i)
			ans = a + d * 5
		1:
			var a := r.randi_range(1, 4); var q := r.randi_range(2, 3)
			for i in 5: seq.append(a * int(pow(q, i)))
			ans = a * int(pow(q, 5))
		2:
			var o := r.randi_range(1, 4)
			for i in 5: seq.append((i + o) * (i + o))
			ans = (5 + o) * (5 + o)
		_:
			var a := r.randi_range(1, 3); var b := r.randi_range(2, 5)
			seq = [a, b]
			for i in 3: seq.append(int(seq[-1]) + int(seq[-2]))
			ans = int(seq[-1]) + int(seq[-2])
	var opts := [ans, ans + r.randi_range(1, 4), ans - r.randi_range(1, 4), ans + r.randi_range(5, 12)]
	opts.shuffle()
	_q = {"seq":seq,"ans":ans,"opts":opts}
	return _q

func answer_proof(v: int) -> bool:
	if discipline != "mathematics" or _q.is_empty() or did_today("proof"): return false
	_mark("proof")
	var c: Dictionary = cfg().proof
	Clock.advance(float(c.hours) * 60.0)
	var right: bool = v == int(_q.ans)
	_q = {}
	if right:
		proofs += 1
		var prize := int(c.prize) + int(c.prize_per_rank) * Prof.rank("scholar")
		Inv.add_gold(prize); Prof.add_xp("scholar", 6.0, "int"); Social.add_faction("university", 2)
		if proofs % 3 == 0: Prof.bump("papers"); Bus.say("증명 세 편이 모여 논문 한 편으로 인정받았다.", "good")
	else:
		Prof.add_xp("scholar", 1.5, "int")
	return right

# ---------------------------------------------------------------- the professor's chair and the crown's purse
func can_be_professor() -> bool: return not professor and Prof.rank("scholar") >= int(cfg().professor.rank)
func appoint() -> bool:
	if not can_be_professor(): return false
	professor = true; Social.add_fame(4, "scholar"); P.log_history("룬하임 대학의 교수로 임용되었다.")
	return true

func _on_day(d: int) -> void:
	if d % 7 != 0: return
	var pay := 0
	if professor and Prof.rank("scholar") >= int(cfg().professor.rank): pay += int(cfg().professor.salary) + int(cfg().professor.salary_per_rank) * Prof.rank("scholar")
	pay += inventions.size() * int(cfg().patronage_per_invention)
	if pay > 0: Inv.add_gold(pay); Bus.say("대학 급여·왕실 후원금 %dG가 들어왔다." % pay, "good")

func to_dict() -> Dictionary: return {"d":discipline,"i":inventions,"m":mutations,"l":legendary,"p":professor,"pr":proofs}
func from_dict(o: Dictionary) -> void:
	discipline = o.get("d", ""); inventions = o.get("i", []); mutations = int(o.get("m", 0)); legendary = bool(o.get("l", false))
	professor = bool(o.get("p", false)); proofs = int(o.get("pr", 0))

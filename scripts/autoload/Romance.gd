extends Node
## Courtship -> lovers -> engagement -> marriage. Each step has visible requirements; dates are small choices
## (pick a topic the partner loves). A spouse lives in your house, cooks, and gets lonely if you never come home.
const NONE := 0
const DATING := 1
const LOVER := 2
const ENGAGED := 3
const MARRIED := 4
const STAGE_NAMES := ["", "썸", "연인", "약혼자", "배우자"]

var stage := {}          # npc_id -> int
var dates := {}          # npc_id -> int
var known := {}          # npc_id -> {topic: 1 love / -1 hate / 0 meh}
var lover_since := {}    # npc_id -> day
var last_date := {}      # npc_id -> day
var spouse := ""
var last_home_day := 0
var last_meal_day := -1
var letters := {}        # npc_id -> true (love letter sent)

func new_game() -> void:
	stage = {}; dates = {}; known = {}; lover_since = {}; last_date = {}; spouse = ""; last_home_day = 0; last_meal_day = -1; letters = {}
	if not Bus.day_passed.is_connected(_on_day):
		Bus.day_passed.connect(_on_day)
		Bus.relation_changed.connect(_on_rel)

func cfg() -> Dictionary: return DB.d.get("romance", {})
func is_candidate(id: String) -> bool: return DB.npc(id).get("romance", false) and cfg().npcs.has(id)
func stage_of(id: String) -> int: return int(stage.get(id, NONE))
func stage_name(id: String) -> String: return STAGE_NAMES[stage_of(id)]
func date_count(id: String) -> int: return int(dates.get(id, 0))
## Date spots of the country you are standing in.
func dates_here() -> Array:
	var out := []
	for k in cfg().dates:
		if str(cfg().dates[k].get("region", Regions.HOME)) == Regions.current: out.append(k)
	return out

## Partners other than `id` who would mind (lover or more).
func partners_except(id: String) -> Array:
	var out := []
	for k in stage:
		if k != id and int(stage[k]) >= LOVER: out.append(k)
	return out

# ---------------------------------------------------------------- dates
func can_date(id: String) -> bool:
	return is_candidate(id) and int(Social.rel(id).aff) >= int(cfg().date_min_aff) and int(last_date.get(id, -1)) != Clock.day()

## "" when the date kind is possible now, else the reason.
func date_block(kind: String) -> String:
	var d: Dictionary = cfg().dates[kind]
	if Inv.gold < int(d.get("cost", 0)): return "%dG 필요" % int(d.cost)
	if d.get("night", false) and not Clock.is_night(): return "밤에만"
	if d.has("hours"):
		var h := Clock.hour()
		if h < float(d.hours[0]) or h >= float(d.hours[1]): return "%d~%d시" % [int(d.hours[0]), int(d.hours[1])]
	return ""

## Three topics offered on a date; rotates by day so the player can't brute-force in one sitting.
func topics_for(id: String) -> Array:
	var all: Array = cfg().topics.keys()
	var out := []
	var off := (Clock.day() * 3 + date_count(id)) % all.size()
	for i in 3: out.append(all[(off + i * 3) % all.size()])
	return out

func topic_reaction(id: String, topic: String) -> int:
	var pd: Dictionary = cfg().npcs.get(id, {})
	if topic in pd.get("loves", []): return 1
	if topic in pd.get("hates", []): return -1
	return 0

func known_mark(id: String, topic: String) -> String:
	var k: Dictionary = known.get(id, {})
	if not k.has(topic): return ""
	return [" (싫어함)", " (무난)", " (좋아함 ♥)"][int(k[topic]) + 1]

## Runs a date. Returns the reaction (-1/0/1).
func do_date(id: String, kind: String, topic: String) -> int:
	var d: Dictionary = cfg().dates[kind]
	Inv.add_gold(-int(d.get("cost", 0)))
	Clock.advance(float(d.minutes))
	if d.has("food"): P.since_food = max(0.0, P.since_food - float(d.food) * 60.0)
	last_date[id] = Clock.day()
	dates[id] = date_count(id) + 1
	var react := topic_reaction(id, topic)
	if not known.has(id): known[id] = {}
	known[id][topic] = react
	var aff: int = int(d.aff) + [-8, 1, 6][react + 1]
	Social.change(id, {"aff":aff,"trust":3 if react >= 0 else 0}, "%s을(를) 함께했다" % d.name, "date")
	if stage_of(id) == NONE: stage[id] = DATING
	P.train_stat("cha", 2.0)
	_cheat_check(id)
	return react

## Dating someone new while you have a lover is always noticed (predictable, warned in the UI).
func _cheat_check(id: String) -> void:
	for p in partners_except(id):
		Social.change(p, {"aff":int(cfg().cheat_aff),"trust":int(cfg().cheat_trust)}, "내 뒤에서 %s와(과) 만났다" % DB.npc(id).name, "cheat")
		Bus.say("%s이(가) 당신의 바람을 알았다!" % DB.npc(p).name, "bad")
		if p == spouse: Court.filed_against("divorce", p)
		if int(Social.rel(p).trust) < 0: break_up(p, "신뢰가 무너졌다")

# ---------------------------------------------------------------- confession / proposal / wedding
func confess_missing(id: String) -> Array:
	var c: Dictionary = cfg().confess; var r := Social.rel(id); var miss := []
	if int(r.aff) < int(c.aff): miss.append("호감 %d/%d" % [r.aff, c.aff])
	if int(r.trust) < int(c.trust): miss.append("신뢰 %d/%d" % [r.trust, c.trust])
	if date_count(id) < int(c.dates): miss.append("데이트 %d/%d" % [date_count(id), c.dates])
	return miss

func confess(id: String) -> bool:
	if stage_of(id) != DATING or not confess_missing(id).is_empty(): return false
	stage[id] = LOVER
	lover_since[id] = Clock.day()
	Social.change(id, {"aff":8,"trust":8}, "서로 마음을 확인했다", "lover")
	P.log_history("%s와(과) 연인이 되었다." % DB.npc(id).name)
	Social.add_fame(1)
	for p in partners_except(id):
		Social.change(p, {"aff":-20,"trust":-25}, "다른 사람과 연인이 되었다", "cheat")
		if int(Social.rel(p).trust) < 0: break_up(p, "다른 사람을 택했다")
	Sfx.play("level")
	return true

func propose_missing(id: String) -> Array:
	var c: Dictionary = cfg().propose; var r := Social.rel(id); var miss := []
	if spouse != "" and spouse != id: miss.append("이미 배우자가 있다")
	for k in stage:
		if int(stage[k]) == ENGAGED and k != id: miss.append("이미 약혼했다")
	if int(r.aff) < int(c.aff): miss.append("호감 %d/%d" % [r.aff, c.aff])
	if int(r.trust) < int(c.trust): miss.append("신뢰 %d/%d" % [r.trust, c.trust])
	if date_count(id) < int(c.dates): miss.append("데이트 %d/%d" % [date_count(id), c.dates])
	var days := Clock.day() - int(lover_since.get(id, Clock.day()))
	if days < int(c.days_as_lover): miss.append("연인으로 %d/%d일" % [days, c.days_as_lover])
	if not Inv.has(c.item): miss.append("%s 필요 (대장간)" % DB.item_name(c.item))
	if c.get("house", false) and not Housing.owned: miss.append("함께 살 집 필요 (시청)")
	return miss

func propose(id: String) -> bool:
	if stage_of(id) != LOVER or not propose_missing(id).is_empty(): return false
	Inv.remove(cfg().propose.item)
	stage[id] = ENGAGED
	Social.change(id, {"aff":10,"trust":10}, "청혼을 받았다", "engaged")
	P.log_history("%s에게 청혼했고, 승낙을 받았다." % DB.npc(id).name)
	Sfx.play("level")
	return true

func engaged_to() -> String:
	for k in stage: if int(stage[k]) == ENGAGED: return k
	return ""

func wedding() -> bool:
	var id := engaged_to()
	if id == "" or Inv.gold < int(cfg().wedding_fee): return false
	Inv.add_gold(-int(cfg().wedding_fee))
	Clock.advance(180)
	stage[id] = MARRIED
	spouse = id
	last_home_day = Clock.day()
	var fac: String = cfg().npcs[id].get("faction", "citizens")
	Social.add_faction(fac, 8, true); Social.add_faction("citizens", 3); Social.add_faction("temple", 2)
	Social.add_fame(3)
	Social.change(id, {"aff":10,"trust":10}, "%s에서 결혼했다" % str(Regions.kinfo("temple", "신전")), "married")
	WS.set_fact("married")
	WS.post_news("%s에서 결혼식이 열렸다. %s의 새 출발을 온 마을이 축하한다." % [str(Regions.kinfo("temple", "신전")), DB.npc(id).name])
	P.log_history("%s와(과) 결혼했다." % DB.npc(id).name)
	if G.world: G.world.resync_npcs()
	return true

func break_up(id: String, why: String) -> void:
	var was := stage_of(id)
	stage[id] = NONE
	lover_since.erase(id)
	if id == spouse:
		spouse = ""
		WS.facts.erase("married")
		Social.change(id, {"aff":-40,"trust":-40}, "이혼했다", "divorce")
		Social.add_faction("temple", -3)
		P.log_history("%s와(과) 헤어졌다 (이혼). %s" % [DB.npc(id).name, why])
		WS.post_news("%s이(가) 짐을 싸서 집을 나갔다는 소문이 돈다." % DB.npc(id).name)
		if G.world: G.world.resync_npcs()
	elif was >= LOVER:
		Social.change(id, {"aff":-25}, "헤어졌다", "breakup")
		P.log_history("%s와(과) 헤어졌다. %s" % [DB.npc(id).name, why])
	Bus.say("%s와(과)의 관계가 끝났다: %s" % [DB.npc(id).name, why], "bad")

# ---------------------------------------------------------------- married life
func is_spouse(id: String) -> bool: return spouse != "" and spouse == id

## Called after the player sleeps. At home with a spouse: breakfast + they feel cared for.
func on_sleep(at_home: bool) -> void:
	if not at_home: return
	last_home_day = Clock.day()
	if spouse == "" or last_meal_day == Clock.day(): return
	last_meal_day = Clock.day()
	Inv.add("home_meal")
	Social.change(spouse, {"aff":1}, "", "")
	P.stamina = P.max_stamina()
	Bus.say("%s이(가) 도시락을 챙겨 주었다. 기운이 난다." % DB.npc(spouse).name, "good")

func _on_day(_d: int) -> void:
	if spouse == "": return
	var away := Clock.day() - last_home_day
	if away > int(cfg().neglect_days):
		Social.change(spouse, {"aff":int(cfg().neglect_aff)}, "", "")
		Bus.say("%s이(가) 텅 빈 집에서 당신을 기다린다... (집에서 %d일째 안 잠)" % [DB.npc(spouse).name, away], "bad")
		if int(Social.rel(spouse).aff) < 0: break_up(spouse, "오랫동안 집에 돌아오지 않았다")

func _on_rel(id: String) -> void:
	# a love letter nudges the player when confession becomes possible
	if stage_of(id) == DATING and not letters.has(id) and confess_missing(id).is_empty():
		letters[id] = true
		Inv.add("love_letter")
		Bus.say("문틈에 편지가 끼워져 있다. %s의 글씨다." % DB.npc(id).name, "good")

func to_dict() -> Dictionary:
	return {"st":stage,"dt":dates,"kn":known,"ls":lover_since,"ld":last_date,"sp":spouse,"hd":last_home_day,"md":last_meal_day,"lt":letters}
func from_dict(o: Dictionary) -> void:
	stage = {}; for k in o.get("st", {}): stage[k] = int(o.st[k])
	dates = {}; for k in o.get("dt", {}): dates[k] = int(o.dt[k])
	known = o.get("kn", {}); lover_since = o.get("ls", {}); last_date = o.get("ld", {})
	spouse = o.get("sp", ""); last_home_day = int(o.get("hd", 0)); last_meal_day = int(o.get("md", -1)); letters = o.get("lt", {})

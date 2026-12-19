extends Node
## Who rules the city and how: regime (republic/monarchy/junta/commune/occupied), the ruler, public unrest,
## knighthood, coups, citizen revolts, foreign invasion, assassins and excommunication.
## Every battle outcome is a visible comparison (attack vs. defense) the player can change by fighting.
var regime := "republic"
var ruler := {}            # {name, npc ("" offscreen / npc id / "player"), title}
var unrest := 15.0         # 0..100
var terror := 0            # decrees of terror still weighing on the city
var peerage := 0           # 0 none, 1 기사, 2 기사단장, 3 원수
var plot := {}             # npc_id -> "in" / "no"   (coup conspirators)
var side := ""             # player's pledged side for the coming/ongoing revolt: "gov" / "rebel" / ""
var battle := {}           # ongoing fight: {kind, side, enemy, left, killed, deadline, spawned}
var invasions := 0         # invasions so far (each one is stronger)
var next_invasion := 35
var last_assassin := -99
var last_excomm := -99
var decree_day := -1
var exile_until := -1
var history: Array = []    # [{day, text}] regime changes, shown in the status screen
var _units: Array = []

func cfg() -> Dictionary: return DB.d.get("power", {})
func reg(id := "") -> Dictionary: return cfg().regimes.get(regime if id == "" else id, {})

func new_game() -> void:
	regime = "republic"; ruler = cfg().start_ruler.duplicate(); unrest = float(cfg().start_unrest); terror = 0
	peerage = 0; plot = {}; side = ""; battle = {}; invasions = 0; next_invasion = int(cfg().invasion.first_day)
	last_assassin = -99; last_excomm = -99; decree_day = -1; exile_until = -1; history = []; _units = []
	if not Bus.day_passed.is_connected(_on_day):
		Bus.day_passed.connect(_on_day)
		Bus.hour_passed.connect(_on_hour)
		Bus.monster_killed.connect(_on_kill)
		Bus.rank_up.connect(_on_rank_up)
		Bus.profession_changed.connect(_on_prof)

# ---------------------------------------------------------------- queries
func player_rules() -> bool: return str(ruler.get("npc", "")) == "player"
func elections_on() -> bool: return bool(reg().get("elections", true))
func regime_name(id := "") -> String: return str(reg(id).get("name", regime))
func ruler_label() -> String: return "%s %s" % [ruler.get("title", ""), "당신" if player_rules() else ruler.get("name", "")]
func peerage_name(i := -1) -> String:
	var k := peerage if i < 0 else i
	return "" if k <= 0 else str(cfg().peerage[k - 1].name)
func in_battle() -> bool: return not battle.is_empty()
func exiled() -> bool: return Clock.day() < exile_until

## Social class used by taxes: the design rule is "high taxes hurt the rich and merchants, help farmers and commoners".
func tax_class() -> String:
	if Prof.is_tax_exempt(): return "exempt"
	if Inv.gold >= int(cfg().rich_gold) or peerage >= 2 or player_rules(): return "rich"
	if Prof.rank("farmer") >= 0: return "farmer"
	return "commoner"

func tax_mul() -> float:
	var over: float = max(0.0, WS.tax_rate() - 0.10)
	return 1.0 + over * 5.0 if tax_class() == "rich" else 1.0

func relief() -> int:
	if tax_class() not in ["farmer", "commoner"]: return 0
	return int(max(0.0, WS.tax_rate() - 0.10) * float(cfg().relief_per_point))

func set_tax(rate: float) -> void:
	WS.policy.tax_rate = min(rate, float(reg().tax_max))
	_apply_price_mods()

func _apply_price_mods() -> void:
	var over: float = max(0.0, WS.tax_rate() - 0.10)
	Economy.price_mods["g_tax"] = 1.0 + over * float(cfg().merchant_tax_pass)
	if regime == "commune": Economy.price_mods["g_regime"] = 1.08     # merchants squeezed by the assembly
	elif regime == "occupied": Economy.price_mods["g_regime"] = 1.15
	else: Economy.price_mods.erase("g_regime")

# ---------------------------------------------------------------- unrest
func unrest_drift() -> float:
	var d: float = float(reg().unrest_base) + (WS.tax_rate() - 0.10) * float(cfg().unrest_tax_mul) + terror * float(cfg().unrest_terror_daily)
	if Social.faction("citizens") >= 30: d -= 0.5
	if Festivals.is_running(): d -= 2.0
	return d

func add_unrest(v: float, why := "") -> void:
	var before := unrest
	unrest = clamp(unrest + v, 0.0, 100.0)
	if why != "" and abs(v) >= 3.0: Bus.say("민심 %+d — %s (불만 %d)" % [int(round(v)), why, int(unrest)], "bad" if v > 0 else "good")
	var c: Dictionary = cfg()
	if before < float(c.unrest_warn) and unrest >= float(c.unrest_warn):
		WS.post_news("거리에 불만이 번진다. 술집마다 %s 욕이 들린다." % ruler.get("title", "통치자"))
	if before < float(c.unrest_cell) and unrest >= float(c.unrest_cell):
		WS.set_fact("rebel_cell")
		WS.post_news("짐꾼 하콘 주변에 사람들이 모인다는 소문. 밤마다 부두 창고에 불이 켜진다.")

func _on_day(d: int) -> void:
	if not G.in_game: return
	add_unrest(unrest_drift())
	if d % 7 == 0:
		var pay := 0
		if peerage > 0: pay += int(cfg().peerage[peerage - 1].pay)
		if player_rules(): pay += int(cfg().ruler_stipend) + int(WS.tax_rate() * float(cfg().ruler_stipend_tax))
		if pay > 0: Inv.add_gold(pay); Bus.say("%s 봉록 %dG가 지급되었다." % [ruler.get("title", "") if player_rules() else peerage_name(), pay], "good")
	var inv: Dictionary = cfg().invasion
	if d == next_invasion - int(inv.warn_days):
		WS.post_news("%s 군대가 남쪽 국경을 넘었다! %d일 뒤 남쪽 길에 닿는다. (예상 병력 %d)" % [inv.kingdom, int(inv.warn_days), invasion_units()])
	# the people rise when nobody listens
	if unrest >= float(cfg().unrest_revolt) and not in_battle() and not WS.fact("revolt_called_%d" % d):
		WS.set_fact("revolt_called_%d" % d)
		WS.set_fact("revolt_tonight")
		WS.post_news("%s! 오늘 밤 광장에서 봉기가 일어난다는 격문이 붙었다." % ("발타르를 몰아내자" if regime == "occupied" else "폭정을 끝내자"))
	# a ruler the guards despise faces their captain's blade
	if player_rules() and regime != "junta" and Social.faction("guards") <= -10 and not in_battle() and not Social.dead_npcs.has("bern"):
		start_battle("npc_coup", "gov")

func _on_hour(h: int) -> void:
	if not G.in_game: return
	if in_battle() and Clock.total_minutes >= float(battle.deadline): resolve_battle()
	if h == int(cfg().invasion.hour) and Clock.day() == next_invasion and not in_battle(): start_invasion()
	if h == 20 and WS.fact("revolt_tonight") and not in_battle():
		WS.facts.erase("revolt_tonight")
		start_battle("revolt", side)
	if h >= int(cfg().assassin.hour_from) and threat() >= int(cfg().assassin.threat_min) and Clock.day() - last_assassin >= int(cfg().assassin.cooldown):
		if G.player and G.player.area == "outside" and not in_battle(): send_assassins()

# ---------------------------------------------------------------- battles (revolt / coup / invasion)
## kind: "revolt" (citizens rise), "coup" (player's coup), "npc_coup" (captain against player-ruler), "invasion"
func start_battle(kind: String, player_side: String) -> void:
	var b: Dictionary = cfg().battle
	var n := 0; var enemy := ""
	match kind:
		"invasion": enemy = "invader"; n = invasion_units(); player_side = "gov"
		"coup": enemy = "loyalist"; n = max(2, 5 - conspirator_count()); player_side = "rebel"
		"npc_coup": enemy = "loyalist"; n = 4; player_side = "gov"
		"revolt":
			if player_side == "gov": enemy = "rebel"; n = 5 + int(unrest / 20.0)
			elif player_side == "rebel": enemy = "loyalist"; n = 4
	battle = {"kind":kind,"side":player_side,"enemy":enemy,"left":n,"killed":0,"spawned":false,
		"deadline":Clock.total_minutes + float(b.hours) * 60.0 if kind != "invasion" else Clock.total_minutes + float(int(cfg().invasion.end_hour) - int(cfg().invasion.hour)) * 60.0}
	var where: String = {"invasion":"남쪽 길","coup":"광장","npc_coup":"광장","revolt":"광장"}[kind]
	var msg: String = {"invasion":"%s 군대가 %s에 진을 쳤다! 해 질 때까지 막아내야 한다." % [cfg().invasion.kingdom, where],
		"coup":"거사의 밤. 광장의 정부군을 쓰러뜨려라!","npc_coup":"베른 경비대장이 칼을 뽑았다! 군사 반란이다.",
		"revolt":"봉기다! 횃불을 든 시민들이 광장으로 몰려든다."}[kind]
	WS.post_news(msg)
	Sfx.play("alert")
	if enemy != "" and n > 0: _spawn(enemy, n, kind)

func _spawn(mid: String, n: int, kind: String) -> void:
	battle.spawned = true
	_units.clear()
	if G.world == null or not Regions.at_home(): return     # the fight is in Runheim; abroad you only hear of it
	var at: Vector2 = G.world.anchors.get("south_road" if kind == "invasion" else "plaza", Vector2.ZERO)
	for i in n:
		var u: Node = G.world.spawn_monster(mid, at + Vector2(randf_range(-56, 56), randf_range(-32, 32)), "town")
		if u: _units.append(u)

func invasion_units() -> int:
	var c: Dictionary = cfg().invasion
	return min(int(c.max_units), int(c.base_units) + int(c.units_per) * invasions)

func start_invasion() -> void:
	start_battle("invasion", "gov")

func conspirator_count() -> int:
	var k := 0
	for id in plot: if plot[id] == "in" and not Social.dead_npcs.has(id): k += 1
	return k

## The visible tally both sides bring. Player's kills only count for the side they fight on.
func tally() -> Dictionary:
	var b: Dictionary = cfg().battle
	var kills := int(battle.get("killed", 0)) * int(b.kill_value)
	var left := int(battle.get("left", 0))
	var guards := Social.faction("guards") * float(b.guards_mul) + (10.0 if WS.fact("black_powder") else 0.0)
	var mine: String = battle.get("side", "")
	var gov := 0.0; var reb := 0.0
	match battle.get("kind", ""):
		"invasion":
			var c: Dictionary = cfg().invasion
			gov = float(c.defense_base) + guards + float(reg().defense) + peerage * float(b.peerage_bonus) - unrest / float(b.unrest_div) + kills
			reb = float(c.attack_base) + float(c.attack_per) * invasions + left * 2
		"coup":
			gov = 30.0 + left * 8.0 + guards * 0.5
			reb = conspirator_count() * 12.0 + kills + peerage * 4.0
		"npc_coup":
			gov = 25.0 + kills + Social.faction("citizens") * 0.2
			reb = 30.0 + left * 6.0 - Social.faction("guards") * 0.3
		"revolt":
			gov = 35.0 + guards + float(reg().defense) + (kills if mine == "gov" else 0.0) + (left * 4.0 if mine == "rebel" else 0.0)
			reb = unrest * 0.5 + Social.faction("citizens") * 0.1 + (kills if mine == "rebel" else 0.0) + (left * 4.0 if mine == "gov" else 0.0)
	return {"gov":int(round(gov)),"rebel":int(round(reb))}

func _on_kill(mid: String, _z: String, _p: Vector2) -> void:
	if mid == "assassin":
		Social.add_fame(2, "politician"); WS.bump("assassins_beaten")
		Bus.say("자객을 쓰러뜨렸다. 누가 보냈을까…", "good")
		return
	if not in_battle() or mid != str(battle.enemy): return
	battle.killed = int(battle.killed) + 1
	battle.left = max(0, int(battle.left) - 1)
	if Prof.rank("soldier") >= 0: Prof.add_xp("soldier", 4.0, "str")
	if int(battle.left) <= 0: resolve_battle()

func resolve_battle() -> void:
	if not in_battle(): return
	var t := tally()
	var kind: String = battle.kind
	var mine: String = battle.side
	var cleared := bool(battle.spawned) and int(battle.left) <= 0
	# clearing the field decides it for the side that cleared it
	var gov_wins: bool = t.gov >= t.rebel
	if cleared: gov_wins = mine == "gov"
	for u in _units:
		if is_instance_valid(u) and not u.dead: u._remove()
	_units.clear()
	var killed := int(battle.killed)
	battle = {}
	side = ""
	WS.bump("battles_total")
	match kind:
		"invasion": _end_invasion(gov_wins, t, killed)
		"coup": _end_coup(not gov_wins, t)
		"npc_coup": _end_npc_coup(gov_wins, t)
		"revolt": _end_revolt(gov_wins, t, mine, killed)
	Bus.stats_changed.emit()

func _end_invasion(held: bool, t: Dictionary, killed: int) -> void:
	invasions += 1
	next_invasion = Clock.day() + int(cfg().invasion.every)
	if held:
		WS.post_news("룬하임이 %s 군대를 물리쳤다! (방어 %d : 공격 %d)" % [cfg().invasion.kingdom, t.gov, t.rebel])
		Social.add_faction("guards", 4); add_unrest(-8)
		if killed > 0:
			Prof.bump("battles_won"); Social.add_fame(3 + killed, "soldier"); Social.add_faction("citizens", 3)
			P.log_history("남쪽 길에서 침략군을 막아냈다 (적 %d명 격파)." % killed)
	else:
		WS.post_news("룬하임이 함락되었다. %s의 깃발이 시청에 걸렸다. (방어 %d : 공격 %d)" % [cfg().invasion.kingdom, t.gov, t.rebel])
		P.log_history("도시가 %s에 함락되었다." % cfg().invasion.kingdom)
		_lose_offices("점령군이 의회를 해산했다.")
		set_regime("occupied", {"name":cfg().invasion.governor,"npc":"","title":"총독"})

func _end_coup(won: bool, t: Dictionary) -> void:
	if won:
		P.log_history("쿠데타로 정권을 잡았다 (%d : %d)." % [t.rebel, t.gov])
		Social.add_infamy(10); Social.add_fame(15, "soldier"); Prof.bump("battles_won")
		Prof.rank_["soldier"] = def_max("soldier")
		set_regime("junta", {"name":P.pname,"npc":"player","title":"통령"})
		add_unrest(15, "칼로 세운 정권")
		_become_ruler()
	else:
		WS.post_news("쿠데타가 실패했다. 반역자들이 광장에서 처형된다. (%d : %d)" % [t.rebel, t.gov])
		for id in plot: if plot[id] == "in": Social.change(id, {"trust":-30}, "실패한 거사에 끌어들였다", "coup_fail")
		plot = {}; peerage = 0
		P.die("반역죄로 처형되었다")

func _end_npc_coup(held: bool, t: Dictionary) -> void:
	if held:
		WS.post_news("베른의 반란이 진압되었다. (%d : %d)" % [t.gov, t.rebel])
		Social.add_fame(5, "politician"); Social.add_faction("guards", 15); add_unrest(-5)
		Prof.bump("battles_won")
	else:
		WS.post_news("베른 경비대장이 시청을 장악했다. 군정이 선포되었다.")
		_exile("군사 반란으로 쫓겨났다.")
		set_regime("junta", {"name":"베른","npc":"bern","title":"통령"})

func _end_revolt(gov_held: bool, t: Dictionary, mine: String, killed: int) -> void:
	var liberation := regime == "occupied"
	if gov_held:
		WS.post_news("봉기가 진압되었다. (정부 %d : 봉기 %d)" % [t.gov, t.rebel])
		add_unrest(-25); Social.add_faction("citizens", -5)
		if mine == "gov": Prof.bump("battles_won"); Social.add_faction("guards", 5); Social.add_fame(2 + killed, "soldier")
		elif mine == "rebel":
			Crime.bounty += 150; Bus.wanted_changed.emit(Crime.wanted_level())
			P.log_history("실패한 봉기에 가담해 반역자로 수배되었다.")
	else:
		WS.post_news("%s (봉기 %d : 정부 %d)" % ["룬하임이 해방되었다! 발타르 총독이 강을 따라 달아났다." if liberation else "봉기가 성공했다! 시민들이 시청을 차지했다.", t.rebel, t.gov])
		if player_rules(): _exile("성난 시민들에게 쫓겨났다.")
		if mine == "gov":
			# the new regime purges the old government's soldiers
			_lose_offices("새 정권이 옛 정부의 군인을 숙청했다.")
			if Prof.rank("soldier") > 0: Prof.rank_["soldier"] = 0
			peerage = 0
		var leads: bool = mine == "rebel" and killed >= 3 and Social.fame >= 20
		if mine == "rebel": Prof.bump("battles_won"); Social.add_fame(4 + killed, "politician"); Social.add_faction("citizens", 6)
		var new_reg := "republic" if liberation else "commune"
		set_regime(new_reg, {"name":P.pname if leads else "하콘","npc":"player" if leads else "hakon","title":reg(new_reg).title})
		unrest = 20.0; terror = 0
		if leads: _become_ruler()
	WS.facts.erase("rebel_cell")

func def_max(pid: String) -> int: return Prof.def(pid).ranks.size() - 1

# ---------------------------------------------------------------- regime & ruler
func set_regime(id: String, new_ruler := {}) -> void:
	var old := regime
	regime = id
	if not new_ruler.is_empty(): ruler = new_ruler.duplicate()
	else: ruler.title = str(reg().title)
	if not player_rules(): WS.facts.erase("ruler_by_force")
	set_tax(float(reg().tax))
	history.push_front({"day":Clock.day(),"text":"%s → %s (%s)" % [regime_name(old), regime_name(), ruler_label()]})
	WS.set_fact("regime_" + id)
	if old != id: WS.post_news("정체가 바뀌었다: %s. %s" % [regime_name(), reg().desc])
	Bus.stats_changed.emit()

func _become_ruler() -> void:
	Social.add_faction("council", 5)
	P.log_history("%s의 %s이(가) 되었다." % [regime_name(), ruler.title])
	if not Housing.owned:
		Housing.owned = true; Housing.furniture = DB.d.furniture.starter.duplicate(true); WS.set_fact("owns_house")
		if G.world: G.world.rebuild_house()
		Bus.say("관저(집)를 받았다.", "good")

func _lose_offices(why: String) -> void:
	if Prof.rank("politician") >= 1:
		Prof.rank_["politician"] = 0; Prof.counters["elections_won"] = 0
		Bus.say(why + " 의원직을 잃었다.", "bad"); Bus.profession_changed.emit("politician")

func _exile(why: String) -> void:
	_lose_offices(why)
	exile_until = Clock.day() + 14
	Social.add_infamy(15)
	P.log_history(why + " 14일간 정치에서 추방되었다.")
	Bus.say(why + " 유배 — 14일간 정치 활동 금지.", "bad")
	if G.player and G.world: G.player.global_position = G.world.anchors.get("riverside", G.player.global_position)

func _on_rank_up(pid: String, _n: String) -> void:
	if pid == "politician" and Prof.rank("politician") == def_max("politician"):
		ruler = {"name":P.pname,"npc":"player","title":reg().title}
		history.push_front({"day":Clock.day(),"text":"선출: %s" % ruler_label()})
		_become_ruler()

func _on_prof(pid: String) -> void:
	# impeached / demoted mayors stop ruling; the council appoints Odil
	if pid == "politician" and player_rules() and regime in ["republic", "commune"] and Prof.rank("politician") < def_max("politician") and not WS.fact("ruler_by_force"):
		ruler = {"name":"오딜","npc":"odil","title":reg().title}
		history.push_front({"day":Clock.day(),"text":"실각 → %s" % ruler_label()})

# ---------------------------------------------------------------- ruler decrees (once a day)
func can_decree() -> bool: return player_rules() and decree_day != Clock.day()

func decree_tax(rate: float) -> bool:
	if not can_decree() or rate > float(reg().tax_max) + 0.0001: return false
	decree_day = Clock.day()
	var old := WS.tax_rate()
	set_tax(rate)
	add_unrest((rate - old) * 60.0, "세율 칙령 %d%%" % int(rate * 100))
	Social.add_faction("citizens", int(round((old - rate) * 60)))
	Social.add_faction("council", int(round((rate - old) * 30)))
	P.log_history("세율을 %d%%로 정했다." % int(rate * 100))
	return true

func regime_missing(id: String) -> Array:
	var rc: Dictionary = cfg().regime_change.get(id, {})
	if rc.is_empty(): return ["불가능"]
	var miss := []
	if not (regime in rc.from): miss.append("%s에서는 바꿀 수 없다" % regime_name())
	for f in rc.get("rep", {}):
		if Social.faction(f) < int(rc.rep[f]): miss.append("%s 평판 %d 필요" % [Social.faction_label(f), rc.rep[f]])
	return miss

func decree_regime(id: String) -> bool:
	if not can_decree() or not regime_missing(id).is_empty(): return false
	decree_day = Clock.day()
	var rc: Dictionary = cfg().regime_change[id]
	for f in rc.faction: Social.add_faction(f, int(rc.faction[f]))
	set_regime(id, {"name":P.pname,"npc":"player","title":reg(id).title})
	add_unrest(float(rc.unrest), "정체 변경")
	P.log_history("%s을(를) 선포했다." % regime_name())
	return true

## Terror: fear silences the streets today, but every decree keeps poisoning the days after.
func decree_terror() -> bool:
	if not can_decree(): return false
	decree_day = Clock.day()
	terror += 1
	add_unrest(-20.0, "공포 칙령")
	Social.add_infamy(10); Social.add_faction("citizens", -8)
	P.log_history("공포 칙령을 내렸다 (%d번째)." % terror)
	return true

func decree_relief() -> bool:
	if not can_decree() or Inv.gold < int(cfg().relief_cost): return false
	decree_day = Clock.day()
	Inv.add_gold(-int(cfg().relief_cost))
	add_unrest(-12.0, "구휼")
	Social.add_faction("citizens", 5); terror = max(0, terror - 1)
	return true

## State crime: the ruler is above the law, but the city remembers.
func state_crime() -> void:
	add_unrest(4.0, "통치자의 범죄")
	Social.add_infamy(2)

# ---------------------------------------------------------------- knighthood & coup
func peerage_missing() -> Array:
	if peerage >= cfg().peerage.size(): return ["이미 최고 작위다"]
	var nx: Dictionary = cfg().peerage[peerage]; var rq: Dictionary = nx.req
	var miss := []
	if Prof.rank("soldier") < int(rq.soldier_rank): miss.append("군 계급 %s 이상" % Prof.def("soldier").ranks[int(rq.soldier_rank)].name)
	if rq.has("arrests") and Prof.count("arrests") < int(rq.arrests): miss.append("체포 %d/%d" % [Prof.count("arrests"), rq.arrests])
	if rq.has("battles_won") and Prof.count("battles_won") < int(rq.battles_won): miss.append("전투 승리(침략 방어·반란 진압) %d/%d" % [Prof.count("battles_won"), rq.battles_won])
	if Social.faction("guards") < int(rq.guards): miss.append("경비대 평판 %d 필요" % int(rq.guards))
	if Inv.gold < int(nx.fee): miss.append("서임 비용 %dG" % int(nx.fee))
	if Crime.is_wanted(): miss.append("수배 중")
	return miss

func dub() -> bool:
	if not peerage_missing().is_empty(): return false
	var nx: Dictionary = cfg().peerage[peerage]
	Inv.add_gold(-int(nx.fee))
	peerage += 1
	Social.add_fame(int(nx.fame), "soldier")
	P.log_history("%s 작위를 받았다." % nx.name)
	Bus.say("서임: %s" % nx.name, "good")
	Sfx.play("level")
	return true

func can_plot() -> bool: return peerage >= 2 and not player_rules() and not in_battle()

## Sound out a conspirator. Trust decides: joins, refuses, or reports you.
func recruit(id: String) -> String:
	if not can_plot() or plot.has(id): return ""
	var tr_ := int(Social.rel(id).trust)
	Clock.advance(30)
	if tr_ >= int(cfg().conspire_join_trust):
		plot[id] = "in"; Social.remember(id, "거사를 함께 하기로 했다", "conspirator")
		return "in"
	if tr_ < int(cfg().conspire_report_trust):
		plot[id] = "no"
		Crime.bounty += 200; Bus.wanted_changed.emit(Crime.wanted_level())
		peerage = 0
		P.log_history("반역 모의가 발각되어 작위를 잃고 수배되었다.")
		WS.post_news("반역 모의 발각! 기사 %s의 작위가 박탈되었다." % P.pname)
		return "reported"
	plot[id] = "no"; Social.change(id, {"trust":-5}, "위험한 제안을 했다", "plot_no")
	return "no"

func coup_ready() -> bool: return can_plot() and conspirator_count() >= int(cfg().coup_need) and Clock.is_night()

func launch_coup() -> bool:
	if not coup_ready(): return false
	WS.set_fact("ruler_by_force")
	start_battle("coup", "rebel")
	return true

func pledge(s: String) -> void:
	side = s
	if s == "rebel": Social.remember(cfg().rebel_leader, "봉기에 함께하기로 했다", "rebel"); Social.change(cfg().rebel_leader, {"trust":5}, "", "")
	elif s == "gov": Social.change("bern", {"trust":3}, "봉기 진압에 나서기로 했다", "loyal")

func call_revolt_now() -> void:
	## Hakon's cell can be pushed to rise early when unrest is already high enough.
	WS.set_fact("revolt_tonight")
	WS.post_news("하콘의 격문: 오늘 밤 광장으로!")

# ---------------------------------------------------------------- assassins
func threat() -> int:
	if not (player_rules() or Prof.rank("politician") >= 1): return 0
	var t: float = unrest * 0.5 + terror * 15.0
	if int(Social.rel("odil").aff) < -20: t += 10.0
	if player_rules(): t += 10.0
	return int(t)

func send_assassins() -> void:
	last_assassin = Clock.day()
	if G.world == null or G.player == null: return
	var n := 3 if threat() >= 60 else 2
	for i in n:
		var a: Vector2 = Vector2(randf_range(60, 90), 0).rotated(randf() * TAU)
		G.world.spawn_monster("assassin", G.player.global_position + a, "town")
	Bus.say("어둠 속에서 칼날이 번뜩인다. 자객이다!", "crime")
	Sfx.play("alert")

# ---------------------------------------------------------------- excommunication (bishop)
func can_excommunicate() -> bool:
	return Prof.rank("priest") >= Prof.def("priest").ranks.size() - 1 and Clock.day() - last_excomm >= int(cfg().excommunication.cooldown)

func excomm_targets() -> Array:
	var out := []
	if not player_rules(): out.append("ruler")
	if not Social.dead_npcs.has("odil") and not WS.fact("excomm_odil") and str(ruler.get("npc", "")) != "odil": out.append("odil")
	return out

func influence(target: String) -> int:
	var x: float = Social.faction("temple") + Social.fame * 0.5 + Prof.level("priest") * 0.3
	if target == "ruler": x += unrest * 0.25
	return int(round(x))

func excomm_defense(target: String) -> int:
	var e: Dictionary = cfg().excommunication
	return int(e.ruler_defense) if target == "ruler" else int(e.member_defense)

## Returns "death" / "excommunicated" / "demoted" / "failed"
func excommunicate(target: String) -> String:
	if not can_excommunicate() or not (target in excomm_targets()): return ""
	last_excomm = Clock.day()
	var e: Dictionary = cfg().excommunication
	var margin := influence(target) - excomm_defense(target)
	var name_: String = ruler.get("name", "") if target == "ruler" else DB.npc(target).name
	var res := "failed"
	if margin >= int(e.kill_margin): res = "death"
	elif margin >= int(e.excommunicate_margin): res = "excommunicated"
	elif margin >= 0: res = "demoted"
	match res:
		"failed":
			Social.add_faction("temple", -10)
			if target == "odil": Social.change("odil", {"aff":-20}, "나를 파문하려 했다", "excomm")
			WS.post_news("주교 %s의 파문 청구가 기각되었다. 신전의 체면이 깎였다." % P.pname)
		"demoted":
			if target == "ruler": add_unrest(10.0, "통치자가 신전의 견책을 받았다")
			else: WS.set_fact("odil_demoted"); Social.change("odil", {"aff":-15}, "좌천시켰다", "excomm")
			WS.post_news("신전이 %s을(를) 공개 견책했다. 좌천이 결정되었다." % name_)
		"excommunicated", "death":
			WS.post_news(("%s이(가) 파문 직후 성난 군중에게 목숨을 잃었다." if res == "death" else "%s이(가) 파문되어 자리에서 물러났다.") % name_)
			if target == "ruler": _vacate_ruler()
			else:
				WS.set_fact("excomm_odil")
				if res == "death": Social.dead_npcs["odil"] = true
	Social.add_fame(3, "priest"); Prof.add_xp("priest", 6.0, "wil")
	P.log_history("%s에게 파문을 청구했다 (%s)." % [name_, {"death":"사망","excommunicated":"파문","demoted":"좌천","failed":"기각"}[res]])
	return res

func _vacate_ruler() -> void:
	var r := Prof.rank("politician")
	if r >= 2 and regime in ["republic", "commune", "monarchy"]:
		ruler = {"name":P.pname,"npc":"player","title":reg().title}
		_become_ruler()
	elif regime == "occupied":
		ruler = {"name":"하콘","npc":"hakon","title":reg("republic").title}
		set_regime("republic", ruler)
	else:
		ruler = {"name":"오딜","npc":"odil","title":reg().title}
	history.push_front({"day":Clock.day(),"text":"파문 → %s" % ruler_label()})

# ---------------------------------------------------------------- UI text
func status_lines() -> Array:
	var out := []
	out.append("정체: [color=#f0c860]%s[/color] — %s" % [regime_name(), ruler_label()])
	out.append("세율 %d%% (상한 %d%%) · 민심 불만 [color=%s]%d[/color]/100 · 공포 %d" % [int(WS.tax_rate() * 100), int(float(reg().tax_max) * 100), "#ff9a80" if unrest >= 50 else "#9fe870", int(unrest), terror])
	out.append("[color=#8a8078]하루 변화 %+.1f (세율·정체·공포·축제·시민 평판). %d 이상이면 봉기.[/color]" % [unrest_drift(), int(cfg().unrest_revolt)])
	var d := next_invasion - Clock.day()
	out.append("다음 %s 침공 예상: %s (병력 %d)" % [cfg().invasion.kingdom, ("%d일 후" % d) if d >= 0 else "-", invasion_units()])
	out.append("당신의 세금 계층: %s%s" % [{"exempt":"면세","rich":"부유층(고세율에 가산)","farmer":"농민(고세율에 구휼금)","commoner":"서민(고세율에 구휼금)"}[tax_class()], "" if peerage == 0 else " · 작위 " + peerage_name()])
	if not history.is_empty(): out.append("[color=#8a8078]최근 정변: %s[/color]" % history[0].text)
	return out

func tracker_text() -> String:
	if in_battle():
		var t := tally()
		var lbl: String = {"invasion":"침공 방어","coup":"쿠데타","npc_coup":"군사 반란","revolt":"봉기"}[battle.kind]
		return "[color=#ff9a80]⚔ %s · 정부 %d : %s %d · 남은 적 %d[/color]\n" % [lbl, t.gov, "침략" if battle.kind == "invasion" else "반란", t.rebel, int(battle.left)]
	if unrest >= float(cfg().unrest_warn): return "[color=#ffb070]민심 불만 %d[/color]\n" % int(unrest)
	return ""

func to_dict() -> Dictionary:
	return {"rg":regime,"ru":ruler,"un":unrest,"te":terror,"pe":peerage,"pl":plot,"sd":side,"bt":battle,"iv":invasions,"ni":next_invasion,
		"la":last_assassin,"le":last_excomm,"dd":decree_day,"ex":exile_until,"hi":history}
func from_dict(o: Dictionary) -> void:
	regime = o.get("rg", "republic"); ruler = o.get("ru", cfg().start_ruler.duplicate()); unrest = float(o.get("un", 15)); terror = int(o.get("te", 0))
	peerage = int(o.get("pe", 0)); plot = o.get("pl", {}); side = o.get("sd", ""); invasions = int(o.get("iv", 0)); next_invasion = int(o.get("ni", 35))
	last_assassin = int(o.get("la", -99)); last_excomm = int(o.get("le", -99)); decree_day = int(o.get("dd", -1)); exile_until = int(o.get("ex", -1)); history = o.get("hi", [])
	# a battle in progress at save time restarts its spawn after load
	battle = o.get("bt", {})
	if not battle.is_empty() and int(battle.get("left", 0)) > 0 and str(battle.get("enemy", "")) != "":
		call_deferred("_respawn_after_load")

func _respawn_after_load() -> void:
	if in_battle(): _spawn(str(battle.enemy), int(battle.left), str(battle.kind))

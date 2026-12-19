extends RefCounted
class_name AureliumTalk
## The Eternal City's people: the three houses, the arena and its champion, the baths, the Sun's high priestess, the
## smith, the watch, the star-gazer and a Nameless beggar — and the city's systems: arena bouts, the baths, repairs.
## The empty throne itself is decided in the main story's twelfth chapter (choose_throne).
const ROLES := ["au_c_house", "au_c_lanista", "au_c_gladiator", "au_c_bath", "au_c_priest", "au_c_smith", "au_c_captain", "au_c_astro", "au_c_nameless"]
const TIERS := [
	{"name": "새벽 시합", "mons": ["wolf", "wolf"], "fee": 0, "prize": 30, "fame": 1},
	{"name": "한낮 시합", "mons": ["boar", "wolf", "wolf"], "fee": 10, "prize": 70, "fame": 2},
	{"name": "황혼 시합 — 변이 짐승", "mons": ["wolf_mut", "boar"], "fee": 25, "prize": 160, "fame": 4},
	{"name": "챔피언전 — 티그리스", "mons": ["bear", "bandit", "bandit"], "fee": 40, "prize": 320, "fame": 8},
]

static func handles(role: String) -> bool: return role in ROLES

static func _back(m: Modal, npc: Node) -> void:
	m.option("돌아가기", func(): Talk._group(m, npc, "work"))

static func _say(m: Modal, npc: Node, t: String) -> void:
	await m.clear_body(false)
	m.text(t)
	_back(m, npc)

# ---------------------------------------------------------------- repairs (any smith)
static func repair_cost(id: String) -> int:
	if id == "": return 0
	return int(ceil((100.0 - Inv.condition(id)) / 100.0 * max(6.0, float(DB.item(id).get("price", 20)) * 0.4)))

static func repair_options(m: Modal, npc: Node) -> void:
	for slot in [["weapon", "무기"], ["armor", "옷·갑옷"]]:
		var id := str(Inv.equip.get(slot[0], ""))
		if id == "" or Inv.condition(id) >= 99.0: continue
		var cost := repair_cost(id)
		var iid := id
		m.option("%s 수리: %s (상태 %d%% · %dG)" % [slot[1], DB.item_name(id), int(Inv.condition(id)), cost], func():
			if Inv.gold < cost: Bus.say("돈이 부족하다", "bad"); return
			Inv.add_gold(-cost); Inv.repair(iid); Clock.advance(30); Sfx.play("equip")
			Bus.say("%s이(가) 새것처럼 손봐졌다." % DB.item_name(iid), "good")
			Talk._group(m, npc, "work"), Inv.gold < cost)

# ---------------------------------------------------------------- the baths
static func bath() -> void:
	var fee := 5 if Regions.current == "aurelium" else 0
	var m := Modal.new("온탕", Vector2(250, 0)); G.hud.open_modal(m)
	m.text("김이 자욱한 대리석 욕탕. 냉탕, 온탕, 열탕 순으로 돈다." if fee > 0 else "따뜻한 물이 받혀 있다.")
	m.option("몸을 담근다 (%s1시간)" % (("%dG, " % fee) if fee > 0 else ""), func():
		if Inv.gold < fee: Bus.say("돈이 부족하다", "bad"); return
		Inv.add_gold(-fee); m.close()
		G.hud.fade_out_in(func():
			Clock.advance(60); Life.wash(0.0)
			P.stamina = P.max_stamina(); P.hp = min(P.max_hp(), P.hp + P.max_hp() * 0.2)
			WS.set_counter("bathed_day", Clock.day() + 1)
			Bus.say("길의 먼지와 피를 씻어 냈다. 개운하다. (청결, 기력 회복)", "good")), Inv.gold < fee)
	m.option("그만둔다", m.close)

# ---------------------------------------------------------------- the arena
static var bout := {}       # tier, mons (nodes)
static var _ticker: Timer

static func arena_open() -> bool: return Clock.hour() >= 8 and Clock.hour() < 21

static func start_bout(tier: int) -> void:
	var t: Dictionary = TIERS[tier]
	if Inv.gold < int(t.fee): Bus.say("참가비가 모자란다.", "bad"); return
	Inv.add_gold(-int(t.fee))
	var w := G.world
	var pl := G.player
	pl.global_position = w.anchors.get("arena_gate", pl.global_position) + Vector2(0, -12); pl.area = w.area_at(pl.global_position)
	w.cam.set_area_rect(w.area_rect(pl.area)); w.cam.reset_smoothing()
	var spots := ["arena_a", "arena_b", "arena_c", "arena_d", "arena_e"]
	var mons := []
	for i in t.mons.size():
		var m: Node = w.spawn_monster(str(t.mons[i]), w.anchors.get(spots[i % spots.size()], w.anchors.get("arena_center", pl.global_position)), "arena")
		if m: mons.append(m)
	bout = {"tier": tier, "mons": mons, "hp0": P.hp}
	Bus.say("%s! 관중이 발을 구른다. 문이 닫힌다." % t.name, "info")
	Sfx.play("level", 0.0, -4)
	if _ticker == null or not is_instance_valid(_ticker):
		_ticker = Timer.new(); _ticker.wait_time = 0.4; _ticker.autostart = true; w.add_child(_ticker)
		_ticker.timeout.connect(_tick)

static func _tick() -> void:
	if bout.is_empty(): return
	var alive: Array = (bout.mons as Array).filter(func(m): return is_instance_valid(m) and not m.dead)
	if P.hp < P.max_hp() * 0.18 or not P.alive:
		# the referee stops it before the sand drinks you
		for m in alive: m._remove()
		bout = {}
		P.hp = max(P.hp, P.max_hp() * 0.18)
		Bus.say("심판이 지팡이를 내려 시합을 멈춘다. 관중의 야유. 패배다.", "bad")
		WS.bump("arena_losses")
		return
	if alive.is_empty():
		var t: Dictionary = TIERS[int(bout.tier)]
		var first := not WS.fact("arena_won_%d" % int(bout.tier))
		Inv.add_gold(int(t.prize)); Social.add_fame(int(t.fame), "hero"); WS.bump("arena_wins"); WS.set_fact("arena_won_%d" % int(bout.tier))
		Life.got("coin_pouch", 1, "승리! 상금 %dG" % int(t.prize))
		Bus.say("관중이 일어나 당신의 이름 대신 '무명인!'을 외친다.%s" % ("" if not first else " 처음 이긴 시합이다."), "good")
		if int(bout.tier) == 3: WS.set_fact("arena_champion"); Bus.say("티그리스가 모래 위에 칼을 꽂는다. \"...졌어. 오늘부터 네가 챔피언이야.\"", "good")
		bout = {}

# ---------------------------------------------------------------- the empty throne (chapter 12)
const THRONE := {
	"varro": ["바로 가문을 지지한다", "군단이 옥좌를 지킨다. 바로 가문의 깃발이 궁에 걸렸다. 동쪽 관문 너머로 원정군이 꾸려진다는 소문이 돈다.", "au_varro"],
	"selene": ["셀레네 가문을 지지한다", "태양 신전이 다시 문을 열었다. 이름의 의식이 엄격해지고, 무명인은 성문 밖 천막촌으로 밀려났다.", "au_selene"],
	"cask": ["카스크 가문을 지지한다", "옥좌는 비어 있는 채로, 카스크 은행이 원로원을 대신해 돈을 굴린다. 빵값은 내렸고, 빚은 늘었다.", "au_cask"],
	"expose": ["누구도 지지하지 않고 혜성의 재를 폭로한다", "원로원 한복판에서 바로 가문의 재 창고 장부가 펼쳐졌다. 세 가문 모두 서로를 물어뜯었고, 옥좌는 여전히 비어 있다. 다만 이제 모두가 혜성을 이야기한다."],
}
static func throne_choice() -> String:
	for k in THRONE:
		if WS.fact("throne_" + k): return k
	return ""

static func choose_throne(k: String) -> void:
	if throne_choice() != "": return
	WS.set_fact("throne_" + k); WS.set_fact("throne_decided")
	var t: Array = THRONE[k]
	if k == "expose":
		Social.add_faction("au_varro", -20, true); Social.add_faction("au_citizens", 12, true); Social.add_fame(6, "hero")
	else:
		Social.add_faction(str(t[2]), 20, true)
		for o in ["au_varro", "au_selene", "au_cask"]:
			if o != t[2]: Social.add_faction(o, -8, true)
		Social.add_fame(4)
	WS.post_news(str(t[1]))
	P.log_history("아우렐리움의 빈 옥좌 앞에서 선택했다: %s." % str(t[0]))

static func options(m: Modal, npc: Node) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	match n.role:
		"au_c_house":
			var key: String = {"au_c_varro": "varro", "au_c_selene": "selene", "au_c_cask": "cask"}.get(id, "")
			m.option("옥좌에 대한 생각을 묻는다", func():
				_say(m, npc, {"varro": "바로: \"삼백 년 동안 옥좌가 비어 있었소. 그동안 무엇이 지켜졌소? 국경은 무너지고 동쪽 관문은 닫혔지. 칼이 필요하오.\"\n\"동쪽 산에서 무엇을 실어 오느냐고? 군수품이오. 그 이상은 알 필요 없소.\"",
					"selene": "셀레네: \"이름 없는 아이가 열에 하나. 신이 등을 돌린 거예요. 신전을 다시 세우고 의식을 바로잡으면, 하늘도 맑아질 거예요.\"\n\"당신 같은 이들은... 성 밖에서도 살 수 있잖아요.\"",
					"cask": "카스크: \"황제가 있으면 세금이 생기고, 세금이 생기면 장사가 죽어요. 옥좌는 비어 있는 게 제일 좋아요.\"\n\"바로의 수레요? 그 사람 빚 장부에 '보랏빛 재 스무 수레'가 적혀 있긴 하죠. 흥미롭죠?\""}[key]))
			if Quests.is_active("st_12") and throne_choice() == "":
				m.option("★ %s" % THRONE[key][0], func():
					choose_throne(key)
					_say(m, npc, {"varro": "바로가 처음으로 웃는다. \"무명인의 칼이라. 쓸 만하겠군.\"", "selene": "셀레네가 이마에 손을 얹는다. \"신께서 당신에게도 이름을 주시길.\"", "cask": "카스크가 계약서를 내민다. 서명란 대신 빈칸이 있다. \"표시만 해요. 이름은 필요 없어요.\""}[key]))
		"au_c_lanista":
			m.option("경기장 이야기를 묻는다", func():
				_say(m, npc, "크라수스: \"새벽엔 늑대, 한낮엔 멧돼지, 황혼엔... 요즘 바로 가문이 대 주는 특별한 짐승. 챔피언전은 티그리스와.\"\n\"진다고 죽진 않아. 심판이 멈추지. 관중은 그걸 싫어하지만.\""))
			for i in TIERS.size():
				var ti: int = i
				var t: Dictionary = TIERS[i]
				var locked: bool = i > 0 and not WS.fact("arena_won_%d" % (i - 1))
				m.option("%s 출전 (참가비 %dG · 상금 %dG)%s" % [t.name, int(t.fee), int(t.prize), " — 이전 시합을 이겨야" if locked else (" — 경기는 8~21시" if not arena_open() else "")], func():
					m.close(); start_bout(ti), locked or not arena_open() or Inv.gold < int(t.fee) or not bout.is_empty())
		"au_c_gladiator":
			m.option("경기장 이야기를 청한다", func():
				_say(m, npc, "티그리스: \"황혼 시합 짐승들 봤어? 눈이 보랏빛이야. 바로 가문이 동쪽에서 끌고 오는 재를 먹인 거래. 크라수스는 입을 다물고.\"" if not WS.fact("arena_champion") else "티그리스: \"챔피언 자리는 무거워. 이제 네가 들고 다녀. ...가끔 같이 술이나 마셔 줘.\""))
		"au_c_bath":
			m.option("온탕에 들어간다 (5G)", func(): m.close(); bath(), Inv.gold < 5)
			m.option("도시 소문을 묻는다", func():
				_say(m, npc, "셉티무스: \"어제 온탕에서 카스크 의원 사람이 바로 의원 사람한테 '스무 수레는 이자로 치겠다'고 하더군. 무슨 수레인지는 몰라도 비싼 거겠지.\""))
		"au_c_priest":
			m.option("이름의 의식에 대해 묻는다", func():
				_say(m, npc, "아우로라: \"룬은 신의 손가락이에요. 아이 이마에 닿으면 스며들죠. 요즘은 반이나 미끄러져 떨어져요. 삼백 년 전 기록에도 똑같은 말이 있어요 — 혜성이 오기 직전에.\""))
			m.option("상처를 치료받는다 (20G)", func():
				if Inv.gold < 20: Bus.say("돈이 부족하다", "bad"); return
				Inv.add_gold(-20); P.heal_injuries(); P.hp = P.max_hp()
				_say(m, npc, "아우로라가 상처에 햇빛을 모은 기름을 바른다. 따뜻하다."), Inv.gold < 20 or (P.injuries.is_empty() and P.hp >= P.max_hp()))
			var fiance := Romance.engaged_to()
			if fiance != "":
				m.option("%s와(과)의 결혼식을 올린다 (%dG, 3시간)" % [DB.npc(fiance).name, int(Romance.cfg().wedding_fee)], func():
					m.close(); G.hud.fade_out_in(func(): Romance.wedding()), Inv.gold < int(Romance.cfg().wedding_fee) or not Regions.is_local_npc(fiance))
		"au_c_smith":
			m.option("대장간 물건을 본다", func(): m.close(); ShopUI.open("au_c_vulcan"))
			repair_options(m, npc)
		"au_c_captain":
			m.option("수도의 치안을 묻는다", func():
				_say(m, npc, "세베루스: \"불과 도둑과 폭동. 그리고 요즘은 밤마다 동쪽 성문으로 들어오는 수레. 바로 가문 인장이 찍혀 있으니 손을 못 대오.\"\n\"증거만 있으면 원로원에 올리겠소. 증거만.\""))
			if Crime.bounty > 0:
				var fee := int(Crime.bounty * float(DB.bal("bounty_settle_mul", 1.25)))
				m.option("아우렐리아 현상금을 문다 (%dG)" % fee, func():
					if Crime.pay_bounty(): _say(m, npc, "세베루스가 장부에 줄을 긋는다. \"끝났소.\""), Inv.gold < fee)
		"au_c_astro":
			m.option("혜성 이야기를 청한다", func():
				WS.set_fact("heard_ptolema")
				_say(m, npc, "프톨레마: \"꼬리가 열두 밤마다 손가락 한 마디씩 길어져요. 이대로면 내년 가을, 삼백 년 전과 같은 날 같은 자리에 떨어져요.\"\n\"신전 지하 기록을 보면 확실할 텐데. 그리고... 재를 모으는 사람이 있다면, 그 사람은 그걸 알고 있다는 뜻이죠.\""))
			if Quests.is_active("st_12") and throne_choice() == "" and WS.fact("heard_ptolema") and WS.fact("arena_won_2"):
				m.option("★ 바로 가문의 재 창고를 원로원에 폭로하자고 한다", func():
					choose_throne("expose")
					_say(m, npc, "프톨레마가 장부 사본과 경기장 짐승의 보랏빛 털을 함께 싼다. \"계산은 내가, 말은 당신이. 원로원은 내일 아침이에요.\""))
		"au_c_nameless":
			m.option("빵을 나눠 준다", func():
				if not Inv.has("bread"): Bus.say("빵이 없다.", "info"); return
				Inv.remove("bread"); Social.change(id, {"aff": 8, "trust": 5}, "빵을 나눠 줬다", "bread_%d" % Clock.day()); Life.hearts(npc.global_position, 3)
				_say(m, npc, "노바가 빵을 반으로 쪼개 하나를 품에 넣는다. \"동생 몫이에요. ...고마워요, 이름 없는 분.\""), not Inv.has("bread"))
			m.option("무명인으로 사는 법을 묻는다", func():
				_say(m, npc, "노바: \"길드는 안 받아 주고, 신전은 장례를 안 치러 주고, 집주인은 세를 안 줘요. 그래도 경기장은 받아 줘요. 거기선 이름 대신 피를 보니까.\""))

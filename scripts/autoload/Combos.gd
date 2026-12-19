extends Node
## Profession pairs open their own ways through problems — interpretations and access, not just bonuses.
## None of these is required: every case can also be solved without them.
##  hunter+scholar  : ecological study — double field notes; neutralise the river nest at dawn without a fight
##  farmer+mage     : rain ritual on the fields (and to rescue Geir's harvest) — overuse tires the soil
##  soldier+politician : patrols count as votes; the "night watch corps" bill can end the market thefts
##  thief+scholar   : the library's forbidden shelf — a brilliant paper with legal and moral risk

func has(a: String, b: String) -> bool: return Prof.rank(a) >= 0 and Prof.rank(b) >= 0

# ---------------------------------------------------------------- hunter + scholar
func ecology_ready() -> bool:
	var h := Clock.hour()
	return has("hunter", "scholar") and Incidents.active() and h >= 4.0 and h < 8.0

## At dawn the mutant slimes are torpid; someone who knows both tracking and biology can seal the nest.
func ecology_seal() -> bool:
	if not ecology_ready(): return false
	Incidents.resolve("ecology")
	Research.papers.append({"topic":"mutation","quality":4,"presented":false,"day":Clock.day(),"name":"상류 변이 둥지의 생태"})
	Prof.bump("papers"); Prof.add_xp("scholar", 8.0, "int"); Prof.add_xp("hunter", 6.0, "dex")
	Social.change("einar", {"respect":12,"trust":8}, "변이 둥지 생태 논문의 공동 저자", "river_hero")
	Social.change("sten", {"trust":15,"aff":10}, "강을 되살린 은인", "river_hero")
	Social.add_faction("guild", 3); Social.add_faction("university", 6)
	return true

# ---------------------------------------------------------------- farmer + mage
func ritual_cost() -> float: return 20.0

func can_ritual() -> bool:
	return has("farmer", "mage") and P.mana >= ritual_cost() and not WS.fact("ritual_%d" % Clock.day())

func rain_ritual() -> Dictionary:
	if not can_ritual(): return {}
	WS.set_fact("ritual_%d" % Clock.day())
	P.mana -= ritual_cost()
	var week := Clock.day() / 7
	WS.bump("rituals_w%d" % week)
	for k in Farming.plots:
		var p: Dictionary = Farming.plots[k]
		if p.ready: continue
		p.watered = Clock.day(); p.grown = float(p.grown) + 1.0
		if float(p.grown) >= float(Farming.cfg().crops[p.crop].days): p.ready = true
	Prof.add_xp("mage", 3.0, "wil"); Prof.add_xp("farmer", 3.0)
	var tired := WS.counter("rituals_w%d" % week) > 2
	if tired:
		WS.set_counter("soil_tired_until", Clock.day() + 7)
		Social.add_faction("temple", -3)
		WS.post_news("농장 위로만 비가 내린다는 소문. 신전은 '하늘을 주무르는 자'를 경계한다.")
	if G.world: G.world.refresh_farm()
	return {"tired":tired}

func soil_tired() -> bool: return Clock.day() < WS.counter("soil_tired_until")

## Geir's debt: a magically hastened harvest pays part of it — the temple doesn't like it.
func ritual_for_geir() -> bool:
	if not has("farmer", "mage") or not Cases.active("debt") or P.mana < ritual_cost() or WS.fact("geir_ritual"): return false
	P.mana -= ritual_cost(); WS.set_fact("geir_ritual")
	Cases.s.debt.paid = int(Cases.s.debt.paid) + 60
	Social.change("farmer", {"trust":6,"aff":4}, "마법으로 수확을 앞당겨 줬다", "")
	Social.change("helga", {"trust":-4}, "하늘의 일을 사람이 거스른다", "")
	if Cases.debt_left() <= 0: Cases._debt_paid("magic")
	return true

# ---------------------------------------------------------------- soldier + politician
func patrol_votes() -> int:
	return Prof.count("patrols") / 2 if has("soldier", "politician") else 0

# ---------------------------------------------------------------- thief + scholar
func can_read_forbidden() -> bool:
	return has("thief", "scholar") and Clock.is_night() and not WS.fact("forbidden_read")

func read_forbidden(pos: Vector2) -> bool:
	if not can_read_forbidden(): return false
	WS.set_fact("forbidden_read")
	Crime.commit("trespass", "astrid", pos)
	Research.add_notes(8.0)
	Research.papers.append({"topic":"mutation","quality":5,"presented":false,"day":Clock.day(),"name":"금지된 룬의 기원","forbidden":true})
	Prof.bump("papers"); Prof.add_xp("thief", 6.0, "dex"); Prof.add_xp("scholar", 10.0, "int")
	return true

## Presenting a forbidden paper: great acclaim among scholars, outrage at the temple, the council steps in.
func on_present(p: Dictionary) -> void:
	if not p.get("forbidden", false): return
	Social.add_faction("temple", -15, true); Social.add_faction("university", 6)
	Social.change("helga", {"trust":-20,"aff":-10}, "금서의 내용을 공공연히 발표했다", "betrayed")
	Social.change("astrid", {"trust":-15}, "내 금서 서고를 털었다는 소문", "")
	WS.set_fact("forbidden_published")
	WS.post_news("대학 연단에서 금지된 룬의 기원이 발표됐다. 신전이 들끓고, 의회가 도서관 경비를 늘리기로 했다.")

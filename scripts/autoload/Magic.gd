extends Node
## Rune combinations. known_runes unlock via lessons/books; spells are discovered by combining at a rune circle.
var runes: Array = []
var known: Array = []        # spell ids
var active := ""
## The concept's ladder: anyone may dabble, but only a registered mage becomes a sorcerer/sorceress
## (a title chosen once, from 초급 마법사 on), may teach at the school (상급+) and, as a grandmaster, lead it.
var title := ""            # "소서러" / "소서리스"
var teacher := false
var headmaster := false

func new_game() -> void:
	runes = []; known = []; active = ""; title = ""; teacher = false; headmaster = false
	if not Bus.day_passed.is_connected(_on_day): Bus.day_passed.connect(_on_day)

func can_take_title() -> bool: return title == "" and Prof.rank("mage") >= 1
func take_title(t: String) -> bool:
	if not can_take_title() or not (t in ["소서러", "소서리스"]): return false
	title = t; Social.add_fame(3, "mage"); P.log_history("%s의 칭호를 받았다." % t)
	return true
func can_teach() -> bool: return not teacher and Prof.rank("mage") >= 3
func become_teacher() -> bool:
	if not can_teach(): return false
	teacher = true; Social.add_faction("mages", 5); P.log_history("마법학교 교사가 되었다.")
	return true
func can_lead() -> bool: return not headmaster and Prof.rank("mage") >= Prof.def("mage").ranks.size() - 1 and teacher
func become_headmaster() -> bool:
	if not can_lead(): return false
	headmaster = true; Social.add_fame(12, "mage"); Social.add_faction("mages", 15)
	WS.post_news("마법학교에 새 교장이 섰다: 그랜드마스터 %s." % P.pname)
	P.log_history("마법학교 교장이 되었다.")
	return true
## Only sorcerers truly specialise: a titled mage casts harder.
func power_mul() -> float: return 1.15 if title != "" else 1.0

func _on_day(d: int) -> void:
	if d % 7 != 0: return
	var pay := (35 + 10 * Prof.rank("mage") if teacher else 0) + (120 if headmaster else 0)
	if pay > 0: Inv.add_gold(pay); Bus.say("마법학교 급여 %dG." % pay, "good")

func spell(id: String) -> Dictionary: return DB.d.spells.spells.get(id, {})

func learn_rune(r: String) -> void:
	if r in runes: return
	runes.append(r)
	Bus.say("새 룬 습득: %s" % DB.d.spells.runes[r].name, "good")
	Sfx.play("magic")

func learn_spell(id: String) -> void:
	if id in known or spell(id).is_empty(): return
	known.append(id)
	if active == "": active = id
	Bus.say("마법 습득: %s" % spell(id).name, "good")
	P.log_history("'%s' 마법을 익혔다." % spell(id).name)

func combo_for(element: String, form: String) -> String:
	for id in DB.d.spells.spells:
		var s: Dictionary = spell(id)
		if s.get("element") == element and s.get("form") == form: return id
	return ""

## Experiment at rune circle. Returns {ok, text}. Cost and backfire risk scale with the spell tier vs. skill.
func experiment(element: String, form: String) -> Dictionary:
	var id := combo_for(element, form)
	if id == "": return {"ok":false,"text":"룬이 공명하지 않는다."}
	if id in known: return {"ok":false,"text":"이미 아는 조합이다."}
	var s := spell(id)
	var need := float(s.get("level", 0))
	var cost := float(s.get("cost", 5)) * 1.5
	if P.mana < cost: return {"ok":false,"text":"마력이 부족하다 (%d 필요)." % cost}
	P.mana -= cost
	var lv := Prof.level("mage")
	var chance: float = clamp(0.35 + (lv - need) * 0.03 + P.stat("int") * 0.01, 0.1, 0.95)
	Prof.add_xp("mage", 2.0, "int")
	if G.rng.randf() < chance:
		learn_spell(id)
		Prof.bump("spells_found")
		Prof.add_xp("mage", 5.0)
		return {"ok":true,"text":"성공! '%s' 발견." % s.name}
	var back := 2.0 + float(s.get("level", 0)) * 0.3
	P.damage(back)
	Sfx.play("hit")
	return {"ok":false,"text":"룬이 튕겨 나왔다! (피해 %d) — 성공률 약 %d%%" % [back, chance * 100]}

func cycle() -> void:
	if known.is_empty(): return
	var i := known.find(active)
	active = known[(i + 1) % known.size()]
	Bus.say("선택 마법: %s" % spell(active).name, "info")
	Bus.stats_changed.emit()

func on_abandon() -> void:
	## Advanced runes are forgotten; basics stay (everyone can learn those).
	var keep := []
	for id in known:
		if float(spell(id).get("level", 0)) <= 5.0: keep.append(id)
	known = keep
	active = known[0] if not known.is_empty() else ""

func to_dict() -> Dictionary: return {"r":runes,"k":known,"a":active,"t":title,"te":teacher,"hm":headmaster}
func from_dict(o: Dictionary) -> void:
	runes=o.r; known=o.k; active=o.a; title=o.get("t",""); teacher=bool(o.get("te",false)); headmaster=bool(o.get("hm",false))

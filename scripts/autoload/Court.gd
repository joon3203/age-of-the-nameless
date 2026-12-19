extends Node
## The city court (players cannot be judges or lawyers — the concept's rule). What the player can do:
##  - hire the lawyer Magnus before a trial: shorter sentence, smaller fine, a real chance of acquittal;
##  - ask friends to testify for them (trust 25+), each adding to the acquittal chance;
##  - sue, given a real reason (a spouse's proven affair -> divorce with settlement), and be sued
##    (a spouse who catches the player cheating files for divorce; ignoring the summons loses it).
## Every chance is shown before the player commits to anything.
var lawyer := false            # hired for the next criminal trial
var witnesses: Array = []      # npc ids who will testify for the player
var suits: Array = []          # [{kind, by:"player"/npc_id, vs, due:int day, lawyer:bool}]
var last_verdict := {}
var forced := -1               # tests: -1 = roll, 0 = guilty, 1 = acquitted

func cfg() -> Dictionary: return DB.bal("court", {"lawyer":"magnus","fee_base":30,"fee_bounty":0.5,"witness_trust":25,"max_witnesses":3,
	"base_acquit":0.08,"lawyer_acquit":0.35,"witness_acquit":0.1,"sev_acquit":0.04,"suit_days":2,"affair_chance":0.006,"settlement":0.3})

func new_game() -> void:
	lawyer = false; witnesses = []; suits = []; last_verdict = {}
	if not Bus.day_passed.is_connected(_on_day): Bus.day_passed.connect(_on_day)

# ---------------------------------------------------------------- criminal trials
func lawyer_fee() -> int: return int(cfg().fee_base) + int(Crime.bounty * float(cfg().fee_bounty))

func hire_lawyer() -> bool:
	if lawyer or Inv.gold < lawyer_fee(): return false
	Inv.add_gold(-lawyer_fee()); lawyer = true
	Social.change(cfg().lawyer, {"trust":3}, "변호를 맡겼다", "client")
	return true

func can_testify(id: String) -> bool:
	var n := DB.npc(id)
	return Crime.is_wanted() and not (id in witnesses) and witnesses.size() < int(cfg().max_witnesses) \
		and int(Social.rel(id).trust) >= int(cfg().witness_trust) and not n.get("guard", false) and n.get("role", "") not in ["child", "captain", "guard"]

func ask_testify(id: String) -> bool:
	if not can_testify(id): return false
	witnesses.append(id)
	Social.change(id, {"trust":-3}, "법정에서 내 편으로 증언하기로 했다", "witness")
	return true

func acquit_chance() -> float:
	var c := cfg()
	var sev := 0
	for r in Crime.records: sev += int(Crime.crime_def(r.type).get("severity", 1))
	var p: float = float(c.base_acquit) + (float(c.lawyer_acquit) if lawyer else 0.0) + witnesses.size() * float(c.witness_acquit) - sev * float(c.sev_acquit)
	if P.race == "dwarf" and not WS.fact("equal_rights"): p -= 0.1
	return clamp(p, 0.0, 0.85)

## Applied inside Crime.trial(): the lawyer bargains the sentence down.
func adjust(v: Dictionary) -> Dictionary:
	if lawyer:
		v.days = max(1, int(ceil(v.days * 0.6))); v.fine = int(v.fine * 0.7)
	v.acquit = acquit_chance()
	return v

## Called by Crime.serve_sentence before the sentence is carried out. Returns true when acquitted.
func verdict() -> bool:
	var p := acquit_chance()
	var free := randf() < p if forced < 0 else forced == 1
	last_verdict = {"acquitted":free,"chance":p,"lawyer":lawyer,"witnesses":witnesses.duplicate()}
	for w in witnesses: Social.remember(w, "법정에서 당신을 위해 증언했다", "testified")
	lawyer = false; witnesses = []
	return free

# ---------------------------------------------------------------- lawsuits
func suit(kind: String) -> Dictionary:
	for s in suits: if s.kind == kind: return s
	return {}

func can_sue_divorce() -> bool:
	return Romance.spouse != "" and WS.fact("spouse_affair") and suit("divorce").is_empty()

func suit_chance(s: Dictionary) -> float:
	var p := 0.5
	if s.by == "player": p = 0.55 + (0.25 if WS.fact("spouse_affair") else 0.0)
	else: p = 0.25
	if s.get("lawyer", false): p += 0.25
	p += witnesses.size() * 0.06
	return clamp(p, 0.05, 0.95)

func sue_divorce(through_lawyer := false) -> bool:
	if not can_sue_divorce(): return false
	suits.append({"kind":"divorce","by":"player","vs":Romance.spouse,"due":Clock.day() + int(cfg().suit_days),"lawyer":through_lawyer or lawyer})
	P.log_history("%s을(를) 상대로 이혼 소송을 냈다." % DB.npc(Romance.spouse).name)
	return true

## A spouse who catches the player cheating files for divorce.
func filed_against(kind: String, by: String) -> void:
	if not suit(kind).is_empty(): return
	suits.append({"kind":kind,"by":by,"vs":"player","due":Clock.day() + int(cfg().suit_days),"lawyer":false})
	WS.post_news("%s이(가) 법원에 이혼 소송을 냈다. %d일 뒤 재판." % [DB.npc(by).name, int(cfg().suit_days)])
	Bus.say("소환장: %d일 뒤 이혼 재판. 변호인 마그누스를 찾아가면 승산이 오른다." % int(cfg().suit_days), "bad")

func defend(kind: String) -> bool:
	var s := suit(kind)
	if s.is_empty() or s.get("lawyer", false) or Inv.gold < 40: return false
	Inv.add_gold(-40); s.lawyer = true
	return true

func _resolve(s: Dictionary) -> void:
	suits.erase(s)
	var won := randf() < suit_chance(s)
	var other: String = str(s.vs) if s.by == "player" else str(s.by)
	var amount := 0
	if s.kind == "divorce":
		if s.by == "player":
			if won:
				amount = int(float(DB.npc(other).get("wealth", 50)) * float(cfg().settlement) + 20)
				Inv.add_gold(amount)
				WS.post_news("법원이 %s의 이혼 소송을 받아들였다. 위자료 %dG." % [P.pname, amount])
			else:
				WS.post_news("법원이 증거 부족으로 %s의 이혼 소송을 기각했다." % P.pname)
				Social.change(other, {"aff":-15,"trust":-15}, "나를 법정에 세웠다", "sued")
		else:
			if won:
				WS.post_news("법원이 %s의 이혼 청구를 기각했다." % DB.npc(other).name)
			else:
				amount = int(Inv.gold * float(cfg().settlement))
				Inv.add_gold(-amount)
				WS.post_news("법원이 %s의 이혼 청구를 받아들였다. %s은(는) 위자료 %dG를 문다." % [DB.npc(other).name, P.pname, amount])
		if (s.by == "player" and won) or (s.by != "player" and not won):
			if Romance.spouse == other: Romance.break_up(other, "법원의 판결로 이혼했다")
		WS.facts.erase("spouse_affair")
	last_verdict = {"suit":s.kind,"won":won,"amount":amount}
	P.log_history("%s 재판: %s%s." % ["이혼", "이겼다" if won else "졌다", (" (%dG)" % amount) if amount > 0 else ""])
	Bus.say("판결: %s" % ("승소" if won else "패소"), "good" if won else "bad")

func _on_day(d: int) -> void:
	for s in suits.duplicate():
		if d >= int(s.due): _resolve(s)
	# spouses stray now and then, more when neglected
	if Romance.spouse != "" and not WS.fact("spouse_affair"):
		var aff := int(Social.rel(Romance.spouse).aff)
		var chance: float = float(cfg().affair_chance) * (3.0 if aff < 30 else 1.0)
		if randf() < chance:
			WS.set_fact("spouse_affair")
			Bus.say("이상한 소문: %s이(가) 밤늦게 다른 집에서 나왔다고 한다. (이혼 소송의 근거가 된다)" % DB.npc(Romance.spouse).name, "news")

func tracker_text() -> String:
	var t := ""
	for s in suits:
		t += "[color=#e0c080]⚖ %s 재판 D-%d · 승산 %d%%[/color]\n" % ["이혼", int(s.due) - Clock.day(), int(suit_chance(s) * 100)]
	return t

func to_dict() -> Dictionary: return {"l":lawyer,"w":witnesses,"s":suits}
func from_dict(o: Dictionary) -> void:
	lawyer = bool(o.get("l", false)); witnesses = o.get("w", []); suits = o.get("s", [])

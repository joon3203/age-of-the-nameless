extends Node
## Per-NPC relations + memories; faction rep; global fame/infamy. Scene-independent so far-away NPCs keep state.
var rels := {}           # npc_id -> {aff, trust, respect, fear, met, mem:[{day,text,tag}]}
var factions := {}
var fame := 0
var infamy := 0
var fame_tags := {}      # scholar/hero/mage... drives WHO reacts and how
var dead_npcs := {}

func new_game() -> void:
	rels = {}; factions = {}; fame = 0; infamy = 0; fame_tags = {}; dead_npcs = {}; rumors = []
	if not Bus.day_passed.is_connected(_spread_rumors): Bus.day_passed.connect(_spread_rumors)
	for f in DB.bal("factions", {}): factions[f] = 0
	var rmod: Dictionary = DB.d.races[P.race].get("rep", {})
	for f in rmod: factions[f] = int(rmod[f])
	for id in DB.d.npcs:
		var n := DB.npc(id)
		var aff := 0
		if n.race != P.race and n.get("xenophobe", false): aff -= 10
		var attitude: Dictionary = DB.d.races[P.race].get("npc_attitude", {})
		aff += int(attitude.get(n.get("faction", ""), 0))
		rels[id] = {"aff":aff,"trust":0,"respect":0,"fear":0,"met":false,"mem":[]}

func rel(id: String) -> Dictionary:
	if not rels.has(id): rels[id] = {"aff":0,"trust":0,"respect":0,"fear":0,"met":false,"mem":[]}
	return rels[id]

func change(id: String, delta: Dictionary, memory := "", tag := "") -> void:
	var r := rel(id)
	for k in delta:
		r[k] = clamp(int(r.get(k, 0)) + int(delta[k]), -100, 100)
	if memory != "": remember(id, memory, tag)
	# word gets around — but only to this person's friends, one step, the next morning
	var weight := absi(int(delta.get("aff", 0))) + absi(int(delta.get("trust", 0)))
	if memory != "" and tag != "gossip" and weight >= 8 and not DB.npc(id).get("friends", []).is_empty():
		rumors.append({"about":id,"aff":int(delta.get("aff", 0)),"trust":int(delta.get("trust", 0)),"text":memory,"day":Clock.day()})
	Bus.relation_changed.emit(id)

var rumors: Array = []

func _spread_rumors(_d: int) -> void:
	var batch := rumors.duplicate(); rumors.clear()
	for ru in batch:
		var who: String = DB.npc(ru.about).get("name", "누군가")
		for f in DB.npc(ru.about).get("friends", []):
			if dead_npcs.has(f) or f == ru.about: continue
			change(f, {"aff":int(round(ru.aff * 0.35)),"trust":int(round(ru.trust * 0.3))}, "%s에게서 들었다: %s" % [who, ru.text], "gossip")

## Life-defining moments are kept apart from small talk so they never scroll away.
const KEY_TAGS := ["lover", "engaged", "married", "divorce", "betrayed", "traitor", "informant", "lifesaver", "promise_kept",
	"promise_broken", "heir", "family", "river_hero", "introduced", "patron", "rankup", "debate_lost", "cheat", "dock_hero", "contest", "lantern", "rival_game"]

func remember(id: String, text: String, tag := "") -> void:
	var r := rel(id)
	var e := {"day":Clock.day(),"text":text,"tag":tag}
	r.mem.append(e)
	if r.mem.size() > 12: r.mem.pop_front()
	if tag in KEY_TAGS:
		if not r.has("key"): r["key"] = []
		r.key.append(e)
		if r.key.size() > 24: r.key.pop_front()

func remembers(id: String, tag: String) -> bool:
	var r := rel(id)
	for m in r.mem:
		if m.tag == tag: return true
	for m in r.get("key", []):
		if m.tag == tag: return true
	return false

func key_memories(id: String) -> Array: return rel(id).get("key", [])

func faction(f: String) -> int: return int(factions.get(f, 0))
func faction_label(f: String) -> String: return str(DB.bal("factions", {}).get(f, f))
func add_faction(f: String, d: int, say := false) -> void:
	factions[f] = clamp(faction(f) + d, -100, 100)
	if say and d != 0:
		Bus.say("%s 평판 %+d" % [faction_label(f), d], "good" if d > 0 else "bad")

func add_fame(d: int, tag := "") -> void:
	fame = max(0, fame + d)
	if tag != "": fame_tags[tag] = int(fame_tags.get(tag, 0)) + d
	_check_celebrity()
	Bus.stats_changed.emit()

## The title "유명인사": a politician's name spreads easily; anyone else needs a legendary deed.
## Threshold: 45 fame for politicians (registered), 90 for everyone else.
func celebrity_threshold() -> int: return 45 if Prof.rank("politician") >= 1 else 90
func is_celebrity() -> bool: return WS.fact("celebrity")
func _check_celebrity() -> void:
	if is_celebrity() or fame < celebrity_threshold() or infamy >= fame: return
	WS.set_fact("celebrity")
	var why := "의원" if Prof.rank("politician") >= 1 else ""
	var best := ""; var bv := 0
	for t in fame_tags:
		if int(fame_tags[t]) > bv: bv = int(fame_tags[t]); best = str(t)
	var label: String = {"hunter":"괴물 사냥꾼","scholar":"학자","mage":"마법사","priest":"성직자","soldier":"기사","politician":"정치가","farmer":"농부","thief":"그림자"}.get(best, "인물")
	WS.post_news("룬하임 사람들 입에 한 이름이 오르내린다: %s, 이 시대의 %s." % [P.pname, label if why == "" else "정치가"])
	P.log_history("유명인사가 되었다 (%s)." % label)
	Bus.say("타이틀 획득: 유명인사", "good")
func add_infamy(d: int) -> void:
	infamy = max(0, infamy + d); Bus.stats_changed.emit()

## Dominant public image: drives how strangers treat the player.
func reputation_kind() -> String:
	if infamy >= 40 and infamy >= fame: return "notorious"
	if infamy >= 15 and infamy > fame: return "shady"
	if fame >= 40: return "famous"
	if fame >= 15: return "known"
	return "nobody"
func top_fame_tag() -> String:
	var best := ""; var v := 0
	for k in fame_tags:
		if int(fame_tags[k]) > v: v = int(fame_tags[k]); best = k
	return best

## Attitude bucket for one NPC, combining personal history and public image.
func attitude(id: String) -> String:
	var r := rel(id)
	if int(r.fear) >= 40: return "afraid"
	if int(r.aff) <= -35: return "hostile"
	if infamy >= 40 and int(r.aff) < 30: return "afraid"
	if int(r.aff) >= 40: return "friend"
	if int(r.respect) >= 30 or fame >= 40: return "admire"
	if int(r.aff) <= -10 or (DB.npc(id).get("xenophobe", false) and P.race == "dwarf" and int(r.aff) < 10 and not WS.fact("tolerance")): return "wary"
	return "neutral"

## Gifts help, but the same present again (or a pile of them) means less each time:
## relationships should grow from time together and kept promises, not from a shopping loop.
func gift_mult(id: String, item_id: String) -> float:
	var r := rel(id)
	var g: Dictionary = r.get("gifts", {})
	var m := 1.0
	if g.has(item_id) and Clock.day() - int(g[item_id]) < 4: m *= 0.3
	if int(r.get("gift_day", -1)) == Clock.day(): m *= pow(0.5, int(r.get("gift_n", 0)))
	return m

func gift(id: String, item_id: String) -> void:
	var n := DB.npc(id); var it := DB.item(item_id)
	var val := int(it.get("price", 1))
	var mult := 1.0
	if item_id in n.get("likes", []): mult = 2.5
	elif item_id in n.get("dislikes", []): mult = -1.5
	elif str(it.get("type", "")) == "gift": mult = 1.6           # things made to be given please anyone
	if mult > 0: mult *= gift_mult(id, item_id)
	var r := rel(id)
	if not r.has("gifts"): r["gifts"] = {}
	r.gifts[item_id] = Clock.day()
	if int(r.get("gift_day", -1)) != Clock.day(): r["gift_day"] = Clock.day(); r["gift_n"] = 0
	r["gift_n"] = int(r.get("gift_n", 0)) + 1
	var d := int(round(clamp(1 + val / 8.0, 1, 12) * mult * (Life.charm_mul() if mult > 0 else 1.0)))
	Inv.remove(item_id)
	change(id, {"aff": d, "trust": max(0, d / 3)}, "%s을(를) 선물로 줬다" % it.name, "gift")
	Sfx.play("coin")

func to_dict() -> Dictionary: return {"rels":rels,"fac":factions,"fame":fame,"inf":infamy,"tags":fame_tags,"dead":dead_npcs,"rum":rumors}
func from_dict(o: Dictionary) -> void:
	rels=o.rels; factions=o.fac; fame=int(o.fame); infamy=int(o.inf); fame_tags=o.tags; dead_npcs=o.get("dead",{}); rumors=o.get("rum",[])

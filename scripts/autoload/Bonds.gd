extends Node
## Doing things *with* people: promises (time + place), and a companion who actually walks with you.
## Keeping or breaking a promise becomes a lasting key memory; a missed meeting is remembered, not punished hard.
var promises: Array = []   # {npc, day, from, to, anchor, activity, state}
var companion := ""
var companion_until := 0.0
var _t := 0.0

func new_game() -> void:
	promises = []; companion = ""; companion_until = 0.0; last_invite = {}
	if not Bus.hour_passed.is_connected(_on_hour): Bus.hour_passed.connect(_on_hour)

func pending_with(id: String) -> Dictionary:
	for p in promises:
		if p.npc == id and p.state == "pending": return p
	return {}

func make_promise(id: String, day: int, from: int, to: int, anchor: String, activity: String) -> Dictionary:
	var p := {"npc":id,"day":day,"from":from,"to":to,"anchor":anchor,"activity":activity,"state":"pending"}
	promises.append(p)
	Social.remember(id, "%d일 %d시에 %s 하기로 약속했다" % [day + 1, from, {"fish":"함께 낚시"}.get(activity, activity)], "promise")
	return p

func cancel(id: String) -> void:
	var p := pending_with(id)
	if p.is_empty(): return
	p.state = "cancelled"
	Social.change(id, {"aff":-1}, "약속을 미뤘다", "promise_cancel")

func in_window(p: Dictionary) -> bool:
	return Clock.day() == int(p.day) and Clock.hour() >= float(p.from) and Clock.hour() < float(p.to)

const INVITES := {
	"meal": {"anchor":"inn_floor","from":18,"to":21,"text":"내일 저녁 여관에서 같이 밥 먹자"},
	"farm": {"anchor":"farm_field","from":7,"to":11,"text":"내일 아침 밭일 좀 거들어 줄 수 있나? 점심은 내가 살게"},
	"fish": {"anchor":"riverside","from":5,"to":9,"text":"내일 새벽 강에서 낚시 어때"},
}
var last_invite := {}

## People who trust you reach out on their own — a signal you can accept by showing up, never a forced popup.
func _invitations() -> void:
	for id in DB.d.npcs:
		var n := DB.npc(id)
		if not n.get("core", false) or Social.dead_npcs.has(id) or Duty.npc_jailed(id): continue
		var r := Social.rel(id)
		if int(r.trust) < 30 or int(r.aff) < 20 or not pending_with(id).is_empty(): continue
		if Clock.day() - int(last_invite.get(id, -99)) < 4: continue
		var kind: String = n.get("invite", "meal")
		var iv: Dictionary = INVITES.get(kind, INVITES.meal)
		last_invite[id] = Clock.day()
		make_promise(id, Clock.day() + 1, int(iv.from), int(iv.to), iv.anchor, kind)
		Bus.say("%s: \"%s\" (내일 %d~%d시)" % [n.name, iv.text, int(iv.from), int(iv.to)], "good")
		return   # one invitation a day at most

func _on_hour(_h: int) -> void:
	if _h == 9: _invitations()
	for p in promises:
		if p.state != "pending": continue
		if Clock.day() > int(p.day) or (Clock.day() == int(p.day) and Clock.hour() >= float(p.to)):
			p.state = "broken"
			Social.change(p.npc, {"aff":-4,"trust":-6}, "약속 장소에 나타나지 않았다", "promise_broken")
			Bus.say("%s과(와)의 약속을 지키지 못했다." % DB.npc(p.npc).name, "bad")
	if companion != "" and Clock.total_minutes > companion_until: dismiss("시간이 늦었다")

## NPC goes to the meeting place during the promised window.
func slot_override(id: String) -> Dictionary:
	var p := pending_with(id)
	if not p.is_empty() and in_window(p): return {"at":p.anchor}
	return {}

func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5 or G.world == null or G.player == null or G.modal_open(): return
	_t = 0.0
	for p in promises:
		if p.state != "pending" or not in_window(p): continue
		var a: Vector2 = G.world.anchors.get(p.anchor, Vector2.ZERO)
		var n: Node = G.world.npcs.get(p.npc)
		if G.player.global_position.distance_to(a) < 64 and is_instance_valid(n) and n.global_position.distance_to(a) < 96:
			keep(p); return

func keep(p: Dictionary) -> void:
	p.state = "kept"
	Social.change(p.npc, {"aff":5,"trust":8}, "약속을 지켜 함께 시간을 보냈다", "promise_kept")
	WS.bump("promises_kept")
	match p.activity:
		"fish": JointUI.fish_together(p.npc)
		"farm": JointUI.farm_together(p.npc)
		"meal":
			var n: Node = G.world.npcs.get(p.npc) if G.world else null
			if is_instance_valid(n): JointUI.meal(n, "@free")
		"home_meal":
			Social.change(p.npc, {"aff":4,"trust":3}, "집에 초대받아 저녁을 먹었다", "home_guest")
			var n2: Node = G.world.npcs.get(p.npc) if G.world else null
			var dishes := Cooking.dishes_owned()
			if is_instance_valid(n2): JointUI.meal(n2, dishes[0] if not dishes.is_empty() else "@free")

# ---------------------------------------------------------------- companion
func ask_follow(id: String, hours := 3.0) -> bool:
	if companion != "" or Clock.is_night(): return false
	companion = id; companion_until = Clock.total_minutes + hours * 60.0
	var n: Node = G.world.npcs.get(id) if G.world else null
	if is_instance_valid(n):
		if n.away: n._set_hidden(false); n.asleep = false   # step out of the house first
		n.mode = "follow"
	Bus.say("%s이(가) 함께 걷는다." % DB.npc(id).name, "info")
	return true

func dismiss(why := "") -> void:
	if companion == "": return
	var n: Node = G.world.npcs.get(companion) if G.world else null
	if is_instance_valid(n) and n.mode == "follow": n.mode = "schedule"; n.plan_to(n.schedule_target_pos())
	if why != "": Bus.say("%s이(가) 돌아간다 (%s)." % [DB.npc(companion).name, why], "info")
	companion = ""

func to_dict() -> Dictionary: return {"p":promises,"c":companion,"cu":companion_until,"li":last_invite}
func from_dict(o: Dictionary) -> void:
	promises = o.get("p", []); companion = ""; companion_until = 0.0; last_invite = o.get("li", {})

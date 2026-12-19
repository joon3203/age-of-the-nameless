extends RefCounted
class_name AureliaTalk
## The people of Verna Ford and its trouble: the imperial granary is full, its door is locked, and the bread ration
## promised to the veterans has stopped. Three ways through — dig out the old Edict of Bread and hold the prefect to
## it, pay the granary keeper's price, or break the door at night with the veterans — and each leaves the town a
## little different (bread and grain prices, who in town trusts you, how hard the road guard watches).
const ROLES := ["au_baker", "au_prefect", "au_scribe", "au_granary", "au_priest", "au_captain", "au_miller", "au_veteran", "au_coachman", "au_surveyor"]
const SHOPS := ["au_livia", "au_vera", "au_drusus"]

static func handles(role: String) -> bool: return role in ROLES

static func stage() -> String:
	if WS.fact("au_grain_done"): return "done"
	if outcome() != "": return "freed"
	if WS.fact("au_grain_known"): return "known"
	return "new"

static func outcome() -> String:
	for k in ["edict", "buy", "raid"]:
		if WS.fact("au_grain_by_" + k): return k
	return ""

static func _back(m: Modal, npc: Node) -> void:
	m.option("돌아가기", func(): Talk._group(m, npc, "work"))

static func _say(m: Modal, npc: Node, t: String) -> void:
	await m.clear_body(false)
	m.text(t)
	_back(m, npc)

## The granary opens by one of three roads.
static func open_granary(how: String) -> void:
	if outcome() != "": return
	WS.set_fact("au_grain_by_" + how)
	match how:
		"edict":
			Social.add_faction("au_empire", 6, true)
			Social.change("au_cassius", {"respect": 8}, "잊힌 칙령을 들이밀었다", "")
			Social.change("au_lucius", {"trust": 10, "aff": 6}, "칙령을 함께 찾아냈다", "")
			Social.change("au_drusus", {"aff": -10}, "창고를 열게 만들었다", "")
		"buy":
			Social.change("au_drusus", {"trust": 8, "aff": 4}, "값을 치르고 곡물을 풀었다", "")
		"raid":
			Social.add_faction("au_empire", -8, true)
			Social.change("au_gaius", {"trust": 12, "aff": 8}, "한밤에 창고 문을 함께 부쉈다", "")
			Social.change("au_drusus", {"aff": -25, "trust": -20}, "창고를 털었다", "betrayed")

## Bringing the grain to the bakery closes the case and settles what the town is like afterwards.
static func finish() -> void:
	if WS.fact("au_grain_done") or outcome() == "": return
	WS.set_fact("au_grain_done")
	var how := outcome()
	Inv.add_gold(40); Inv.add("bread", 4)
	Social.change("au_vera", {"aff": 12, "trust": 10}, "빵을 예전 크기로 굽게 해 줬다", "")
	Social.change("au_gaius", {"aff": 10, "trust": 6, "respect": 6}, "약속된 빵을 받게 해 줬다", "")
	Social.add_faction("au_citizens", 8, true)
	Social.fame += 2
	match how:
		"edict":
			Merchants.mods["au_vera"] = 0.85; Merchants.mods["au_drusus"] = 0.9
			WS.post_news("베르나 집정관이 「빵의 칙령」에 따라 제국 곡물 창고를 열었다. 빵이 다시 커졌다.")
		"buy":
			Merchants.mods["au_vera"] = 0.95
			WS.post_news("곡물 창고지기 드루수스가 '선의로' 밀 스무 자루를 풀었다. 값은 누군가 치렀다는 소문이다.")
		"raid":
			WS.set_fact("au_road_watch")
			Merchants.mods["au_vera"] = 0.9; Merchants.mods["au_drusus"] = 1.25
			WS.post_news("한밤에 곡물 창고 문이 부서졌다. 퇴역병들이 빵을 나눴고, 수비대는 다리 검문을 늘렸다.")
	Bus.say("베라가 밀자루를 끌어안는다. +40G, 빵 4개", "good")
	P.log_history("아우렐리아 베르나 나루에서 잠긴 곡물 창고를 열었다.")

static func options(m: Modal, npc: Node) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	var st := stage()
	match n.role:
		"au_baker":
			m.option("빵 좌판을 본다", func(): m.close(); ShopUI.open("au_vera"))
			if st == "new":
				m.option("★ 빵이 왜 작은지 묻는다", func():
					WS.set_fact("au_grain_known")
					_say(m, npc, "베라: \"밀가루가 없어서요. 곡물 창고가 석 달째 잠겨 있어요.\"\n\"퇴역병 아저씨들 배급도 그 창고에서 나와야 하는데... 가이우스 아저씨는 이제 저한테 외상도 안 달아요. 미안하다고.\"\n[color=#9a90a0](창고지기 드루수스, 청사의 서기 루키우스, 퇴역병 가이우스 — 길은 여러 가지다.)[/color]"))
			elif st == "freed":
				m.option("★ 풀려난 밀을 빵집으로 넘긴다", func():
					finish()
					_say(m, npc, {"edict": "베라: \"칙령이요? 종이 한 장에 창고 문이 열린 거예요? ...내일부터 빵이 커져요. 진짜로.\"",
						"buy": "베라: \"드루수스 영감이 '선의로' 풀었다고요? 누가 값을 치렀는지 다 알아요. 고마워요.\"",
						"raid": "베라: \"...어디서 났는지는 안 물을게요. 오늘 밤 화덕은 꺼지지 않아요.\""}.get(outcome(), "베라: \"고마워요.\"")))
		"au_veteran":
			if st == "new":
				m.option("★ 무엇을 기다리는지 묻는다", func():
					WS.set_fact("au_grain_known")
					_say(m, npc, "가이우스: \"빵이오. 퇴역병 몫으로 매달 열 덩이. 석 달째 안 나왔소.\"\n\"창고에는 밀이 천장까지 찼다는데, 드루수스가 값이 더 오를 때까지 문을 안 연다는 거요.\"\n\"집정관은 수도 명령이 없다 하고. 명령은 안 오고. 빵도 안 오고.\"\n[color=#9a90a0](청사 서기 루키우스, 창고지기 드루수스, 그리고 가이우스 자신 — 길은 여러 가지다.)[/color]"))
			elif st == "known":
				var night: bool = Clock.hour() >= 22 or Clock.hour() < 4
				m.option("★ 퇴역병들과 한밤에 창고 문을 부순다%s" % ("" if night else " — 밤 10시 이후"), func():
					var risk: float = clamp(0.5 - P.stat("dex") * 0.03 - P.stat("str") * 0.01, 0.15, 0.5)
					if randf() < risk:
						Crime.bounty += 45
						Crime.records.append({"type": "theft", "day": Clock.day(), "victim": "au_drusus", "certain": true, "paid": false})
						Bus.say("수비대 횃불이 다리 쪽에서 다가온다. 얼굴을 봤다! (%s 현상금 +45G)" % Regions.kingdom_name(), "crime")
					Clock.advance(90); open_granary("raid")
					_say(m, npc, "녹슨 빗장이 세 번 만에 부러진다. 늙은 손들이 말없이 자루를 날라 골목으로 사라진다.\n가이우스가 숨을 몰아쉰다. \"스무 해 만에 처음으로 명령 없이 움직였소. ...베라에게 가져가시오.\""), not night)
			elif st == "freed":
				m.text("[color=#9a90a0]가이우스: \"밀은 나왔소. 이제 빵이 되기만 하면 되지. 베라에게.\"[/color]")
			m.option("가도 시절 이야기를 청한다", func():
				_say(m, npc, "가이우스: \"북쪽 숲에서 늑대 떼, 남쪽 언덕에서 산적. 제국 가도는 밤에도 불이 켜져 있었소. 열 리마다 초소, 초소마다 병사.\"\n\"지금은 초소가 무너져서 양치기가 비를 피하지. 그것도 쓸모는 쓸모요.\""))
		"au_scribe":
			if st == "known" and not WS.fact("au_grain_edict"):
				var can_read: bool = P.stat("int") >= 6 or Prof.rank("scholar") >= 0 or Prof.rank("humanist") >= 0
				m.option("★ 곡물 창고에 관한 옛 칙령을 함께 찾는다 (%s)" % ("2시간" if can_read else "필사료 15G, 2시간"), func():
					if not can_read:
						if Inv.gold < 15: Bus.say("돈이 부족하다", "bad"); return
						Inv.add_gold(-15)
					Clock.advance(120); WS.set_fact("au_grain_edict"); P.train_stat("int", 1.0)
					_say(m, npc, "먼지 쌓인 서가 맨 아래, 끈이 삭은 두루마리.\n「빵의 칙령」 — '흉년과 기근의 철에 제국 곡물 창고는 정해진 값으로 문을 연다. 이를 막는 관리는 직을 잃는다.'\n루키우스가 눈을 깜빡인다. \"폐지된 적이 없어요. 아무도 안 읽었을 뿐이지.\"\n[color=#9a90a0](집정관 카시우스에게 들이밀 수 있다.)[/color]"), (not can_read) and Inv.gold < 15)
			m.option("청사의 일을 묻는다", func():
				_say(m, npc, "루키우스: \"수도에서 오는 명령을 베껴 적고, 안 오는 명령을 기다려요. 요즘은 주로 기다려요.\""))
		"au_prefect":
			if st == "known":
				m.option("★ 곡물 창고와 빵 배급에 대해 묻는다", func():
					_say(m, npc, "카시우스: \"수도의 명령 없이 제국 창고를 열 수는 없소. 그게 법이오.\"\n그는 창밖 광장을 보지 않으려 애쓴다."))
				if WS.fact("au_grain_edict"):
					m.option("★ 「빵의 칙령」을 내민다", func():
						open_granary("edict")
						_say(m, npc, "카시우스가 두루마리를 오래 들여다본다. 손끝이 '직을 잃는다'는 줄에서 멈춘다.\n\"...법이 그렇다면 법대로 하겠소.\" 그가 인장을 꺼낸다. \"서기, 창고지기를 부르게. 오늘 안으로 문을 연다.\""))
			m.option("베르나와 제국에 대해 묻는다", func():
				_say(m, npc, "카시우스: \"이 나루는 제국 가도 두 줄이 만나는 곳이오. 북으로 룬하임, 남으로 베스페라, 동으로 수도.\"\n\"수도에서는 세 가문이 옥좌를 두고 다투고 있소. 정리되면 명령이 올 거요. ...언젠가.\""))
		"au_granary":
			m.option("곡물 창고 물건을 본다", func(): m.close(); ShopUI.open("au_drusus"))
			if st == "known":
				m.option("★ 퇴역병 몫의 밀을 사서 푼다 (150G)", func():
					if Inv.gold < 150: Bus.say("돈이 부족하다", "bad"); return
					Inv.add_gold(-150); open_granary("buy")
					_say(m, npc, "드루수스가 금화를 두 번 센다. \"선의로, 스무 자루. 내가 '선의로' 풀었다고 해 두시오.\"\n열쇠가 돌아가고 창고 문이 삐걱 열린다. \"베라네로 실어 보내지.\""), Inv.gold < 150)
		"au_priest":
			m.option("태양 사당에 대해 묻는다", func():
				_say(m, npc, "마르셀라: \"제국이 서기 전부터 이 들판 사람들은 해에게 기도했어요. 황제들은 그 해에 제 얼굴을 그려 넣었고요.\"\n\"얼굴은 벗겨졌어요. 해는 그대로고.\""))
			m.option("상처를 치료받는다 (15G)", func():
				if Inv.gold < 15: Bus.say("돈이 부족하다", "bad"); return
				Inv.add_gold(-15); P.heal_injuries(); P.hp = P.max_hp()
				_say(m, npc, "마르셀라가 포도주로 상처를 씻고 아마포를 감는다. \"해가 지기 전에 아물 거예요. 아마도.\""), Inv.gold < 15 or (P.injuries.is_empty() and P.hp >= P.max_hp()))
			var fiance := Romance.engaged_to()
			if fiance != "":
				m.option("%s와(과)의 결혼식을 올린다 (%dG, 3시간)" % [DB.npc(fiance).name, int(Romance.cfg().wedding_fee)], func():
					m.close(); G.hud.fade_out_in(func(): Romance.wedding()), Inv.gold < int(Romance.cfg().wedding_fee) or not Regions.is_local_npc(fiance))
			m.option("헌금한다 (10G)", func():
				if Inv.gold < 10: return
				Inv.add_gold(-10); Social.add_faction("au_citizens", 2, true); Social.change(id, {"aff": 2, "trust": 2}, "헌금했다", "donation")
				_say(m, npc, "마르셀라: \"빵값으로 쓸게요. 사당 문 앞에 오는 사람들 몫으로.\""), Inv.gold < 10)
		"au_captain":
			m.option("가도의 치안을 묻는다", func():
				_say(m, npc, "티투스: \"다리와 광장은 지키오. 강 건너 밭과 가도 바깥은 각자 알아서 하시오.\"\n\"다른 나라 수배서는 여기서 종잇조각이오. 여기서 저지른 일만 여기서 갚으면 되오.\"" + ("\n[color=#d08070]창고 사건 이후로 다리 검문이 늘었다.[/color]" if WS.fact("au_road_watch") else "")))
			if Crime.bounty > 0:
				var fee := int(Crime.bounty * float(DB.bal("bounty_settle_mul", 1.25)))
				m.option("아우렐리아 현상금을 문다 (%dG)" % fee, func():
					if Crime.pay_bounty(): _say(m, npc, "티투스가 금화를 장부 옆에 쌓고 수배서를 불에 넣는다. \"끝났소.\""), Inv.gold < fee)
		"au_miller":
			m.option("풍차 일을 묻는다", func():
				_say(m, npc, "펠릭스: \"바람은 공짜고 맷돌도 멀쩡한데, 빻을 밀이 없소. 창고 열쇠 하나에 마을 하나가 굶는 거지.\"" if stage() in ["new", "known"] else "펠릭스: \"맷돌이 다시 돈다! 이 소리가 얼마나 그리웠는지.\""))
			m.option("밀을 빻아 달라고 한다 (밀 3 → 빵 2, 5G)", func():
				if not Inv.has("wheat", 3) or Inv.gold < 5: Bus.say("밀 3개와 5G가 필요하다", "bad"); return
				Inv.remove("wheat", 3); Inv.add_gold(-5); Inv.add("bread", 2); Clock.advance(30)
				_say(m, npc, "맷돌이 돌고, 펠릭스의 아내가 반죽을 화덕에 넣는다. 반 시간 뒤 따뜻한 빵 두 덩이."), not Inv.has("wheat", 3) or Inv.gold < 5)
		"au_coachman":
			for rid in ["aurelia_runheim_road", "aurelia_vespera_road"]:
				var r := Regions.route(rid)
				if r.is_empty(): continue
				var why := Regions.road_block(rid, true)
				var rr: String = rid
				m.option("%s(으)로 가는 역마차를 탄다 (%dG, 약 %d시간)%s" % [str(r.dest), int(r.coach_fee), int(r.coach_hours), (" — " + why) if why != "" else ""], func():
					m.close(); Regions.take_road(rr, true), why != "")
			m.option("길 사정을 묻는다", func():
				_say(m, npc, "퀸투스: \"북쪽 길은 이틀 남짓, 실바렌 숲 가장자리를 스치지. 남쪽 길은 하루 반, 올리브 언덕까지.\"\n\"걸어가도 되오. 공짜고, 발은 각자 것이니까.\""))
		"au_surveyor":
			m.option("측량 일을 묻는다", func():
				_say(m, npc, "율리아: \"가도가 몇 치 내려앉았는지, 다리 기둥이 몇 도 기울었는지 재요. 아무도 안 고치지만, 적어 두면 언젠가 누가 읽겠죠.\""))
			m.option("무너진 수도교에 대해 묻는다", func():
				_say(m, npc, "율리아: \"백 년 전 지진에 끊겼어요. 북동쪽 산에서 물을 끌어오던 거예요. 다시 이으면 강 건너 밭이 두 배가 돼요.\"\n그녀가 지도를 펼친다. 끊어진 자리마다 작은 숫자가 빼곡하다."))

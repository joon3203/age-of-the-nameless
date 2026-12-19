extends RefCounted
class_name SylvarenTalk
## The people of Silverleaf Hollow and its trouble: someone is snaring the white harts of the moonwell in the deep
## wood, and a fur trader from Aurelia sits in the inn buying. Three ways through — track the poachers' camp with the
## wardens and lay it before the elders, pay the trader to cancel his order, or go out alone at night and cut every
## snare — and each leaves the wood a little different (how the elders see humans, prices, the wardens' watch).
const ROLES := ["syl_elder", "syl_elder2", "syl_warden", "syl_priest", "syl_singer", "syl_trader"]
const SHOPS := ["syl_galen", "syl_oren", "syl_nimue"]

static func handles(role: String) -> bool: return role in ROLES

static func stage() -> String:
	if WS.fact("syl_hart_done"): return "done"
	if outcome() != "": return "settled"
	if WS.fact("syl_hart_known"): return "known"
	return "new"

static func outcome() -> String:
	for k in ["track", "pay", "snares"]:
		if WS.fact("syl_hart_by_" + k): return k
	return ""

static func _back(m: Modal, npc: Node) -> void:
	m.option("돌아가기", func(): Talk._group(m, npc, "work"))

static func _say(m: Modal, npc: Node, t: String) -> void:
	await m.clear_body(false)
	m.text(t)
	_back(m, npc)

## The snaring stops by one of three roads.
static func settle(how: String) -> void:
	if outcome() != "": return
	WS.set_fact("syl_hart_by_" + how)
	match how:
		"track":
			Social.add_faction("syl_elders", 6, true)
			Social.change("syl_aerin", {"trust": 10, "respect": 8}, "덫꾼의 야영지를 함께 찾아냈다", "")
			Social.change("syl_brannoc", {"aff": -20, "trust": -15}, "덫꾼과의 거래를 들춰냈다", "")
		"pay":
			Social.change("syl_brannoc", {"trust": 8}, "금화로 주문을 거둬들이게 했다", "")
			Social.change("syl_thalion", {"respect": -8}, "인간의 금화로 숲의 일을 샀다", "")
		"snares":
			Social.change("syl_lirael", {"aff": 12, "trust": 10}, "홀로 밤새 덫을 끊었다", "")

## Telling the elders closes the case and settles what the wood is like afterwards.
static func finish() -> void:
	if WS.fact("syl_hart_done") or outcome() == "": return
	WS.set_fact("syl_hart_done")
	var how := outcome()
	Inv.add_gold(35); Inv.add("moonpetal", 2); Inv.add("elf_tonic", 1)
	Social.change("syl_elowen", {"aff": 10, "trust": 10, "respect": 6}, "흰 사슴을 지켜 냈다", "")
	Social.add_faction("syl_folk", 8, true)
	Social.fame += 2
	match how:
		"track":
			WS.set_fact("syl_brannoc_banished")
			for s in SHOPS: Merchants.mods[s] = 0.9
			Social.change("syl_thalion", {"respect": 10, "trust": 6}, "인간이 인간의 덫을 들춰냈다", "")
			WS.post_news("은잎 장로회가 아우렐리아 모피 상인을 숲에서 내쫓았다. 덫꾼의 야영지는 불탔다.")
		"pay":
			Merchants.mods["syl_oren"] = 1.05
			WS.post_news("모피 상인 브란녹이 흰 사슴 가죽 주문을 거둬들였다. 숲 사람들은 그가 무엇을 받았는지 수군댄다.")
		"snares":
			WS.set_fact("syl_snare_watch")
			Merchants.mods["syl_nimue"] = 0.9
			WS.post_news("깊은 숲의 덫이 하룻밤 새 모두 끊겼다. 숲지기들이 밤 순찰을 늘렸다.")
	Bus.say("장로 엘로웬이 달잎 두 장을 건넨다. +35G, 달잎 2, 엘프 강장제", "good")
	P.log_history("실바렌 은잎골에서 흰 사슴을 노리던 덫을 멈췄다.")

static func options(m: Modal, npc: Node) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	var st := stage()
	match n.role:
		"syl_warden":
			if st == "new":
				m.option("★ 숲지기들이 왜 바쁜지 묻는다", func():
					WS.set_fact("syl_hart_known")
					_say(m, npc, "아에린: \"깊은 숲에 덫이 놓였소. 흰 사슴이 셋 걸렸고, 하나는 죽었소.\"\n\"흰 사슴은 달샘의 짐승이오. 숲 사람은 손대지 않소. 손댄 건 인간이고, 객사에는 사슴 가죽을 묻고 다니는 인간 상인이 앉아 있지.\"\n\"증거는 없소. 덫꾼의 야영지를 찾으면 장로회가 움직일 거요.\"\n[color=#9a90a0](숲지기 리라엘과 야영지를 쫓거나, 상인 브란녹과 담판을 짓거나, 밤에 홀로 덫을 끊을 수 있다.)[/color]"))
			elif st == "known":
				var good: bool = P.stat("dex") >= 6 or Prof.rank("hunter") >= 0
				m.option("★ 리라엘과 덫꾼의 야영지를 쫓는다 (%s)" % ("3시간" if good else "추적이 서툴러 6시간"), func():
					Clock.advance(180.0 if good else 360.0); P.train_stat("dex", 1.5)
					settle("track")
					_say(m, npc, "이끼 위의 장화 자국, 꺾인 고사리, 나무껍질에 묻은 기름. 리라엘이 앞서고 당신이 뒤를 받친다.\n해가 기울 무렵 덫꾼 셋의 천막을 찾는다. 가죽 꾸러미에는 아우렐리아 상인의 봉인이 찍혀 있다.\n아에린: \"됐소. 장로회에 가져가시오. 엘로웬 장로께.\""))
			elif st == "settled":
				m.text("[color=#9a90a0]아에린: \"장로회에 알리시오. 엘로웬 장로께.\"[/color]")
			m.option("숲의 치안을 묻는다", func():
				_say(m, npc, "아에린: \"숲지기는 열둘. 깊은 숲에는 늑대와 거미가 있고, 요즘은 인간도 있소.\"\n\"다른 나라 수배서는 여기서 낙엽이오. 여기서 저지른 일만 여기서 갚으면 되오.\"" + ("\n[color=#d08070]덫 사건 이후 밤 순찰이 늘었다.[/color]" if WS.fact("syl_snare_watch") else "")))
			if Crime.bounty > 0:
				var fee := int(Crime.bounty * float(DB.bal("bounty_settle_mul", 1.25)))
				m.option("실바렌 현상금을 문다 (%dG)" % fee, func():
					if Crime.pay_bounty(): _say(m, npc, "아에린이 금화를 받지 않고 바닥을 가리킨다. 당신이 금화를 내려놓자 그녀가 고개를 끄덕인다. \"끝났소.\""), Inv.gold < fee)
			if st == "known":
				var night: bool = Clock.hour() >= 21 or Clock.hour() < 4
				m.option("★ 밤에 홀로 깊은 숲에 들어가 덫을 모두 끊는다%s" % ("" if night else " — 밤 9시 이후"), func():
					Clock.advance(240)
					if randf() < clamp(0.55 - P.stat("dex") * 0.04, 0.15, 0.55):
						P.hp = max(1.0, P.hp - P.max_hp() * 0.35); Bus.say("어둠 속에서 덫 하나를 밟았다. 발목이 찢어졌다.", "bad")
					settle("snares")
					_say(m, npc, "달빛 아래 쇠가 번득인다. 덫 하나, 둘, 열하나. 마지막 덫에 걸려 있던 어린 흰 사슴이 절뚝이며 어둠 속으로 사라진다.\n새벽녘 산막으로 돌아오니 리라엘이 모닥불가에서 기다리고 있다. \"...혼자 갔어요? 바보. 장로께 가요.\""), not night)
		"syl_trader":
			if WS.fact("syl_brannoc_banished"):
				m.text("[color=#9a90a0]브란녹이 짐을 싸고 있다. 당신 쪽은 쳐다보지도 않는다.[/color]")
				return
			if st == "known":
				m.option("★ 흰 사슴 가죽 주문을 거둬들이라고 한다 (100G)", func():
					if Inv.gold < 100: Bus.say("돈이 부족하다", "bad"); return
					Inv.add_gold(-100); settle("pay")
					_say(m, npc, "브란녹이 금화를 세고 수염을 쓸어내린다. \"흰 모피는 수도에서 오십 냥이오. 백 냥이면 장사꾼으로선 남는 장사지.\"\n그가 종이에 몇 줄 쓰고 봉인을 찍는다. \"덫꾼들한테 보낼 철수 명령이오. 이제 장로들한테 자랑하러 가 보시오.\""), Inv.gold < 100)
			m.option("무엇을 사고파는지 묻는다", func():
				_say(m, npc, "브란녹: \"모피, 약초, 숲 사람들 활. 숲에서 나는 건 뭐든 바깥에서 두세 배요.\"\n\"숲 사람들은 그걸 몰라. 알아도 신경을 안 쓰지. 그러니 내가 여기 있는 거고.\""))
		"syl_elder":
			if st == "settled":
				m.option("★ 장로회에 흰 사슴 일을 알린다", func():
					finish()
					_say(m, npc, {"track": "엘로웬: \"인간이 인간의 덫을 들춰냈군요. 탈리온, 들었나요?\"\n탈리온은 대답하지 않지만, 처음으로 당신을 똑바로 본다.",
						"pay": "엘로웬: \"금화로 멈췄다... 인간의 방식이네요. 그래도 사슴은 살았어요.\"\n탈리온이 콧소리를 낸다. \"다음 상인이 오면 또 금화를 내겠군.\"",
						"snares": "엘로웬: \"혼자서, 밤새. 발목이 그 값을 치렀군요.\" 그녀가 당신의 붕대를 본다. \"숲은 그런 걸 기억해요.\""}.get(outcome(), "")))
			m.option("숲과 장로회에 대해 묻는다", func():
				_say(m, npc, "엘로웬: \"장로회는 일곱이에요. 지금은 다섯. 둘은 거목이 되었죠. 우리 방식으로는, 죽은 게 아니라 느려진 거예요.\"\n\"인간들이 세계수라 부르는 북쪽의 나무도 원래는 이 숲의 씨앗이었어요.\""))
		"syl_elder2":
			m.option("인간에 대해 어떻게 생각하는지 묻는다", func():
				_say(m, npc, ("탈리온: \"...덫을 들춰낸 인간이 너였군. 인간이 모두 같은 건 아니라는 말, 처음으로 믿어 보지.\"" if outcome() == "track" and WS.fact("syl_hart_done") else "탈리온: \"너희 성벽이 한 뼘 자랄 때마다 이 숲은 한 걸음 물러섰다. 그걸로 대답이 되겠지.\"")))
		"syl_priest":
			m.option("달샘에 대해 묻는다", func():
				_say(m, npc, "이실: \"달샘은 기억하는 물이에요. 마신 사람의 꿈을 조금씩 담아 두죠. 그래서 숲 사람들은 나쁜 꿈을 꾼 날엔 마시지 않아요.\""))
			m.option("상처를 치료받는다 (12G)", func():
				if Inv.gold < 12: Bus.say("돈이 부족하다", "bad"); return
				Inv.add_gold(-12); P.heal_injuries(); P.hp = P.max_hp()
				_say(m, npc, "이실이 달샘 물에 적신 이끼를 상처에 얹는다. 차갑다가, 따뜻해진다."), Inv.gold < 12 or (P.injuries.is_empty() and P.hp >= P.max_hp()))
			var fiance := Romance.engaged_to()
			if fiance != "":
				m.option("%s와(과)의 혼례를 올린다 (%dG, 3시간)" % [DB.npc(fiance).name, int(Romance.cfg().wedding_fee)], func():
					m.close(); G.hud.fade_out_in(func(): Romance.wedding()), Inv.gold < int(Romance.cfg().wedding_fee) or not Regions.is_local_npc(fiance))
			m.option("헌물을 바친다 (10G)", func():
				if Inv.gold < 10: return
				Inv.add_gold(-10); Social.add_faction("syl_folk", 2, true); Social.change(id, {"aff": 2, "trust": 2}, "헌물을 바쳤다", "donation")
				_say(m, npc, "이실: \"샘가의 등불 이끼에게 줄게요. 이끼도 배가 고프거든요.\""), Inv.gold < 10)
		"syl_singer":
			m.option("노래를 청한다 (30분)", func():
				Clock.advance(30); P.mana = min(P.max_mana(), P.mana + 10.0); Social.change(id, {"aff": 1}, "", "")
				_say(m, npc, "파엘란의 목소리가 거목 사이를 오르내린다. 가사는 알아들을 수 없지만 뜻은 알 것 같다. 오래된 것, 기다리는 것.\n\"이건 삼백 년짜리 노래의 넷째 소절이야. 첫 소절은 내 할머니가 지었고.\""))
			m.option("인간 노래를 하나 가르쳐 준다", func():
				Social.change(id, {"aff": 3, "trust": 2}, "인간 노래를 배웠다", "song_%d" % Clock.day())
				_say(m, npc, "당신이 소금곶 선원들의 뱃노래를 흥얼거리자 파엘란의 눈이 반짝인다.\n\"끝이 있어! 세 번 반복하고 끝나다니. 너무 좋다.\""))

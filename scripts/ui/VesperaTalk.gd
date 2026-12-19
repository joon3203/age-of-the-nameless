extends RefCounted
class_name VesperaTalk
## The people of the Crescent Harbour and its first trouble: the customs house clears only the Shipping Guild's
## cargo, and the port doctor's medicine sits impounded. Four ways through it — read the books, bargain with the
## guild, smuggle it out, or lay a formal charge — and each leaves the harbour a little different
## (prices, the guild's and the customs house's regard, how hard the quay is watched).
const ROLES := ["ves_customs", "ves_guild", "ves_doctor", "ves_smuggler", "ves_skipper", "ves_queen", "ves_chancellor", "ves_gate", "ves_priest", "ves_captain", "ves_navigator", "ves_harpist"]
const HEARD := ["orso", "guild", "fleet"]
const SHOPS := ["ves_bianca", "ves_teo", "ves_mirella"]

static func handles(role: String) -> bool: return role in ROLES

static func stage() -> String:
	if WS.fact("ves_med_done"): return "done"
	if WS.fact("ves_med_freed"): return "freed"
	if WS.fact("ves_med_known"): return "known"
	return "new"

static func outcome() -> String:
	for k in ["legal", "guild", "smuggle", "charge"]:
		if WS.fact("ves_med_by_" + k): return k
	return ""

static func _back(m: Modal, npc: Node) -> void:
	m.option("돌아가기", func(): Talk._group(m, npc, "work"))

static func _say(m: Modal, npc: Node, t: String) -> void:
	await m.clear_body(false)
	m.text(t)
	_back(m, npc)

## The medicine leaves the customs house by one of four roads.
static func _free(how: String) -> void:
	if WS.fact("ves_med_freed"): return
	WS.set_fact("ves_med_freed"); WS.set_fact("ves_med_by_" + how)
	match how:
		"legal":
			Social.add_faction("ves_customs", 6, true); Social.add_faction("ves_guild", -4, true)
			Social.change("ves_lucio", {"respect": 10, "trust": 4}, "장부의 빈틈을 조문으로 짚었다", "")
		"guild":
			Social.add_faction("ves_guild", 10, true)
			Social.change("ves_serafina", {"trust": 8, "aff": 4}, "조합의 방식을 받아들였다", "")
		"smuggle":
			Social.add_faction("ves_customs", -8, true)
			Social.change("ves_nico", {"trust": 12, "aff": 6}, "한밤의 일을 함께 했다", "")
		"charge":
			Social.add_faction("ves_customs", 4, true); Social.add_faction("ves_guild", -12, true)
			Social.change("ves_dario", {"respect": 12, "trust": 6}, "세관의 편법을 고발했다", "")
			Social.change("ves_serafina", {"aff": -15, "trust": -10}, "조합을 고발했다", "betrayed")

## Handing the medicine over closes the case and settles what the harbour is like afterwards.
static func _finish() -> void:
	WS.set_fact("ves_med_done")
	var how := outcome()
	Inv.add_gold(45); Inv.add("potion_hp", 2)
	WS.set_fact("ves_pass")
	Social.change("ves_alma", {"aff": 14, "trust": 12, "respect": 6}, "묶여 있던 약을 되찾아 줬다", "")
	Social.add_faction("ves_citizens", 8, true)
	Social.fame += 2
	match how:
		"legal":
			for s in SHOPS: Merchants.mods[s] = 0.95
			WS.post_news("베스페라 세관이 조합 도장 없는 선적도 받기 시작했다. 초승달 시장의 물건값이 조금 내렸다.")
		"guild":
			Merchants.mods["ves_teo"] = 1.08; Merchants.mods["ves_mirella"] = 1.08
			WS.post_news("해운 조합이 의약품 선적을 '특별히' 풀어 줬다. 조합 수수료가 시장 물건값에 얹혔다.")
		"smuggle":
			WS.set_fact("ves_quay_watch")
			WS.post_news("세관 창고에서 궤짝이 사라졌다. 항만 경비대가 부두 검문을 늘렸다.")
		"charge":
			for s in SHOPS: Merchants.mods[s] = 0.92
			WS.set_fact("ves_customs_reformed")
			WS.post_news("고발장이 받아들여졌다. 세관의 '조합 우선' 관행이 금지되고, 조합은 고발한 자의 이름을 기억한다.")
	Bus.say("의사 알마가 약 궤짝을 끌어안는다. +45G, 치유 물약 2개", "good")
	Bus.say("소문이 언덕 위까지 올라갔다. 진주궁 재상이 당신을 찾는다. (진주궁 통행 허가)", "info")
	P.log_history("베스페라 초승달 항구에서 세관에 묶인 약을 풀어냈다.")

static func options(m: Modal, npc: Node) -> void:
	var id: String = npc.id; var n := DB.npc(id)
	var st := stage()
	match n.role:
		"ves_doctor":
			if st == "new":
				m.option("★ 무슨 일인지 묻는다", func():
					WS.set_fact("ves_med_known")
					_say(m, npc, "알마: \"열병 약이에요. 궤짝 세 개가 세관 창고에 열흘째 묶여 있어요. 서류는 다 갖췄는데, 루치오 세관장은 '조합 도장'이 없다고만 해요.\"\n\"조합에 가입하지 않은 배로 들여왔거든요. 그게 죄인가요?\"\n[color=#9a90a0](세관의 루치오, 조합 회관의 세라피나, 부두의 니코 — 길은 여러 가지다.)[/color]"))
			elif st == "known":
				m.option("약 일은 알아보는 중이라고 한다", func():
					_say(m, npc, "알마: \"고마워요. 부두 쪽 아이들이 벌써 셋이나 누웠어요. 서두르고 싶지만... 방법은 당신이 고르세요.\""))
			elif st == "freed":
				m.option("★ 되찾은 약을 건넨다", func():
					_finish()
					_say(m, npc, {"legal": "알마: \"조문 한 줄로요? ...이 항구에서 글을 읽는 사람이 이긴 건 오랜만이에요.\"",
						"guild": "알마: \"조합이 풀어 줬다고요. 값은 치르셨겠죠. 그래도 약은 약이에요. 고마워요.\"",
						"smuggle": "알마: \"...어떻게 가져왔는지는 묻지 않을게요. 오늘 밤 열이 내릴 아이들이 있으니까.\"",
						"charge": "알마: \"고발까지 하셨다고요? 조합이 가만있지 않을 텐데. 그래도 다음 배는 묶이지 않겠네요.\""}.get(outcome(), "알마: \"고마워요.\"")))
			else:
				m.option("치료를 받는다 (12G)", func():
					if Inv.gold < 12: Bus.say("돈이 부족하다", "bad"); return
					Inv.add_gold(-12); P.hp = P.max_hp(); P.injuries.clear()
					_say(m, npc, "알마가 상처를 씻고 붕대를 감는다. \"북쪽 사람치고는 얌전히 있네요.\" (체력 회복, 부상 치료)"), Inv.gold < 12)
		"ves_customs":
			m.option("입항 절차를 묻는다", func():
				_say(m, npc, "루치오: \"선적 명세, 선주 서명, 그리고 조합 확인 도장. 셋이 맞으면 통과요. 북쪽에서 온 여객은 짐 검사만 받으면 되오.\""))
			if st == "known":
				m.option("★ 억류된 약 궤짝에 대해 묻는다", func():
					_say(m, npc, "루치오: \"조합 도장이 없소. 규정대로요.\"\n그는 장부에서 눈을 떼지 않는다. 뒤쪽 선반에 『베스페라 항만 조례』가 꽂혀 있다."))
				if not WS.fact("ves_med_paper"):
					var can_read: bool = P.stat("int") >= 6 or Prof.rank("scholar") >= 0 or Prof.rank("humanist") >= 0
					m.option("★ 항만 조례와 선적 장부를 열람한다 (%s)" % ("1시간" if can_read else "서기 수수료 20G, 1시간"), func():
						if not can_read:
							if Inv.gold < 20: Bus.say("돈이 부족하다", "bad"); return
							Inv.add_gold(-20)
						Clock.advance(60); WS.set_fact("ves_med_paper"); P.train_stat("int", 1.0)
						_say(m, npc, "조례 어디에도 '조합 도장'이라는 말은 없다. 3년 전 세관장 고시 한 장이 전부이고, 그 고시는 의약품을 예외로 두고 있다.\n장부에는 조합 선적만 '당일 통과'로 적혀 있다.\n[color=#9a90a0](이걸 루치오에게 직접 들이밀 수도, 경비대에 고발할 수도 있다.)[/color]"), (not can_read) and Inv.gold < 20)
				else:
					m.option("★ 고시의 의약품 예외 조항을 짚는다", func():
						_free("legal")
						_say(m, npc, "루치오가 한참 고시를 들여다본다. \"...예외 조항이 있었군. 내가 쓴 고시인데.\"\n그는 열쇠를 꺼내 창고 문을 연다. \"궤짝 셋. 가져가시오. 그리고 이 일은 장부대로 적겠소.\""))
		"ves_guild":
			m.option("조합이 하는 일을 묻는다", func():
				_say(m, npc, "세라피나: \"보험, 해도, 해적 단속 분담금. 조합이 없으면 이 만은 석 달 안에 텅 비어요. 도장 한 번이 비싸 보여도, 가라앉은 배보다는 싸죠.\""))
			if not WS.fact("ves_pass"):
				m.option("진주궁에 들일 조합 소개장을 산다 (120G)", func():
					if Inv.gold < 120: Bus.say("돈이 부족하다", "bad"); return
					Inv.add_gold(-120); WS.set_fact("ves_pass")
					_say(m, npc, "세라피나: \"재상 오타비오 앞으로 쓴 소개장이에요. 근위병에게 보여 주면 문을 열 거예요. 궁에서 조합 흉은 보지 말고요.\""), Inv.gold < 120)
			if patrol_stage() == "known" and not WS.fact("ves_patrol_h_guild"):
				m.option("★ 조합 호위선의 장부를 보여 달라고 한다", func():
					WS.set_fact("ves_patrol_h_guild")
					_say(m, npc, "세라피나: \"호위선 여섯 척. 조합원 배는 지난 2년간 한 척도 안 털렸어요.\"\n장부는 깨끗하다. 다만 조합에 들지 않은 배 — 알마의 약을 실어 온 배 같은 — 는 호위 명단에 아예 없다.\n[color=#9a90a0](조합의 호위는 잘 돌아가지만, 조합원만 지킨다.)[/color]"))
			if st == "known":
				var charm: bool = P.stat("cha") >= 7
				m.option("★ 의약품 선적을 풀어 달라고 협상한다 (%s)" % ("설득" if charm else "조합 수수료 60G"), func():
					if not charm:
						if Inv.gold < 60: Bus.say("돈이 부족하다", "bad"); return
						Inv.add_gold(-60)
					_free("guild")
					_say(m, npc, ("세라피나: \"열병이 부두에 돌면 선원이 눕고, 선원이 누우면 내 배가 못 떠요. 말이 되네요.\"" if charm else "세라피나가 금화를 세어 서랍에 넣는다. \"임시 조합원 도장이에요. 이번 한 번.\"") + "\n그녀가 쪽지에 도장을 찍어 내민다. \"세관에 보여 줄 필요도 없어요. 궤짝은 오늘 안에 부두로 나올 거예요.\""), (not charm) and Inv.gold < 60)
		"ves_smuggler":
			m.option("부두 일을 묻는다", func():
				_say(m, npc, "니코: \"짐 나르고, 밧줄 감고, 입 다물고. 셋째가 제일 돈이 돼요.\""))
			if st == "known":
				var night: bool = Clock.hour() >= 20 or Clock.hour() < 5
				m.option("★ 세관 창고에서 궤짝을 '옮기는' 일을 맡긴다 (25G%s)" % ("" if night else " · 밤 8시 이후"), func():
					Inv.add_gold(-25)
					var risk: float = clamp(0.45 - P.stat("dex") * 0.03, 0.1, 0.45)
					if randf() < risk:
						Crime.bounty += 40
						Crime.records.append({"type": "theft", "day": Clock.day(), "victim": "ves_lucio", "certain": true, "paid": false})
						Bus.say("경비대원이 등불을 치켜든다. 얼굴을 봤다! (%s 현상금 +40G)" % Regions.kingdom_name(), "crime")
					Clock.advance(90); _free("smuggle")
					_say(m, npc, "뒷문 자물쇠가 한 번에 열린다. 니코는 이 창고를 제집처럼 안다.\n궤짝 셋이 손수레에 실려 골목으로 사라진다. \"알마 선생한테는 당신이 가져가요. 난 모르는 일이고.\""), Inv.gold < 25 or not night)
		"ves_skipper":
			m.option("뱃길을 묻는다", func():
				var r := Regions.route("vespera_saltness")
				_say(m, npc, "오르소: \"흰갈매기호는 부두 끝에 있소. 룬하임 소금곶까지 %d시간, 뱃삯 %dG. 북쪽 바다는 차고, 여기 바다는 속이 깊지.\"" % [int(r.get("hours", 10)), int(r.get("fee", 40))]))
			if patrol_stage() == "known" and not WS.fact("ves_patrol_h_orso"):
				m.option("★ 만의 순찰을 누가 맡아야 하는지 선장의 생각을 묻는다", func():
					WS.set_fact("ves_patrol_h_orso")
					_say(m, npc, "오르소: \"함대는 느리고 조합은 제 식구만 챙기지. 해적이 노리는 건 그 사이에 낀 우리 같은 배요.\"\n\"누가 맡든 좋소. 깃발 색을 안 가리고 와 주기만 하면.\"\n[color=#9a90a0](조합에도 왕실에도 속하지 않은 배들이 가장 위험하다.)[/color]"))
			m.option("베스페라 이야기를 청한다", func():
				_say(m, npc, "오르소: \"언덕 위 길은 진주궁으로 가는데, 요즘은 허가 없이는 궁 문을 못 넘소. 해적 단속을 한다고 왕실 함대가 만을 틀어쥔 뒤로는 조합도 왕실도 서로 눈치만 보지.\""))

		"ves_gate":
			m.option("궁에 들어가는 법을 묻는다", func():
				_say(m, npc, "파올로: \"재상께서 부르셨거나, 조합 소개장이 있거나, 이름이 알려진 분이거나. 셋 중 하나요.\"\n\"낮 7시부터 저녁 8시까지만 엽니다. 정원은 누구나 걸어도 됩니다.\""))
			if not WS.fact("ves_pass"):
				m.option("이름을 댄다 (명성 15 이상)", func():
					WS.set_fact("ves_pass")
					_say(m, npc, "파올로가 명부를 넘겨 보다 고개를 든다. \"...북쪽의 그분이시군요. 들어가십시오.\""), Social.fame < 15)
			else:
				m.text("[color=#9ad0a0]파올로가 창을 세우고 길을 터 준다.[/color]")
		"ves_chancellor":
			var ps := patrol_stage()
			if ps == "new":
				m.option("★ 왕실이 이방인을 부른 까닭을 묻는다", func():
					WS.set_fact("ves_patrol_known")
					_say(m, npc, "오타비오: \"만에 해적이 다시 돕니다. 왕실 함대가 순찰을 돌려면 돈이 들고, 폐하께서는 모든 배에 입항세를 걷고자 하십니다.\"\n\"조합은 제 호위선이면 충분하다며 한 푼도 못 낸다 하고요. 궁 안 사람의 말은 어느 쪽으로든 기울어 있습니다.\"\n\"어느 쪽에도 빚이 없는 눈으로 보고, 폐하께 한 가지를 권해 주십시오.\"\n[color=#9a90a0](오르소 선장, 조합의 세라피나, 함대 항해사 레안드로의 말을 들어 볼 수 있다.)[/color]"))
			elif ps == "known":
				var n_heard := heard()
				m.text("[color=#9a90a0]들어 본 사정: %d/3[/color]" % n_heard)
				m.option("★ 왕실 함대가 맡고 입항세를 걷어야 한다고 권한다", func(): _settle(m, npc, "crown"))
				m.option("★ 조합 호위선에 만 전체를 맡겨야 한다고 권한다", func(): _settle(m, npc, "guild"))
				m.option("★ 왕실과 조합이 함께 내는 순찰 기금을 권한다%s" % ("" if n_heard >= 3 else " — 세 사람의 말을 다 들어야 한다"), func(): _settle(m, npc, "shared"), n_heard < 3)
			elif ps == "settled":
				m.text("[color=#9a90a0]오타비오: \"폐하께서 기다리십니다. 옥좌 앞으로.\"[/color]")
			m.option("진주궁 이야기를 청한다", func():
				_say(m, npc, "오타비오: \"선왕께서 바다에서 돌아오지 못하신 지 세 해입니다. 폐하는 스물둘에 왕관을 쓰셨고, 조합은 그 세 해 동안 장부를 두 배로 불렸지요.\"\n\"이 궁의 돔이 파란 것은, 왕이 바다를 잊지 말라는 뜻입니다.\""))
		"ves_queen":
			if patrol_stage() == "settled":
				m.option("★ 여왕에게 권고를 아뢴다", func():
					_patrol_finish()
					_say(m, npc, {"crown": "이사도라: \"왕관이 바다를 지킨다. 선왕께서도 그리 말씀하셨지.\"\n그녀가 옥새를 누른다. \"입항세는 가볍게 시작하겠다. 그대의 이름은 이 궁이 기억한다.\"",
						"guild": "이사도라의 손가락이 옥좌 팔걸이를 한 번 두드린다. \"...조합에 바다를 맡기라. 듣기 좋은 말은 아니나, 값싼 말이기는 하군.\"\n\"좋다. 한 해를 두고 보겠다.\"",
						"shared": "이사도라가 처음으로 웃는다. \"깃발을 가리지 않는 순찰이라. 조합이 돈을 내고도 생색을 낼 수 있겠군.\"\n\"재상, 이대로 쓰라. 북쪽에서 온 손이 우리 매듭을 풀었다.\""}.get(patrol_outcome(), "")))
			m.option("예를 갖춰 인사한다", func():
				_say(m, npc, "이사도라: \"북쪽 사람은 허리를 덜 굽힌다더니. 괜찮다, 나는 그 편이 낫다.\"" if not WS.fact("ves_patrol_done") else "이사도라: \"또 왔는가. 궁의 정원은 그대에게 늘 열려 있다.\""))
		"ves_priest":
			m.option("파도의 성소에 대해 묻는다", func():
				_say(m, npc, "클라라: \"바다로 나간 사람의 이름을 벽에 적어요. 돌아오면 지우고, 못 돌아오면 금칠을 하죠.\"\n\"북쪽에서는 나무에 기도한다면서요? 여기서는 물에 해요. 듣는 분은 같을 거예요.\""))
			m.option("상처를 치료받는다 (15G)", func():
				if Inv.gold < 15: Bus.say("돈이 부족하다", "bad"); return
				Inv.add_gold(-15); P.heal_injuries(); P.hp = P.max_hp()
				_say(m, npc, "클라라가 소금물로 상처를 씻고 흰 천을 감는다. \"따갑죠? 낫는 중이라 그래요.\""), Inv.gold < 15 or (P.injuries.is_empty() and P.hp >= P.max_hp()))
			var fiance := Romance.engaged_to()
			if fiance != "":
				m.option("%s와(과)의 결혼식을 올린다 (%dG, 3시간)" % [DB.npc(fiance).name, int(Romance.cfg().wedding_fee)], func():
					m.close(); G.hud.fade_out_in(func(): Romance.wedding()), Inv.gold < int(Romance.cfg().wedding_fee) or not Regions.is_local_npc(fiance))
			m.option("헌금한다 (10G)", func():
				if Inv.gold < 10: return
				Inv.add_gold(-10); Social.add_faction("ves_citizens", 2, true); Social.change(id, {"aff": 2, "trust": 2}, "헌금했다", "donation")
				_say(m, npc, "클라라: \"등잔 기름값으로 쓸게요. 밤바다에서 이 불이 보이거든요.\""), Inv.gold < 10)
		"ves_captain":
			m.option("항구의 치안을 묻는다", func():
				_say(m, npc, "브루노: \"부두 싸움, 좌판 도둑, 밀수. 큰 건은 세관이, 작은 건은 우리가.\"\n\"북쪽에서 무슨 짓을 했든 여기 장부에는 없소. 여기서 한 짓도 북쪽 장부에는 안 가고. 그러니 여기서는 깨끗이 지내시오.\"" + ("\n[color=#d08070]부두 검문이 강화돼 있다.[/color]" if WS.fact("ves_quay_watch") else "")))
			if Crime.bounty > 0:
				var fee := int(Crime.bounty * float(DB.bal("bounty_settle_mul", 1.25)))
				m.option("베스페라 현상금을 문다 (%dG)" % fee, func():
					if Crime.pay_bounty(): _say(m, npc, "브루노가 금화를 세고 수배서를 반으로 찢는다. \"됐소. 다음엔 안 봤으면 하오.\""), Inv.gold < fee)
		"ves_navigator":
			m.option("바다 이야기를 청한다", func():
				_say(m, npc, "레안드로: \"내해 남쪽 끝은 해도에 아직 흰 종이야. 모래 바다 카디라 너머에 뭐가 있는지 아무도 안 그렸거든.\"\n그가 등대 쪽을 올려다본다. \"언젠가 내 손으로 그릴 거야. 섬 하나쯤은.\""))
			if patrol_stage() == "known" and not WS.fact("ves_patrol_h_fleet"):
				m.option("★ 왕실 함대의 사정을 묻는다", func():
					WS.set_fact("ves_patrol_h_fleet")
					_say(m, npc, "레안드로: \"갤리 네 척에 선원 급료가 석 달 밀렸어. 배는 좋아. 깃발 안 가리고 누구든 구하러 가고.\"\n\"다만 돈이 없으면 항구에 묶여 있지. 조합 호위선은 돈은 있는데 조합 배만 봐. 반반 섞으면 좋을 텐데, 윗분들은 그게 어려운가 봐.\"\n[color=#9a90a0](함대는 누구든 지키지만 돈이 없다.)[/color]"))
		"ves_harpist":
			m.option("한 곡 청한다 (30분)", func():
				Clock.advance(30); P.stamina = min(P.max_stamina(), P.stamina + 20.0)
				Social.change(id, {"aff": 1}, "", "")
				_say(m, npc, "첼레스테의 손이 현 위를 미끄러진다. 정원의 분수 소리가 박자를 맞추는 것 같다.\n\"아직 가사가 없어요. 궁 밖 사람들이 부를 말을 찾는 중이라.\""))
			m.option("궁정 생활을 묻는다", func():
				_say(m, npc, "첼레스테: \"폐하는 음악을 좋아하시지만 들으실 틈이 없어요. 그래서 저는 주로 정원에서 연습해요. 지나가는 사람이 멈춰 서면, 그게 제 관객이죠.\""))

# ---------------------------------------------------------------- the patrol of the bay (palace case)
static func patrol_stage() -> String:
	if WS.fact("ves_patrol_done"): return "done"
	if patrol_outcome() != "": return "settled"
	if WS.fact("ves_patrol_known"): return "known"
	return "new"

static func patrol_outcome() -> String:
	for k in ["crown", "guild", "shared"]:
		if WS.fact("ves_patrol_by_" + k): return k
	return ""

static func heard() -> int:
	var n := 0
	for k in HEARD: n += 1 if WS.fact("ves_patrol_h_" + k) else 0
	return n

static func _settle(m: Modal, npc: Node, how: String) -> void:
	if patrol_outcome() != "": return
	if how == "shared" and heard() < 3: return
	WS.set_fact("ves_patrol_by_" + how)
	_say(m, npc, {"crown": "오타비오가 고개를 끄덕인다. \"왕실의 일은 왕실이. 폐하께서 반기실 말입니다.\"",
		"guild": "오타비오의 펜이 멈춘다. \"...조합에. 알겠습니다. 폐하께 직접 아뢰시지요.\"",
		"shared": "오타비오가 세 사람의 말을 받아 적다가 펜을 내려놓는다. \"조합이 돈을 대고, 함대가 깃발을 가리지 않고 돈다. 왜 궁 안에서는 이 말이 안 나왔을까요.\""}[how] + "\n[color=#9a90a0](옥좌의 여왕에게 아뢰면 일이 매듭지어진다.)[/color]")

## The queen seals it; the bay is patrolled one way or another from now on.
static func _patrol_finish() -> void:
	if WS.fact("ves_patrol_done"): return
	WS.set_fact("ves_patrol_done")
	var how := patrol_outcome()
	Inv.add_gold(80); Social.add_fame(3)
	Social.change("ves_isadora", {"respect": 10, "trust": 6}, "만의 순찰에 대해 권고했다", "")
	match how:
		"crown":
			WS.set_fact("ves_levy")
			Social.add_faction("ves_crown", 12, true); Social.add_faction("ves_guild", -10, true)
			Social.change("ves_serafina", {"aff": -8, "trust": -6}, "입항세를 권했다", "")
			WS.post_news("베스페라 왕실이 모든 배에 입항세를 걷기 시작했다. 왕실 함대가 만을 돈다. 뱃삯이 조금 올랐다.")
		"guild":
			Social.add_faction("ves_guild", 12, true); Social.add_faction("ves_crown", -6, true)
			Social.change("ves_serafina", {"aff": 8, "trust": 8}, "조합에 만을 맡기라 권했다", "")
			Merchants.mods["ves_teo"] = float(Merchants.mods.get("ves_teo", 1.0)) * 1.05; Merchants.mods["ves_mirella"] = float(Merchants.mods.get("ves_mirella", 1.0)) * 1.05
			WS.post_news("해운 조합 호위선이 만 전체의 순찰을 맡았다. 조합 수수료가 올랐고, 조합에 들지 않은 배는 여전히 혼자다.")
		"shared":
			WS.set_fact("ves_fund")
			Social.add_faction("ves_crown", 7, true); Social.add_faction("ves_guild", 5, true); Social.add_faction("ves_citizens", 6, true)
			Social.change("ves_orso", {"aff": 10, "trust": 8}, "깃발을 가리지 않는 순찰을 만들었다", "")
			Social.change("ves_leandro", {"aff": 6, "trust": 6}, "함대의 밀린 급료가 풀렸다", "")
			WS.post_news("왕실과 조합이 함께 내는 순찰 기금이 섰다. 깃발을 가리지 않는 순찰선이 만을 돌고, 뱃삯이 내렸다.")
	Bus.say("여왕이 옥새를 눌렀다. +80G, 명성 +3", "good")
	P.log_history("베스페라 진주궁에서 만의 순찰을 두고 여왕에게 권고했다.")

## The palace door: open by day to those the court has reason to admit.
static func palace_open() -> bool:
	if not WS.fact("ves_pass"):
		Bus.say("근위병이 창을 가로막는다. \"허가 없이는 못 들어갑니다.\" (재상의 부름, 조합 소개장, 또는 명성)", "info"); return false
	if Clock.hour() >= 20 or Clock.hour() < 7:
		Bus.say("진주궁 — 밤에는 문을 닫는다. (7시~20시)", "info"); return false
	return true

static func pray() -> void:
	var alt: Array = {"aurelium": ["태양의 대제단", "금빛 원반 아래 향이 피어오른다. 사제들이 낮은 목소리로 해의 이름을 부른다.", "au_citizens"], "aurelia": ["태양의 제단", "금박이 벗겨진 태양 원반 아래, 밀 이삭 다발과 촛불이 놓여 있다.", "au_citizens"],
		"sylvaren": ["달샘", "돌 테두리 안의 물이 스스로 빛난다. 수면에 낮에도 달이 비친다.", "syl_folk"]}.get(Regions.current, ["파도의 제단", "푸른 타일 제단 위에 소금 그릇과 등잔이 놓여 있다. 벽에는 배의 이름이 빼곡하다.", "ves_citizens"])
	var m := Modal.new(str(alt[0]), Vector2(250, 0)); G.hud.open_modal(m)
	m.text(str(alt[1]))
	m.option("기도한다 (1시간, 정신 수련)", func():
		m.close(); Clock.advance(60); P.train_stat("wil", 3.0); P.mana = P.max_mana(); Social.add_faction(str(alt[2]), 1)
		Bus.say("마음이 가라앉았다. 마력이 차올랐다.", "good"))
	m.option("떠난다", m.close)

## The harbour guard hears a formal charge once the books have been read.
static func guard_options(m: Modal, npc: Node) -> void:
	if npc.id != "ves_dario": return
	if stage() == "known" and WS.fact("ves_med_paper"):
		m.option("★ 세관의 '조합 우선' 관행을 정식으로 고발한다", func():
			Clock.advance(120); _free("charge")
			await m.clear_body(false)
			m.text("다리오가 조례 사본과 장부 발췌를 받아 든다. \"...이건 경비대가 덮을 수 있는 일이 아니오. 항만 재판소로 올리겠소.\"\n두 시간 뒤, 봉인된 창고가 열리고 궤짝이 풀려난다.")
			m.option("돌아가기", func(): Talk._group(m, npc, "work")))
	if WS.fact("ves_quay_watch"):
		m.text("[color=#d08070]부두 검문이 강화됐다. 다리오가 지나는 짐마다 덮개를 들춰 본다.[/color]")

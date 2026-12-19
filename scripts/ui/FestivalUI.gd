extends RefCounted
class_name FestivalUI
## Booth interactions at festivals. Every booth states its cost and what decides the outcome.

static func open(act: String) -> void:
	var m := Modal.new(Festivals.f(Festivals.running).get("name", "축제"), Vector2(300, 0)); G.hud.open_modal(m)
	var st: Dictionary = Festivals.state
	match act:
		"lantern":
			m.text("작은 종이 등불에 소원을 적어 강에 띄운다. (%dG)" % int(Festivals.f("river_festival").lantern_price))
			var with := _near_friend()
			m.option("혼자 띄운다", func(): Festivals.float_lantern(); m.close(); Bus.say("등불이 강물을 따라 멀어진다.", "info"), st.lantern or Inv.gold < 2)
			if with != "":
				m.option("%s와(과) 함께 띄운다" % DB.npc(with).name, func(): Festivals.float_lantern(with); m.close(); Bus.say("두 개의 등불이 나란히 흘러간다.", "good"), st.lantern or Inv.gold < 2)
		"contest":
			if Festivals.somber():
				m.text("\"올해는… 고기가 없어서 대회는 못 해.\" 접수대가 비어 있다.")
			elif st.entered:
				m.text("참가 중. 지금까지 가장 큰 물고기: %dcm\n대회는 %d시에 끝난다. 작년 우승자 스텐의 기록을 넘어야 한다." % [int(st.best_cm), int(Festivals.f("river_festival").to)])
			else:
				m.text("축제 시간 동안 낚은 가장 큰 물고기로 겨룬다. 상금 %dG. (참가비 없음)" % int(Festivals.f("river_festival").prize))
				m.option("참가한다", func(): Festivals.enter_contest(); m.close(); Bus.say("낚시 대회에 참가했다. 강에서 R!", "info"))
		"table":
			m.text("누구나 음식을 내놓고 함께 먹는 식탁.")
			for d in Cooking.dishes_owned():
				var dd: String = d
				m.option("%s을(를) 내놓는다" % DB.item_name(dd), func(): Festivals.share_at_table(dd); m.close(); Bus.say("사람들이 당신의 음식을 나눠 먹는다. 시민 평판 +3", "good"), st.table)
			if Cooking.dishes_owned().is_empty(): m.text("[color=#8a8078](내놓을 요리가 없다)[/color]")
		"stage":
			m.text("음유시인 에이빈이 강의 노래를 부른다.")
			m.option("자리에 앉아 듣는다 (1시간)", func():
				m.close(); G.hud.fade_out_in(func(): Clock.advance(60); P.stamina = P.max_stamina(); P.since_sleep = max(0.0, P.since_sleep - 60.0); Bus.say("노래를 들으니 마음이 가벼워졌다.", "good")))
		"stall":
			if not st.stall:
				m.text("가판을 빌려 물고기·작물·요리를 장날 값(×%.1f)으로 판다. 하루 최대 %d개." % [float(Festivals.f("harvest_fair").stall_mul), int(Festivals.f("harvest_fair").stall_max)])
				m.option("가판을 빌린다 (%dG)" % int(Festivals.f("harvest_fair").stall_fee), func(): Festivals.rent_stall(); open("stall"); m.close(), Inv.gold < 3)
			else:
				m.text("판 개수: %d/%d" % [int(st.stall_sold), int(Festivals.f("harvest_fair").stall_max)])
				m.option("가진 것을 판다", func():
					var g := Festivals.stall_sell(); Bus.say("+%dG 벌었다." % g if g > 0 else "팔 만한 게 없다.", "good" if g > 0 else "info"); m.close())
		"pie":
			m.text("직접 만든 요리를 심사받는다. 요리의 격과 솜씨가 점수다. 하루 한 번.")
			for d in Cooking.dishes_owned():
				var dd: String = d
				m.option("%s을(를) 낸다" % DB.item_name(dd), func():
					var r := Festivals.enter_pie(dd)
					m.close(); Bus.say("심사 점수 %d — %s" % [int(r.score), "우승! 상금 25G" if r.won else "아쉽게 입상 실패"], "good" if r.won else "info"), st.pie)
			if Cooking.dishes_owned().is_empty(): m.text("[color=#8a8078](낼 요리가 없다)[/color]")
		"suspect":
			if not st.suspect: m.text("그 사람은 이제 없다.")
			else:
				m.text("두건을 쓴 사람이 군중 사이를 미끄러지듯 다닌다. 손이 레기나 부인의 허리춤으로…")
				m.option("손목을 낚아챈다 (민첩 6 또는 경비대)", func():
					var ok := Festivals.catch_suspect(); m.close()
					Bus.say("소매치기를 붙잡았다!" if ok else "놓쳤다! 소매치기가 군중 속으로 사라진다.", "good" if ok else "bad"))
		"geir":
			m.text("\"올해 순무는 달아. 싸게 줄게.\"")
			m.option("순무 3개를 산다 (3G)", func(): Inv.add_gold(-3); Inv.add("turnip", 3); Social.change("farmer", {"aff":1}, "", ""); m.close(), Inv.gold < 3)
		"solveig_stall":
			m.text("게이르의 밭에서 난 순무를 솔베이그가 판다. 값이 비싸다.")
			m.option("순무 3개를 산다 (6G)", func(): Inv.add_gold(-6); Inv.add("turnip", 3); m.close(), Inv.gold < 6)
	m.option("떠난다", m.close)

static func _near_friend() -> String:
	if Bonds.companion != "": return Bonds.companion
	if Romance.spouse != "": return Romance.spouse
	for n in G.world.npcs.values():
		if is_instance_valid(n) and not n.away and n.global_position.distance_to(G.player.global_position) < 64 and int(Social.rel(n.id).aff) >= 30:
			return n.id
	return ""

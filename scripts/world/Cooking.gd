extends RefCounted
class_name Cooking
## Recipes from data/cooking.json. '#fish' = any item tagged fish. A failed dish is still edible.

static func cfg() -> Dictionary: return DB.d.get("cooking", {})

## Concrete item ids that would be used for a recipe, or {} if not enough ingredients.
static func pick(rid: String) -> Dictionary:
	var need: Dictionary = cfg().recipes[rid].need
	var use := {}
	for k in need:
		var n := int(need[k])
		if k.begins_with("#"):
			var tag: String = k.substr(1)
			# cheapest matching item first, never the blackscale unless nothing else
			var opts: Array = Inv.items.keys().filter(func(i): return tag in DB.item(i).get("tags", []) and Inv.count(i) - int(use.get(i, 0)) > 0)
			opts.sort_custom(_cheap_first)
			var got := 0
			for i in opts:
				while got < n and Inv.count(i) - int(use.get(i, 0)) > 0:
					use[i] = int(use.get(i, 0)) + 1; got += 1
			if got < n: return {}
		else:
			if Inv.count(k) - int(use.get(k, 0)) < n: return {}
			use[k] = int(use.get(k, 0)) + n
	return use

static func _cheap_first(a: String, b: String) -> bool:
	if a == "fish_blackscale": return false
	if b == "fish_blackscale": return true
	return int(DB.item(a).price) < int(DB.item(b).price)

static func burnt_chance() -> float:
	return clamp(float(cfg().burnt_base) - Fishing.level("cooking") * float(cfg().burnt_per_level), 0.04, 0.6)

## Consumes ingredients and returns the produced item id ("" if impossible).
static func cook(rid: String) -> String:
	var use := pick(rid)
	if use.is_empty(): return ""
	for i in use: Inv.remove(i, int(use[i]))
	var spoiled := "fish_blackscale" in use
	var out: String = cfg().recipes[rid].out
	var bc := burnt_chance()
	if Inv.has("spice"): Inv.remove("spice"); bc *= 0.5
	if spoiled or randf() < bc: out = "dish_burnt"
	Inv.add(out)
	Clock.advance(25)
	Fishing.add_hobby("cooking", 3.0)
	WS.bump("dishes_cooked")
	Bus.dish_cooked.emit(out)
	Sfx.play("fire")
	return out

static func open(where: String) -> void:
	var m := Modal.new("요리 — " + where, Vector2(300, 0)); G.hud.open_modal(m)
	_list(m)

static func _list(m: Modal) -> void:
	await m.clear_body()
	m.text("[color=#8a8078]요리 솜씨 Lv %d · 실패 확률 %d%% (실패해도 먹을 수는 있다)[/color]" % [Fishing.level("cooking"), int(burnt_chance() * 100)])
	var rs: Dictionary = cfg().recipes
	for rid in rs:
		var r: Dictionary = rs[rid]
		var parts := []
		for k in r.need:
			parts.append(("물고기" if k == "#fish" else DB.item_name(k)) + ("×%d" % int(r.need[k]) if int(r.need[k]) > 1 else ""))
		var ok := not pick(rid).is_empty()
		var id: String = rid
		m.option("%s  (%s)" % [r.name, " + ".join(parts)], func():
			var out := cook(id)
			if out == "dish_burnt": Bus.say("앗, 태웠다. 그래도 먹을 수는 있다.", "info")
			elif out != "": Bus.say("%s 완성!" % DB.item_name(out), "good")
			_list(m), not ok)
	if Inv.has("meat"):
		m.option("날고기를 전부 굽는다 (×%d)" % Inv.count("meat"), func():
			var n := Inv.count("meat"); Inv.remove("meat", n); Inv.add("meat_cooked", n); Clock.advance(10 * n); Sfx.play("fire")
			Bus.say("고기 %d개를 구웠다." % n, "good"); _list(m))
	m.option("그만둔다", m.close)

# ---------------------------------------------------------------- shared meals
static func dishes_owned() -> Array:
	return Inv.items.keys().filter(func(i): return "dish" in DB.item(i).get("tags", []) or i == "meat_cooked" or i == "stew")

## Eat together: needs one prepared dish (or 12G at the inn). Once per person per day; the person's
## taste and what you've been through together shape the short talk that follows.
static func can_share(id: String) -> bool:
	return int(Social.rel(id).aff) >= 10 and not WS.fact("meal_%s_%d" % [id, Clock.day()])

static func share(id: String, dish: String) -> Dictionary:
	WS.set_fact("meal_%s_%d" % [id, Clock.day()])
	if dish == "@inn": Inv.add_gold(-12)
	elif dish != "@free": Inv.remove(dish)
	P.eat(10.0)
	Clock.advance(60)
	var n := DB.npc(id)
	var liked: bool = dish in n.get("likes", []) or (dish.begins_with("dish_") and n.get("activity", "") == "요리")
	var homemade := dish.begins_with("dish_") and dish != "dish_burnt"
	var aff := 4 + (4 if homemade else 0) + (5 if liked else 0) - (3 if dish == "dish_burnt" else 0)
	Social.change(id, {"aff":aff,"trust":3}, "함께 밥을 먹었다" + (" (직접 만든 %s)" % DB.item_name(dish) if homemade else ""), "meal")
	WS.bump("meals_shared")
	return {"liked":liked,"homemade":homemade,"aff":aff}

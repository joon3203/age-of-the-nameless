extends RefCounted
class_name StashUI
## Home storage chest: move items between pack and stash (stash survives arrests and deaths).

static func open() -> void:
	var m := Modal.new("보관함", Vector2(380, 0))
	G.hud.open_modal(m)
	_render(m)

static func _render(m: Modal) -> void:
	await m.clear_body()
	m.text("[color=#8a8078]집에 둔 물건은 사망·투옥 시에도 안전하다. 무게도 차지하지 않는다.[/color]")
	var cols := UIKit.hbox(6); m.add(cols)
	for side in ["pack", "stash"]:
		var col := UIKit.vbox(2); cols.add_child(col)
		col.add_child(UIKit.label("소지품" if side == "pack" else "보관함", 12, UIKit.C_GOLD))
		var sc := UIKit.scroll(Vector2(180, 150)); var v := UIKit.vbox(2); sc.add_child(v); col.add_child(sc)
		var src: Dictionary = Inv.items if side == "pack" else Housing.stash
		for id in src.keys():
			var equipped: bool = Inv.equip.weapon == id or Inv.equip.armor == id
			var n := int(src[id]) - (1 if side == "pack" and equipped else 0)
			if n <= 0: continue
			var sid: String = id; var sd: String = side
			v.add_child(UIKit.button("%s ×%d" % [DB.item_name(id), n], func():
				if sd == "pack":
					Inv.remove(sid); Housing.stash[sid] = int(Housing.stash.get(sid, 0)) + 1
				else:
					Housing.stash[sid] = int(Housing.stash[sid]) - 1
					if Housing.stash[sid] <= 0: Housing.stash.erase(sid)
					Inv.add(sid)
				_render(m)))
	m.option("닫기", m.close)

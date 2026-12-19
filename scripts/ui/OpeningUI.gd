extends RefCounted
class_name OpeningUI
## First thing a new life sees: what you could try today — not a class pick. Nothing here locks a profession.

static func open() -> void:
	var m := Modal.new("오늘은 무엇을 해볼까?", Vector2(320, 0)); G.hud.open_modal(m)
	m.text("룬하임은 강가의 성곽 도시다. 당신에겐 이름도, 연줄도 없다.\n\n[color=#f0c860]주 이야기 「이름을 얻는 길」[/color]이 단계마다 갈 곳을 화살표로 안내한다. 그와 별개로, 끌리는 쪽을 하나 고르면 곁 목표가 생긴다(언제든 바꿀 수 있다).")
	var paths: Dictionary = Goals.cfg().paths
	for p in paths:
		var pid: String = p
		m.option("%s — %s" % [paths[pid].name, paths[pid].desc], func():
			Goals.choose_path(pid)
			m.close()
			Bus.say("곁 목표는 오른쪽 위 목록 아래쪽에 표시된다. (Tab > 일지에서 바꿀 수 있다)", "info"))
	m.option("곁 목표 없이 주 이야기만", m.close)

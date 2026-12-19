extends Control
class_name Portrait
## A drawn bust of a person for dialogue: layered like the walking sprites (hair, face, clothes, hat) so every look
## in the game has a face. The eyes blink, and the mouth, cheeks and backdrop follow how they feel about you.
## Art comes from tools/art/gen_portraits.py (assets/gen/ptx).
const W := 72
const H := 84
const BODIES := ["human", "human2", "elf", "dwarf", "goblin"]
const ORDER := ["bg", "hairB", "face", "outfit", "blush", "eyes", "brow", "mouth", "hairF", "ears", "outfitF", "hat"]
const MASC_HAIR := ["beard", "bald_beard", "long_beard", "viking", "mohawk", "topknot"]
const FEM_HAIR := ["bun", "braid", "long", "ponytail", "bob"]
const EYE_COLORS := ["blue", "green", "brown", "amber", "violet", "gray", "rose"]
var layers := {}
var _open: Texture2D
var _shut: Texture2D
var _t := 2.5
var _closed := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(W, H); size = Vector2(W, H)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in ORDER:
		var r := TextureRect.new(); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.size = Vector2(W, H)
		add_child(r); layers[k] = r

static func supported(look: Dictionary) -> bool:
	return str(look.get("body", "human")) in BODIES

static func _tex(n: String) -> Texture2D:
	var p := "res://assets/gen/ptx/%s.png" % n
	return load(p) if ResourceLoader.exists(p) else null

## Who this face is: sex, eye shape and eye colour. Named people have theirs in data/portraits.json; everyone else
## (passers-by, children, old saves) gets a stable guess from their look.
static func traits(look: Dictionary, id := "") -> Dictionary:
	var extra: Dictionary = DB.d.get("portraits", {}).get(id, {}) if id != "" else {}
	var hair := str(look.get("hair", "")); var outfit := str(look.get("outfit", ""))
	var h: int = abs(hash(id if id != "" else hair + str(look.get("hair_color", "")) + outfit))
	var sex := str(look.get("sex", extra.get("sex", "")))
	if sex != "f" and sex != "m":
		if hair in MASC_HAIR: sex = "m"
		elif hair in FEM_HAIR or "dress" in outfit or "gown" in outfit: sex = "f"
		else: sex = "m" if h % 2 == 0 else "f"
	var eyes := str(look.get("eyes", extra.get("eyes", "")))
	if not eyes.begins_with(sex + "_"): eyes = sex + "_" + (["soft", "sharp", "gentle"][(h / 7) % 3] if sex == "f" else ["soft", "sharp"][(h / 7) % 2])
	var col := str(look.get("eye_color", extra.get("eye_color", "")))
	if not col in EYE_COLORS: col = ["brown", "blue", "green", "gray", "brown", "amber"][(h / 31) % 6]
	return {"sex": sex, "eyes": eyes, "eye_color": col}

## mood: "neutral", "smile", "sad" or "love" (smile, blush and a warm backdrop).
func show_look(look: Dictionary, id := "", mood := "neutral") -> void:
	var tr := traits(look, id)
	var sex: String = tr.sex
	var body := str(look.get("body", "human"))
	var outfit := str(look.get("outfit", "rags"))
	var hair := str(look.get("hair", "")); var hc := str(look.get("hair_color", "brown"))
	var helm: bool = outfit in CharVisual.HELM_OUTFITS
	var winter: bool = Clock.season() == 3
	layers.bg.texture = _tex("bg_love" if mood == "love" else ("bg_cold" if winter else "bg_day"))
	var hb: Texture2D = null; var hf: Texture2D = null
	if hair != "" and hair != "none" and not helm:
		hb = _tex("hairB_%s_%s" % [hair, hc]); hf = _tex("hairF_%s_%s" % [hair, hc])
		if hb == null and hf == null:
			hb = _tex("hairB_short_brown"); hf = _tex("hairF_short_brown")
	layers.hairB.texture = hb; layers.hairF.texture = hf
	layers.face.texture = _tex("face_%s_%s" % [body, sex])
	var ot: Texture2D = _tex("outfit_%s_w_%s" % [outfit, sex]) if winter else null
	if ot == null: ot = _tex("outfit_%s_%s" % [outfit, sex])
	if ot == null: ot = _tex("outfit_rags_%s" % sex)
	layers.outfit.texture = ot
	var dye = look.get("dye", [])
	layers.outfit.self_modulate = Color(float(dye[0]), float(dye[1]), float(dye[2])) if dye is Array and dye.size() >= 3 else Color.WHITE
	layers.blush.texture = _tex("blush_love") if mood == "love" else (_tex("blush") if sex == "f" else null)
	_open = _tex("eyes_%s_%s" % [tr.eyes, tr.eye_color]); _shut = _tex("lids_%s" % sex)
	layers.eyes.texture = _open
	var bc := hc if hair != "hood" and hair != "hat" and ResourceLoader.exists("res://assets/gen/ptx/brow_%s_%s.png" % [sex, hc]) else "brown"
	layers.brow.texture = _tex("brow_%s_%s" % [sex, bc])
	var mm := "smile" if mood == "love" or mood == "smile" else ("sad" if mood == "sad" else "neutral")
	layers.mouth.texture = _tex("mouth_%s_%s%s" % [sex, mm, "_goblin" if body == "goblin" else ""])
	layers.ears.texture = _tex("ears_%s" % body) if body in ["elf", "goblin"] else null
	layers.outfitF.texture = _tex("outfitF_%s" % outfit)
	var hat := str(look.get("hat", ""))
	layers.hat.texture = _tex("hat_%s" % hat) if hat != "" and not helm else null

func _process(delta: float) -> void:
	if _closed > 0.0:
		_closed -= delta
		if _closed <= 0.0: layers.eyes.texture = _open
		return
	_t -= delta
	if _t <= 0.0:
		_t = randf_range(2.2, 5.5)
		if randf() < 0.2: _t = 0.35          # now and then a double blink
		_closed = 0.12
		if _shut: layers.eyes.texture = _shut

## The mood a person shows the player right now.
static func mood_for(id: String) -> String:
	if id == "": return "neutral"
	if Romance.stage_of(id) > Romance.NONE: return "love"
	var att := Social.attitude(id)
	if att == "hostile" or att == "afraid": return "sad"
	if att == "friend" or int(Social.rel(id).aff) >= 20: return "smile"
	return "neutral"

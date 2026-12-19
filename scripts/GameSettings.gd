extends RefCounted
class_name GameSettings
## Machine settings kept apart from the save games (user://settings.cfg): window or full screen, vsync, a frame cap,
## light graphics for weak laptops, and dropping to a few frames a second while the window is in the background.
## On the very first start light graphics turn on by themselves on integrated or software GPUs.
const PATH := "user://settings.cfg"
const FPS_CHOICES := [0, 30, 60, 120, 144]
static var fullscreen := false
static var vsync := true
static var fps_cap := 0           # 0: no cap (vsync paces it)
static var light := false         # light graphics: fewer lamps lit, no smoke or drifting motes, no cast shadows
static var bg_saver := true       # few frames when the window is not focused
static var loaded := false

static func load_and_apply() -> void:
	var cf := ConfigFile.new()
	var first := cf.load(PATH) != OK
	fullscreen = bool(cf.get_value("display", "fullscreen", false))
	vsync = bool(cf.get_value("display", "vsync", true))
	fps_cap = int(cf.get_value("display", "fps_cap", 0))
	bg_saver = bool(cf.get_value("display", "bg_saver", true))
	light = bool(cf.get_value("display", "light", false))
	if first: light = weak_gpu()
	loaded = true
	apply()
	if first and not G.test_mode: save()

## Integrated and software renderers: Intel HD/UHD/Iris, Microsoft's basic adapter, Mesa's llvmpipe.
static func weak_gpu() -> bool:
	var a := RenderingServer.get_video_adapter_name().to_lower()
	for k in ["intel", "microsoft basic", "llvmpipe", "swiftshader", "softpipe"]:
		if k in a: return true
	return false

static func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("display", "fullscreen", fullscreen); cf.set_value("display", "vsync", vsync); cf.set_value("display", "fps_cap", fps_cap)
	cf.set_value("display", "bg_saver", bg_saver); cf.set_value("display", "light", light)
	cf.save(PATH)

static func apply() -> void:
	if DisplayServer.get_name() == "headless": return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = fps_cap
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want and not (want == DisplayServer.WINDOW_MODE_FULLSCREEN and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN):
		DisplayServer.window_set_mode(want)
	if G.world and is_instance_valid(G.world): G.world.apply_quality()

static func toggle_fullscreen() -> void:
	fullscreen = not fullscreen; apply(); save()

## The window lost or regained focus.
static func focus(has: bool) -> void:
	if DisplayServer.get_name() == "headless" or not loaded: return     # test and bench runs keep full speed
	Engine.max_fps = fps_cap if has or not bg_saver else 12

static func fps_label(v: int) -> String: return "제한 없음" if v == 0 else "%d" % v

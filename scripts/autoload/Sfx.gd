extends Node
## One-shot SFX pool + ambient/music crossfade. Silently skips when headless or a file is missing.
var _pool: Array[AudioStreamPlayer] = []
var _cache := {}
var _amb: AudioStreamPlayer
var _mus: AudioStreamPlayer
var _amb_name := ""
var _mus_name := ""
var volume := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(12):
		var a := AudioStreamPlayer.new(); add_child(a); _pool.append(a)
	_amb = AudioStreamPlayer.new(); add_child(_amb); _amb.volume_db = -8
	_mus = AudioStreamPlayer.new(); add_child(_mus); _mus.volume_db = -10

func _stream(name_: String) -> AudioStream:
	if not _cache.has(name_):
		var p := "res://assets/audio/%s.wav" % name_
		_cache[name_] = load(p) if ResourceLoader.exists(p) else null
	return _cache[name_]

func play(name_: String, pitch_var := 0.08, vol := 0.0) -> void:
	if G.test_mode: return
	var s := _stream(name_)
	if s == null: return
	for a in _pool:
		if not a.playing:
			a.stream = s
			a.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
			a.volume_db = vol
			a.play()
			return

func _loop(s: AudioStream) -> AudioStream:
	if s is AudioStreamWAV and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s

func ambient(name_: String) -> void:
	if name_ == _amb_name or G.test_mode: return
	_amb_name = name_
	var s := _stream(name_)
	if s == null: _amb.stop(); return
	_amb.stream = _loop(s); _amb.play()

func music(name_: String) -> void:
	if name_ == _mus_name or G.test_mode: return
	_mus_name = name_
	var s := _stream(name_)
	if s == null: _mus.stop(); return
	_mus.stream = _loop(s); _mus.play()

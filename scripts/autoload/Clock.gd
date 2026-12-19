extends Node
## Game time. 1 day = balance.minutes_per_day real minutes.
var total_minutes := 8.0 * 60.0     # game minutes since day 0 00:00
var running := false
var weather := "clear"              # clear / rain / snow / fog
var _last_hour := -1
var _weather_until := 0.0
const SEASONS := ["봄", "여름", "가을", "겨울"]
const DAYS_PER_SEASON := 14

func _process(delta: float) -> void:
	if running and not G.modal_open():
		advance(delta * 1440.0 / (float(DB.bal("real_minutes_per_day", 20.0)) * 60.0))

func advance(game_minutes: float) -> void:
	var prev_day := day()
	total_minutes += game_minutes
	var h := int(total_minutes / 60.0)
	if h != _last_hour:
		if _last_hour >= 0:
			# fire once per crossed hour so long skips stay deterministic
			for i in range(_last_hour + 1, h + 1):
				Bus.hour_passed.emit(i % 24)
				if i % 24 == 0:
					Bus.day_passed.emit(i / 24)
					if (i / 24) % DAYS_PER_SEASON == 0:
						Bus.season_changed.emit(season())
				_roll_weather()
		_last_hour = h
	P.tick_needs(game_minutes)

func hour() -> float: return fmod(total_minutes / 60.0, 24.0)
func day() -> int: return int(total_minutes / 1440.0)
func season() -> int: return (day() / DAYS_PER_SEASON) % 4
func season_name() -> String: return SEASONS[season()]
func time_str() -> String:
	var h := int(hour()); var m := int(fmod(total_minutes, 60.0))
	return "%02d:%02d" % [h, m]
func date_str() -> String:
	return "%s %d일" % [season_name(), day() % DAYS_PER_SEASON + 1]
func is_night() -> bool:
	var h := hour(); return h >= 20.0 or h < 5.5
func night_factor() -> float:
	## 0 at full day, 1 at deep night; smooth dusk/dawn.
	var h := hour()
	if h >= 7.0 and h <= 18.0: return 0.0
	if h > 18.0 and h < 20.5: return (h - 18.0) / 2.5
	if h >= 20.5 or h < 4.5: return 1.0
	return 1.0 - (h - 4.5) / 2.5

func _roll_weather() -> void:
	if total_minutes < _weather_until: return
	var s := season()
	var r := G.rng.randf()
	var w := "clear"
	var rain_p: float = [0.30, 0.20, 0.30, 0.12][s]
	if r < rain_p: w = "snow" if s == 3 else "rain"
	elif r < rain_p + 0.08: w = "fog"
	weather = w
	_weather_until = total_minutes + G.rng.randf_range(180.0, 520.0)

func to_dict() -> Dictionary:
	return {"t": total_minutes, "w": weather, "wu": _weather_until}
func from_dict(o: Dictionary) -> void:
	total_minutes = float(o.get("t", 480.0)); weather = o.get("w", "clear"); _weather_until = float(o.get("wu", 0.0))
	_last_hour = int(total_minutes / 60.0)

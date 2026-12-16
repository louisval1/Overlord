class_name SimClock
extends RefCounted
## Fixed-step simulation clock (M3 spec 4.8). The owner calls advance(delta)
## each frame and gets the number of ticks to run; the clock also emits
## `tick` and keeps game time. Paused (speed 0) yields no ticks.

## Emitted once per advance() that produced ticks, with the tick count.
signal tick(count: int)
## Emitted after the speed index changed.
signal speed_changed(speed: int)
## Emitted when a new sim day begins, with the day number (starts at 1).
signal day_changed(day: int)

var _config: SimConfig
var _speed: int
var _accumulator: float = 0.0
var _total_ticks: int = 0
var _resume_speed: int = 0


func _init(config: SimConfig = null) -> void:
	_config = config if config != null else SimConfig.new()
	_speed = _config.default_speed


## Current speed index (0 = paused).
func speed() -> int:
	return _speed


## Multiplier of the current speed.
func multiplier() -> float:
	return _config.speeds[_speed]


## Number of speed indices (including pause).
func speed_count() -> int:
	return _config.speeds.size()


## Sets the speed index; unknown indices are ignored. Emits speed_changed only on change.
func set_speed(speed: int) -> void:
	if speed < 0 or speed >= _config.speeds.size() or speed == _speed:
		return
	_speed = speed
	speed_changed.emit(_speed)


## Toggles pause; resuming returns to the speed held before pausing.
func toggle_pause() -> void:
	if _speed != 0:
		_resume_speed = _speed
		set_speed(0)
	else:
		set_speed(_resume_speed if _resume_speed > 0 and _resume_speed < _config.speeds.size() else _config.default_speed)


## Feeds frame time (seconds). Returns the ticks to run this frame (capped).
## Emits tick(count) and day_changed when applicable.
func advance(delta: float) -> int:
	if _speed == 0 or delta <= 0.0:
		return 0
	_accumulator += delta * float(_config.ticks_per_second) * _config.speeds[_speed]
	var count: int = int(_accumulator + 1e-9)
	_accumulator = maxf(_accumulator - float(count), 0.0)
	if count > _config.max_ticks_per_frame:
		count = _config.max_ticks_per_frame
		_accumulator = 0.0 # drop the backlog so a slow frame cannot spiral
	if count <= 0:
		return 0
	var day_before: int = day()
	_total_ticks += count
	tick.emit(count)
	var day_after: int = day()
	if day_after != day_before:
		day_changed.emit(day_after)
	return count


## Sets the elapsed ticks and speed (loading a save). No tick signal is sent.
func restore(total_ticks_run: int, speed_index: int) -> void:
	_total_ticks = maxi(total_ticks_run, 0)
	_accumulator = 0.0
	set_speed(speed_index)


## Total ticks run so far.
func total_ticks() -> int:
	return _total_ticks


## Current day number (starts at 1).
func day() -> int:
	return 1 + (_offset_ticks() + _total_ticks) / _config.ticks_per_day


## Hour of the day, 0.0 up to (excluding) 24.0.
func hour_of_day() -> float:
	var in_day: int = (_offset_ticks() + _total_ticks) % _config.ticks_per_day
	return 24.0 * float(in_day) / float(_config.ticks_per_day)


## Text such as "Day 1  08:00" using the format of the HUD top bar.
func clock_text() -> String:
	var minutes: int = int(hour_of_day() * 60.0 + 1e-6)
	return "Day %d  %02d:%02d" % [day(), minutes / 60, minutes % 60]


func _offset_ticks() -> int:
	return int(_config.start_hour / 24.0 * float(_config.ticks_per_day))

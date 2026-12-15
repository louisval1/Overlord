class_name SimConfig
extends RefCounted
## Typed view of assets/data/sim.json (M3 spec 4.8). Pure data. Bad or
## missing data logs an error and yields a safe config (10 Hz, speeds 0/1).

const PATH := "res://assets/data/sim.json"

## Fixed step rate at 1x.
var ticks_per_second: int = 10
## Speed multipliers by index (index 0 is pause).
var speeds: Array[float] = [0.0, 1.0]
## Button text by speed index.
var speed_labels: Array[String] = ["Pause", "1x"]
## Speed index at start.
var default_speed: int = 1
## Most ticks one frame may run.
var max_ticks_per_frame: int = 12
## Ticks in one sim day.
var ticks_per_day: int = 6000
## Hour of day (0..24) at tick 0.
var start_hour: float = 8.0


## Loads the config from a path; falls back safely on bad data.
static func load_file(path: String = PATH) -> SimConfig:
	return from_dict(DataFile.load_dict(path), path)


## Builds a config from JSON text; falls back safely on bad data.
static func from_json_text(text: String) -> SimConfig:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SimConfig: text is not a JSON object")
		return from_dict({}, "text")
	return from_dict(parsed, "text")


## Builds a config from a parsed dictionary; invalid values keep defaults.
static func from_dict(data: Dictionary, source: String = "dict") -> SimConfig:
	var config := SimConfig.new()
	if data.is_empty():
		push_error("SimConfig: %s is empty; using safe defaults" % source)
		return config
	config.ticks_per_second = _positive_int(data, "ticks_per_second", config.ticks_per_second, source)
	config.max_ticks_per_frame = _positive_int(data, "max_ticks_per_frame", config.max_ticks_per_frame, source)
	config.ticks_per_day = _positive_int(data, "ticks_per_day", config.ticks_per_day, source)
	config.start_hour = clampf(float(data.get("start_hour", config.start_hour)), 0.0, 23.99)
	var raw: Variant = data.get("speeds", null)
	var parsed: Array[float] = []
	if raw is Dictionary:
		var keys: Array = (raw as Dictionary).keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(String(a)) < int(String(b)))
		for key: Variant in keys:
			var value: Variant = (raw as Dictionary)[key]
			if typeof(value) in [TYPE_INT, TYPE_FLOAT] and float(value) >= 0.0:
				parsed.append(float(value))
	if parsed.size() >= 2 and parsed[0] == 0.0:
		config.speeds = parsed
		config.speed_labels = _labels(data.get("speed_labels", null), parsed.size())
	else:
		push_error("SimConfig: %s needs 'speeds' with 0 first and one more; using safe speeds" % source)
	var wanted: int = int(data.get("default_speed", 1))
	config.default_speed = wanted if wanted > 0 and wanted < config.speeds.size() else 1
	return config


static func _positive_int(data: Dictionary, key: String, fallback: int, source: String) -> int:
	var value: Variant = data.get(key, null)
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] and int(value) > 0:
		return int(value)
	push_error("SimConfig: %s needs '%s' > 0; using %d" % [source, key, fallback])
	return fallback


static func _labels(raw: Variant, count: int) -> Array[String]:
	var labels: Array[String] = []
	for i: int in count:
		var text: String = "%dx" % i
		if raw is Dictionary and (raw as Dictionary).has(str(i)):
			text = String((raw as Dictionary)[str(i)])
		labels.append(text)
	return labels

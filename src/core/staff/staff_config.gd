class_name StaffConfig
extends RefCounted
## Typed view of assets/data/staff.json (M3 spec 4.1, 4.2, 7). Pure data.
## Bad or missing data logs an error and yields a safe config: one live
## default (live) role, a one-name list and the default numbers below.

const PATH := "res://assets/data/staff.json"

## Role given to new hires (data: staff.default_role).
var default_role: StringName = &"runner"
## Max staff.
var roster_cap: int = 30
## Funds charged when hiring.
var hire_fee: int = 100
## Walk speed in cells per second.
var move_speed: float = 2.0
## Candidates offered at once.
var candidate_count: int = 3
var skill_min: float = 0.8
var skill_max: float = 1.2
var rng_seed: int = 1
var names: Array[String] = ["Alex"]
## Needs numbers (staff.json "needs"; M4 spec 6).
var need_start: float = 100.0
var need_max: float = 100.0
var food_decay_per_day: float = 66.0
var rest_decay_per_awake_day: float = 100.0
var rest_recover_per_day: float = 400.0
var food_seek_below: float = 40.0
var rest_seek_below: float = 30.0
var rest_low_below: float = 30.0
var rest_low_mult: float = 0.8
var rest_critical_below: float = 10.0
var rest_critical_mult: float = 0.5
var food_empty_mult: float = 0.5
var _roles: Dictionary = {} # StringName -> {display_name, live}
var _texts: Dictionary = {} # String -> String


## Loads the config from a path; falls back safely on bad data.
static func load_file(path: String = PATH) -> StaffConfig:
	return from_dict(DataFile.load_dict(path), path)


## Builds a config from JSON text; falls back safely on bad data.
static func from_json_text(text: String) -> StaffConfig:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("StaffConfig: text is not a JSON object")
		return from_dict({}, "text")
	return from_dict(parsed, "text")


## Builds a config from a parsed dictionary; invalid values keep defaults.
static func from_dict(data: Dictionary, source: String = "dict") -> StaffConfig:
	var config := StaffConfig.new()
	if data.is_empty():
		push_error("StaffConfig: %s is empty; using safe defaults" % source)
		config._roles = {config.default_role: {"display_name": "Runner", "live": true}}
		return config
	config.roster_cap = _number(data, "roster_cap", config.roster_cap, 1, source) as int
	config.hire_fee = _number(data, "hire_fee", config.hire_fee, 0, source) as int
	config.candidate_count = _number(data, "candidate_count", config.candidate_count, 0, source) as int
	config.move_speed = float(_number(data, "move_speed", config.move_speed, 0.01, source))
	config.skill_min = float(_number(data, "skill_min", config.skill_min, 0.01, source))
	config.skill_max = float(_number(data, "skill_max", config.skill_max, 0.01, source))
	if config.skill_max < config.skill_min:
		push_error("StaffConfig: %s skill_max < skill_min; using defaults" % source)
		config.skill_min = 0.8
		config.skill_max = 1.2
	config.rng_seed = int(data.get("rng_seed", config.rng_seed))
	var raw_names: Variant = data.get("names", null)
	var parsed_names: Array[String] = []
	if raw_names is Array:
		for entry: Variant in raw_names:
			if typeof(entry) == TYPE_STRING and not String(entry).is_empty():
				parsed_names.append(String(entry))
	if parsed_names.is_empty():
		push_error("StaffConfig: %s has no usable 'names'; using a placeholder" % source)
	else:
		config.names = parsed_names
	var raw_default: String = String(data.get("default_role", ""))
	if raw_default.is_empty():
		push_error("StaffConfig: %s has no 'default_role'; using %s" % [source, config.default_role])
	else:
		config.default_role = StringName(raw_default)
	var roles: Variant = data.get("roles", null)
	if roles is Dictionary:
		for id: Variant in roles:
			var def: Variant = roles[id]
			if def is Dictionary:
				config._roles[StringName(String(id))] = {
					"display_name": String((def as Dictionary).get("display_name", String(id))),
					"live": bool((def as Dictionary).get("live", false)),
					"wage": maxi(int((def as Dictionary).get("wage", 0)), 0),
				}
	config._read_needs(data.get("needs", null), source)
	if not config.is_live(config.default_role):
		push_error("StaffConfig: %s needs the default role '%s' to be live; forcing it" % [source, config.default_role])
		config._roles[config.default_role] = {"display_name": String(config.default_role).capitalize(), "live": true}
	var texts: Variant = data.get("texts", null)
	if texts is Dictionary:
		for key: Variant in texts:
			config._texts[String(key)] = String(texts[key])
	for key: String in ["roster_full", "cannot_afford", "no_such_candidate", "no_candidates"]:
		if not config._texts.has(key):
			push_error("StaffConfig: %s is missing text '%s'" % [source, key])
	return config


## Role ids in file order.
func role_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _roles:
		ids.append(id)
	return ids


## True if the role may be hired now.
func is_live(role: StringName) -> bool:
	return _roles.has(role) and bool((_roles[role] as Dictionary)["live"])


## Wage per day of a role (0 if unknown).
func wage_of(role: StringName) -> int:
	if not _roles.has(role):
		return 0
	return int((_roles[role] as Dictionary).get("wage", 0))


## Display text of a role (the id if unknown).
func role_name(role: StringName) -> String:
	if not _roles.has(role):
		return String(role)
	return String((_roles[role] as Dictionary)["display_name"])


## Player-facing text by key (empty if missing).
func text(key: String) -> String:
	return String(_texts.get(key, ""))


func _read_needs(raw: Variant, source: String) -> void:
	if not raw is Dictionary:
		return # optional block: the defaults above are the spec values
	var d: Dictionary = raw
	need_start = float(_number(d, "start", need_start, 0.0, source))
	need_max = float(_number(d, "max", need_max, 1.0, source))
	food_decay_per_day = float(_number(d, "food_decay_per_day", food_decay_per_day, 0.0, source))
	rest_decay_per_awake_day = float(_number(d, "rest_decay_per_awake_day", rest_decay_per_awake_day, 0.0, source))
	rest_recover_per_day = float(_number(d, "rest_recover_per_day", rest_recover_per_day, 0.0, source))
	food_seek_below = float(_number(d, "food_seek_below", food_seek_below, 0.0, source))
	rest_seek_below = float(_number(d, "rest_seek_below", rest_seek_below, 0.0, source))
	rest_low_below = float(_number(d, "rest_low_below", rest_low_below, 0.0, source))
	rest_low_mult = float(_number(d, "rest_low_mult", rest_low_mult, 0.0, source))
	rest_critical_below = float(_number(d, "rest_critical_below", rest_critical_below, 0.0, source))
	rest_critical_mult = float(_number(d, "rest_critical_mult", rest_critical_mult, 0.0, source))
	food_empty_mult = float(_number(d, "food_empty_mult", food_empty_mult, 0.0, source))


static func _number(data: Dictionary, key: String, fallback: Variant, minimum: float, source: String) -> Variant:
	var value: Variant = data.get(key, null)
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] and float(value) >= minimum:
		return value if typeof(fallback) == TYPE_FLOAT else int(value)
	push_error("StaffConfig: %s needs '%s' >= %s; using %s" % [source, key, minimum, fallback])
	return fallback

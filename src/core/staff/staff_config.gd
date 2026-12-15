class_name StaffConfig
extends RefCounted
## Typed view of assets/data/staff.json (M3 spec 4.1, 4.2, 7). Pure data.
## Bad or missing data logs an error and yields a safe config: one live
## worker role, a one-name list and the default numbers below.

const PATH := "res://assets/data/staff.json"
const WORKER: StringName = &"worker"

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
		config._roles = {WORKER: {"display_name": "Worker", "live": true}}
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
	var roles: Variant = data.get("roles", null)
	if roles is Dictionary:
		for id: Variant in roles:
			var def: Variant = roles[id]
			if def is Dictionary:
				config._roles[StringName(String(id))] = {
					"display_name": String((def as Dictionary).get("display_name", String(id))),
					"live": bool((def as Dictionary).get("live", false)),
				}
	if not config.is_live(WORKER):
		push_error("StaffConfig: %s needs a live 'worker' role; forcing it" % source)
		config._roles[WORKER] = {"display_name": "Worker", "live": true}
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


## Display text of a role (the id if unknown).
func role_name(role: StringName) -> String:
	if not _roles.has(role):
		return String(role)
	return String((_roles[role] as Dictionary)["display_name"])


## Player-facing text by key (empty if missing).
func text(key: String) -> String:
	return String(_texts.get(key, ""))


static func _number(data: Dictionary, key: String, fallback: Variant, minimum: float, source: String) -> Variant:
	var value: Variant = data.get(key, null)
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] and float(value) >= minimum:
		return value if typeof(fallback) == TYPE_FLOAT else int(value)
	push_error("StaffConfig: %s needs '%s' >= %s; using %s" % [source, key, minimum, fallback])
	return fallback

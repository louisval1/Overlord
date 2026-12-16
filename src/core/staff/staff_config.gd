class_name StaffConfig
extends RefCounted
## Typed view of assets/data/staff.json (M3 spec 4.1, 4.2, 7). Pure data.
## Bad or missing data logs an error and yields a safe config: one live
## default (live) role, a one-name list and the default numbers below.

const PATH := "res://assets/data/staff.json"

## Role given to new hires (data: staff.default_role).
var default_role: StringName = &"runner"
## Hard max staff.
var roster_cap: int = 60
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
var eat_seconds: float = 10.0
var kitchen_room: StringName = &"cellar_kitchen"
var bunks_room: StringName = &"bone_bunks"
var sleep_in_place_mult: float = 0.5
var retry_hours: float = 1.0
## Loyalty numbers (staff.json "loyalty"; M4 spec 7).
var loyalty_start: int = 50
var loyalty_min: int = 0
var loyalty_max: int = 100
var informer_below: int = 15
## Loyalty under this shows the icon and the staff panel warning (spec 7).
var loyalty_warn_below: int = 40
var loyalty_paid: int = 1
var loyalty_late_1: int = -2
var loyalty_late_2: int = -4
var loyalty_late_3_plus: int = -6
var loyalty_care_ok: int = 1
var loyalty_hungry: int = -2
var loyalty_tired: int = -1
## Unmet-need terms (design/gate-tuning.md F) and the per-day floor of care_term
## (-8 per design/recreation.md section 2).
var loyalty_no_bed: int = -2
var loyalty_no_meal: int = -2
var loyalty_care_floor: int = -8
## Recreation Loyalty terms (design/recreation.md section 2).
var loyalty_bored: int = -1
var loyalty_no_unwind: int = -1
var loyalty_social: int = 1
var loyalty_decor_points: int = 4 # hallway decor points per +1 Loyalty
var loyalty_decor_cap: int = 1 # most Loyalty decor gives a day
## Recreation need (staff.json "needs"; design/recreation.md section 1). Master
## switch: false (default) leaves every Recreation rule inert.
var recreation_enabled: bool = false
var recreation_decay_per_awake_day: float = 40.0
var recreation_seek_below: float = 35.0
var recreation_idle_seek_below: float = 70.0
var recreation_break_until: float = 90.0
var recreation_max_break_seconds: float = 90.0
var recreation_low_below: float = 20.0
var recreation_low_mult: float = 0.9
var recreation_grace_days: int = 3
var recreation_room: StringName = &"crown_and_rat"
## Recreation points a break restores per second, and the seconds two Runners must overlap for a social break.
var recreation_per_second: float = 1.0
var social_overlap_seconds: float = 10.0
var _roles: Dictionary = {} # StringName -> {display_name, live}
var _training: Dictionary = {} # StringName -> training block (staff.json "training")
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
					"jobs": _job_list((def as Dictionary).get("jobs", null)),
					"defender": bool((def as Dictionary).get("defender", false)),
					"offer_weight": maxi(int((def as Dictionary).get("offer_weight", 1)), 0),
				}
	config._read_needs(data.get("needs", null), source)
	var training: Variant = data.get("training", null)
	if training is Dictionary:
		for tid: Variant in training:
			if not String(tid).begins_with("_") and training[tid] is Dictionary:
				config._training[StringName(String(tid))] = training[tid]
	config._read_loyalty(data.get("loyalty", null), source)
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


## How often candidates come with this role (staff.json offer_weight, default 1).
func offer_weight(role: StringName) -> int:
	if not _roles.has(role):
		return 0
	return int((_roles[role] as Dictionary).get("offer_weight", 1))


## True if the role may be hired now.
func is_live(role: StringName) -> bool:
	return _roles.has(role) and bool((_roles[role] as Dictionary)["live"])


## Job type ids a role may take (staff.json roles.<id>.jobs), or null when the
## role is unknown or lists none (callers fall back to the runner list).
func job_list(role: StringName) -> Variant:
	if not _roles.has(role):
		return null
	return (_roles[role] as Dictionary).get("jobs", null)


static func _job_list(raw: Variant) -> Variant:
	if not raw is Array:
		return null
	var ids: Array[StringName] = []
	for entry: Variant in raw:
		ids.append(StringName(String(entry)))
	return ids


## Roles flagged `defender` in staff.json (the door panel's "Defenders only" preset).
func defender_roles() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _roles:
		if bool((_roles[id] as Dictionary).get("defender", false)):
			out.append(id)
	return out


## Retraining block of a role (staff.json training.<id>), {} when the role cannot be trained.
func training_of(role: StringName) -> Dictionary:
	return (_training[role] as Dictionary) if _training.has(role) else {}


## Live roles that have a training block (the panel's Train buttons), in data order.
func trainable_roles() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _training:
		if is_live(id):
			out.append(id)
	return out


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
	eat_seconds = float(_number(d, "eat_seconds", eat_seconds, 0.0, source))
	sleep_in_place_mult = float(_number(d, "sleep_in_place_mult", sleep_in_place_mult, 0.01, source))
	retry_hours = float(_number(d, "retry_hours", retry_hours, 0.01, source))
	recreation_enabled = bool(d.get("recreation_enabled", recreation_enabled))
	recreation_decay_per_awake_day = float(_number(d, "recreation_decay_per_awake_day", recreation_decay_per_awake_day, 0.0, source))
	recreation_seek_below = float(_number(d, "recreation_seek_below", recreation_seek_below, 0.0, source))
	recreation_idle_seek_below = float(_number(d, "recreation_idle_seek_below", recreation_idle_seek_below, 0.0, source))
	recreation_break_until = float(_number(d, "recreation_break_until", recreation_break_until, 0.0, source))
	recreation_max_break_seconds = float(_number(d, "recreation_max_break_seconds", recreation_max_break_seconds, 0.0, source))
	recreation_low_below = float(_number(d, "recreation_low_below", recreation_low_below, 0.0, source))
	recreation_low_mult = float(_number(d, "recreation_low_mult", recreation_low_mult, 0.0, source))
	recreation_grace_days = _number(d, "recreation_grace_days", recreation_grace_days, 0, source) as int
	recreation_per_second = float(_number(d, "recreation_per_second", recreation_per_second, 0.0, source))
	social_overlap_seconds = float(_number(d, "social_overlap_seconds", social_overlap_seconds, 0.0, source))
	var rec_room: Variant = d.get("recreation_room", null)
	if typeof(rec_room) == TYPE_STRING and not (rec_room as String).is_empty():
		recreation_room = StringName(rec_room as String)
	for key: String in ["kitchen_room", "bunks_room"]:
		var value: Variant = d.get(key, null)
		if typeof(value) == TYPE_STRING and not (value as String).is_empty():
			set(key, StringName(value as String))
		else:
			push_error("StaffConfig: %s needs '%s'; using %s" % [source, key, get(key)])


func _read_loyalty(raw: Variant, source: String) -> void:
	if not raw is Dictionary:
		return # optional block: the defaults above are the spec values
	var d: Dictionary = raw
	loyalty_start = _number(d, "start", loyalty_start, 0, source) as int
	loyalty_min = _number(d, "min", loyalty_min, 0, source) as int
	loyalty_max = _number(d, "max", loyalty_max, 1, source) as int
	informer_below = _number(d, "informer_below", informer_below, 0, source) as int
	loyalty_warn_below = _number(d, "warn_below", loyalty_warn_below, 0, source) as int
	loyalty_paid = int(d.get("paid", loyalty_paid))
	loyalty_late_1 = int(d.get("late_1", loyalty_late_1))
	loyalty_late_2 = int(d.get("late_2", loyalty_late_2))
	loyalty_late_3_plus = int(d.get("late_3_plus", loyalty_late_3_plus))
	loyalty_care_ok = int(d.get("care_ok", loyalty_care_ok))
	loyalty_hungry = int(d.get("hungry", loyalty_hungry))
	loyalty_tired = int(d.get("tired", loyalty_tired))
	loyalty_no_bed = int(d.get("no_bed", loyalty_no_bed))
	loyalty_no_meal = int(d.get("no_meal", loyalty_no_meal))
	loyalty_care_floor = int(d.get("care_floor", loyalty_care_floor))
	loyalty_bored = int(d.get("bored", loyalty_bored))
	loyalty_no_unwind = int(d.get("no_unwind", loyalty_no_unwind))
	loyalty_social = int(d.get("social", loyalty_social))
	loyalty_decor_points = maxi(int(d.get("decor_points_per_loyalty", loyalty_decor_points)), 1)
	loyalty_decor_cap = int(d.get("decor_cap_per_day", loyalty_decor_cap))


static func _number(data: Dictionary, key: String, fallback: Variant, minimum: float, source: String) -> Variant:
	var value: Variant = data.get(key, null)
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] and float(value) >= minimum:
		return value if typeof(fallback) == TYPE_FLOAT else int(value)
	push_error("StaffConfig: %s needs '%s' >= %s; using %s" % [source, key, minimum, fallback])
	return fallback

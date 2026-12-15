class_name JobsConfig
extends RefCounted
## Typed view of assets/data/jobs.json (M3 spec 4.3 and 4.4). Pure data.
## Bad or missing data logs an error and yields a safe config: no job types
## (so nothing can be designated) and the minimal levels Off and Normal.

const PATH := "res://assets/data/jobs.json"
## Level name that always means "never chosen"; must have order 0.
const OFF_LEVEL: StringName = &"Off"

var _levels: Dictionary = {} # StringName -> int
var _default_level: StringName = &""
var _types: Dictionary = {} # StringName -> {display_name, kinds: {StringName: float}, supplies_yield}
var _type_by_kind: Dictionary = {} # StringName -> StringName


## Loads the config from a path; falls back safely on bad data.
static func load_file(path: String = PATH) -> JobsConfig:
	return from_dict(DataFile.load_dict(path), path)


## Builds a config from JSON text; falls back safely on bad data.
static func from_json_text(text: String) -> JobsConfig:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JobsConfig: text is not a JSON object")
		return from_dict({}, "text")
	return from_dict(parsed, "text")


## Builds a config from an already parsed dictionary.
static func from_dict(data: Dictionary, source: String = "dict") -> JobsConfig:
	var config := JobsConfig.new()
	var levels: Variant = data.get("levels", null)
	if levels is Dictionary:
		for name: Variant in levels:
			if typeof(levels[name]) in [TYPE_INT, TYPE_FLOAT] and int(levels[name]) >= 0:
				config._levels[StringName(String(name))] = int(levels[name])
	if not config._levels.has(OFF_LEVEL) or int(config._levels[OFF_LEVEL]) != 0:
		push_error("JobsConfig: %s needs levels with 'Off' = 0; using safe levels" % source)
		config._levels = {OFF_LEVEL: 0, &"Normal": 2}
		config._default_level = &"Normal"
	var wanted := StringName(String(data.get("default_level", "")))
	if config._levels.has(wanted):
		config._default_level = wanted
	elif config._default_level == &"":
		push_error("JobsConfig: %s has no valid 'default_level'; using the highest non-Off level" % source)
		config._default_level = config._highest_non_off()
	var types: Variant = data.get("types", null)
	if not (types is Dictionary) or (types as Dictionary).is_empty():
		push_error("JobsConfig: %s has no 'types'; no job can be designated" % source)
		return config
	for id: Variant in types:
		config._add_type(StringName(String(id)), types[id], source)
	return config


## Job type ids in file order.
func type_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _types:
		ids.append(id)
	return ids


## True if the type exists.
func has_type(type_id: StringName) -> bool:
	return _types.has(type_id)


## Display text of a type (the id if unknown).
func display_name(type_id: StringName) -> String:
	if not _types.has(type_id):
		return String(type_id)
	return String((_types[type_id] as Dictionary)["display_name"])


## Job type created for a tile kind, or &"" if none.
func type_for_kind(kind: StringName) -> StringName:
	return _type_by_kind.get(kind, &"")


## Base work seconds at skill 1.0 for a tile kind, or 0.0 if no type covers it.
func work_seconds(kind: StringName) -> float:
	var type_id: StringName = type_for_kind(kind)
	if type_id == &"":
		return 0.0
	return float(((_types[type_id] as Dictionary)["kinds"] as Dictionary)[kind])


## Supplies credited when a job of the type completes (0 if unknown).
func supplies_yield(type_id: StringName) -> int:
	if not _types.has(type_id):
		return 0
	return int((_types[type_id] as Dictionary)["supplies_yield"])


## Level names ordered from highest to lowest numeric order.
func level_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for name: StringName in _levels:
		names.append(name)
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return int(_levels[a]) > int(_levels[b]))
	return names


## True if the level name exists.
func has_level(name: StringName) -> bool:
	return _levels.has(name)


## Numeric order of a level name (0, meaning Off, if unknown).
func level_order(name: StringName) -> int:
	return int(_levels.get(name, 0))


## Level a type starts at: its own default_level, else the global default.
func default_level_of(type_id: StringName) -> StringName:
	if _types.has(type_id):
		var own := StringName(String((_types[type_id] as Dictionary).get("default_level", "")))
		if _levels.has(own):
			return own
	return _default_level


## Level every job type starts at.
func default_level() -> StringName:
	return _default_level


func _highest_non_off() -> StringName:
	var best: StringName = OFF_LEVEL
	for name: StringName in _levels:
		if int(_levels[name]) > int(_levels.get(best, 0)):
			best = name
	return best


func _add_type(type_id: StringName, raw: Variant, source: String) -> void:
	if not (raw is Dictionary) or not ((raw as Dictionary).get("kinds", null) is Dictionary):
		push_error("JobsConfig: %s type '%s' has no 'kinds'; skipped" % [source, type_id])
		return
	var def: Dictionary = raw
	var kinds: Dictionary = {}
	for kind: Variant in def["kinds"]:
		var kind_id := StringName(String(kind))
		var seconds: float = float(def["kinds"][kind]) if typeof(def["kinds"][kind]) in [TYPE_INT, TYPE_FLOAT] else 0.0
		if seconds <= 0.0:
			push_error("JobsConfig: %s kind '%s' of '%s' needs work seconds > 0; skipped" % [source, kind_id, type_id])
		elif _type_by_kind.has(kind_id):
			push_error("JobsConfig: %s kind '%s' is claimed by two types; first wins" % [source, kind_id])
		else:
			kinds[kind_id] = seconds
			_type_by_kind[kind_id] = type_id
	_types[type_id] = {
		"display_name": String(def.get("display_name", String(type_id))),
		"kinds": kinds,
		"supplies_yield": maxi(int(def.get("supplies_yield", 0)), 0),
		"default_level": String(def.get("default_level", "")),
	}

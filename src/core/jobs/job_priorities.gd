class_name JobPriorities
extends RefCounted
## Global priority level per job type (M3 spec 4.4). Levels are names from
## JobsConfig; every type starts at the config's default level. Changing a
## level never touches jobs; the selector reads it on the next choice.

## Emitted after a type's level actually changed.
signal level_changed(type_id: StringName, level: StringName)

var _config: JobsConfig
var _levels: Dictionary = {} # StringName type -> StringName level


## Creates priorities over injected config.
func _init(config: JobsConfig) -> void:
	_config = config


## Level name of a type (default level if never set or type unknown).
func level_of(type_id: StringName) -> StringName:
	return _levels.get(type_id, _config.default_level_of(type_id))


## Numeric order of a type's level (higher wins; 0 is Off).
func order_of(type_id: StringName) -> int:
	return _config.level_order(level_of(type_id))


## True if the type's level is Off.
func is_off(type_id: StringName) -> bool:
	return order_of(type_id) <= 0


## Sets a type's level. False (nothing changes) if the type or level is unknown.
func set_level(type_id: StringName, level: StringName) -> bool:
	if not _config.has_type(type_id) or not _config.has_level(level):
		return false
	var before: StringName = level_of(type_id)
	_levels[type_id] = level
	if before != level:
		level_changed.emit(type_id, level)
	return true


## Plain data for saving: {type id string: level name string}, every type.
func to_dict() -> Dictionary:
	var data: Dictionary = {}
	for type_id: StringName in _config.type_ids():
		data[String(type_id)] = String(level_of(type_id))
	return data


## Restores from to_dict output. Unknown types or levels are ignored (the
## type keeps its default); missing types keep the default.
func from_dict(data: Dictionary) -> void:
	_levels.clear()
	for key: Variant in data:
		var type_id := StringName(String(key))
		var level := StringName(String(data[key]))
		if _config.has_type(type_id) and _config.has_level(level):
			_levels[type_id] = level

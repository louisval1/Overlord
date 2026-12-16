class_name ConstructionConfig
extends RefCounted
## Typed view of assets/data/construction.json. Design: design-bible section 3
## (Construction); digging is instant and free in Milestone 2.

const MODE_INSTANT: StringName = &"instant"
const MODE_DESIGNATE: StringName = &"designate"
const PATH := "res://assets/data/construction.json"

## Kind a dug cell becomes. Empty means digging is disabled.
var dug_kind: StringName = &""
## Seconds the HUD status line stays visible after an action.
var status_seconds: float = 0.0
## What releasing a dig drag does: "instant" digs now, "designate" only
## reports the cells (M3 job board). Unknown or missing values mean instant.
var dig_mode: StringName = MODE_INSTANT
## Seconds one room tile takes to build at skill 1.0 (GT-04).
var build_seconds_per_tile: float = 3.0
## Cell where workers appear (INVALID_CELL = none configured).
var spawn_cell: Vector2i = GridMath.INVALID_CELL
## Cell where intruders arrive and leave (INVALID_CELL = use the farthest walkable cell from the Table).
var entrance_cell: Vector2i = GridMath.INVALID_CELL


## Loads the config; missing keys keep their defaults (and push an error).
static func load_file(path: String = PATH) -> ConstructionConfig:
	var data: Dictionary = DataFile.load_dict(path)
	var config := ConstructionConfig.new()
	for key: String in ["dug_kind", "status_seconds"]:
		if not data.has(key):
			push_error("ConstructionConfig: %s is missing '%s'" % [path, key])
	config.dug_kind = StringName(String(data.get("dug_kind", "")))
	config.status_seconds = maxf(float(data.get("status_seconds", 0.0)), 0.0)
	if StringName(String(data.get("dig_mode", ""))) == MODE_DESIGNATE:
		config.dig_mode = MODE_DESIGNATE
	config.build_seconds_per_tile = maxf(float(data.get("build_seconds_per_tile", 3.0)), 0.0)
	var spawn: Variant = data.get("spawn_cell", null)
	if spawn is Array and (spawn as Array).size() == 2:
		config.spawn_cell = Vector2i(int((spawn as Array)[0]), int((spawn as Array)[1]))
	else:
		push_error("ConstructionConfig: %s has no valid 'spawn_cell' [x, y]" % path)
	var entrance: Variant = data.get("entrance_cell", null)
	if entrance is Array and (entrance as Array).size() == 2:
		config.entrance_cell = Vector2i(int((entrance as Array)[0]), int((entrance as Array)[1]))
	return config

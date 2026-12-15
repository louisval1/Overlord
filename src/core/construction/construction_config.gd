class_name ConstructionConfig
extends RefCounted
## Typed view of assets/data/construction.json. Design: design-bible section 3
## (Construction); digging is instant and free in Milestone 2.

const PATH := "res://assets/data/construction.json"

## Kind a dug cell becomes. Empty means digging is disabled.
var dug_kind: StringName = &""
## Seconds the HUD status line stays visible after an action.
var status_seconds: float = 0.0


## Loads the config; missing keys keep their defaults (and push an error).
static func load_file(path: String = PATH) -> ConstructionConfig:
	var data: Dictionary = DataFile.load_dict(path)
	var config := ConstructionConfig.new()
	for key: String in ["dug_kind", "status_seconds"]:
		if not data.has(key):
			push_error("ConstructionConfig: %s is missing '%s'" % [path, key])
	config.dug_kind = StringName(String(data.get("dug_kind", "")))
	config.status_seconds = maxf(float(data.get("status_seconds", 0.0)), 0.0)
	return config

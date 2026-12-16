class_name SaveStore
extends RefCounted
## Reads and writes the save file (user://overlord_save.json). On the web build user://
## is the browser's own storage, so a save stays on that browser.

const PATH := "user://overlord_save.json"

## Set by "Load" before the scene restarts; the new game applies it once and clears it.
static var pending: Dictionary = {}


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


## Writes the save. Returns true on success.
static func write(data: Dictionary, path: String = PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	return true


## The saved Dictionary, or {} when there is no usable file.
static func read(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}

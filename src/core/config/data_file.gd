class_name DataFile
extends RefCounted
## Loads JSON data files (tuning values live in assets/data/, never in code).


## Parses a JSON object from a path. Returns an empty Dictionary and pushes
## an error if the file is missing or is not a JSON object.
static func load_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("DataFile: missing %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("DataFile: %s is not a JSON object" % path)
		return {}
	return parsed

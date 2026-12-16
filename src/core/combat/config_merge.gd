class_name ConfigMerge
extends RefCounted
## Shared helper for the M4.5 loaders: a data file is merged over built-in
## spec defaults, so a missing key falls back (with an error) and a broken
## file yields pure defaults. Never crashes.


## Loads `path` over `defaults`. Logs an error for a missing file, a non-object
## file or any default key absent from the file. Returns a deep copy.
static func load_over(path: String, defaults: Dictionary) -> Dictionary:
	var loaded: Dictionary = DataFile.load_dict(path)
	return merge_text_free(loaded, defaults, path)


## Parses JSON text over `defaults` (same fallback rules).
static func from_text(text: String, defaults: Dictionary, label: String = "text") -> Dictionary:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("ConfigMerge: %s is not a JSON object" % label)
		return defaults.duplicate(true)
	return merge_text_free(parsed, defaults, label)


## Deep-merges `loaded` over `defaults`; defaults missing from `loaded` log an error.
static func merge_text_free(loaded: Dictionary, defaults: Dictionary, label: String, prefix: String = "") -> Dictionary:
	var out: Dictionary = defaults.duplicate(true)
	if loaded.is_empty() and prefix == "":
		return out
	for key: Variant in defaults:
		if not loaded.has(key):
			push_error("ConfigMerge: %s missing key '%s%s', using default" % [label, prefix, key])
	for key: Variant in loaded:
		if String(key).begins_with("_"):
			continue
		if out.get(key) is Dictionary and loaded[key] is Dictionary and defaults.get(key) is Dictionary and not (defaults[key] as Dictionary).is_empty():
			out[key] = merge_text_free(loaded[key], defaults[key], label, "%s%s." % [prefix, key])
		else:
			out[key] = loaded[key]
	return out

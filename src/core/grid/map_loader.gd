class_name MapLoader
extends RefCounted
## Reads map text files: one line per row, one symbol per cell
## (symbols come from the TileCatalog). Blank trailing lines are ignored.


## Parses map text. Returns {"map": MapData or null, "error": String};
## error is empty on success.
static func parse(text: String, catalog: TileCatalog) -> Dictionary:
	var rows: PackedStringArray = []
	for line: String in text.replace("\r", "").split("\n"):
		if not line.is_empty():
			rows.append(line)
	if rows.is_empty():
		return _fail("map is empty")
	var map_width: int = rows[0].length()
	var map := MapData.new(map_width, rows.size())
	for y: int in rows.size():
		var row: String = rows[y]
		if row.length() != map_width:
			return _fail("row %d has %d cells, expected %d" % [y, row.length(), map_width])
		for x: int in map_width:
			var kind: StringName = catalog.id_for_symbol(row[x])
			if kind == &"":
				return _fail("unknown symbol '%s' at row %d, column %d" % [row[x], y, x])
			map.set_kind(Vector2i(x, y), kind)
	return {"map": map, "error": ""}


## Loads and parses a map file from a res:// or user:// path.
static func load_file(path: String, catalog: TileCatalog) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _fail("file not found: %s" % path)
	return parse(FileAccess.get_file_as_string(path), catalog)


static func _fail(message: String) -> Dictionary:
	return {"map": null, "error": message}

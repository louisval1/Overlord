class_name TileCatalog
extends RefCounted
## Tile kind definitions loaded from data (assets/data/tiles.json).
##
## Each kind has a symbol (used in map files), a display name, a height in
## metres, a placeholder colour and flags. Pure data: no nodes, safe in tests.

## Kind id -> definition Dictionary, in file order.
var _defs: Dictionary = {}
## Map-file symbol -> kind id.
var _by_symbol: Dictionary = {}


## Builds a catalog from JSON text. Returns null and pushes an error if the
## text is not a valid tile definition file.
static func from_json_text(text: String) -> TileCatalog:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("kinds"):
		push_error("TileCatalog: JSON has no 'kinds' object")
		return null
	var catalog := TileCatalog.new()
	var kinds: Dictionary = (parsed as Dictionary)["kinds"]
	for id: String in kinds:
		var def: Dictionary = kinds[id]
		var symbol: String = def.get("symbol", "")
		if symbol.length() != 1:
			push_error("TileCatalog: kind '%s' needs a one-character symbol" % id)
			return null
		if catalog._by_symbol.has(symbol):
			push_error("TileCatalog: symbol '%s' used twice" % symbol)
			return null
		catalog._defs[StringName(id)] = def
		catalog._by_symbol[symbol] = StringName(id)
	return catalog


## Loads a catalog from a res:// or user:// path.
static func load_file(path: String) -> TileCatalog:
	return from_json_text(FileAccess.get_file_as_string(path))


## All kind ids, in file order.
func kind_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _defs:
		ids.append(id)
	return ids


## True if the catalog defines this kind.
func has_kind(id: StringName) -> bool:
	return _defs.has(id)


## Kind id for a map-file symbol, or &"" if unknown.
func id_for_symbol(symbol: String) -> StringName:
	return _by_symbol.get(symbol, &"")


## Height in metres of a kind's block.
func height_of(id: StringName) -> float:
	return float(_def(id).get("height", 1.0))


## Placeholder colour of a kind.
func color_of(id: StringName) -> Color:
	return Color.from_string(String(_def(id).get("color", "#FF00FF")), Color.MAGENTA)


## Player-facing name of a kind.
func display_name(id: StringName) -> String:
	return String(_def(id).get("display_name", String(id)))


## True if the kind blocks movement (rock of any sort).
func is_solid(id: StringName) -> bool:
	return bool(_def(id).get("solid", true))


## True if workers can dig the kind (used from Milestone 2).
func is_diggable(id: StringName) -> bool:
	return bool(_def(id).get("diggable", false))


## Definition of a kind; an empty Dictionary (so callers fall back to safe
## defaults) for an id the catalog does not know.
## Model paths for the kind (glTF tiles, 1 m footprint, base at y = 0); empty = draw a placeholder block.
func art_of(id: StringName) -> Array:
	return _def(id).get("art", [])


## 0..1 darkness laid over a kind's art (tiles.json "shade"; 0 = none), so undug rock reads darker.
func shade_of(id: StringName) -> float:
	return clampf(float(_def(id).get("shade", 0.0)), 0.0, 0.8)


func _def(id: StringName) -> Dictionary:
	return _defs.get(id, {})


## 0..0.5 warm brightening laid over a kind's art (tiles.json "glow"; 0 = none), so dug floors read as candle-lit.
func glow_of(id: StringName) -> float:
	return clampf(float(_def(id).get("glow", 0.0)), 0.0, 0.5)

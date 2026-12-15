class_name FurnitureCatalog
extends RefCounted
## Furniture definitions loaded from assets/data/furniture.json. A bad file
## logs an error and yields an empty (safe) catalog; unknown ids return null.

const PATH := "res://assets/data/furniture.json"

var _pieces: Dictionary = {} # StringName -> FurniturePiece
var _by_zone: Dictionary = {} # StringName -> Array[FurniturePiece]
var _texts: Dictionary = {}


## Builds a catalog from JSON text. Never null: invalid input gives an empty catalog.
static func from_json_text(text: String) -> FurnitureCatalog:
	var catalog := FurnitureCatalog.new()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or not ((parsed as Dictionary).get("zone_types", null) is Dictionary):
		push_error("FurnitureCatalog: JSON has no 'zone_types' object")
		return catalog
	var data: Dictionary = parsed
	var texts: Variant = data.get("reason_texts", {})
	catalog._texts = texts if texts is Dictionary else {}
	var zones: Dictionary = data["zone_types"]
	for zone_id: String in zones:
		var zdef: Variant = zones[zone_id]
		var list: Variant = (zdef as Dictionary).get("pieces", []) if zdef is Dictionary else []
		if not (list is Array):
			push_error("FurnitureCatalog: zone '%s' has no pieces array" % zone_id)
			continue
		for entry: Variant in list:
			var piece: FurniturePiece = FurniturePiece.from_dict(StringName(zone_id), entry) if entry is Dictionary else null
			if piece == null or catalog._pieces.has(piece.id):
				push_error("FurnitureCatalog: invalid or duplicate piece in zone '%s'" % zone_id)
				continue
			catalog._pieces[piece.id] = piece
			if not catalog._by_zone.has(piece.zone_type):
				catalog._by_zone[piece.zone_type] = []
			(catalog._by_zone[piece.zone_type] as Array).append(piece)
	return catalog


## Loads from a res:// path; a missing file logs an error and gives an empty catalog.
static func load_file(path: String = PATH) -> FurnitureCatalog:
	if not FileAccess.file_exists(path):
		push_error("FurnitureCatalog: missing %s" % path)
		return FurnitureCatalog.new()
	return from_json_text(FileAccess.get_file_as_string(path))


## The piece, or null.
func get_piece(id: StringName) -> FurniturePiece:
	return _pieces.get(id, null)


func has_piece(id: StringName) -> bool:
	return _pieces.has(id)


## Pieces placeable in a zone type, in file order.
func pieces_for_zone(zone_type: StringName) -> Array[FurniturePiece]:
	var out: Array[FurniturePiece] = []
	for p: FurniturePiece in _by_zone.get(zone_type, []):
		out.append(p)
	return out


## Required pieces of a zone type.
func required_for_zone(zone_type: StringName) -> Array[FurniturePiece]:
	var out: Array[FurniturePiece] = []
	for p: FurniturePiece in pieces_for_zone(zone_type):
		if p.required:
			out.append(p)
	return out


## Player-facing text for a reason code; args fill a single %s. "" if unknown.
func reason_text(reason: StringName, args: Array = []) -> String:
	var t: String = String(_texts.get(String(reason), ""))
	if args.is_empty() or t.find("%s") < 0:
		return t
	return t % str(args[0])

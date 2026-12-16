class_name FurniturePiece
extends RefCounted
## One furniture definition from assets/data/furniture.json
## (design/zones-and-furniture.md section 2). Pure data.

var id: StringName = &""
var display_name: String = ""
var zone_type: StringName = &""
var glb: String = ""
## Footprint in tiles at rotation 0 (width, depth).
var size := Vector2i(1, 1)
var coin: int = 0
var supplies: int = 0
## What a built piece contributes, e.g. {"beds": 1}.
var adds: Dictionary = {}
var required: bool = false
## Piece id that must already exist in the same zone ("" = none).
var needs: StringName = &""
var build_seconds: float = 6.0
## Panel text shown (red) while a required piece is not built, e.g. "No bunk: place one".
var missing_text: String = ""
## Looks only.
var decor: bool = false
## Blocks walking once built (tables, chests). Beds, benches and chairs are usable and stay walkable.
var solid: bool = false
## The raw data entry, for per-piece keys read by a feature (recreation_per_minute,
## slot_kinds, max_per_zone, training_for ...) so data is not hardcoded here.
var data: Dictionary = {}


## Builds a piece from a data dictionary; null if id or size is invalid.
static func from_dict(zone: StringName, d: Dictionary) -> FurniturePiece:
	var sz: Variant = d.get("size", null)
	if String(d.get("id", "")) == "" or not (sz is Array) or (sz as Array).size() != 2:
		return null
	var w: int = int((sz as Array)[0])
	var h: int = int((sz as Array)[1])
	if w < 1 or h < 1:
		return null
	var piece := FurniturePiece.new()
	piece.id = StringName(String(d["id"]))
	piece.display_name = String(d.get("display_name", String(piece.id)))
	piece.zone_type = zone
	piece.glb = String(d.get("glb", ""))
	piece.size = Vector2i(w, h)
	piece.coin = maxi(int(d.get("coin", 0)), 0)
	piece.supplies = maxi(int(d.get("supplies", 0)), 0)
	var adds: Variant = d.get("adds", {})
	piece.adds = adds if adds is Dictionary else {}
	piece.required = bool(d.get("required", false))
	piece.needs = StringName(String(d.get("needs", "")))
	piece.build_seconds = maxf(float(d.get("build_seconds", 6.0)), 0.0)
	piece.missing_text = String(d.get("missing_text", ""))
	piece.decor = bool(d.get("decor", false))
	piece.solid = bool(d.get("solid", false))
	piece.data = d.duplicate(true)
	return piece

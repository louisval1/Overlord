class_name FurniturePalette
extends RefCounted
## Palette rows for a zone type (design/zones-and-furniture.md section 3 step 3).
## Pure logic: each row is a Dictionary
## {piece: FurniturePiece, id, display_name, coin, supplies, required, needs_name,
##  disabled: bool, reason: String}. Reason texts come from furniture.json.

var _catalog: FurnitureCatalog
var _registry: FurnitureRegistry
var _wallet: Wallet


func _init(catalog: FurnitureCatalog, registry: FurnitureRegistry, wallet: Wallet) -> void:
	_catalog = catalog
	_registry = registry
	_wallet = wallet


## Rows for the zone type in file order. room_id (-1 = unknown) lets "needs
## piece" be checked against that zone's placed pieces; affordability is
## always checked against the wallet now.
func piece_palette_for(zone_type_id: StringName, room_id: int = -1) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for p: FurniturePiece in _catalog.pieces_for_zone(zone_type_id):
		var reason: String = ""
		var needs_name: String = ""
		if p.needs != &"":
			var needed_piece: FurniturePiece = _catalog.get_piece(p.needs)
			needs_name = needed_piece.display_name if needed_piece != null else String(p.needs)
		if p.needs != &"" and room_id >= 0 and not _registry.room_has_piece(room_id, p.needs):
			var needed: FurniturePiece = _catalog.get_piece(p.needs)
			reason = _catalog.reason_text(&"needs_piece", [needed.display_name if needed != null else String(p.needs)])
		elif not _wallet.can_afford(p.coin):
			reason = _catalog.reason_text(&"cannot_afford", [p.coin])
		elif not _wallet.can_afford_supplies(p.supplies):
			reason = _catalog.reason_text(&"cannot_afford_supplies", [p.supplies])
		rows.append({"piece": p, "id": p.id, "display_name": p.display_name, "coin": p.coin,
			"supplies": p.supplies, "required": p.required, "needs_name": needs_name, "disabled": reason != "", "reason": reason})
	return rows

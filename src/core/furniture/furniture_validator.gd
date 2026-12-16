class_name FurnitureValidator
extends RefCounted
## Placement rules for furniture (design/zones-and-furniture.md "Placement rules").
## Checks run in this order and the first failure wins:
## unknown_piece, not_in_zone_type, zone_not_built, out_of_zone, overlap,
## needs_piece, cannot_afford, cannot_afford_supplies.


## Validates placing piece_id in `room` (null = no zone there) at origin/rotation.
static func validate(piece_id: StringName, room: PlacedRoom, origin: Vector2i, rotation: int,
		catalog: FurnitureCatalog, registry: FurnitureRegistry, wallet: Wallet) -> FurnitureResult:
	var piece: FurniturePiece = catalog.get_piece(piece_id)
	if piece == null:
		return _fail(catalog, &"unknown_piece")
	var res := FurnitureResult.new()
	res.coin_cost = piece.coin
	res.supplies_cost = piece.supplies
	if room == null or room.type_id != piece.zone_type:
		return _fail(catalog, &"not_in_zone_type", [], res)
	if not room.is_complete():
		return _fail(catalog, &"zone_not_built", [], res)
	var rect := Rect2i(origin, FurnitureFootprint.size_for(piece.size, rotation))
	for cell: Vector2i in RoomCells.of(rect):
		if not room.rect.has_point(cell):
			return _fail(catalog, &"out_of_zone", [], res)
	for cell: Vector2i in RoomCells.of(rect):
		if registry.at_cell(cell) != null:
			return _fail(catalog, &"overlap", [], res)
	if piece.needs != &"" and not registry.room_has_piece(room.id, piece.needs):
		var needed: FurniturePiece = catalog.get_piece(piece.needs)
		var nname: String = needed.display_name if needed != null else String(piece.needs)
		return _fail(catalog, &"needs_piece", [nname], res)
	var limit: int = int(piece.data.get("max_per_zone", 0))
	if limit > 0:
		var have: int = 0
		for item: PlacedFurniture in registry.by_room(room.id):
			if item.piece_id == piece.id:
				have += 1
		if have >= limit:
			return _fail(catalog, &"max_per_zone", [limit], res)
	if not wallet.can_afford(piece.coin):
		return _fail(catalog, &"cannot_afford", [piece.coin], res)
	if not wallet.can_afford_supplies(piece.supplies):
		return _fail(catalog, &"cannot_afford_supplies", [piece.supplies], res)
	res.ok = true
	return res


static func _fail(catalog: FurnitureCatalog, reason: StringName, args: Array = [], res: FurnitureResult = null) -> FurnitureResult:
	var r: FurnitureResult = res if res != null else FurnitureResult.new()
	r.ok = false
	r.reason = reason
	r.text = catalog.reason_text(reason, args)
	return r

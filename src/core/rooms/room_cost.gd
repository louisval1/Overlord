class_name RoomCost
extends RefCounted
## Room price and refund (design-bible A6). Values come from data.


## Price of a room: cost_per_tile x tile count (0 for unknown types).
static func cost_of(catalog: RoomCatalog, type_id: StringName, rect: Rect2i) -> int:
	var area: Rect2i = rect.abs()
	return catalog.cost_per_tile(type_id) * area.size.x * area.size.y


## Supplies price of a room: supplies_per_tile x tile count (0 for unknown types).
static func supplies_of(catalog: RoomCatalog, type_id: StringName, rect: Rect2i) -> int:
	var area: Rect2i = rect.abs()
	return catalog.supplies_per_tile(type_id) * area.size.x * area.size.y


## Refund for removing a room: price_paid x refund_rate, rounded down.
static func refund_of(price_paid: int, refund_rate: float) -> int:
	return maxi(floori(float(price_paid) * clampf(refund_rate, 0.0, 1.0) + 0.000001), 0)

class_name TrapRules
extends RefCounted
## Placement rules for traps (design/m45-intruders-and-command.md section 5,
## story M45-S04). A trap needs a dug, walkable corridor cell: not rock, not
## inside any placed zone (built or not), with no unbuilt or broken barrier on
## any of its four edges, and no other trap. Reasons: unknown_kind, out_of_map,
## rock, not_walkable, in_zone, barrier_edge, occupied, no_funds.

var _map: MapData
var _tiles: TileCatalog
var _catalog: TrapCatalog
var _rooms: RoomRegistry
var _barriers: BarrierRegistry
var _nav: NavGrid


## `rooms`, `barriers` and `nav` are optional (the checks they feed are skipped).
func _init(map: MapData, tiles: TileCatalog, catalog: TrapCatalog, rooms: RoomRegistry = null,
		barriers: BarrierRegistry = null, nav: NavGrid = null) -> void:
	_map = map
	_tiles = tiles
	_catalog = catalog
	_rooms = rooms
	_barriers = barriers
	_nav = nav


## Reason a trap of `kind` cannot go on `cell` (ignoring money and other traps), &"" if it can.
func cell_reason(kind: StringName, cell: Vector2i) -> StringName:
	if not _catalog.has_kind(kind):
		return &"unknown_kind"
	if not _map.in_bounds(cell):
		return &"out_of_map"
	if _tiles.is_solid(_map.get_kind(cell)):
		return &"rock"
	if _nav != null and not _nav.is_walkable(cell):
		return &"not_walkable"
	if _rooms != null and _rooms.is_occupied(cell):
		return &"in_zone"
	if _barriers != null:
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var rec: BarrierRecord = _barriers.at_edge(cell, cell + step)
			if rec != null and (not rec.built or rec.state == BarrierRecord.STATE_BROKEN or rec.state == BarrierRecord.STATE_RUBBLE):
				return &"barrier_edge"
	return &""

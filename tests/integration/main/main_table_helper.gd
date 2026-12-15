class_name MainTableHelper
extends RefCounted
## Test helper (Z6): hiring needs a complete Table zone with a BUILT map table.
## Places both through the real services and registries of the running main
## scene, then finishes them (no build jobs), so tests can hire Runners.

## Table zone rectangle inside the start cavern.
const TABLE_RECT := Rect2i(29, 5, 3, 3)
const MAP_TABLE := &"map_table"


## Places and completes the Table zone and its built map table. Returns the room.
static func place_table_and_map_table(main: Node) -> PlacedRoom:
	var catalog: RoomCatalog = main._service.room_catalog()
	var table_id: StringName = catalog.command_center_id()
	assert(main._service.try_place(table_id, TABLE_RECT).ok, "table zone must be placeable")
	var room: PlacedRoom = main._registry.room_at(TABLE_RECT.position)
	room.build_all()
	var res: FurnitureResult = main.furniture_service().try_place(MAP_TABLE, room.id, TABLE_RECT.position, 0)
	assert(res.ok, "map table must be placeable")
	main.furniture_registry().mark_built(res.item.id)
	# The room is finished by hand: drop the build jobs placement queued so the
	# board only holds what the test itself designates.
	var board: JobBoard = main.debug_board()
	for job: Job in board.with_status(Job.OPEN) + board.with_status(Job.CLAIMED):
		board.cancel(job.id)
	return room

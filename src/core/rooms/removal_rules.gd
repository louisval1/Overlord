class_name RemovalRules
extends RefCounted
## Whether a room may be removed.


## Returns {"ok": bool, "reason": StringName}. Reasons: &"unknown_room",
## &"not_removable" (e.g. the Guildmaster's Office); &"" when ok.
static func can_remove(room_id: int, registry: RoomRegistry, catalog: RoomCatalog) -> Dictionary:
	var room: PlacedRoom = registry.get_room(room_id)
	if room == null:
		return {"ok": false, "reason": &"unknown_room"}
	# An unfinished Table is removable; a finished one is not.
	if room.is_complete() and not catalog.is_removable(room.type_id):
		return {"ok": false, "reason": &"not_removable"}
	return {"ok": true, "reason": &""}

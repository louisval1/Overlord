class_name HoldingService
extends RefCounted
## Captive slots and escape rolls (design/m45-intruders-and-command.md section 8,
## story M45-S10). Slots come only from BUILT furniture (HoldingConfig.slots per
## piece) in complete holding zones whose required pieces (the cell door) are
## built. A captive goes to the nearest free slot; with none it is tied where it
## fell (red alert). Escape rolls use the injected CombatRng.

## A captive was tied in place for lack of a slot (red alert).
signal red_alert(captive: Captive)
signal captive_added(captive: Captive)
signal captive_released(captive: Captive)
## A captive slipped free; the caller turns it into a fleeing intruder.
signal captive_escaped(captive: Captive)

var _config: HoldingConfig
var _rooms: RoomRegistry
var _furniture: FurnitureRegistry
var _rng: CombatRng
var _captives: Dictionary = {} # intruder id -> Captive
var _roll_acc: float = 0.0


func _init(config: HoldingConfig, rooms: RoomRegistry, furniture: FurnitureRegistry, rng: CombatRng) -> void:
	_config = config
	_rooms = rooms
	_furniture = furniture
	_rng = rng


## True when the zone is complete and every required piece (cell door) is built.
func is_active(room: PlacedRoom) -> bool:
	if room == null or room.type_id != _config.zone_id or not room.is_complete():
		return false
	var built: Dictionary = {}
	for item: PlacedFurniture in _furniture.by_room(room.id):
		if item.built:
			built[item.piece_id] = int(built.get(item.piece_id, 0)) + 1
	for piece: String in ["cell_door", "cot", "shackle_post", "interrogation_chair"]:
		if int(built.get(StringName(piece), 0)) < _config.required_count(StringName(piece)):
			return false
	return true


## All slots now available: Array of {cell, piece_id, room_id}, in placement order.
func slot_list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for room: PlacedRoom in _rooms.rooms_of_type(_config.zone_id):
		if not is_active(room):
			continue
		for item: PlacedFurniture in _furniture.by_room(room.id):
			if not item.built:
				continue
			var cells: Array[Vector2i] = item.cells()
			for i: int in mini(_config.slots(item.piece_id), cells.size()):
				out.append({"cell": cells[i], "piece_id": item.piece_id, "room_id": room.id})
	return out


## Total slots (0 without a built cell door).
func total_slots() -> int:
	return slot_list().size()


## Slots held by a captive.
func used_slots() -> int:
	var n: int = 0
	for c: Captive in _captives.values():
		n += 1 if c.is_slotted() else 0
	return n


## Captives held in one zone (the panel's "used"): slotted ones plus those tied
## in place on one of its cells.
func captives_in_room(room_id: int) -> int:
	var n: int = 0
	for c: Captive in _captives.values():
		if c.room_id == room_id:
			n += 1
		elif not c.is_slotted():
			var room: PlacedRoom = _rooms.room_at(c.cell)
			n += 1 if room != null and room.id == room_id else 0
	return n


## Takes a captive at `cell`: nearest free slot, else tied where it fell (red_alert).
## Returns the Captive (the existing one if the id is already held).
func capture(intruder_id: int, type_id: StringName, cell: Vector2i) -> Captive:
	if _captives.has(intruder_id):
		return _captives[intruder_id]
	var c := Captive.new()
	c.intruder_id = intruder_id
	c.type_id = type_id
	c.cell = cell
	_captives[intruder_id] = c
	if not _assign(c, slot_list()):
		red_alert.emit(c)
	captive_added.emit(c)
	return c


## Frees a captive's slot and forgets it (ransom, recruit, execution, release).
## False when the id is not held.
func release(intruder_id: int) -> bool:
	var c: Captive = _captives.get(intruder_id, null)
	if c == null:
		return false
	_captives.erase(intruder_id)
	captive_released.emit(c)
	return true


## The held captive for an intruder id, or null.
func captive(intruder_id: int) -> Captive:
	return _captives.get(intruder_id, null)


## All held captives in id order.
func captives() -> Array[Captive]:
	var out: Array[Captive] = []
	var ids: Array = _captives.keys()
	ids.sort()
	for id: Variant in ids:
		out.append(_captives[id])
	return out


## Re-checks slots after furniture changed: captives on vanished slots are tied in
## place (red_alert), tied ones take newly free slots.
func refresh() -> void:
	var slots: Array[Dictionary] = slot_list()
	var valid: Dictionary = {}
	for s: Dictionary in slots:
		valid[s["cell"]] = true
	for c: Captive in captives():
		if c.is_slotted() and not valid.has(c.slot_cell):
			c.slot_cell = Captive.NO_SLOT
			c.piece_id = &""
			c.room_id = -1
			red_alert.emit(c)
	for c: Captive in captives():
		if not c.is_slotted():
			_assign(c, slots)


## Advances time: ages captives and rolls escapes every escape_roll_hours.
## Returns the captives that escaped (already removed; captive_escaped emitted).
func advance_hours(hours: float) -> Array[Captive]:
	var escaped: Array[Captive] = []
	refresh()
	for c: Captive in _captives.values():
		c.days_held += hours / 24.0
	_roll_acc += maxf(hours, 0.0)
	while _roll_acc >= _config.escape_roll_hours:
		_roll_acc -= _config.escape_roll_hours
		for c: Captive in captives():
			var p: float = _config.escape_per_hour(c.piece_id) if c.is_slotted() else _config.unslotted_escape_per_hour
			if p > 0.0 and _rng.chance(p):
				_captives.erase(c.intruder_id)
				escaped.append(c)
				captive_escaped.emit(c)
	return escaped


## The free slot ({cell, piece_id, room_id}) nearest to `from`, or {} when none is free.
func nearest_free_slot(from: Vector2i) -> Dictionary:
	return _nearest_free(from, slot_list())


func _assign(c: Captive, slots: Array[Dictionary]) -> bool:
	var best: Dictionary = _nearest_free(c.cell, slots)
	if best.is_empty():
		return false
	c.slot_cell = best["cell"]
	c.piece_id = best["piece_id"]
	c.room_id = best["room_id"]
	return true


func _nearest_free(from: Vector2i, slots: Array[Dictionary]) -> Dictionary:
	var taken: Dictionary = {}
	for other: Captive in _captives.values():
		if other.is_slotted():
			taken[other.slot_cell] = true
	var best: Dictionary = {}
	var best_d: int = -1
	for s: Dictionary in slots:
		if taken.has(s["cell"]):
			continue
		var d: Vector2i = (s["cell"] as Vector2i) - from
		var dist: int = d.x * d.x + d.y * d.y
		if best_d < 0 or dist < best_d:
			best_d = dist
			best = s
	return best

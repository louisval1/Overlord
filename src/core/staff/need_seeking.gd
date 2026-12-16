class_name NeedSeeking
extends RefCounted
## Need seeking (spec: design/m4-economy-and-needs.md section 6, M4-S08).
## A hungry Runner (Food < food_seek_below) walks to the nearest Kitchen with
## a free seat, eats for meal_supplies, and goes back to work; a tired Runner
## (Rest < rest_seek_below) sleeps in the nearest Bunks with a free bed, else
## in place at sleep_in_place_mult. Food before Rest. A failed attempt (no
## Kitchen, no free seat, no route, no Supplies) retries after retry_hours
## and the Runner keeps working. Lamps in the Kitchen or Bunks speed eating
## and sleeping (LampLight). Pure logic, driven by StaffController: it never touches
## jobs; the controller releases the job when begin() returns true.

class _Session:
	var kind: StringName = &"" # &"food", &"rest" or &"fun"
	var room_id: int = -1 # -1 = sleeping in place
	var path: Array[Vector2i] = []
	var path_index: int = 0
	var step_ticks: int = 0
	var progress: float = 0.0 # eating progress in ticks, scaled by the lamp bonus
	var slot_cell: Vector2i = Vector2i.ZERO # reserved bed/seat cell (room_id != -1)
	var fun_ticks: int = 0 # ticks spent unwinding so far
	var social_ticks: int = 0 # of those, ticks with another Runner at the same room

var _needs: Needs
var _registry: RoomRegistry
var _room_catalog: RoomCatalog
var _nav: NavGrid
var _wallet: Wallet
var _staff: StaffConfig
var _economy: EconomyConfig
var _light: LampLight
var _ticks_per_cell: int
var _eat_ticks: int
var _retry_ticks: int
var _sessions: Dictionary = {} # member id -> _Session
var _retry_food: Dictionary = {} # member id -> tick
var _retry_rest: Dictionary = {}
var _retry_fun: Dictionary = {}
var _tps: int = 10
## Floors (set by the game): Barge plank in Bunks speeds sleep by 10 percent.
var floor_painter: FloorPainter
var _reserved: Dictionary = {} # room id -> {slot cell -> member id} (GT-01, design/gate-tuning.md E)


## Binds the parts. `ticks_per_cell` comes from the controller.
func _init(needs: Needs, registry: RoomRegistry, room_catalog: RoomCatalog, nav: NavGrid, wallet: Wallet,
		staff: StaffConfig, economy: EconomyConfig, ticks_per_second: int, ticks_per_day: int, ticks_per_cell: int) -> void:
	_needs = needs
	_registry = registry
	_room_catalog = room_catalog
	_nav = nav
	_wallet = wallet
	_staff = staff
	_economy = economy
	_light = LampLight.new(economy, registry, room_catalog)
	_ticks_per_cell = maxi(ticks_per_cell, 1)
	_tps = maxi(ticks_per_second, 1)
	_eat_ticks = maxi(ceili(staff.eat_seconds * float(ticks_per_second) - 1e-6), 1)
	_retry_ticks = maxi(roundi(staff.retry_hours * float(ticks_per_day) / 24.0), 1)


## True while the member runs a seeking session (walking, eating, sleeping).
func is_busy(member_id: int) -> bool:
	return _sessions.has(member_id)


## Drops every bed / seat reservation of a room (the zone was deleted). Sessions
## heading there abort on their next step (the room no longer exists).
func release_room(room_id: int) -> void:
	_reserved.erase(room_id)


## Seats or beds in use in a room.
func occupied(room_id: int) -> int:
	var cells: Dictionary = _reserved.get(room_id, {})
	return cells.size()


## Bed/seat cells of a room: from BUILT furniture only (Z4), complete rooms only.
func slot_cells(room: PlacedRoom) -> Array[Vector2i]:
	return _room_catalog.slot_cells(room)


## Cell reserved by a member in a room, or null-like (-1,-1) when none.
func reserved_cell(member_id: int) -> Vector2i:
	var s: _Session = _sessions.get(member_id, null)
	if s == null or s.room_id == -1:
		return Vector2i(-1, -1)
	return s.slot_cell


## Drops a member's session and reservation (Runner removed).
func release_member(member_id: int) -> void:
	var s: _Session = _sessions.get(member_id, null)
	if s != null:
		_release(s, member_id)
		_sessions.erase(member_id)


## Seats or beds a room has: built furniture with adds.beds / adds.seats; 0 when
## the room is incomplete or its required piece is not built.
func slots(room: PlacedRoom) -> int:
	return slot_cells(room).size()


## True if a Runner holds a bed or seat on one of the furniture item's cells
## (wire to FurnitureService.removal_blocker).
func is_in_use(item: PlacedFurniture) -> bool:
	var taken: Dictionary = _reserved.get(item.room_id, {})
	for cell: Vector2i in item.cells():
		if taken.has(cell):
			return true
		# A solid piece (table) is used from the free tile beside it.
		if _room_catalog.is_solid_piece(item.piece_id):
			for d: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
				if taken.has(cell + d):
					return true
	return false


## Ticks one meal takes in a lit room.
func eat_ticks() -> int:
	return _eat_ticks


## Fractional offset toward the next path cell while walking to a room.
func walk_offset(member_id: int) -> Vector2:
	var s: _Session = _sessions.get(member_id, null)
	if s == null or s.path_index + 1 >= s.path.size():
		return Vector2.ZERO
	return Vector2(s.path[s.path_index + 1] - s.path[s.path_index]) * (float(s.step_ticks) / float(_ticks_per_cell))


## Decides whether an idle or working member starts seeking now. Returns true
## when a session started (the controller must release the member's job and
## set the state from state_of()). Food is considered before Rest.
func begin(member: StaffMember, tick: int) -> bool:
	if _sessions.has(member.id) or member.asleep:
		return false
	if _needs.is_hungry(member) and tick >= int(_retry_food.get(member.id, 0)):
		if _start_food(member):
			return true
		_retry_food[member.id] = tick + _retry_ticks
		member.meal_failed_today = true # costs Loyalty at day change (gate-tuning F)
	if _needs.is_tired(member) and tick >= int(_retry_rest.get(member.id, 0)):
		if _start_rest(member):
			return true
		_retry_rest[member.id] = tick + _retry_ticks
	if _needs.recreation_enabled() and tick >= int(_retry_fun.get(member.id, 0)):
		var forced: bool = member.recreation < _staff.recreation_seek_below
		var idle_want: bool = member.state == StaffMember.IDLE and member.recreation < _staff.recreation_idle_seek_below
		if forced or idle_want:
			if _start_fun(member):
				return true
			_retry_fun[member.id] = tick + _retry_ticks
			if forced:
				member.no_unwind_today = true # costs Loyalty at day change (recreation.md 2)
	return false


## Kind of the member's running session, &"food" or &"rest" (&"" if none).
func kind_of(member_id: int) -> StringName:
	var s: _Session = _sessions.get(member_id, null)
	return s.kind if s != null else &""


## Member state for its session (SEEKING, EATING or SLEEPING).
func state_of(member_id: int) -> StringName:
	var s: _Session = _sessions.get(member_id, null)
	if s == null:
		return StaffMember.IDLE
	if s.path_index + 1 < s.path.size():
		return StaffMember.SEEKING
	if s.kind == &"fun":
		return StaffMember.UNWINDING
	return StaffMember.EATING if s.kind == &"food" else StaffMember.SLEEPING


## Advances one tick. Returns true while the session continues; false when it
## ended (member is then idle where it stands).
func step(member: StaffMember, tick: int) -> bool:
	var s: _Session = _sessions.get(member.id, null)
	if s == null:
		return false
	if s.room_id != -1 and _registry.get_room(s.room_id) == null:
		return _abort(member, tick, s) # room removed
	if s.path_index + 1 < s.path.size():
		return _walk(member, tick, s)
	if s.kind == &"food":
		return _eat(member, s)
	if s.kind == &"fun":
		return _unwind(member, s)
	return _sleep(member, s)


func _walk(member: StaffMember, tick: int, s: _Session) -> bool:
	var next: Vector2i = s.path[s.path_index + 1]
	if not _nav.is_walkable(next):
		return _abort(member, tick, s)
	s.step_ticks += 1
	if s.step_ticks < _ticks_per_cell:
		return true
	s.step_ticks = 0
	s.path_index += 1
	member.cell = next
	if s.path_index + 1 >= s.path.size() and s.kind == &"food" and not _wallet.spend_supplies(_economy.meal_supplies):
		return _abort(member, tick, s) # Supplies ran out on the way
	return true


func _eat(member: StaffMember, s: _Session) -> bool:
	s.progress += _mult(s.room_id)
	if s.progress + 1e-6 < float(_eat_ticks):
		return true
	_needs.eat(member)
	_end(member, s)
	return false


func _sleep(member: StaffMember, s: _Session) -> bool:
	var rate: float = _staff.sleep_in_place_mult if s.room_id == -1 else _mult(s.room_id)
	if s.room_id != -1 and floor_painter != null:
		rate *= floor_painter.rest_multiplier(_registry.get_room(s.room_id), s.slot_cell) # plank under the bunks
	member.asleep = true # Rest does not decay while asleep
	_needs.sleep_tick(member, 1, rate)
	if member.asleep:
		return true
	_end(member, s)
	return false


func _unwind(member: StaffMember, s: _Session) -> bool:
	s.fun_ticks += 1
	var rate: float = _staff.recreation_per_second
	var room: PlacedRoom = _registry.get_room(s.room_id)
	if room != null:
		rate = _room_catalog.recreation_rate_at(room, s.slot_cell, rate)
	member.recreation = minf(member.recreation + rate / float(_tps), _staff.need_max)
	if _others_unwinding_in(s.room_id, member.id):
		s.social_ticks += 1
	var over_time: bool = float(s.fun_ticks) >= _staff.recreation_max_break_seconds * float(_tps)
	if member.recreation < _staff.recreation_break_until and not over_time:
		return true
	if float(s.social_ticks) >= _staff.social_overlap_seconds * float(_tps):
		member.social_today = true # a good laugh with a mate: +1 Loyalty at day change
	_end(member, s)
	return false


func _others_unwinding_in(room_id: int, member_id: int) -> bool:
	for other_id: int in _sessions:
		var o: _Session = _sessions[other_id]
		if other_id != member_id and o.kind == &"fun" and o.room_id == room_id and o.path_index + 1 >= o.path.size():
			return true
	return false


func _start_fun(member: StaffMember) -> bool:
	var found: Dictionary = _nearest(member.cell, _staff.recreation_room)
	if found.is_empty():
		return false
	var s := _Session.new()
	s.kind = &"fun"
	s.room_id = int(found["room"])
	s.slot_cell = found["cell"]
	s.path.assign(found["path"])
	_open(member, s)
	return true


func _start_food(member: StaffMember) -> bool:
	if not _wallet.can_afford_supplies(_economy.meal_supplies):
		return false
	var found: Dictionary = _nearest(member.cell, _staff.kitchen_room)
	if found.is_empty():
		return false
	var s := _Session.new()
	s.kind = &"food"
	s.room_id = int(found["room"])
	s.slot_cell = found["cell"]
	s.path.assign(found["path"])
	_open(member, s)
	if s.path.size() == 1 and not _wallet.spend_supplies(_economy.meal_supplies):
		_end(member, s)
		return false
	return true


func _start_rest(member: StaffMember) -> bool:
	var s := _Session.new()
	s.kind = &"rest"
	var found: Dictionary = _nearest(member.cell, _staff.bunks_room)
	if not found.is_empty():
		s.room_id = int(found["room"])
		s.slot_cell = found["cell"]
		s.path.assign(found["path"])
	else:
		s.path.assign([member.cell]) # sleep in place
		member.slept_in_place_today = true # costs Loyalty at day change (gate-tuning F)
	_open(member, s)
	return true


func _open(member: StaffMember, s: _Session) -> void:
	_sessions[member.id] = s
	if s.room_id != -1:
		var cells: Dictionary = _reserved.get(s.room_id, {})
		cells[s.slot_cell] = member.id
		_reserved[s.room_id] = cells


func _end(member: StaffMember, s: _Session) -> void:
	_sessions.erase(member.id)
	_release(s, member.id)
	if s.kind == &"rest":
		member.asleep = false


func _release(s: _Session, member_id: int) -> void:
	if s.room_id == -1 or not _reserved.has(s.room_id):
		return
	var cells: Dictionary = _reserved[s.room_id]
	if int(cells.get(s.slot_cell, -1)) == member_id:
		cells.erase(s.slot_cell)
	if cells.is_empty():
		_reserved.erase(s.room_id)


func _abort(member: StaffMember, tick: int, s: _Session) -> bool:
	_end(member, s)
	if s.kind == &"food":
		member.meal_failed_today = true
	var retry: Dictionary = _retry_food if s.kind == &"food" else (_retry_fun if s.kind == &"fun" else _retry_rest)
	retry[member.id] = tick + _retry_ticks
	return false


## Nearest room of the type that still has a free slot cell, by path length to
## that exact cell; {room, cell, path} or {} when none is reachable. Rooms are
## tried by id order on ties.
func _nearest(from: Vector2i, type_id: StringName) -> Dictionary:
	var best: Dictionary = {}
	var best_len: int = 1 << 30
	for room: PlacedRoom in _registry.complete_rooms_of_type(type_id):
		var taken: Dictionary = _reserved.get(room.id, {})
		for cell: Vector2i in slot_cells(room):
			if taken.has(cell):
				continue
			if absi(cell.x - from.x) + absi(cell.y - from.y) + 1 >= best_len:
				continue
			var path: Array[Vector2i] = []
			if from == cell:
				path.append(from)
			else:
				path = _nav.path(from, cell)
			if path.is_empty() or path.size() >= best_len:
				continue
			best_len = path.size()
			best = {"room": room.id, "cell": cell, "path": path}
	return best


func _mult(room_id: int) -> float:
	return _light.multiplier(room_id)

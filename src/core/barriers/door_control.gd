class_name DoorControl
extends RefCounted
## Per-door controls (design/walls-and-doors.md section 3): mode changes, the
## role list, crew passage and auto-close timing on SimClock ticks. Walls have
## no controls. Intruder rules (tailgating, picking) are M4.5 batch 2.

var _registry: BarrierRegistry
var _catalog: BarrierCatalog
var _seconds_per_tick: float
var _ticks: int = 0
var _open_ids: Dictionary = {} # int -> true, doors that opened for crew


func _init(registry: BarrierRegistry, catalog: BarrierCatalog, ticks_per_second: int = 10) -> void:
	_registry = registry
	_catalog = catalog
	_seconds_per_tick = 1.0 / float(maxi(1, ticks_per_second))


## Follows the sim clock; closes doors whose open window ran out.
func bind_clock(clock: SimClock) -> void:
	clock.tick.connect(advance_ticks)


## Advances the door timers by `count` ticks (also called by the clock).
func advance_ticks(count: int) -> void:
	_ticks += count
	for id: int in _open_ids.keys():
		var rec: BarrierRecord = _registry.get_record(id)
		if rec == null:
			_open_ids.erase(id)
		elif rec.mode != BarrierRecord.MODE_OPEN and _ticks >= rec.open_until_tick:
			_open_ids.erase(id)
			if rec.state == BarrierRecord.STATE_OPEN:
				_registry.set_state(id, BarrierRecord.STATE_CLOSED)
				_registry.door_closed.emit(id)


## Seconds a crew member loses swinging an Auto or Locked door.
func door_swing_delay() -> float:
	return _catalog.control("door_swing_delay_seconds")


## Changes the mode of a door (and its double-door partner). False if it is
## not a door, Broken, the mode is not allowed for the tier, or sealing a
## double door with a broken leaf ("Repair first").
## The tier's default mode (what unsealing returns a door to).
func default_mode_of(rec: BarrierRecord) -> StringName:
	return _catalog.default_mode(rec.tier)


func set_mode(id: int, mode: StringName, source: StringName = &"player") -> bool:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or not rec.is_door() or not _catalog.allowed_modes(rec.tier).has(mode):
		return false
	var leaves: Array[BarrierRecord] = _registry.members(rec)
	for leaf: BarrierRecord in leaves:
		if leaf.state == BarrierRecord.STATE_BROKEN:
			return false
	for leaf: BarrierRecord in leaves:
		var old: StringName = leaf.mode
		if old == mode:
			continue
		leaf.mode = mode
		if leaf.built:
			if mode == BarrierRecord.MODE_OPEN:
				_registry.set_state(leaf.id, BarrierRecord.STATE_OPEN)
			elif old == BarrierRecord.MODE_OPEN:
				_registry.set_state(leaf.id, BarrierRecord.STATE_CLOSED)
		_registry.edge_changed.emit(leaf.cell_a, leaf.cell_b)
		_registry.door_mode_changed.emit(leaf.id, old, mode, source)
	return true


## Replaces the allowed role list (all leaves of the piece).
func set_roles(id: int, roles: Array[StringName]) -> bool:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or not rec.is_door():
		return false
	for leaf: BarrierRecord in _registry.members(rec):
		leaf.roles = roles.duplicate()
		_registry.edge_changed.emit(leaf.cell_a, leaf.cell_b)
	return true


## Copy: mode, role list and crew_may_unbar of a door ({} if not a door).
func snapshot(id: int) -> Dictionary:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or not rec.is_door():
		return {}
	return {"mode": rec.mode, "roles": rec.roles.duplicate(), "crew_may_unbar": rec.crew_may_unbar}


## Paste: applies a snapshot to a door. The mode is skipped when the tier does
## not allow it or the door is broken; roles and the unbar flag always apply.
## Roles the target tier does not list are dropped. False if not a door or empty snapshot.
func apply_snapshot(id: int, snap: Dictionary) -> bool:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or not rec.is_door() or snap.is_empty():
		return false
	set_mode(id, snap["mode"])
	var allowed: Array[StringName] = _catalog.default_roles(rec.tier)
	var roles: Array[StringName] = []
	for role: StringName in snap["roles"]:
		if allowed.has(role):
			roles.append(role)
	set_roles(id, roles)
	set_crew_may_unbar(id, bool(snap["crew_may_unbar"]))
	return true


## Sets the per-door "crew may unbar" flag (default off).
func set_crew_may_unbar(id: int, value: bool) -> void:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec != null:
		for leaf: BarrierRecord in _registry.members(rec):
			leaf.crew_may_unbar = value


## A crew member of `role` tries to unbar a Sealed door: allowed only when the
## door's flag is on and the role is on its list. Switches it to Auto.
func try_crew_unbar(id: int, role: StringName) -> bool:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or rec.mode != BarrierRecord.MODE_SEALED or not rec.crew_may_unbar or not rec.roles.has(role):
		return false
	return set_mode(id, BarrierRecord.MODE_AUTO, &"crew")


## Spec 3.2/3.3 for crew: may `role` cross this barrier? Null (no barrier),
## Foundation, Broken doors and Rubble pass everyone; closed walls and Sealed
## doors nobody; Open doors everyone; Auto and Locked only roles on the list.
func crew_may_pass(rec: BarrierRecord, role: StringName) -> bool:
	if rec == null or rec.state == BarrierRecord.STATE_FOUNDATION:
		return true
	if rec.state == BarrierRecord.STATE_RUBBLE or (rec.is_door() and rec.state == BarrierRecord.STATE_BROKEN):
		return true
	if not rec.is_door():
		return false
	match rec.mode:
		BarrierRecord.MODE_OPEN:
			return true
		BarrierRecord.MODE_SEALED:
			return false
	return rec.roles.has(role)


## A crew member goes through: an Auto or Locked door shows Open for the
## auto-close window. False (nothing changes) if the role may not pass.
func notify_passage(id: int, role: StringName) -> bool:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or not rec.is_door() or not crew_may_pass(rec, role):
		return false
	if rec.mode == BarrierRecord.MODE_OPEN or rec.state == BarrierRecord.STATE_BROKEN or not rec.built:
		return true
	var seconds: float = _catalog.control("locked_open_window_seconds") if rec.mode == BarrierRecord.MODE_LOCKED else _catalog.control("auto_close_seconds")
	rec.open_until_tick = _ticks + ceili(seconds / _seconds_per_tick)
	_open_ids[id] = true
	if rec.state != BarrierRecord.STATE_OPEN:
		_registry.set_state(id, BarrierRecord.STATE_OPEN)
		_registry.door_opened.emit(id, &"crew")
	return true

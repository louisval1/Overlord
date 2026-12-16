class_name DoorPanelModel
extends RefCounted
## Pure model of the door panel (design/walls-and-doors.md 3.7): what to show for
## the selected door and the actions behind its buttons. Texts come from
## assets/data/hud.json (`door_*` keys). Sealing is applied at once for now
## (the 3 s crew seal job is a later batch).

var _registry: BarrierRegistry
var _control: DoorControl
var _catalog: BarrierCatalog
var _texts: Dictionary
var _id: int = -1
var _repairs: RepairJobs


func _init(registry: BarrierRegistry, control: DoorControl, catalog: BarrierCatalog, texts: Dictionary = {}) -> void:
	_registry = registry
	_control = control
	_catalog = catalog
	_texts = texts


## Binds the repair jobs so the panel can order and show repairs.
func bind_repairs(repairs: RepairJobs) -> void:
	_repairs = repairs


## True while the selection is a broken or rubble barrier (door or wall).
func needs_repair() -> bool:
	var rec: BarrierRecord = _record()
	return rec != null and (rec.state == BarrierRecord.STATE_BROKEN or rec.state == BarrierRecord.STATE_RUBBLE)


## Repair line: button text with cost, e.g. "Repair (3 Coin, 2 Supplies)".
func repair_text() -> String:
	var rec: BarrierRecord = _record()
	if rec == null or _repairs == null:
		return ""
	var cost: Dictionary = _repairs.cost_of(rec)
	return String(_texts.get("door_repair", "Repair (%d Coin, %d Supplies)")) % [cost["coin"], cost["supplies"]]


## "A Runner will repair it", "Waiting for Coin" or "".
func repair_status_text() -> String:
	if _repairs == null or _id < 0:
		return ""
	match _repairs.status_of(_id):
		&"queued":
			return String(_texts.get("door_repair_queued", "A Runner will repair it"))
		&"waiting":
			return String(_texts.get("door_repair_waiting", "Waiting for Coin to repair"))
	return ""


## Orders the repair now. False if nothing to repair or it must wait for money.
func request_repair() -> bool:
	return _repairs != null and needs_repair() and _repairs.request(_id)


## True for a door (wall panels hide the door controls).
func is_door() -> bool:
	var rec: BarrierRecord = _record()
	return rec != null and rec.is_door()


## Selects a door by id (-1 clears).
func select(id: int) -> void:
	_id = id


## Selected door id, or -1.
func door_id() -> int:
	return _id


## True while the selection is a live door or wall.
func is_valid() -> bool:
	return _record() != null


## Title, e.g. "Secure door".
func title() -> String:
	var rec: BarrierRecord = _record()
	if rec == null:
		return ""
	if not rec.is_door():
		return String(_texts.get("wall_tier_%s" % rec.tier, "%s wall" % String(rec.tier).capitalize()))
	return String(_texts.get("door_tier_%s" % rec.tier, "%s door" % String(rec.tier).capitalize()))


## "HP 12 / 12".
func hp_text() -> String:
	var rec: BarrierRecord = _record()
	if rec == null:
		return ""
	return String(_texts.get("door_hp", "HP %d / %d")) % [rec.hp, _catalog.hp(rec.kind, rec.tier)]


## "State: Closed".
func state_text() -> String:
	var rec: BarrierRecord = _record()
	if rec == null:
		return ""
	return String(_texts.get("door_state", "State: %s")) % String(_texts.get("door_state_%s" % rec.state, String(rec.state).capitalize()))


## Mode buttons: [{id, label, enabled, active}] in the tier's allowed order.
func modes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rec: BarrierRecord = _record()
	if rec == null:
		return out
	for mode: StringName in _catalog.allowed_modes(rec.tier):
		out.append({
			"id": mode, "label": String(_texts.get("door_mode_%s" % mode, String(mode).capitalize())),
			"enabled": rec.state != BarrierRecord.STATE_BROKEN, "active": rec.mode == mode,
		})
	return out


## Role toggles: [{id, label, checked}] over the tier's default role list.
func roles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rec: BarrierRecord = _record()
	if rec == null:
		return out
	for role: StringName in _catalog.default_roles(rec.tier):
		out.append({
			"id": role, "label": String(_texts.get("door_role_%s" % role, String(role).capitalize())),
			"checked": rec.roles.has(role),
		})
	return out


## Switches the mode. False if refused (not allowed, broken).
func set_mode(mode: StringName) -> bool:
	return _id >= 0 and _control.set_mode(_id, mode)


## Hotkey U: back to Auto.
func cycle_to_auto() -> bool:
	return set_mode(BarrierRecord.MODE_AUTO)


## Adds or removes a role on the pass list.
func set_role(role: StringName, allowed: bool) -> bool:
	var rec: BarrierRecord = _record()
	if rec == null:
		return false
	var list: Array[StringName] = rec.roles.duplicate()
	if allowed and not list.has(role):
		list.append(role)
	elif not allowed:
		list.erase(role)
	return _control.set_roles(_id, list)


## Whether crew may unbar this door when sealed.
func crew_may_unbar() -> bool:
	var rec: BarrierRecord = _record()
	return rec != null and rec.crew_may_unbar


func set_crew_may_unbar(value: bool) -> void:
	_control.set_crew_may_unbar(_id, value)


## Removes the door (refund rules of the registry). Returns {coin, supplies}.
func remove() -> Dictionary:
	var refund: Dictionary = _registry.remove(_id) if _id >= 0 else {}
	_id = -1
	return refund


func _record() -> BarrierRecord:
	return _registry.get_record(_id) if _id >= 0 else null

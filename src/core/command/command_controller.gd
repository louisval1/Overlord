class_name CommandController
extends RefCounted
## Glue for selecting crew and ordering them (M45-S07, S09): owns the
## SelectionModel and SmartOrder and sends orders through StaffController.
## Input stays in main.gd; this class has no nodes.

var selection: SelectionModel
var smart: SmartOrder
var _staff: StaffController
var _roster: StaffRoster
## True while the next map left-click sets the guard cell (Guard button or Y).
var guard_armed: bool = false

signal guard_armed_changed(armed: bool)
## A second quick press of a group number: the camera should jump to this cell.
signal camera_focus_requested(cell: Vector2i)

## Control groups (M45-S09b): group number (1-based) -> unit ids. Ctrl+N saves,
## N recalls, a second press within group_double_press_ms asks for a camera jump.
var groups: Dictionary = {}
var _group_count: int = 5
var _double_ms: int = 400
var _last_recall: int = 0
var _last_recall_ms: int = -1000000


func _init(staff: StaffController, roster: StaffRoster, nav: NavGrid, config: CommandConfig) -> void:
	_staff = staff
	_roster = roster
	selection = SelectionModel.new(config.selection_max, func(id: int) -> bool: return _is_crew(roster, id))
	smart = SmartOrder.new(nav)
	_group_count = config.group_count
	_double_ms = config.group_double_press_ms


## Left click on a cell: selects the crew unit drawn there, else clears.
func click_cell(cell: Vector2i) -> void:
	var id: int = _staff.worker_at(cell)
	if id >= 0:
		selection.select_one(id)
	else:
		selection.clear()


## Orders every selected unit. `append` (Shift) queues. Returns units ordered.
func order_selected(order: Order, append: bool = false) -> int:
	var count: int = 0
	for id: int in selection.ids():
		if _staff.give_order(id, order, append):
			count += 1
	return count


## Esc: clears the selected units' orders. Returns units that had orders.
func cancel_selected_orders() -> int:
	var count: int = 0
	for id: int in selection.ids():
		if _staff.cancel_orders(id):
			count += 1
	return count


## Selects every crew unit of the same role as `id` (double-click on a portrait).
## Returns how many were selected.
func select_same_role(id: int) -> int:
	var role: StringName = &""
	for member: StaffMember in _roster.members():
		if member.id == id:
			role = member.role
	var ids: Array[int] = []
	for member: StaffMember in _roster.members():
		if member.role == role:
			ids.append(member.id)
	return selection.set_ids(ids)


## Hold: every selected unit guards the cell it stands on (no post is placed).
func hold_selected() -> int:
	var count: int = 0
	for id: int in selection.ids():
		var at: Vector2i = _staff.visible_cell_of(id)
		if at != GridMath.INVALID_CELL and _staff.give_order(id, Order.guard(at), false):
			count += 1
	return count


## What a unit is doing, for the portrait: idle, working, moving, attacking, guarding,
## returning (walking to its post or back to it), patrolling.
func status_of(id: int) -> StringName:
	var member: StaffMember = null
	for m: StaffMember in _roster.members():
		if m.id == id:
			member = m
	if member == null:
		return &""
	var runner: OrderRunner = _staff.orders()
	var queue: OrderQueue = runner.queue_of(id) if runner != null else null
	var front: Order = queue.front() if queue != null else null
	if front == null:
		return &"working" if member.state == StaffMember.WORKING else &"idle"
	match front.type:
		Order.Type.GUARD:
			return &"guarding" if member.cell == front.cell else &"returning"
		Order.Type.PATROL:
			return &"patrolling"
		Order.Type.ATTACK, Order.Type.CAPTURE, Order.Type.BIND, Order.Type.CARRY:
			return &"attacking"
	return &"moving"

## Guard button or hotkey Y: the next map left-click is the guard cell. False
## (and not armed) when nothing is selected.
func arm_guard() -> bool:
	if selection.is_empty():
		return false
	guard_armed = true
	guard_armed_changed.emit(true)
	return true


## Esc while armed: cancels the arming. True if it was armed.
func disarm_guard() -> bool:
	if not guard_armed:
		return false
	guard_armed = false
	guard_armed_changed.emit(false)
	return true


## A map left-click while armed: Guard order for every selected unit. True when
## the click was used (armed).
func consume_guard_click(cell: Vector2i) -> bool:
	if not guard_armed:
		return false
	order_selected(Order.guard(cell), false)
	disarm_guard()
	return true


## Patrol button: clears the selected units' orders so they return to patrol (or jobs).
func send_selected_to_patrol() -> int:
	return cancel_selected_orders()


func _is_crew(roster: StaffRoster, id: int) -> bool:
	for member: StaffMember in roster.members():
		if member.id == id:
			return true
	return false


## Ctrl+N: saves the current selection as group `n`. False if n is out of range or
## nothing is selected.
func save_group(n: int) -> bool:
	if n < 1 or n > _group_count or selection.is_empty():
		return false
	groups[n] = selection.ids()
	return true


## Live members of group `n`: units that left the roster are dropped from it.
func group_ids(n: int) -> Array[int]:
	var live: Array[int] = []
	for id: int in groups.get(n, [] as Array[int]):
		if _is_crew(_roster, id):
			live.append(id)
	if groups.has(n):
		groups[n] = live
	return live


## Key N: selects group `n`; a second press within the double-press window also
## emits camera_focus_requested at the group's first member. Returns members selected.
func recall_group(n: int, now_ms: int) -> int:
	var ids: Array[int] = group_ids(n)
	if ids.is_empty():
		return 0
	var again: bool = n == _last_recall and now_ms - _last_recall_ms <= _double_ms
	_last_recall = n
	_last_recall_ms = now_ms
	var count: int = selection.set_ids(ids)
	if again:
		var cell: Vector2i = _staff.visible_cell_of(ids[0])
		if cell != GridMath.INVALID_CELL:
			camera_focus_requested.emit(cell)
	return count


## Group numbers (1-based) a unit belongs to, lowest first (the badge uses the first).
func group_of(id: int) -> int:
	for n: int in range(1, _group_count + 1):
		if (groups.get(n, [] as Array[int]) as Array).has(id):
			return n
	return 0

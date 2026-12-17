class_name CommandController
extends RefCounted
## Glue for selecting crew and ordering them (M45-S07, S09): owns the
## SelectionModel and SmartOrder and sends orders through StaffController.
## Input stays in main.gd; this class has no nodes.

var selection: SelectionModel
var smart: SmartOrder
var _staff: StaffController
var _roster: StaffRoster
var _nav: NavGrid
## Roles that fight and guard (staff.json defender). Set by main; empty = everyone.
var defender_roles: Array[StringName] = []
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
	_nav = nav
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


## True when the unit can fight and guard (a defender role, e.g. Thug).
func is_defender(id: int) -> bool:
	if defender_roles.is_empty():
		return true
	for member: StaffMember in _roster.members():
		if member.id == id:
			return defender_roles.has(member.role)
	return false


## Selected unit ids that can fight and guard.
func selected_defenders() -> Array[int]:
	var out: Array[int] = []
	for id: int in selection.ids():
		if is_defender(id):
			out.append(id)
	return out


## Orders every selected unit. `append` (Shift) queues. Returns units ordered.
## A Move order for a group is spread over the free walkable tiles around the
## clicked one (one unit per tile, nearest first), so units never stack.
func order_selected(order: Order, append: bool = false) -> int:
	var ids: Array[int] = selection.ids()
	var slots: Array[Vector2i] = []
	if order.type == Order.Type.MOVE and ids.size() > 1:
		slots = formation_cells(_nav, order.cell, ids.size())
	var count: int = 0
	var free: Array[Vector2i] = slots.duplicate()
	var combat: bool = order.type == Order.Type.ATTACK or order.type == Order.Type.CAPTURE \
		or order.type == Order.Type.GUARD or order.type == Order.Type.PATROL
	for id: int in ids:
		if combat and not is_defender(id):
			continue # work crew cannot take combat or defence orders
		var unit_order: Order = order
		if not free.is_empty():
			var from: Vector2i = _staff.visible_cell_of(id)
			var best: int = 0
			for i: int in range(free.size()):
				if Vector2(free[i] - from).length() < Vector2(free[best] - from).length():
					best = i
			unit_order = Order.move(free[best])
			free.remove_at(best)
		if _staff.give_order(id, unit_order, append):
			count += 1
	return count


## `count` distinct walkable cells nearest to `centre` (the centre first when
## walkable), filling outwards in rings. Fewer come back when space runs out.
static func formation_cells(nav: NavGrid, centre: Vector2i, count: int, radius: int = 6) -> Array[Vector2i]:
	var cands: Array[Vector2i] = []
	for dx: int in range(-radius, radius + 1):
		for dy: int in range(-radius, radius + 1):
			var cell := Vector2i(centre.x + dx, centre.y + dy)
			if nav.is_walkable(cell):
				cands.append(cell)
	cands.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = Vector2(a - centre).length_squared()
		var db: float = Vector2(b - centre).length_squared()
		if da != db:
			return da < db
		return a.y * 1000 + a.x < b.y * 1000 + b.x)
	var out: Array[Vector2i] = []
	for c: Vector2i in cands:
		if out.size() >= count:
			break
		out.append(c)
	return out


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


## One entry per role, for the Crew flyout: {role, count, idle, idle_names}. Idle = no order and not working.
func role_summary() -> Array[Dictionary]:
	var by_role: Dictionary = {}
	for member: StaffMember in _roster.members():
		if not by_role.has(member.role):
			by_role[member.role] = {"role": member.role, "count": 0, "idle": 0, "idle_names": []}
		var row: Dictionary = by_role[member.role]
		row["count"] = int(row["count"]) + 1
		if status_of(member.id) == &"idle":
			row["idle"] = int(row["idle"]) + 1
			(row["idle_names"] as Array).append(member.name)
	var out: Array[Dictionary] = []
	for role: Variant in by_role:
		out.append(by_role[role])
	return out


## Crew flyout role row: selects every unit of the role; pressed again while they are all selected,
## it cycles through the members one by one. Returns how many are selected.
func select_role(role: StringName) -> int:
	var ids: Array[int] = []
	for member: StaffMember in _roster.members():
		if member.role == role:
			ids.append(member.id)
	if ids.is_empty():
		return 0
	var current: Array[int] = selection.ids()
	var all_selected: bool = current.size() == ids.size()
	if all_selected:
		for id: int in ids:
			if not current.has(id):
				all_selected = false
	var single_of_role: bool = current.size() == 1 and ids.has(current[0]) and ids.size() > 1
	if all_selected and ids.size() > 1:
		return selection.set_ids([ids[0]])
	if single_of_role:
		return selection.set_ids([ids[(ids.find(current[0]) + 1) % ids.size()]])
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

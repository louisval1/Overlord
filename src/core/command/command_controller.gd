class_name CommandController
extends RefCounted
## Glue for selecting crew and ordering them (M45-S07, S09): owns the
## SelectionModel and SmartOrder and sends orders through StaffController.
## Input stays in main.gd; this class has no nodes.

var selection: SelectionModel
var smart: SmartOrder
var _staff: StaffController
var _roster: StaffRoster


func _init(staff: StaffController, roster: StaffRoster, nav: NavGrid, config: CommandConfig) -> void:
	_staff = staff
	_roster = roster
	selection = SelectionModel.new(config.selection_max, func(id: int) -> bool: return _is_crew(roster, id))
	smart = SmartOrder.new(nav)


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


func _is_crew(roster: StaffRoster, id: int) -> bool:
	for member: StaffMember in roster.members():
		if member.id == id:
			return true
	return false

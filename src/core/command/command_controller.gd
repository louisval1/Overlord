class_name CommandController
extends RefCounted
## Glue for selecting crew and ordering them (M45-S07, S09): owns the
## SelectionModel and SmartOrder and sends orders through StaffController.
## Input stays in main.gd; this class has no nodes.

var selection: SelectionModel
var smart: SmartOrder
var _staff: StaffController
## True while the next map left-click sets the guard cell (Guard button or Y).
var guard_armed: bool = false

signal guard_armed_changed(armed: bool)


func _init(staff: StaffController, roster: StaffRoster, nav: NavGrid, config: CommandConfig) -> void:
	_staff = staff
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

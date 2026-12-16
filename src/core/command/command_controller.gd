class_name CommandController
extends RefCounted
## Glue for selecting crew and ordering them (M45-S07, S09): owns the
## SelectionModel and SmartOrder and sends orders through StaffController.
## Input stays in main.gd; this class has no nodes.

var selection: SelectionModel
var smart: SmartOrder
var _staff: StaffController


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


func _is_crew(roster: StaffRoster, id: int) -> bool:
	for member: StaffMember in roster.members():
		if member.id == id:
			return true
	return false

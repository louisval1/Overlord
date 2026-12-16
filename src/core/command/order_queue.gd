class_name OrderQueue
extends RefCounted
## FIFO of orders for one crew unit plus the running state of the front order
## (M45-S07). `resume_job_id` is the job the unit held when the first order
## arrived; it is reclaimed when the queue empties if still open.

var orders: Array[Order] = []
var resume_job_id: int = StaffMember.NO_JOB

## Running state of the front order (handlers own these).
var phase: int = 0
var path: Array[Vector2i] = []
var path_index: int = 0
var step_ticks: int = 0
var work_left: int = 0
var goal: Vector2i = GridMath.INVALID_CELL


func is_empty() -> bool:
	return orders.is_empty()


func front() -> Order:
	return orders[0] if not orders.is_empty() else null


## Adds an order. `append` false replaces everything (a plain right-click).
func push(order: Order, append: bool) -> void:
	if not append:
		clear()
	orders.append(order)


## Puts an order in front of the others (Engagement from a guard cell); the
## running state restarts for the new front order.
func push_front(order: Order) -> void:
	orders.insert(0, order)
	_reset_run()


## Drops every order and the running state (not resume_job_id).
func clear() -> void:
	orders.clear()
	_reset_run()


## Removes the front order and resets the running state.
func pop_front() -> void:
	if not orders.is_empty():
		orders.remove_at(0)
	_reset_run()


func _reset_run() -> void:
	phase = 0
	path = []
	path_index = 0
	step_ticks = 0
	work_left = 0
	goal = GridMath.INVALID_CELL

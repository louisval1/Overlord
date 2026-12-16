class_name OrderRunner
extends RefCounted
## Runs the order queues of all crew (M45-S07). StaffController calls
## `step(member)` once per member per tick (one hook) and `issue` for new
## orders. While a unit has orders it skips job work and need seeking; the
## Needs keep decaying because nothing here touches them. Orders work while
## the clock is paused (they only record; execution follows ticks).
##
## Adding an order type (S08 Attack, Capture): subclass OrderHandler and call
## `runner.register(Order.Type.ATTACK, handler)`; nothing else changes.

signal order_finished(member_id: int, order: Order, result: int)

var nav: NavGrid
var barriers: BarrierRegistry
var door_control: DoorControl
var config: CommandConfig
var ticks_per_second: int
var ticks_per_cell: int
## Callable(member, from_cell, to_cell): door notification while stepping.
var crossing: Callable
## Callable(member, resume_job_id): called when a unit's queue ends or is cleared.
var reclaim: Callable

var _queues: Dictionary = {} # member id -> OrderQueue
var _handlers: Dictionary = {} # Order.Type -> OrderHandler


func _init(nav_grid: NavGrid, barrier_registry: BarrierRegistry, doors: DoorControl, command: CommandConfig,
		ticks_per_sec: int, ticks_per_step: int) -> void:
	nav = nav_grid
	barriers = barrier_registry
	door_control = doors
	config = command
	ticks_per_second = maxi(ticks_per_sec, 1)
	ticks_per_cell = maxi(ticks_per_step, 1)
	register(Order.Type.MOVE, MoveOrderHandler.new())
	register(Order.Type.SEAL, DoorOrderHandler.new(true))
	register(Order.Type.UNSEAL, DoorOrderHandler.new(false))
	register(Order.Type.GUARD, GuardOrderHandler.new())
	register(Order.Type.PATROL, PatrolOrderHandler.new())


## Registers (or replaces) the handler for an order type.
func register(type: Order.Type, handler: OrderHandler) -> void:
	_handlers[type] = handler


func has_handler(type: Order.Type) -> bool:
	return _handlers.has(type)


## Role used for pathing (the default grid for crew without a role).
func role_of(member: StaffMember) -> StringName:
	return member.role if member.role != &"" else NavGrid.DEFAULT_ROLE


## The unit's queue, or null when it has no orders.
func queue_of(member_id: int) -> OrderQueue:
	return _queues.get(member_id, null)


## True while the unit has orders (job work and need seeking are suspended).
func is_ordered(member_id: int) -> bool:
	return _queues.has(member_id)


## Ids of every unit with orders.
func ordered_ids() -> Array[int]:
	var ids: Array[int] = []
	for id: Variant in _queues:
		ids.append(int(id))
	return ids


## Queues an order. `held_job_id` is the job the unit holds now (remembered as
## resume_job_id only when the unit had no orders yet). False if the type has
## no handler. The caller releases the job.
func issue(member_id: int, order: Order, append: bool, held_job_id: int) -> bool:
	if not _handlers.has(order.type):
		return false
	var queue: OrderQueue = _queues.get(member_id, null)
	if queue == null:
		queue = OrderQueue.new()
		queue.resume_job_id = held_job_id
		_queues[member_id] = queue
	queue.push(order, append)
	return true


## Esc: clears the unit's orders; it then reclaims its job or selects normally.
## True if it had orders.
func cancel(member: StaffMember) -> bool:
	var queue: OrderQueue = _queues.get(member.id, null)
	if queue == null:
		return false
	_queues.erase(member.id)
	_finish(member, queue)
	return true


## One tick for one unit. True when the unit is under orders this tick (the
## controller then skips its normal step for it).
func step(member: StaffMember) -> bool:
	var queue: OrderQueue = _queues.get(member.id, null)
	if queue == null:
		return false
	var order: Order = queue.front()
	if order == null:
		_queues.erase(member.id)
		_finish(member, queue)
		return true
	var handler: OrderHandler = _handlers[order.type]
	var result: int = handler.step(self, member, queue, order)
	if result != Order.Result.RUNNING:
		queue.pop_front()
		order_finished.emit(member.id, order, result)
		if queue.is_empty():
			_queues.erase(member.id)
			_finish(member, queue)
	return true


## Fractional cell offset toward the next path cell for smooth drawing.
func walk_offset(member_id: int) -> Vector2:
	var queue: OrderQueue = _queues.get(member_id, null)
	if queue == null or queue.path_index + 1 >= queue.path.size():
		return Vector2.ZERO
	var from: Vector2 = Vector2(queue.path[queue.path_index])
	return (Vector2(queue.path[queue.path_index + 1]) - from) * (float(queue.step_ticks) / float(ticks_per_cell))


func _finish(member: StaffMember, queue: OrderQueue) -> void:
	member.state = StaffMember.IDLE
	member.job_id = StaffMember.NO_JOB
	if reclaim.is_valid():
		reclaim.call(member, queue.resume_job_id)

class_name CarryOrderHandler
extends OrderHandler
## Carry order (M45-S08b): lift a bound intruder and walk it to the nearest free
## holding slot (HoldingService.nearest_free_slot) at combat.json
## `carry_speed_mult` (0.5), or `two_carrier_speed_mult` (1.0) while the second
## carrier (Intruder.helper) is adjacent. Pathing uses the carrier's role grid, so
## doors pass by role. On arrival it places the captive with HoldingService.capture
## (no free slot: tied where it fell, red alert). The slot cell may be furniture;
## then the carrier stops on the nearest walkable neighbour. DONE after placing;
## the runner then resumes the carrier's job. An order with `helper` set is the
## second carrier: it walks beside the first and ends when the captive is placed.

var _engagement: Engagement
var _intruders: IntruderController
var _holding: HoldingService
var _combat: CombatConfig
var _members: Callable # () -> Array[StaffMember]


func _init(engagement: Engagement, intruders: IntruderController, holding: HoldingService,
		combat: CombatConfig, members: Callable) -> void:
	_engagement = engagement
	_intruders = intruders
	_holding = holding
	_combat = combat
	_members = members


func step(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> int:
	var it: Intruder = _engagement.intruder(order.target_id)
	if it == null:
		return Order.Result.FAILED
	if it.mode != IntruderController.BOUND and it.mode != IntruderController.CARRIED:
		return Order.Result.DONE if it.mode == IntruderController.CAPTIVE else Order.Result.FAILED
	if not _engagement.combatant_of(member).can_fight():
		return Order.Result.FAILED
	if order.helper:
		return _follow(runner, member, queue, it)
	if it.mode == IntruderController.BOUND:
		if not Engagement.adjacent(member.cell, it.cell):
			return _approach(runner, member, queue, it)
		var slot: Dictionary = _holding.nearest_free_slot(it.cell)
		order.cell = slot["cell"] if not slot.is_empty() else it.cell
		queue.path = []
		queue.goal = GridMath.INVALID_CELL
		_intruders.carry(it.id, member.id)
	if it.carrier != member.id:
		return Order.Result.FAILED
	if member.cell == order.cell:
		return _place(it, member, queue)
	if queue.path.is_empty() or queue.goal != order.cell:
		if not _plan_to(runner, member, queue, order):
			return _place(it, member, queue)
	var result: int = walk(runner, member, queue, _speed(it, member))
	_intruders.move_to(it.id, member.cell)
	if result == Order.Result.RUNNING:
		return Order.Result.RUNNING
	return _place(it, member, queue)


func _approach(runner: OrderRunner, member: StaffMember, queue: OrderQueue, it: Intruder) -> int:
	if queue.path.is_empty() or queue.goal != it.cell:
		if not plan_path(runner, member, queue, it.cell):
			return Order.Result.FAILED
	if walk(runner, member, queue) != Order.Result.RUNNING:
		queue.path = []
		queue.goal = GridMath.INVALID_CELL
	return Order.Result.RUNNING


## Plans to the order cell, else to a walkable neighbour of it (furniture cell).
func _plan_to(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> bool:
	if plan_path(runner, member, queue, order.cell):
		return true
	for step: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
		var cell: Vector2i = order.cell + step
		if runner.nav.is_walkable(cell) and plan_path(runner, member, queue, cell):
			order.cell = cell
			return true
	return false


func _speed(it: Intruder, member: StaffMember) -> float:
	if it.helper >= 0:
		for other: StaffMember in _crew():
			if other.id == it.helper and Engagement.adjacent(other.cell, member.cell) \
					and _engagement.combatant_of(other).can_fight():
				return _combat.two_carrier_speed_mult
	return _combat.carry_speed_mult


func _place(it: Intruder, member: StaffMember, queue: OrderQueue) -> int:
	queue.path = []
	queue.goal = GridMath.INVALID_CELL
	member.state = StaffMember.IDLE
	_intruders.move_to(it.id, member.cell)
	_holding.capture(it.id, it.type_id, member.cell)
	_intruders.capture(it.id)
	it.carrier = -1
	it.helper = -1
	it.combatant.health_state = Combatant.Health.CAPTURED
	return Order.Result.DONE


## Second carrier: stays next to the first carrier (or the captive until it is lifted).
func _follow(runner: OrderRunner, member: StaffMember, queue: OrderQueue, it: Intruder) -> int:
	if it.helper != member.id:
		return Order.Result.DONE
	var goal: Vector2i = it.cell
	for other: StaffMember in _crew():
		if other.id == it.carrier:
			goal = other.cell
	if Engagement.adjacent(member.cell, goal):
		queue.path = []
		queue.goal = GridMath.INVALID_CELL
		member.state = StaffMember.IDLE
		return Order.Result.RUNNING
	if queue.path.is_empty() or queue.goal != goal:
		if not plan_path(runner, member, queue, goal):
			return Order.Result.RUNNING
	if walk(runner, member, queue) != Order.Result.RUNNING:
		queue.path = []
		queue.goal = GridMath.INVALID_CELL
	return Order.Result.RUNNING


func _crew() -> Array[StaffMember]:
	var out: Array[StaffMember] = []
	out.assign(_members.call())
	return out

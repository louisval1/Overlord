class_name BindOrderHandler
extends OrderHandler
## Bind order (M45-S08b, design/m45-intruders-and-command.md sections 4, 7, 8):
## walk to a Downed intruder and bind it for combat.json `bind_seconds` (3 s)
## while adjacent; then the intruder is `bound`. DONE when bound (or already
## bound by someone else); FAILED when the target is gone or not bindable, the
## unit is Downed, or there is no route. Binding stops the Downed stand-up timer.

var _engagement: Engagement
var _intruders: IntruderController
var _combat: CombatConfig


func _init(engagement: Engagement, intruders: IntruderController, combat: CombatConfig) -> void:
	_engagement = engagement
	_intruders = intruders
	_combat = combat


func step(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> int:
	var it: Intruder = _engagement.intruder(order.target_id)
	if it == null or not _engagement.combatant_of(member).can_fight():
		return Order.Result.FAILED
	if it.mode == IntruderController.BOUND or it.mode == IntruderController.CARRIED:
		return Order.Result.DONE
	if it.mode != IntruderController.DOWNED:
		return Order.Result.FAILED
	if Engagement.adjacent(member.cell, it.cell):
		queue.path = []
		queue.goal = GridMath.INVALID_CELL
		member.state = StaffMember.IDLE
		order.progress += 1.0 / float(runner.ticks_per_second)
		if order.progress >= _combat.bind_seconds - 0.0001:
			return Order.Result.DONE if _intruders.bind(it.id) else Order.Result.FAILED
		return Order.Result.RUNNING
	if queue.path.is_empty() or queue.goal != it.cell:
		if not plan_path(runner, member, queue, it.cell):
			return Order.Result.FAILED
	if walk(runner, member, queue) != Order.Result.RUNNING:
		queue.path = []
		queue.goal = GridMath.INVALID_CELL
	return Order.Result.RUNNING

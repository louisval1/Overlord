class_name AttackOrderHandler
extends OrderHandler
## Attack order (M45-S08): walk to the target intruder and fight it with the
## finishing-blow source `kill` (or the unit's stance for a smart right-click).
## Auto orders (issued by Engagement) carry an anchor: the unit never strays
## more than command.json `leash` cells from it and walks home afterwards.
## Ends DONE when the target is Downed, gone or out of leash; FAILED when the
## unit itself is Downed.

var _engagement: Engagement
var _source: StringName


func _init(engagement: Engagement, source: StringName = &"kill") -> void:
	_engagement = engagement
	_source = source


func step(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> int:
	var it: Intruder = _engagement.intruder(order.target_id)
	if not _engagement.targetable(it):
		return _finish(member, queue, order)
	var c: Combatant = _engagement.combatant_of(member)
	if not c.can_fight():
		return Order.Result.FAILED
	if Engagement.adjacent(member.cell, it.cell):
		queue.path = []
		queue.goal = GridMath.INVALID_CELL
		_engagement.fight(member, c, it, _engagement.source_for(member, order, _source))
		return Order.Result.RUNNING
	# Never step to a cell `leash` or more away from the anchor.
	if order.auto and Engagement.distance(member.cell, order.anchor) >= runner.config.leash:
		return _finish(member, queue, order)
	if queue.path.is_empty() or queue.goal != it.cell:
		if not plan_path(runner, member, queue, it.cell):
			return _finish(member, queue, order)
	if walk(runner, member, queue) != Order.Result.RUNNING:
		queue.path = []
		queue.goal = GridMath.INVALID_CELL
	return Order.Result.RUNNING


## Ends the order; an auto order sends the unit back to where it stood.
func _finish(member: StaffMember, queue: OrderQueue, order: Order) -> int:
	var guarding: bool = queue.orders.size() > 1 and queue.orders[1].type == Order.Type.GUARD
	if order.auto and member.cell != order.anchor and not guarding: # a guard walks itself back
		queue.push(Order.move(order.anchor), true)
	member.state = StaffMember.IDLE
	return Order.Result.DONE

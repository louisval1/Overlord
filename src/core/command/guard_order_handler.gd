class_name GuardOrderHandler
extends OrderHandler
## Guard order: walk to the post cell and stand there until another order replaces it
## (never ends by itself). Reacts to intruders through Engagement.guard_reaction: the auto
## Attack/Capture order goes in front of the guard order and the unit walks back after it.

var _engagement: Engagement


func _init(engagement: Engagement = null) -> void:
	_engagement = engagement


func step(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> int:
	var reaction: Order = _engagement.guard_reaction(member) if _engagement != null else null
	if reaction != null:
		queue.orders.insert(0, reaction)
		queue.path = []
		queue.phase = 0
		queue.goal = GridMath.INVALID_CELL
		return Order.Result.RUNNING
	if queue.phase == 0:
		if member.cell == order.cell:
			queue.phase = 2
		elif plan_path(runner, member, queue, order.cell):
			queue.phase = 1
		else:
			return Order.Result.FAILED
	if queue.phase == 1:
		var result: int = walk(runner, member, queue)
		if result == Order.Result.FAILED:
			return result
		if result == Order.Result.DONE:
			queue.phase = 2
		return Order.Result.RUNNING
	if member.state == StaffMember.WALKING:
		member.state = StaffMember.IDLE
	return Order.Result.RUNNING

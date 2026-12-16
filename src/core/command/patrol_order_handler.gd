class_name PatrolOrderHandler
extends OrderHandler
## Patrol order: walk the waypoints in a loop until another order replaces it (never ends
## by itself, except FAILED when no waypoint can be reached). Fights like Guard does.

var _engagement: Engagement


func _init(engagement: Engagement = null) -> void:
	_engagement = engagement


func step(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> int:
	if order.waypoints.is_empty():
		return Order.Result.FAILED
	var reaction: Order = _engagement.guard_reaction(member) if _engagement != null else null
	if reaction != null:
		queue.orders.insert(0, reaction)
		queue.path = []
		queue.phase = 0
		queue.goal = GridMath.INVALID_CELL
		return Order.Result.RUNNING
	if queue.phase == 0:
		var tried: int = 0
		while tried < order.waypoints.size():
			var target: Vector2i = order.waypoints[order.leg % order.waypoints.size()]
			if member.cell != target and plan_path(runner, member, queue, target):
				queue.phase = 1
				break
			order.leg = (order.leg + 1) % order.waypoints.size()
			tried += 1
		if queue.phase == 0:
			member.state = StaffMember.IDLE
			return Order.Result.RUNNING if order.waypoints.has(member.cell) else Order.Result.FAILED
	var result: int = walk(runner, member, queue)
	if result == Order.Result.FAILED:
		queue.phase = 0
		order.leg = (order.leg + 1) % order.waypoints.size()
		return Order.Result.RUNNING
	if result == Order.Result.DONE:
		queue.phase = 0
		queue.path = []
		order.leg = (order.leg + 1) % order.waypoints.size()
	return Order.Result.RUNNING


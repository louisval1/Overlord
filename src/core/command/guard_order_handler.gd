class_name GuardOrderHandler
extends OrderHandler
## Guard order: walk to the target cell and stay there. The order never ends by
## itself (it always reports RUNNING once there); Esc, a new order or the Patrol
## button clears it, then the unit returns to patrol. Engagement works from the
## guard cell (it puts an auto Attack in front and uses the guard cell as anchor).
## Phases: 0 plan, 1 walking, 2 holding.


func step(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> int:
	if queue.phase == 0:
		if member.cell == order.cell:
			queue.phase = 2
		elif not plan_path(runner, member, queue, order.cell):
			return Order.Result.FAILED
		else:
			queue.phase = 1
	if queue.phase == 1:
		var result: int = walk(runner, member, queue)
		if result == Order.Result.FAILED:
			return Order.Result.FAILED
		if result == Order.Result.DONE:
			queue.phase = 2
	if queue.phase == 2:
		member.state = StaffMember.IDLE
	return Order.Result.RUNNING

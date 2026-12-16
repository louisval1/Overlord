class_name MoveOrderHandler
extends OrderHandler
## Move order: walk to a cell through the NavGrid (M45-S07).


func step(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> int:
	if queue.phase == 0:
		if member.cell == order.cell:
			return Order.Result.DONE
		if not plan_path(runner, member, queue, order.cell):
			return Order.Result.FAILED
		queue.phase = 1
	return walk(runner, member, queue)

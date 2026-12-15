extends GdUnitTestSuite
## M3-S04: job board lifecycle.


func _board_with_job() -> Array:
	var board := JobBoard.new()
	var job: Job = board.add(&"dig", Vector2i(1, 1), &"soft_rock", 4.0)
	return [board, job]


func test_add_creates_an_open_job_with_ascending_ids() -> void:
	var board := JobBoard.new()
	var a: Job = board.add(&"dig", Vector2i(1, 1), &"soft_rock", 4.0)
	var b: Job = board.add(&"dig", Vector2i(2, 1), &"soft_rock", 4.0)
	assert_str(String(a.status)).is_equal("open")
	assert_int(a.claimed_by).is_equal(Job.NO_WORKER)
	assert_int(b.id).is_greater(a.id)
	assert_int(board.with_status(Job.OPEN).size()).is_equal(2)


func test_duplicate_cell_is_a_no_op() -> void:
	var setup := _board_with_job()
	var board: JobBoard = setup[0]
	assert_object(board.add(&"dig", Vector2i(1, 1), &"soft_rock", 4.0)).is_null()
	assert_int(board.with_status(Job.OPEN).size()).is_equal(1)


func test_claim_is_exclusive() -> void:
	var setup := _board_with_job()
	var board: JobBoard = setup[0]
	var job: Job = setup[1]
	assert_bool(board.claim(job.id, 7)).is_true()
	assert_bool(board.claim(job.id, 8)).is_false()
	assert_int(job.claimed_by).is_equal(7)
	assert_that(board.claimed_by(7)).is_equal(job)
	assert_int(board.with_status(Job.OPEN).size()).is_equal(0)


func test_claim_rejects_unknown_job_and_bad_worker() -> void:
	var setup := _board_with_job()
	var board: JobBoard = setup[0]
	assert_bool(board.claim(999, 1)).is_false()
	assert_bool(board.claim((setup[1] as Job).id, -1)).is_false()


func test_release_reopens_a_claimed_job() -> void:
	var setup := _board_with_job()
	var board: JobBoard = setup[0]
	var job: Job = setup[1]
	assert_bool(board.release(job.id)).is_false() # open, not claimed
	board.claim(job.id, 3)
	assert_bool(board.release(job.id)).is_true()
	assert_str(String(job.status)).is_equal("open")
	assert_int(job.claimed_by).is_equal(Job.NO_WORKER)
	assert_bool(board.claim(job.id, 4)).is_true()


func test_cancel_frees_a_claim_and_reports_the_worker() -> void:
	var setup := _board_with_job()
	var board: JobBoard = setup[0]
	var job: Job = setup[1]
	board.claim(job.id, 5)
	var freed: Array[int] = []
	board.job_cancelled.connect(func(_j: Job, worker: int) -> void: freed.append(worker))
	assert_bool(board.cancel(job.id)).is_true()
	assert_str(String(job.status)).is_equal("cancelled")
	assert_int(job.claimed_by).is_equal(Job.NO_WORKER)
	assert_that(board.claimed_by(5)).is_null()
	assert_array(freed).is_equal([5])
	assert_bool(board.cancel(job.id)).is_false()


func test_cancelled_cell_can_be_designated_again() -> void:
	var setup := _board_with_job()
	var board: JobBoard = setup[0]
	board.cancel((setup[1] as Job).id)
	assert_object(board.add(&"dig", Vector2i(1, 1), &"soft_rock", 4.0)).is_not_null()


func test_complete_needs_a_claim_and_closes_the_job() -> void:
	var setup := _board_with_job()
	var board: JobBoard = setup[0]
	var job: Job = setup[1]
	assert_bool(board.complete(job.id)).is_false()
	board.claim(job.id, 1)
	assert_bool(board.complete(job.id)).is_true()
	assert_str(String(job.status)).is_equal("done")
	assert_int(board.count(Job.DONE)).is_equal(1)
	assert_bool(board.cancel(job.id)).is_false()
	assert_bool(board.claim(job.id, 2)).is_false()


func test_complete_unworked_finishes_an_open_job() -> void:
	var setup := _board_with_job()
	var board: JobBoard = setup[0]
	assert_bool(board.complete_unworked((setup[1] as Job).id)).is_true()
	assert_int(board.with_status(Job.DONE).size()).is_equal(1)


func test_signals_fire_once_per_change() -> void:
	var board := JobBoard.new()
	var log: Array[String] = []
	board.job_added.connect(func(_j: Job) -> void: log.append("added"))
	board.job_claimed.connect(func(_j: Job) -> void: log.append("claimed"))
	board.job_released.connect(func(_j: Job) -> void: log.append("released"))
	board.job_completed.connect(func(_j: Job) -> void: log.append("completed"))
	var job: Job = board.add(&"dig", Vector2i(0, 0), &"soft_rock", 1.0)
	board.claim(job.id, 1)
	board.claim(job.id, 2)
	board.release(job.id)
	board.claim(job.id, 2)
	board.complete(job.id)
	assert_array(log).is_equal(["added", "claimed", "released", "claimed", "completed"])


func test_open_of_type_filters_and_orders_by_id() -> void:
	var board := JobBoard.new()
	board.add(&"dig", Vector2i(0, 0), &"soft_rock", 1.0)
	board.add(&"mine", Vector2i(1, 0), &"ore_vein", 1.0)
	board.add(&"dig", Vector2i(2, 0), &"soft_rock", 1.0)
	var digs: Array[Job] = board.open_of_type(&"dig")
	assert_int(digs.size()).is_equal(2)
	assert_int(digs[0].id).is_less(digs[1].id)

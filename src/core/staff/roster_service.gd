class_name RosterService
extends RefCounted
## Wires the candidate pool and roster to the sim clock: a new day refills
## empty candidate slots (M3 spec 4.2). No UI here.

var config: StaffConfig
var pool: CandidatePool
var roster: StaffRoster


func _init(staff_config: StaffConfig, wallet: Wallet, clock: SimClock, spawn_cell: Vector2i) -> void:
	config = staff_config
	pool = CandidatePool.new(config)
	roster = StaffRoster.new(config, wallet, pool, spawn_cell)
	clock.day_changed.connect(_on_day_changed)


func _on_day_changed(_day: int) -> void:
	pool.refresh_on_day_change()

class_name StaffMember
extends RefCounted
## One hired person (M3 spec 4.1). Plain data; no node holds the truth.

const IDLE: StringName = &"idle"
const WALKING: StringName = &"walking"
const WORKING: StringName = &"working"
## job_id value when no job is held (matches Job ids starting at 1).
const NO_JOB: int = -1

var id: int = 0
var name: String = ""
var role: StringName = StaffConfig.WORKER
var cell: Vector2i = Vector2i.ZERO
## Multiplies work speed.
var skill: float = 1.0
## One of IDLE, WALKING, WORKING.
var state: StringName = IDLE
var job_id: int = NO_JOB

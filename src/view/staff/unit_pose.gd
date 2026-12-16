class_name UnitPose
extends RefCounted
## Pure pose picker for crew models (no nodes, no I/O except `load_file`).
## Maps a worker's state to a pose key, and a pose key to the static-pose file
## key (walk alternates walk_a / walk_b). Tuning lives in assets/data/unit_models.json.

const PATH: String = "res://assets/data/unit_models.json"

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const WORK: StringName = &"work"
const SLEEP: StringName = &"sleep"


## Pose key for a worker. Sleeping beats everything, a moving worker walks even
## when its state says working (it is still on the way), then working, else idle.
static func key(state: StringName, moving: bool, asleep: bool) -> StringName:
	if asleep:
		return SLEEP
	if moving:
		return WALK
	if state == StaffMember.WORKING:
		return WORK
	return IDLE


## Static-pose file key for a pose key. Walk alternates `walk_a`/`walk_b` every
## `swap_seconds` of `elapsed`; every other key maps to itself.
static func pose_file_key(pose: StringName, elapsed: float, swap_seconds: float) -> StringName:
	if pose != WALK:
		return pose
	if swap_seconds <= 0.0:
		return &"walk_a"
	return &"walk_a" if int(floorf(maxf(elapsed, 0.0) / swap_seconds)) % 2 == 0 else &"walk_b"


## First available key: `wanted`, else `idle`, from the keys a model offers.
static func resolve(wanted: StringName, available: Array) -> StringName:
	if available.has(wanted):
		return wanted
	return IDLE if available.has(IDLE) else &""


## Loads the unit model config; an empty dictionary means capsule fallback.
static func load_file(path: String = PATH) -> Dictionary:
	return DataFile.load_dict(path)

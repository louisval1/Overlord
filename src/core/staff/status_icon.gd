class_name StatusIcon
extends RefCounted
## Which status icon floats over a Runner (design/gate-tuning.md C, GT-08).
## Pure function of plain values; the view only draws the returned state id.
## Priority: sleeping > eating > hungry > building > mining > tending >
## unwinding > walking > idle. Job icons show while the Runner is WORKING the job; a
## Runner walking to a job shows the walking icon.

const SLEEPING: StringName = &"sleeping"
const EATING: StringName = &"eating"
const HUNGRY: StringName = &"hungry"
const BUILDING: StringName = &"building"
const MINING: StringName = &"mining"
const TENDING: StringName = &"tending"
const UNWINDING: StringName = &"unwinding"
const WALKING: StringName = &"walking"
const IDLE: StringName = &"idle"

## Every state id, in priority order.
const ALL: Array[StringName] = [SLEEPING, EATING, HUNGRY, BUILDING, MINING, TENDING, UNWINDING, WALKING, IDLE]


## `state` is a StaffMember state; `job_type` the held job's type id (&"" if
## none); `seek_kind` is &"food" or &"rest" while a need session runs (else
## &""); `food` and `food_seek_below` give the hunger test.
static func resolve(state: StringName, job_type: StringName, seek_kind: StringName,
		food: float, food_seek_below: float) -> StringName:
	if state == StaffMember.SLEEPING:
		return SLEEPING
	if state == StaffMember.EATING:
		return EATING
	if state == StaffMember.UNWINDING:
		return UNWINDING
	if food < food_seek_below or (state == StaffMember.SEEKING and seek_kind == &"food"):
		return HUNGRY
	if state == StaffMember.WORKING:
		match job_type:
			&"build":
				return BUILDING
			&"dig", &"mine":
				return MINING
			&"sort_hoard", &"research":
				return TENDING
		return IDLE
	if state == StaffMember.WALKING or state == StaffMember.SEEKING:
		return WALKING
	return IDLE

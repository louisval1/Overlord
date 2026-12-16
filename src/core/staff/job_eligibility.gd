class_name JobEligibility
extends RefCounted
## Which job types a role may take from the job board (staff.json roles.<id>.jobs).
## A Lookout (guard) lists none, so it never digs, builds or sorts. A role that is
## unknown or has no `jobs` key uses the runner's list; if that has none either,
## every type is allowed (test configs). Pure; needs seeking is not affected.

const FALLBACK_ROLE: StringName = &"runner"

var _config: StaffConfig


func _init(config: StaffConfig) -> void:
	_config = config


## True if `role` may take a job of `job_type`.
func allows(role: StringName, job_type: StringName) -> bool:
	var list: Variant = _list_for(role)
	return list == null or (list as Array).has(job_type)


## True if the role may take at least one job type.
func takes_any(role: StringName) -> bool:
	var list: Variant = _list_for(role)
	return list == null or not (list as Array).is_empty()


func _list_for(role: StringName) -> Variant:
	var id: StringName = role if role != &"" else FALLBACK_ROLE
	var list: Variant = _config.job_list(id)
	if list == null and id != FALLBACK_ROLE:
		list = _config.job_list(FALLBACK_ROLE)
	return list

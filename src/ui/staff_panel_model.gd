class_name StaffPanelModel
extends RefCounted
## Pure row building for the staff panel (M3-S09). No nodes: takes the staff
## data and the panel texts and returns plain dictionaries the panel draws.


## One row per candidate on offer: {candidate, label, enabled, reason_text}.
## `reason_text` is "" when the hire would work. Uses the roster's reason codes.
static func candidate_rows(pool: CandidatePool, roster: StaffRoster, config: StaffConfig, texts: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var reason: StringName = roster.hire_block_reason()
	for candidate: Candidate in pool.candidates():
		rows.append({
			"candidate": candidate,
			"label": String(texts.get("candidate_line", "%s %.2f %d")) % [candidate.name, candidate.skill, config.hire_fee],
			"enabled": reason == &"",
			"reason_text": roster.reason_text(reason),
			"roles": role_choices(candidate, config, texts),
		})
	return rows


## One entry per role the candidate can be hired as: {role, name, wage, label}.
## The default role comes first. Wage is coin per day (staff.json roles.<id>.wage).
static func role_choices(candidate: Candidate, config: StaffConfig, texts: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ordered: Array[StringName] = candidate.roles.duplicate()
	if ordered.has(config.default_role):
		ordered.erase(config.default_role)
		ordered.push_front(config.default_role)
	for role: StringName in ordered:
		var wage: int = config.wage_of(role)
		var role_name: String = config.role_name(role)
		out.append({
			"role": role,
			"name": role_name,
			"wage": wage,
			"label": String(texts.get("hire_as", "%s %d")) % [role_name, wage],
		})
	return out


## One row per job type: {type_id, label, level, buttons: [{level, active}]}.
static func job_rows(config: JobsConfig, priorities: JobPriorities) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for type_id: StringName in config.type_ids():
		var level: StringName = priorities.level_of(type_id)
		var buttons: Array[Dictionary] = []
		for name: StringName in config.level_names():
			buttons.append({"level": name, "active": name == level})
		rows.append({"type_id": type_id, "label": config.display_name(type_id), "level": level, "buttons": buttons})
	return rows


## One row per worker in hire order: {id, name, state, warn, text}. `warn` is
## Loyalty < warn_below (the row text then carries the warning).
static func roster_rows(roster: StaffRoster, texts: Dictionary, warn_below: int = -1) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for member: StaffMember in roster.members():
		var state_text: String = String(texts.get("state_%s" % member.state, member.state))
		var warn: bool = member.loyalty < warn_below
		var text: String = String(texts.get("roster_line", "%s %s")) % [member.name, state_text]
		if warn:
			text = String(texts.get("roster_warning", "%s %d")) % [text, member.loyalty]
		rows.append({
			"id": member.id,
			"name": member.name,
			"state": member.state,
			"warn": warn,
			"text": text,
		})
	return rows

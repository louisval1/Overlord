class_name Stance
extends RefCounted
## Crew stances (design/m45-intruders-and-command.md sections 4, 7; M45-S08).
## Capture and Kill auto-engage intruders and pick the finishing-blow source;
## Hold never moves to engage but fights an adjacent intruder. Ids match
## command.json "stances" and the staff.json combat.stance values.

const CAPTURE := &"capture"
const KILL := &"kill"
const HOLD := &"hold"

const ALL: Array[StringName] = [CAPTURE, KILL, HOLD]


## True for a known stance id.
static func is_valid(stance: StringName) -> bool:
	return ALL.has(stance)


## True when the stance walks to meet intruders (Capture, Kill).
static func engages(stance: StringName) -> bool:
	return stance == CAPTURE or stance == KILL


## Finishing-blow source for the alive roll: Kill is &"kill", everything else &"capture".
static func source_of(stance: StringName) -> StringName:
	return KILL if stance == KILL else CAPTURE


## Next stance in the cycle Capture -> Kill -> Hold (a UI toggle helper).
static func next(stance: StringName) -> StringName:
	var i: int = ALL.find(stance)
	return ALL[(i + 1) % ALL.size()]

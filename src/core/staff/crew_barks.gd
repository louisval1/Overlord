class_name CrewBarks
extends RefCounted
## Picks the speech-bubble line a crew member says for their current need state
## (design/theme-undercroft/crew-voices.md). Pure logic: the view shows the text.
##
## `data` is assets/data/barks.json (given name -> state -> line, plus "generic").
## `thresholds` = {food_below, rest_below, loyalty_below}. A member only barks when
## a need is low (hungry, tired, unhappy) or the state is `scared`; each member then
## waits `cooldown_seconds` before the next line.

var _data: Dictionary
var _thresholds: Dictionary
var _cooldown: float
var _next_at: Dictionary = {} # member id -> clock seconds


func _init(data: Dictionary, thresholds: Dictionary, cooldown_seconds: float = 45.0) -> void:
	_data = data
	_thresholds = thresholds
	_cooldown = cooldown_seconds


## The need state to speak about, or &"" when the member is fine.
func state_of(member: StaffMember, scared: bool = false) -> StringName:
	if scared:
		return &"scared"
	if member.food < float(_thresholds.get("food_below", 0.0)):
		return &"hungry"
	if member.rest < float(_thresholds.get("rest_below", 0.0)) and not member.asleep:
		return &"tired"
	if member.loyalty < int(_thresholds.get("loyalty_below", 0)):
		return &"unhappy"
	return &""


## The line for `state`, from the member's own voice sheet or the generic one.
func line(given_name: String, state: StringName) -> String:
	var voice: Variant = _data.get(given_name, {})
	if voice is Dictionary and (voice as Dictionary).has(String(state)):
		return String((voice as Dictionary)[String(state)])
	var generic: Variant = _data.get("generic", {})
	return String((generic as Dictionary).get(String(state), "")) if generic is Dictionary else ""


## A line to show now, or "" (fine, asleep, or still in cooldown). `clock` = seconds.
func bark_for(member: StaffMember, clock: float, scared: bool = false) -> String:
	if member.asleep:
		return ""
	var state: StringName = state_of(member, scared)
	if state == &"" or clock < float(_next_at.get(member.id, 0.0)):
		return ""
	_next_at[member.id] = clock + _cooldown
	return line(member.name.get_slice(" ", 0), state)

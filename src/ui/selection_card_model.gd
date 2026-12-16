class_name SelectionCardModel
extends RefCounted
## Data for the selection card (story M45-S12). Pure logic: describes the selected crew
## (name, role, Grit, stance), applies a stance to all of them through the engagement,
## and names the smart order for the hover cursor text. Duck-typed on `engagement`
## (combatant_of(member), set_stance(member, stance)) so tests can fake it.

var _selection: SelectionModel
var _member_of: Callable
var _engagement: Object
var _texts: Dictionary
var _behaviour_of: Callable # (id) -> StringName; optional


## selection: the command selection. member_of: (id) -> StaffMember or null.
func _init(selection: SelectionModel, member_of: Callable, engagement: Object, texts: Dictionary,
		behaviour_of: Callable = Callable()) -> void:
	_behaviour_of = behaviour_of
	_selection = selection
	_member_of = member_of
	_engagement = engagement
	_texts = texts


## One entry per selected unit: {id, name, role, grit, max_grit, stance, stance_text}.
func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in _selection.ids():
		var m: StaffMember = _member_of.call(id)
		if m == null:
			continue
		var c: Combatant = _engagement.call("combatant_of", m)
		out.append({
			"id": id,
			"name": m.name,
			"role": String(_texts.get("role_%s" % m.role, String(m.role).capitalize())),
			"grit": c.grit,
			"max_grit": c.max_grit,
			"stance": c.stance,
			"stance_text": String(_texts.get("stance_%s" % c.stance, String(c.stance).capitalize())),
			"behaviour": _behaviour(id),
			"behaviour_text": String(_texts.get("behaviour_%s" % _behaviour(id), "")),
		})
	return out


func _behaviour(id: int) -> StringName:
	return _behaviour_of.call(id) if _behaviour_of.is_valid() else &""


## Sets the stance of every selected unit. Returns how many changed.
func set_stance(stance: StringName) -> int:
	var n: int = 0
	for id: int in _selection.ids():
		var m: StaffMember = _member_of.call(id)
		if m != null and _engagement.call("set_stance", m, stance):
			n += 1
	return n


## The stance every selected unit shares (&"" when mixed or nothing selected).
func common_stance() -> StringName:
	var found: StringName = &""
	for e: Dictionary in entries():
		if found == &"":
			found = e["stance"]
		elif found != e["stance"]:
			return &""
	return found


## Stance of the first selected unit (&"" when none); decides Attack versus Capture text.
func first_stance() -> StringName:
	var all: Array[Dictionary] = entries()
	return all[0]["stance"] if not all.is_empty() else &""


## Hover cursor text for the smart order the right-click would give ("" for none).
func hover_text(order: Order) -> String:
	if order == null:
		return ""
	var key: String = ""
	match order.type:
		Order.Type.MOVE: key = "hover_move"
		Order.Type.SEAL: key = "hover_seal"
		Order.Type.UNSEAL: key = "hover_unseal"
		Order.Type.GUARD: key = "hover_guard"
		Order.Type.CAPTURE: key = "hover_capture"
		Order.Type.ATTACK:
			key = "hover_attack"
	if order.by_stance and (order.type == Order.Type.ATTACK or order.type == Order.Type.CAPTURE):
		key = "hover_capture" if first_stance() == Stance.CAPTURE else "hover_attack"
	return String(_texts.get(key, ""))

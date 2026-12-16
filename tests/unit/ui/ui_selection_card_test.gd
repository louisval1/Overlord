extends GdUnitTestSuite
## M45-S12: selection card model (entries, stance, hover text) and the card's stance buttons,
## against a fake engagement.

class FakeEngagement extends RefCounted:
	var combatants: Dictionary = {}

	func combatant_of(member: StaffMember) -> Combatant:
		if not combatants.has(member.id):
			combatants[member.id] = Combatant.make(StringName("c%d" % member.id), 6, 30, &"cudgel")
		return combatants[member.id]

	func set_stance(member: StaffMember, stance: StringName) -> bool:
		if not Stance.is_valid(stance):
			return false
		combatant_of(member).stance = stance
		return true


var _members: Dictionary = {}
var _selection: SelectionModel
var _engagement: FakeEngagement
var _texts: Dictionary


func before_test() -> void:
	_texts = DataFile.load_dict("res://assets/data/hud.json").get("texts", {})
	_members = {}
	for id: int in [1, 2]:
		var m := StaffMember.new()
		m.id = id
		m.name = "Unit %d" % id
		m.role = &"lookout"
		_members[id] = m
	_selection = SelectionModel.new(40, func(_id: int) -> bool: return true)
	_engagement = FakeEngagement.new()


func _model() -> SelectionCardModel:
	return SelectionCardModel.new(_selection, func(id: int) -> StaffMember: return _members.get(id, null), _engagement, _texts)


func test_entries_list_name_role_grit_stance() -> void:
	_selection.select_one(1)
	var entries: Array[Dictionary] = _model().entries()
	assert_int(entries.size()).is_equal(1)
	assert_str(entries[0]["name"]).is_equal("Unit 1")
	assert_str(entries[0]["role"]).is_equal("Lookout")
	assert_int(entries[0]["grit"]).is_equal(6)
	assert_str(entries[0]["stance_text"]).is_equal("Hold")


func test_set_stance_applies_to_all_selected() -> void:
	_selection.set_ids([1, 2] as Array[int])
	var model: SelectionCardModel = _model()
	assert_int(model.set_stance(Stance.KILL)).is_equal(2)
	assert_str(String(model.common_stance())).is_equal("kill")
	_engagement.set_stance(_members[2], Stance.CAPTURE)
	assert_str(String(model.common_stance())).is_equal("")
	assert_int(model.set_stance(&"bogus")).is_equal(0)


func test_hover_text_per_order() -> void:
	_selection.select_one(1)
	var model: SelectionCardModel = _model()
	assert_str(model.hover_text(Order.move(Vector2i(1, 1)))).is_equal("Move")
	assert_str(model.hover_text(null)).is_equal("")
	var attack := Order.new()
	attack.type = Order.Type.ATTACK
	attack.by_stance = true
	assert_str(model.hover_text(attack)).is_equal("Attack")
	_engagement.set_stance(_members[1], Stance.CAPTURE)
	assert_str(model.hover_text(attack)).is_equal("Capture")
	var seal := Order.new()
	seal.type = Order.Type.SEAL
	assert_str(model.hover_text(seal)).is_equal("Seal door")


func test_stance_button_changes_stance_and_card_hides_when_empty() -> void:
	var command := CommandController.new(null, null, null, CommandConfig.new())
	command.selection = _selection
	var card := SelectionCard.new()
	card.setup(_model(), command, _texts, StyleBoxFlat.new())
	add_child(card)
	auto_free(card)
	assert_bool(card.is_card_visible()).is_false()
	_selection.select_one(1)
	assert_bool(card.is_card_visible()).is_true()
	card.stance_button(Stance.KILL).pressed.emit()
	assert_str(String(_engagement.combatant_of(_members[1]).stance)).is_equal("kill")
	assert_bool(card.stance_button(Stance.KILL).button_pressed).is_true()
	card.show_box(Vector2(10, 10), Vector2(60, 50), true)
	assert_bool(card.box_visible()).is_true()

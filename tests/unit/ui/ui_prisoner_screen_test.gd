extends GdUnitTestSuite
## M45-S13b: prisoner screen model rows and option reasons, and the screen's buttons
## (a click forwards one decision), all against a fake PrisonerService.

class FakeService extends RefCounted:
	signal prisoner_decided(captive_id: int, option_id: StringName)
	var decisions: Array = []
	var ransom_ok: bool = true

	func options_for(captive_id: int) -> Array[Dictionary]:
		return [
			{"id": &"ransom", "label": "Ransom", "enabled": ransom_ok, "reason": "" if ransom_ok else "A Watchman has no ransom"},
			{"id": &"recruit", "label": "Recruit", "enabled": false, "reason": "Needs M45-S11b"},
			{"id": &"release", "label": "Release", "enabled": true, "reason": ""},
		]

	func decide(captive_id: int, option_id: StringName) -> Dictionary:
		decisions.append([captive_id, option_id])
		prisoner_decided.emit(captive_id, option_id)
		return {"ok": true, "reason": "", "text": "Ransomed for 20 Coin"}


var _captives: Array[Captive] = []


func before_test() -> void:
	_captives = []
	var c := Captive.new()
	c.intruder_id = 7
	c.type_id = &"burglar"
	c.days_held = 2.6
	c.slot_cell = Vector2i(3, 4)
	_captives.append(c)
	var tied := Captive.new()
	tied.intruder_id = 9
	tied.type_id = &"watchman"
	_captives.append(tied)


func _model(service: FakeService) -> PrisonerScreenModel:
	var texts: Dictionary = DataFile.load_dict("res://assets/data/hud.json").get("texts", {})
	return PrisonerScreenModel.new(service, func() -> Array[Captive]: return _captives,
		func(id: int) -> Dictionary: return {"grit": 2, "max_grit": 6} if id == 7 else {"grit": 6, "max_grit": 6}, texts)


func test_frame_by_health() -> void:
	assert_str(String(PrisonerScreenModel.frame_for(6, 6, true))).is_equal("healthy")
	assert_str(String(PrisonerScreenModel.frame_for(3, 6, true))).is_equal("hurt")
	assert_str(String(PrisonerScreenModel.frame_for(0, 6, true))).is_equal("downed")
	assert_str(String(PrisonerScreenModel.frame_for(6, 6, false))).is_equal("bound")


func test_rows_show_type_grit_days_and_three_options() -> void:
	var rows: Array[Dictionary] = _model(FakeService.new()).rows()
	assert_int(rows.size()).is_equal(2)
	assert_str(rows[0]["type_name"]).is_equal("Burglar")
	assert_str(rows[0]["grit_text"]).is_equal("Grit 2/6")
	assert_str(rows[0]["days_text"]).is_equal("2 days held")
	assert_str(String(rows[0]["frame"])).is_equal("hurt")
	assert_str(String(rows[1]["frame"])).is_equal("bound")
	var ids: Array = []
	for o: Dictionary in rows[0]["options"]:
		ids.append(String(o["id"]))
	assert_array(ids).is_equal(["ransom", "recruit", "release"])


func test_missing_option_is_disabled_with_a_reason() -> void:
	var model := PrisonerScreenModel.new(null, func() -> Array[Captive]: return _captives, Callable(), {"prisoner_unavailable": "Unavailable"})
	var options: Array[Dictionary] = model.options(7)
	assert_bool(options[0]["enabled"]).is_false()
	assert_str(options[0]["reason"]).is_equal("Unavailable")
	assert_bool(model.decide(7, &"ransom")["ok"]).is_false()


func test_screen_ransom_click_decides_once_and_shows_text() -> void:
	var service := FakeService.new()
	var screen := PrisonerScreen.new()
	var texts: Dictionary = DataFile.load_dict("res://assets/data/hud.json").get("texts", {})
	screen.setup(_model(service), texts, StyleBoxFlat.new())
	add_child(screen)
	auto_free(screen)
	screen.open()
	assert_int(screen.row_count()).is_equal(2)
	assert_bool(screen.decision_button(7, &"recruit").disabled).is_true()
	assert_bool(screen.decision_button(7, &"ransom").disabled).is_false()
	screen.decision_button(7, &"ransom").pressed.emit()
	assert_int(service.decisions.size()).is_equal(1)
	assert_array(service.decisions[0]).is_equal([7, &"ransom"])
	assert_str(screen.status_text()).is_equal("Ransomed for 20 Coin")


func test_disabled_ransom_shows_its_reason() -> void:
	var service := FakeService.new()
	service.ransom_ok = false
	var screen := PrisonerScreen.new()
	screen.setup(_model(service), {}, StyleBoxFlat.new())
	add_child(screen)
	auto_free(screen)
	screen.open()
	assert_bool(screen.decision_button(9, &"ransom").disabled).is_true()
	assert_str(screen.decision_button(9, &"ransom").tooltip_text).is_equal("A Watchman has no ransom")
	assert_object(screen.find_child("Why_ransom_9", true, false)).is_not_null()


func test_empty_list_shows_none_line() -> void:
	_captives.clear()
	var screen := PrisonerScreen.new()
	screen.setup(_model(FakeService.new()), {}, StyleBoxFlat.new())
	add_child(screen)
	auto_free(screen)
	screen.open()
	assert_object(screen.find_child("Empty", true, false)).is_not_null()

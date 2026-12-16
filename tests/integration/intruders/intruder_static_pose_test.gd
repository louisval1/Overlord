extends GdUnitTestSuite
## Intruders with no animated rig (spy, watchman, sergeant) draw from static pose files:
## a model (not the red capsule), idle at rest, one pose visible at a time.

const MAIN_SCENE := "res://src/main.tscn"


func test_watchman_uses_pose_models_not_a_capsule() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var intruders: IntruderController = main.debug_intruders()
	var watchman: Intruder = intruders.spawn(&"watchman")
	var view: IntruderView = main.debug_intruder_view()
	view.refresh(-1.0)
	var unit: Node3D = view.unit_of(watchman.id)
	assert_object(unit.get_node_or_null("Capsule")).is_null()
	var model: Node3D = unit.get_node("Model")
	var shown: int = 0
	for child: Node in model.get_children():
		if child is Node3D and (child as Node3D).visible:
			shown += 1
	assert_int(shown).is_equal(1)
	assert_str(String(view.pose_of(watchman.id))).is_equal("idle")

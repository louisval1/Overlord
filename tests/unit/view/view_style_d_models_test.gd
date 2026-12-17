extends GdUnitTestSuite
## Style D Runner and Thug (AR-097, design/unit-styles/tech-spec.md section 5): each GLB
## loads with one AnimationPlayer holding the clips the crew view maps to, and the view
## plays them. The Thug is role id "lookout"; Tinker keeps the old rig.

const DIR := "res://assets/models/units/style_d/"
const COMMON: Array[String] = ["idle", "walk", "run", "strike", "downed", "carried", "bind"]
const CREW: Array[String] = ["work", "mend", "repair", "haul", "guard", "patrol", "eat", "drink", "sit", "sleep", "chat_a", "chat_b", "scared", "held"]
const MAP := "bbbbbbbbbb\nb........s\nbbbbbbbbbb\n"


func _player_of(file: String) -> AnimationPlayer:
	var scene := load(DIR + file) as PackedScene
	assert_object(scene).is_not_null()
	var root: Node = auto_free(scene.instantiate())
	var players: Array[Node] = root.find_children("*", "AnimationPlayer", true, false)
	assert_int(players.size()).is_equal(1)
	return players[0] as AnimationPlayer


func _check_clips(file: String) -> void:
	var player := _player_of(file)
	for clip: String in COMMON + CREW:
		assert_bool(player.has_animation(clip)).override_failure_message("%s lacks clip %s" % [file, clip]).is_true()


func test_runner_glb_has_expected_clips() -> void:
	_check_clips("runner.glb")


func test_thug_glb_has_expected_clips() -> void:
	_check_clips("thug.glb")


func test_models_share_one_30_bone_skeleton() -> void:
	var names: Array = []
	for file: String in ["runner.glb", "thug.glb"]:
		var root: Node = auto_free((load(DIR + file) as PackedScene).instantiate())
		var skeletons: Array[Node] = root.find_children("*", "Skeleton3D", true, false)
		assert_int(skeletons.size()).is_equal(1)
		var skeleton := skeletons[0] as Skeleton3D
		assert_int(skeleton.get_bone_count()).is_equal(30)
		var list: Array = []
		for i: int in skeleton.get_bone_count():
			list.append(skeleton.get_bone_name(i))
		list.sort()
		names.append(list)
	assert_array(names[0]).is_equal(names[1])


func test_config_maps_runner_and_lookout_to_style_d_and_every_clip_exists() -> void:
	var models: Dictionary = UnitPose.load_file()
	for role: String in ["runner", "lookout"]:
		var def: Dictionary = models["roles"][role]
		assert_str(String(def["rig"])).starts_with(DIR)
		var player := _player_of(String(def["rig"]).get_file())
		for pose: String in def["clips"]:
			assert_bool(player.has_animation(StringName(def["clips"][pose]))).override_failure_message("%s.%s -> %s" % [role, pose, def["clips"][pose]]).is_true()
	assert_bool(String(models["roles"]["tinker"]["rig"]).contains("style_d")).is_false()


func _view(world: StaffWorld) -> StaffView:
	var view: StaffView = auto_free(StaffView.new())
	add_child(view)
	view.bind(world.roster, world.controller, world.tiles.height_of(&"floor"), 0, "!", {}, UnitPose.load_file())
	return view


func test_view_gives_lookout_the_thug_and_keeps_team_ring() -> void:
	var world := StaffWorld.new(MAP, Vector2i(1, 1))
	var view := _view(world)
	var member: StaffMember = world.hire(1)[0]
	# Role is fixed at hire: drop the unit built for the runner, then rebuild it as a lookout.
	member.role = &"lookout"
	world.roster._members.erase(member)
	view.refresh(-1.0)
	world.roster._members.append(member)
	view.refresh(-1.0)
	var unit: Node3D = view.capsule_of(1)
	assert_object(unit.get_node_or_null("TeamRing")).is_not_null()
	assert_object(view.model_of(1)).is_not_null()
	var player := view.model_of(1).find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	assert_bool(player.has_animation("guard")).is_true()
	assert_bool(player.has_animation("strike")).is_true()

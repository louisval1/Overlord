extends GdUnitTestSuite
## Style D Runner and Thug (AR-097, design/unit-styles/tech-spec.md section 5): each GLB
## loads with one AnimationPlayer holding the clips the crew view maps to, and the view
## plays them. The Thug is role id "lookout". Batch 2 adds Tinker (crew) and Burglar, Spy and
## Watch (intruders: types burglar, spy, watchman); the Sergeant keeps its static poses.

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


func test_tinker_glb_has_expected_clips() -> void:
	# Role-specific crew clips are exported only for the roles that use them (tech-spec 5).
	var player := _player_of("tinker.glb")
	for clip: String in COMMON + ["work", "mend", "repair", "haul", "eat", "sit", "sleep", "chat_a", "chat_b", "scared"]:
		assert_bool(player.has_animation(clip)).override_failure_message("tinker.glb lacks clip %s" % clip).is_true()


func test_intruder_glbs_have_expected_clips() -> void:
	for file: String in ["burglar.glb", "spy.glb", "watch.glb"]:
		var player := _player_of(file)
		for clip: String in COMMON + ["captured"]:
			assert_bool(player.has_animation(clip)).override_failure_message("%s lacks clip %s" % [file, clip]).is_true()
	for file: String in ["burglar.glb", "spy.glb"]:
		var player := _player_of(file)
		for clip: String in ["sneak", "flee", "pick_lock", "steal"]:
			assert_bool(player.has_animation(clip)).override_failure_message("%s lacks clip %s" % [file, clip]).is_true()


func test_models_share_one_30_bone_skeleton() -> void:
	var names: Array = []
	for file: String in ["runner.glb", "thug.glb", "tinker.glb", "burglar.glb", "spy.glb", "watch.glb"]:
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
	for role: String in ["runner", "lookout", "tinker"]:
		var def: Dictionary = models["roles"][role]
		assert_str(String(def["rig"])).starts_with(DIR)
		var player := _player_of(String(def["rig"]).get_file())
		for pose: String in def["clips"]:
			assert_bool(player.has_animation(StringName(def["clips"][pose]))).override_failure_message("%s.%s -> %s" % [role, pose, def["clips"][pose]]).is_true()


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


const INTRUDER_CORRIDOR := "bbbbbbbbbbbb\nb..........b\nbbbbbbbbbbbb\n"
const INTRUDER_HEIGHTS := {&"burglar": 1.6, &"spy": 1.8, &"watchman": 1.85}
const INTRUDER_FILES := {&"burglar": "burglar.glb", &"spy": "spy.glb", &"watchman": "watch.glb"}


func test_config_maps_intruders_to_style_d_and_every_clip_exists() -> void:
	var config := IntruderConfig.load_file()
	for type_id: StringName in INTRUDER_FILES:
		var def: Dictionary = config.type_def(type_id)["model"]
		assert_str(String(def["rig"])).is_equal(DIR + INTRUDER_FILES[type_id])
		assert_float(float(def["target_height"])).is_equal(INTRUDER_HEIGHTS[type_id])
		assert_bool(def.has("poses")).is_false()
		assert_float(float(def["blend_seconds"])).is_equal(0.15)
		var player := _player_of(INTRUDER_FILES[type_id])
		for key: String in def["clips"]:
			assert_bool(player.has_animation(StringName(def["clips"][key]))).override_failure_message("%s.%s -> %s" % [type_id, key, def["clips"][key]]).is_true()
		for clip: String in def["once"]:
			assert_bool(player.has_animation(StringName(clip))).is_true()
	# The Sergeant is not converted: it keeps its static poses.
	assert_bool(config.type_def(&"sergeant")["model"].has("poses")).is_true()


func _intruder_view() -> Array:
	var tiles: TileCatalog = GridFixtures.catalog()
	var map: MapData = MapLoader.parse(INTRUDER_CORRIDOR, tiles)["map"]
	var nav := NavGrid.new(map, Walkability.new(map, tiles, RoomRegistry.new(), RoomsFixtures.rooms()))
	var catalog := BarrierCatalog.load_file()
	var reg := BarrierRegistry.new(catalog)
	var resolver := BreachResolver.load_file(catalog)
	var config := IntruderConfig.load_file()
	var ctl := IntruderController.new(nav, reg, resolver, catalog, config, CombatConfig.load_file(), CombatRng.new(), 10)
	ctl.entrance = Vector2i(1, 1)
	var view: IntruderView = auto_free(IntruderView.new())
	add_child(view)
	view.bind(ctl, config, 0.0)
	return [ctl, view]


func test_intruder_view_builds_rig_scales_and_plays_mapped_clips() -> void:
	var made := _intruder_view()
	var ctl: IntruderController = made[0]
	var view: IntruderView = made[1]
	for type_id: StringName in INTRUDER_FILES:
		var it: Intruder = ctl.spawn(type_id)
		view.refresh(-1.0)
		assert_object(view.unit_of(it.id).get_node_or_null("Capsule")).is_null()
		var model := view.model_of(it.id)
		assert_object(model).is_not_null()
		var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
		assert_int(players.size()).is_equal(1)
		var player := players[0] as AnimationPlayer
		assert_int(model.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.name.begins_with("Pose_")).size()).is_equal(0)
		# Loop table: one-shots hold the last frame, captured loops.
		assert_int(player.get_animation(&"downed").loop_mode).is_equal(Animation.LOOP_NONE)
		assert_int(player.get_animation(&"strike").loop_mode).is_equal(Animation.LOOP_LINEAR)
		assert_int(player.get_animation(&"captured").loop_mode).is_equal(Animation.LOOP_LINEAR)
		assert_int(player.get_animation(&"idle").loop_mode).is_equal(Animation.LOOP_LINEAR)
		assert_str(String(view.clip_of(it.id))).is_equal("idle")
		var def: Dictionary = (IntruderConfig.load_file().type_def(type_id)["model"] as Dictionary)
		for pair: Array in [
			[IntruderController.DOWNED, "downed"], [IntruderController.BOUND, "bound"],
			[IntruderController.CARRIED, "carried"], [IntruderController.CAPTIVE, "captive"],
			[IntruderController.BREACHING, "breach"], [IntruderController.AT_GOAL, "goal"]]:
			it.mode = pair[0]
			view.refresh(-1.0)
			var want: StringName = StringName(String(def["clips"].get(pair[1], "idle")))
			assert_str(String(view.clip_of(it.id))).override_failure_message("%s %s" % [type_id, pair[0]]).is_equal(String(want))
			assert_str(player.current_animation).is_equal(String(want))
		it.mode = IntruderController.DOWNED
		view.refresh(-1.0)
		assert_str(String(view.clip_of(it.id))).is_equal("downed")

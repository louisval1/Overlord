extends GdUnitTestSuite
## M3-S08: one capsule per worker, placed at the controller's fractional position.

const WALK_MAP := "bbbbbbbbbb\nb........s\nbbbbbbbbbb\n"


func _view(world: StaffWorld) -> StaffView:
	var view: StaffView = auto_free(StaffView.new())
	add_child(view)
	view.bind(world.roster, world.controller, world.tiles.height_of(&"floor"))
	return view


func _world() -> StaffWorld:
	return StaffWorld.new(WALK_MAP, Vector2i(1, 1))


func _designate(world: StaffWorld, cells: Array[Vector2i]) -> void:
	JobDesignation.designate(world.board, world.map, world.tiles, world.jobs_config, cells)


func test_capsule_is_created_per_hired_worker_with_capsule_mesh() -> void:
	var world := _world()
	var view := _view(world)
	assert_int(view.capsule_count()).is_equal(0)
	world.hire(2)
	assert_int(view.capsule_count()).is_equal(2)
	var mesh := view.capsule_of(1).get_node("Capsule").mesh as CapsuleMesh
	assert_float(mesh.height).is_equal_approx(1.7, 0.001)
	assert_float(mesh.radius).is_equal_approx(0.3, 0.001)


func test_capsule_is_removed_when_worker_leaves_roster() -> void:
	var world := _world()
	var view := _view(world)
	world.hire(2)
	world.roster._members.remove_at(0)
	view.refresh()
	assert_int(view.capsule_count()).is_equal(1)
	assert_object(view.capsule_of(1)).is_null()
	assert_object(view.capsule_of(2)).is_not_null()


func test_capsule_stands_on_floor_at_cell_centre() -> void:
	var world := _world()
	var view := _view(world)
	world.hire(1)
	var position: Vector3 = view.capsule_of(1).position
	assert_float(position.x).is_equal_approx(1.5, 0.001)
	assert_float(position.z).is_equal_approx(1.5, 0.001)
	assert_float(position.y).is_equal_approx(0.1, 0.001) # unit root (feet) on the floor top


func test_capsule_follows_fractional_position_between_cells() -> void:
	var world := _world()
	var view := _view(world)
	world.hire(1)
	_designate(world, [Vector2i(9, 1)] as Array[Vector2i])
	world.controller.tick(3) # claim, then two ticks into the first step
	view.refresh()
	var cell_position: Vector2 = world.controller.position_of(1)
	assert_float(cell_position.x - floorf(cell_position.x)).is_greater(0.0)
	var position: Vector3 = view.capsule_of(1).position
	assert_float(position.x).is_equal_approx(cell_position.x + 0.5, 0.001)
	assert_float(position.z).is_equal_approx(cell_position.y + 0.5, 0.001)


func test_capsule_colour_changes_with_state() -> void:
	var world := _world()
	var view := _view(world)
	world.hire(1)
	var idle: Material = (view.capsule_of(1).get_node("Capsule") as MeshInstance3D).material_override
	_designate(world, [Vector2i(9, 1)] as Array[Vector2i])
	world.controller.tick(2)
	view.refresh()
	assert_str(String(world.controller.state_of(1))).is_equal("walking")
	assert_object((view.capsule_of(1).get_node("Capsule") as MeshInstance3D).material_override).is_not_same(idle)
	assert_bool(((view.capsule_of(1).get_node("Capsule") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color == UiPalette.TEXT).is_true()


func test_view_takes_no_mouse_input() -> void:
	var world := _world()
	var view := _view(world)
	world.hire(1)
	assert_bool(view.capsule_of(1).get_class() == "Node3D").is_true()
	# Only the capsule, the team ring, the Loyalty label and the status sprite (no collision shape, no Control).
	assert_int(view.capsule_of(1).get_child_count()).is_equal(4)
	assert_bool(view.capsule_of(1).get_child(0) is MeshInstance3D).is_true()
	assert_str(view.capsule_of(1).get_child(1).name).is_equal("TeamRing")
	assert_bool(view.capsule_of(1).get_child(2) is Label3D).is_true()
	assert_bool(view.capsule_of(1).get_child(3) is Sprite3D).is_true()


func test_loyalty_icon_shows_only_below_threshold() -> void:
	var world := _world()
	var members: Array[StaffMember] = world.hire(2)
	var view: StaffView = auto_free(StaffView.new())
	add_child(view)
	view.bind(world.roster, world.controller, world.tiles.height_of(&"floor"), 40, "!")
	members[0].loyalty = 39
	members[1].loyalty = 40
	view.refresh(-1.0)
	assert_bool(view.icon_visible(members[0].id)).is_true()
	assert_bool(view.icon_visible(members[1].id)).is_false()
	members[0].loyalty = 60
	view.refresh(-1.0)
	assert_bool(view.icon_visible(members[0].id)).is_false()


func _model_view(world: StaffWorld) -> StaffView:
	var view: StaffView = auto_free(StaffView.new())
	add_child(view)
	view.bind(world.roster, world.controller, world.tiles.height_of(&"floor"), 0, "!", {}, UnitPose.load_file())
	return view


func test_runner_uses_animated_rig_scaled_to_target_height() -> void:
	var world := _world()
	var view := _model_view(world)
	world.hire(1)
	var model: Node3D = view.model_of(1)
	assert_object(model).is_not_null()
	assert_object(view.capsule_of(1).get_node_or_null("Capsule")).is_null()
	assert_int(model.find_children("*", "AnimationPlayer", true, false).size()).is_equal(1)
	# Mesh height in unit space equals target_height (1.7 m).
	var lo: float = INF
	var hi: float = -INF
	for found: Node in model.find_children("*", "MeshInstance3D", true, false):
		var m := found as MeshInstance3D
		var t: Transform3D = Transform3D.IDENTITY
		var cur: Node = m
		while cur != model.get_parent():
			if cur is Node3D:
				t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var box: AABB = t * m.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
	assert_float(hi - lo).is_equal_approx(1.6, 0.05) # runner role target_height (AR-097)
	assert_float(lo).is_equal_approx(0.0, 0.05)


func test_walking_runner_plays_walk_clip_and_faces_travel_direction() -> void:
	var world := _world()
	var view := _model_view(world)
	world.hire(1)
	_designate(world, [Vector2i(9, 1)] as Array[Vector2i])
	world.controller.tick(3)
	view.refresh(0.05)
	assert_str(String(view.pose_of(1))).is_equal("walk")
	var player := view.model_of(1).find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	assert_str(player.current_animation).is_equal("walk")
	# Walking +x: yaw atan2(1, 0) = 90 degrees (smoothed, so only requires turning toward it).
	for _i: int in 40:
		world.controller.tick(1)
		view.refresh(0.05)
	assert_float(wrapf(view.model_of(1).rotation.y, -PI, PI)).is_equal_approx(wrapf(PI * 0.5 + deg_to_rad(float(view.model_of(1).get_meta("facing_deg", 0.0))), -PI, PI), 0.1)


func test_unknown_role_without_default_falls_back_to_capsule() -> void:
	var world := _world()
	var view: StaffView = auto_free(StaffView.new())
	add_child(view)
	view.bind(world.roster, world.controller, 0.0, 0, "!", {}, {"roles": {"runner": {"rig": "res://missing.glb", "poses": {}}}, "default_role": "runner"})
	world.hire(1)
	assert_object(view.model_of(1)).is_null()
	assert_object(view.capsule_of(1).get_node("Capsule")).is_not_null()

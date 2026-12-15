extends GdUnitTestSuite
## MapView redraws only the layers of the kinds involved in a change.


func _view(map: MapData) -> MapView:
	var view: MapView = auto_free(MapView.new())
	add_child(view)
	view.build(map, GridFixtures.catalog(), Color.TEAL, Color.ORANGE)
	return view


func test_changing_one_cell_updates_only_old_and_new_layers() -> void:
	var map := GridFixtures.small_map()
	var view := _view(map)
	var soft_before: int = view.layer_instance_count(&"soft_rock")
	var floor_before: int = view.layer_instance_count(&"floor")
	var bedrock_node: MultiMeshInstance3D = view.layer_node(&"bedrock")
	var bedrock_count: int = view.layer_instance_count(&"bedrock")
	map.set_kind(Vector2i(0, 1), &"floor")
	assert_int(view.layer_instance_count(&"soft_rock")).is_equal(soft_before - 1)
	assert_int(view.layer_instance_count(&"floor")).is_equal(floor_before + 1)
	assert_int(view.layer_instance_count(&"bedrock")).is_equal(bedrock_count)
	assert_object(view.layer_node(&"bedrock")).is_same(bedrock_node)


func test_layer_names_stay_clean_after_updates() -> void:
	var map := GridFixtures.small_map()
	var view := _view(map)
	map.set_kind(Vector2i(0, 1), &"floor")
	map.set_kind(Vector2i(0, 2), &"floor")
	assert_str(view.layer_node(&"floor").name).is_equal("Layer_floor")
	assert_str(view.layer_node(&"soft_rock").name).is_equal("Layer_soft_rock")


func test_emptied_layer_is_removed_and_new_kind_gets_a_layer() -> void:
	var map := MapData.new(2, 1, &"floor")
	var view := _view(map)
	assert_int(view.layer_instance_count(&"soft_rock")).is_equal(0)
	map.set_kind(Vector2i(0, 0), &"soft_rock")
	assert_int(view.layer_instance_count(&"soft_rock")).is_equal(1)
	assert_int(view.layer_instance_count(&"floor")).is_equal(1)
	map.set_kind(Vector2i(1, 0), &"soft_rock")
	assert_object(view.layer_node(&"floor")).is_null()


func test_selection_marker_height_follows_kind_change() -> void:
	var map := GridFixtures.small_map()
	var view := _view(map)
	view.show_selection(Vector2i(0, 1))
	var marker: MeshInstance3D = view._select_marker
	var before: float = marker.position.y
	map.set_kind(Vector2i(0, 1), &"floor")
	assert_float(marker.position.y).is_less(before)
	assert_float(marker.position.y).is_equal_approx(0.1 + MapView.MARKER_LIFT, 0.001)


func test_rebuild_with_new_map_stops_following_old_map() -> void:
	var old_map := GridFixtures.small_map()
	var view := _view(old_map)
	var new_map := MapData.new(2, 2, &"floor")
	view.build(new_map, GridFixtures.catalog(), Color.TEAL, Color.ORANGE)
	old_map.set_kind(Vector2i(0, 1), &"bedrock")
	assert_int(view.layer_instance_count(&"bedrock")).is_equal(0)

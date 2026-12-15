extends GdUnitTestSuite
## MapView drag preview: colour by validity, rock-top height, no mouse input.


func _view() -> MapView:
	var view: MapView = auto_free(MapView.new())
	add_child(view)
	view.build(GridFixtures.small_map(), GridFixtures.catalog(), Color.TEAL, Color.ORANGE)
	return view


func _colour(view: MapView) -> Color:
	return ((view.drag_preview_node().mesh as BoxMesh).material as StandardMaterial3D).albedo_color


func test_preview_is_amber_when_diggable_and_red_when_not() -> void:
	var view := _view()
	view.show_drag_preview(Rect2i(0, 1, 2, 2), true)
	assert_bool(view.is_drag_preview_visible()).is_true()
	assert_float(_colour(view).r).is_equal_approx(UiPalette.AMBER.r, 0.001)
	view.show_drag_preview(Rect2i(0, 0, 2, 1), false)
	assert_float(_colour(view).r).is_equal_approx(UiPalette.SIGNAL_RED.r, 0.001)
	assert_float(_colour(view).g).is_equal_approx(UiPalette.SIGNAL_RED.g, 0.001)


func test_preview_covers_rect_at_rock_top_and_hides() -> void:
	var view := _view()
	view.show_drag_preview(Rect2i(1, 1, 3, 2), true)
	var node := view.drag_preview_node()
	assert_vector(node.position).is_equal_approx(Vector3(2.5, 1.54, 2.0), Vector3(0.001, 0.001, 0.001))
	assert_vector((node.mesh as BoxMesh).size).is_equal_approx(Vector3(3.0, 0.04, 2.0), Vector3(0.001, 0.001, 0.001))
	view.hide_drag_preview()
	assert_bool(view.is_drag_preview_visible()).is_false()


func test_preview_is_a_mesh_without_collision() -> void:
	var view := _view()
	assert_object(view.drag_preview_node()).is_instanceof(MeshInstance3D)
	assert_int(view.drag_preview_node().get_child_count()).is_equal(0)

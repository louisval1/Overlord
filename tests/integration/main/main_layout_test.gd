extends GdUnitTestSuite
## Integration: HUD panels never overlap each other or the toolbar, and no button is
## narrower than its text, at the default window and at a small one.

const MAIN_SCENE := "res://src/main.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1024, 600)]

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size


func after_test() -> void:
	get_tree().root.size = _original_window_size


func test_panels_do_not_overlap_and_no_button_is_clipped() -> void:
	for size: Vector2i in SIZES:
		get_tree().root.size = size
		var runner := scene_runner(MAIN_SCENE)
		await runner.simulate_frames(5)
		var main: Node = runner.scene()
		_assert_clean(main, size) # idle: dock only
		for category: StringName in [&"zones", &"dig", &"defence"]:
			main._hud.dock().open_flyout(category)
			await runner.simulate_frames(5)
			_assert_clean(main, size) # each flyout beside the dock
			_assert_dock_sizes(main, size)
		main._hud.show_tab(&"rooms")
		await runner.simulate_frames(5)
		_assert_clean(main, size) # Zones flyout and First steps, no Staff panel
		main.debug_staff_panel().toggle()
		await runner.simulate_frames(5)
		_assert_clean(main, size) # Staff panel open: the left stack steps aside
		runner.scene().queue_free()
		await await_idle_frame()


func _assert_clean(main: Node, size: Vector2i) -> void:
	var rects: Dictionary = _visible_panel_rects(main)
	var names: Array = rects.keys()
	for i: int in names.size():
		for j: int in range(i + 1, names.size()):
			var a: Rect2 = rects[names[i]]
			var b: Rect2 = rects[names[j]]
			assert_bool(a.intersects(b)).override_failure_message(
				"%s overlaps %s at %s: %s vs %s" % [names[i], names[j], size, a, b]).is_false()
	for button: Button in _all_buttons(main._hud):
		if not button.is_visible_in_tree() or button.text == "":
			continue
		assert_bool(button.size.x + 0.5 >= button.get_minimum_size().x).override_failure_message(
			"Button '%s' is narrower than its text at %s" % [button.text, size]).is_true()


func _visible_panel_rects(main: Node) -> Dictionary:
	var out: Dictionary = {}
	var hud: Node = main._hud
	for path: String in ["Root/LeftDock", "Root/RightDock"]:
		var dock: Control = hud.get_node(path)
		for child: Node in dock.get_children():
			if child is Control and (child as Control).is_visible_in_tree():
				out["%s/%s" % [dock.name, child.name]] = (child as Control).get_global_rect()
	var toolbar: Control = hud.find_child("Toolbar", true, false)
	if toolbar.is_visible_in_tree():
		out["Toolbar"] = toolbar.get_global_rect()
	var help: Control = hud.find_child("HelpButton", true, false)
	if help != null and help.is_visible_in_tree():
		out["HelpButton"] = help.get_global_rect() # the ? button must not sit under the dock
	var dock: ToolDock = hud.dock()
	out["DockPanel"] = dock.dock_panel().get_global_rect()
	if dock.is_flyout_open():
		out["Flyout"] = dock.flyout_panel().get_global_rect()
	var staff: Control = main.debug_staff_panel()
	if staff.is_visible_in_tree():
		out["StaffPanel"] = staff.get_global_rect()
	return out


func _assert_dock_sizes(main: Node, size: Vector2i) -> void:
	var dock: ToolDock = main._hud.dock()
	var want: float = 72.0 if size.x >= 1200 else 56.0
	for id: StringName in dock.category_ids():
		var button: Button = dock.dock_button(id)
		assert_float(button.size.y).override_failure_message("dock button %s height at %s" % [id, size]).is_greater_equal(want)
		assert_int(button.focus_mode).is_equal(Control.FOCUS_ALL)
		assert_int(button.get_theme_font_size("font_size")).is_greater_equal(18)
	var fly: Rect2 = dock.flyout_panel().get_global_rect()
	assert_float(fly.size.x).override_failure_message("flyout %s width %s at %s" % [dock.flyout_id(), fly.size.x, size]).is_less_equal(400.5)
	assert_float(fly.size.y).is_less_equal(420.5)
	assert_bool(Rect2(Vector2.ZERO, Vector2(size)).encloses(fly)).override_failure_message("flyout %s leaves the window %s" % [fly, size]).is_true()


func _all_buttons(node: Node) -> Array[Button]:
	var found: Array[Button] = []
	for n: Node in node.find_children("*", "Button", true, false):
		found.append(n as Button)
	return found

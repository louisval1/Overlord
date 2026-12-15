extends GdUnitTestSuite
## ToolController routing (SELECT only for now).


func test_click_with_select_emits_cell_info() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	var infos: Array[CellInfo] = []
	tools.cell_selected.connect(func(i: CellInfo) -> void: infos.append(i))
	tools.click(Vector2i(0, 1))
	assert_int(infos.size()).is_equal(1)
	assert_str(infos[0].display_name).is_equal("Soft rock")
	assert_bool(infos[0].diggable).is_true()
	assert_that(tools.selected_cell).is_equal(Vector2i(0, 1))


func test_cancel_clears_selection_and_emits() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	var cleared: Array[bool] = []
	tools.selection_cleared.connect(func() -> void: cleared.append(true))
	tools.click(Vector2i(2, 1))
	tools.cancel()
	assert_that(tools.selected_cell).is_equal(GridMath.INVALID_CELL)
	assert_int(cleared.size()).is_equal(1)


func test_hover_emits_cell() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	var seen: Array[Vector2i] = []
	tools.hover_changed.connect(func(c: Vector2i) -> void: seen.append(c))
	tools.hover(Vector2i(2, 2))
	assert_array(seen).is_equal([Vector2i(2, 2)])


func test_dig_tool_click_does_not_select() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	tools.set_tool(ToolController.Tool.DIG)
	tools.click(Vector2i(0, 1))
	assert_that(tools.selected_cell).is_equal(GridMath.INVALID_CELL)


func _dig_tools() -> ToolController:
	var config := ConstructionConfig.new()
	config.dug_kind = &"floor"
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog(), config)
	tools.set_tool(ToolController.Tool.DIG)
	return tools


func test_dig_drag_applies_once_on_release() -> void:
	var tools := _dig_tools()
	var map: MapData = tools._map
	var counts: Array[int] = []
	tools.dug.connect(func(n: int) -> void: counts.append(n))
	tools.press(Vector2i(0, 1))
	tools.drag_to(Vector2i(0, 2))
	tools.drag_to(Vector2i(1, 2))
	assert_int(map.count_kind(&"soft_rock")).is_equal(5) # nothing dug yet
	tools.release(Vector2i(1, 2))
	assert_array(counts).is_equal([3]) # (0,1) (0,2) (1,2); (1,1) is floor
	assert_int(map.count_kind(&"soft_rock")).is_equal(2)
	tools.release(Vector2i(1, 2))
	assert_array(counts).is_equal([3])


func test_dig_drag_reports_preview_rect_and_diggable_count() -> void:
	var tools := _dig_tools()
	var rects: Array[Rect2i] = []
	var counts: Array[int] = []
	tools.drag_changed.connect(func(r: Rect2i, n: int) -> void:
		rects.append(r)
		counts.append(n))
	tools.press(Vector2i(2, 1)) # floor
	tools.drag_to(Vector2i(0, 0)) # bedrock row included
	assert_that(rects[0]).is_equal(Rect2i(2, 1, 1, 1))
	assert_int(counts[0]).is_equal(0)
	assert_that(rects[1]).is_equal(Rect2i(0, 0, 3, 2))
	assert_int(counts[1]).is_equal(1) # only (0,1) is soft rock; rest is bedrock or floor


func test_dig_cancel_does_not_dig_and_keeps_selection() -> void:
	var tools := _dig_tools()
	var map: MapData = tools._map
	var ended: Array[bool] = []
	tools.drag_ended.connect(func() -> void: ended.append(true))
	tools.press(Vector2i(0, 1))
	tools.drag_to(Vector2i(0, 2))
	tools.cancel()
	tools.release(Vector2i(0, 2))
	assert_bool(tools.is_dragging()).is_false()
	assert_int(ended.size()).is_equal(1)
	assert_int(map.count_kind(&"soft_rock")).is_equal(5)


func test_dig_single_click_digs_one_cell() -> void:
	var tools := _dig_tools()
	var map: MapData = tools._map
	var counts: Array[int] = []
	tools.dug.connect(func(n: int) -> void: counts.append(n))
	tools.click(Vector2i(0, 1))
	assert_array(counts).is_equal([1])
	assert_str(String(map.get_kind(Vector2i(0, 1)))).is_equal("floor")


func test_dig_click_on_bedrock_digs_nothing_and_emits_nothing() -> void:
	var tools := _dig_tools()
	var counts: Array[int] = []
	tools.dug.connect(func(n: int) -> void: counts.append(n))
	tools.click(Vector2i(0, 0))
	assert_array(counts).is_empty()


func test_dig_press_off_map_starts_no_drag() -> void:
	var tools := _dig_tools()
	tools.press(GridMath.INVALID_CELL)
	assert_bool(tools.is_dragging()).is_false()


func test_dig_release_over_nothing_uses_last_cell() -> void:
	var tools := _dig_tools()
	tools.press(Vector2i(0, 1))
	tools.drag_to(Vector2i(0, 2))
	tools.release(GridMath.INVALID_CELL)
	assert_str(String(tools._map.get_kind(Vector2i(0, 2)))).is_equal("floor")


func test_switching_tool_cancels_drag() -> void:
	var tools := _dig_tools()
	tools.press(Vector2i(0, 1))
	tools.set_tool(ToolController.Tool.SELECT)
	assert_bool(tools.is_dragging()).is_false()
	assert_int(tools._map.count_kind(&"soft_rock")).is_equal(5)


func test_select_press_still_selects_and_cancel_clears() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	tools.press(Vector2i(0, 1))
	assert_that(tools.selected_cell).is_equal(Vector2i(0, 1))
	tools.cancel()
	assert_that(tools.selected_cell).is_equal(GridMath.INVALID_CELL)


# --- Room placement and removal (Milestone 2 batch 4) ---

const PLACE_MAP := "bbbbbbbb\nb......b\nb......b\nb......b\nb.ssss.b\nbbbbbbbb\n"


func _room_tools(funds: int = 5000) -> ToolController:
	var tiles: TileCatalog = GridFixtures.catalog()
	var map: MapData = MapLoader.parse(PLACE_MAP, tiles)["map"]
	var wallet := Wallet.new(funds, 100000)
	var service := ConstructionService.new(map, tiles, RoomsFixtures.rooms(), RoomRegistry.new(), wallet, 0.5)
	return ToolController.new(map, tiles, null, service)


func test_place_drag_applies_once_on_release() -> void:
	var tools := _room_tools()
	var placed: Array[PlacedRoom] = []
	tools._service.room_placed.connect(func(r: PlacedRoom) -> void: placed.append(r))
	tools.select_room_type(&"guildmasters_table")
	assert_int(tools.current_tool()).is_equal(ToolController.Tool.PLACE_ROOM)
	tools.press(Vector2i(1, 1))
	tools.drag_to(Vector2i(2, 2))
	tools.drag_to(Vector2i(3, 3))
	assert_int(placed.size()).is_equal(0) # nothing until release
	tools.release(Vector2i(3, 3))
	tools.release(Vector2i(3, 3))
	assert_int(placed.size()).is_equal(1)
	assert_that(placed[0].rect).is_equal(Rect2i(1, 1, 3, 3))
	assert_bool(tools.is_dragging()).is_false()


func test_place_cancel_does_nothing() -> void:
	var tools := _room_tools()
	var wallet: Wallet = tools._service._wallet
	tools.select_room_type(&"guildmasters_table")
	tools.press(Vector2i(1, 1))
	tools.drag_to(Vector2i(3, 3))
	tools.cancel()
	tools.release(Vector2i(3, 3))
	assert_int(tools._service._registry.rooms().size()).is_equal(0)
	assert_int(wallet.funds).is_equal(5000)


func test_place_preview_carries_ok_and_reason() -> void:
	var tools := _room_tools()
	var previews: Array = []
	tools.place_preview.connect(func(r: Rect2i, res: PlacementResult) -> void: previews.append([r, res]))
	tools.select_room_type(&"guildmasters_table")
	tools.press(Vector2i(1, 1))
	tools.drag_to(Vector2i(3, 3))
	assert_bool(previews[previews.size() - 1][1].ok).is_true()
	assert_int(previews[previews.size() - 1][1].cost).is_equal(RoomsFixtures.rooms().cost_per_tile(&"guildmasters_table") * 9)
	tools.drag_to(Vector2i(3, 4)) # row 4 has rock at x=2,3
	var bad: PlacementResult = previews[previews.size() - 1][1]
	assert_bool(bad.ok).is_false()
	assert_str(String(bad.reason)).is_equal("not_dug")
	assert_str(bad.text).is_equal("All tiles must be dug floor.")
	assert_int(bad.bad_cells.size()).is_equal(2)


func test_failed_release_reports_reason_and_keeps_no_state() -> void:
	var cost: int = RoomsFixtures.rooms().cost_per_tile(&"guildmasters_table") * 9
	var funds: int = cost - 1
	var tools := _room_tools(funds)
	var failures: Array[String] = []
	tools.action_failed.connect(func(t: String) -> void: failures.append(t))
	tools.select_room_type(&"guildmasters_table")
	tools.press(Vector2i(1, 1))
	tools.release(Vector2i(3, 3))
	assert_array(failures).is_equal(["Not enough coin: costs %d." % cost])
	assert_bool(tools.is_dragging()).is_false()
	assert_int(tools._service._wallet.funds).is_equal(funds)
	assert_int(tools._service._registry.rooms().size()).is_equal(0)


func test_place_tool_defaults_to_first_unlocked_type() -> void:
	var tools := _room_tools()
	tools.set_tool(ToolController.Tool.PLACE_ROOM)
	assert_str(String(tools.room_type())).is_equal("guildmasters_table")


func test_remove_tool_on_empty_cell_is_noop() -> void:
	var tools := _room_tools()
	var failures: Array[String] = []
	tools.action_failed.connect(func(t: String) -> void: failures.append(t))
	var removed: Array[int] = []
	tools._service.room_removed.connect(func(_r: PlacedRoom, refund: int) -> void: removed.append(refund))
	tools.set_tool(ToolController.Tool.REMOVE)
	tools.click(Vector2i(1, 1))
	assert_int(removed.size()).is_equal(0)
	assert_int(failures.size()).is_equal(0)
	assert_int(tools._service._wallet.funds).is_equal(5000)


func test_remove_tool_removes_room_and_command_center_reports_reason() -> void:
	var tools := _room_tools()
	var service: ConstructionService = tools._service
	var table_price: int = RoomsFixtures.rooms().cost_per_tile(&"guildmasters_table") * 9
	var hoard_price: int = RoomsFixtures.rooms().cost_per_tile(&"fences_hoard") * 4
	service.try_place(&"guildmasters_table", Rect2i(1, 1, 3, 3))
	service.try_place(&"fences_hoard", Rect2i(4, 1, 2, 2)) # 4 tiles
	for room: PlacedRoom in service._registry.rooms():
		RoomsFixtures.complete(room) # finished rooms: 50% refund, Table fixed
	var failures: Array[String] = []
	tools.action_failed.connect(func(t: String) -> void: failures.append(t))
	tools.set_tool(ToolController.Tool.REMOVE)
	tools.click(Vector2i(1, 1))
	assert_array(failures).is_equal(["This room cannot be removed."])
	assert_int(service._registry.rooms().size()).is_equal(2)
	tools.click(Vector2i(4, 1))
	assert_int(service._registry.rooms().size()).is_equal(1)
	assert_int(service._wallet.funds).is_equal(5000 - table_price - hoard_price + hoard_price / 2)

extends GdUnitTestSuite
## Room name labels show only for the selected room, as a screen overlay that is
## clamped inside the window so props and walls can never hide or cut it.

var _tiles: TileCatalog = TileCatalog.load_file("res://assets/data/tiles.json")
var _registry: RoomRegistry


func before_test() -> void:
	_registry = RoomRegistry.new()


func _scene(look_at_point: Vector3) -> Array:
	var port: SubViewport = auto_free(SubViewport.new())
	port.size = Vector2i(800, 600)
	add_child(port)
	var camera := Camera3D.new()
	port.add_child(camera)
	camera.position = Vector3(5.0, 12.0, 14.0)
	camera.look_at(look_at_point)
	camera.current = true
	var view := MapView.new()
	port.add_child(view)
	view.build(MapLoader.parse("bbbbbbbbbb\nbbbbbbbbbb\nbbbbbbbbbb\nbbbbbbbbbb\n", _tiles)["map"], _tiles, UiPalette.TEAL, UiPalette.AMBER)
	view.bind_rooms(_registry, RoomCatalog.load_file())
	return [view, port]


func test_name_label_hidden_until_room_selected() -> void:
	var scene := _scene(Vector3(5.0, 0.0, 2.0))
	var view: MapView = scene[0]
	var room := _registry.add_room(&"bone_bunks", Rect2i(1, 1, 2, 3), 0)
	await get_tree().process_frame
	assert_bool((view.room_node(room.id).get_node("Name") as Label3D).visible).is_false()
	assert_object(view.room_label_rect()).is_equal(Rect2())
	view.select_room(room.id)
	assert_bool(view.room_label_rect().size.x > 0.0).is_true()
	view.select_room(-1)
	assert_object(view.room_label_rect()).is_equal(Rect2())


func test_label_stays_inside_the_window_at_the_edges() -> void:
	var scene := _scene(Vector3(40.0, 0.0, 2.0)) # room sits at the far left edge
	var view: MapView = scene[0]
	var port: SubViewport = scene[1]
	var room := _registry.add_room(&"guildmasters_table", Rect2i(0, 0, 2, 2), 0)
	await get_tree().process_frame
	view.select_room(room.id)
	var rect := view.room_label_rect()
	assert_bool(rect.size.x > 0.0).is_true()
	assert_bool(Rect2(Vector2.ZERO, Vector2(port.size)).encloses(rect)).is_true()

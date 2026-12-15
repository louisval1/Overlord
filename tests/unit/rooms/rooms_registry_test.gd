extends GdUnitTestSuite
## RoomRegistry add/remove/query and signals.

var _added: Array[int] = []
var _removed: Array[int] = []


func _on_added(room: PlacedRoom) -> void:
	_added.append(room.id)


func _on_removed(room: PlacedRoom) -> void:
	_removed.append(room.id)


func test_add_room_stores_data_and_covers_cells() -> void:
	var registry := RoomRegistry.new()
	var room := registry.add_room(&"fences_hoard", Rect2i(2, 1, 2, 2), 40)
	assert_str(String(room.type_id)).is_equal("fences_hoard")
	assert_int(room.price_paid).is_equal(40)
	assert_object(registry.room_at(Vector2i(3, 2))).is_same(room)
	assert_bool(registry.is_occupied(Vector2i(2, 1))).is_true()
	assert_bool(registry.is_occupied(Vector2i(4, 1))).is_false()
	assert_object(registry.room_at(Vector2i(0, 0))).is_null()


func test_ids_are_unique_and_count_of_type() -> void:
	var registry := RoomRegistry.new()
	var a := registry.add_room(&"fences_hoard", Rect2i(0, 0, 2, 2), 40)
	var b := registry.add_room(&"fences_hoard", Rect2i(4, 0, 2, 2), 40)
	registry.add_room(&"bone_bunks", Rect2i(8, 0, 2, 3), 90)
	assert_int(a.id).is_not_equal(b.id)
	assert_int(registry.count_of_type(&"fences_hoard")).is_equal(2)
	assert_int(registry.count_of_type(&"bone_bunks")).is_equal(1)
	assert_int(registry.count_of_type(&"cellar_kitchen")).is_equal(0)
	assert_int(registry.rooms().size()).is_equal(3)


func test_remove_room_frees_cells() -> void:
	var registry := RoomRegistry.new()
	var room := registry.add_room(&"fences_hoard", Rect2i(0, 0, 2, 2), 40)
	assert_bool(registry.remove_room(room.id)).is_true()
	assert_bool(registry.is_occupied(Vector2i(0, 0))).is_false()
	assert_int(registry.rooms().size()).is_equal(0)
	assert_bool(registry.remove_room(room.id)).is_false()


func test_signals_fire_on_add_and_remove() -> void:
	var registry := RoomRegistry.new()
	registry.room_added.connect(_on_added)
	registry.room_removed.connect(_on_removed)
	var room := registry.add_room(&"fences_hoard", Rect2i(0, 0, 2, 2), 40)
	registry.remove_room(room.id)
	registry.remove_room(room.id)
	assert_array(_added).is_equal([room.id])
	assert_array(_removed).is_equal([room.id])

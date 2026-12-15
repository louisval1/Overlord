extends GdUnitTestSuite


func test_from_json_valid_reads_all_kinds() -> void:
	var catalog := GridFixtures.catalog()
	assert_that(catalog).is_not_null()
	assert_array(catalog.kind_ids()).contains_exactly([&"floor", &"soft_rock", &"bedrock"])


func test_symbol_lookup_known_and_unknown() -> void:
	var catalog := GridFixtures.catalog()
	assert_str(String(catalog.id_for_symbol("s"))).is_equal("soft_rock")
	assert_str(String(catalog.id_for_symbol("?"))).is_empty()


func test_properties_match_definition() -> void:
	var catalog := GridFixtures.catalog()
	assert_float(catalog.height_of(&"soft_rock")).is_equal_approx(1.5, 0.0001)
	assert_bool(catalog.is_solid(&"floor")).is_false()
	assert_bool(catalog.is_diggable(&"bedrock")).is_false()
	assert_str(catalog.display_name(&"soft_rock")).is_equal("Soft rock")
	assert_that(catalog.color_of(&"floor")).is_equal(Color("#16213A"))


func test_from_json_missing_kinds_returns_null() -> void:
	assert_that(TileCatalog.from_json_text("{}")).is_null()


func test_from_json_duplicate_symbol_returns_null() -> void:
	var text := """{"kinds": {"a": {"symbol": "x"}, "b": {"symbol": "x"}}}"""
	assert_that(TileCatalog.from_json_text(text)).is_null()


func test_unknown_kind_falls_back_to_safe_defaults() -> void:
	var catalog := GridFixtures.catalog()
	assert_bool(catalog.has_kind(&"lava")).is_false()
	assert_bool(catalog.is_solid(&"lava")).is_true()
	assert_bool(catalog.is_diggable(&"lava")).is_false()
	assert_float(catalog.height_of(&"lava")).is_equal_approx(1.0, 0.0001)

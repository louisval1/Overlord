extends GdUnitTestSuite
## M45-S03c: WeakestLink names the piece an intruder breaches fastest; BarrierPaletteText words a tier.

func _setup() -> Dictionary:
	var catalog: BarrierCatalog = BarrierCatalog.from_json_text(FileAccess.get_file_as_string(BarrierCatalog.PATH))
	var wallet := Wallet.new(100000, 1000)
	var registry := BarrierRegistry.new(catalog, wallet)
	var resolver := BreachResolver.load_file(catalog)
	return {"catalog": catalog, "registry": registry, "resolver": resolver}


func test_vault_door_in_a_timber_wall_names_the_timber_wall() -> void:
	var w: Dictionary = _setup()
	var registry: BarrierRegistry = w["registry"]
	var wall: int = registry.add(Vector2i(5, 5), Vector2i(6, 5), &"wall", &"timber_partition", true).id
	var door: int = registry.add(Vector2i(8, 5), Vector2i(9, 5), &"door", &"vault", true).id
	var link: Dictionary = WeakestLink.of_route([door, wall], registry, w["resolver"], &"burglar")
	assert_bool(bool(link["found"])).is_true()
	assert_int(int(link["id"])).is_equal(wall)
	assert_str(String(link["tier"])).is_equal("timber_partition")


func test_empty_route_has_no_weakest_link() -> void:
	var w: Dictionary = _setup()
	var link: Dictionary = WeakestLink.of_route([], w["registry"], w["resolver"], &"burglar")
	assert_bool(bool(link["found"])).is_false()
	assert_str(WeakestLink.warning_text(link, {}, "%s %s %d")).is_empty()


func test_warning_text_names_tier_kind_and_seconds() -> void:
	var link: Dictionary = {"found": true, "kind": &"wall", "tier": &"timber_partition", "seconds": 4.4}
	assert_str(WeakestLink.warning_text(link, {}, "the %s %s, %d s")).is_equal("the timber partition wall, 4 s")


func test_tier_lines_come_from_the_catalog() -> void:
	var w: Dictionary = _setup()
	var catalog: BarrierCatalog = w["catalog"]
	var lines: Array[String] = BarrierPaletteText.lines(catalog, &"door", &"vault")
	assert_str(lines[0]).is_equal("Cost: %d Coin, %d Supplies" % [catalog.cost_coin(&"door", &"vault"), catalog.cost_supplies(&"door", &"vault")])
	assert_bool("Lock: rating 100, cannot be picked" in lines).is_true()
	var wall_lines: Array[String] = BarrierPaletteText.lines(catalog, &"wall", &"timber_partition")
	assert_bool(wall_lines.any(func(l: String) -> bool: return l.begins_with("Lock"))).is_false()

class_name RoomInfoText
extends RefCounted
## Pure text builder for the room info panel and the top-bar resource tooltips
## (design/gate-tuning.md section A). Every string comes from hud.json "texts"
## and rooms.json; only numbers are filled in here, from data and the context.

## The room's size rule with numbers filled from data ("" if it has none).
## ctx key crew_per_table_tile fills {crew}.
static func size_rule(id: StringName, catalog: RoomCatalog, economy: EconomyConfig, ctx: Dictionary) -> String:
	var template: String = catalog.size_rule(id)
	if template == "":
		return ""
	return template.format({
		"slot_tiles": catalog.tiles_per_slot(id),
		"station_tiles": int(catalog.station_of(id).get("tiles_per_station", 2)),
		"oil_cap": roundi(economy.oil_capacity_per_tile),
		"supplies_cap": economy.supplies_cap_per_hoard_tile,
		"crew": int(ctx.get("crew_per_table_tile", 0)),
	})


## Builds the room panel: {"title": String, "lines": PackedStringArray}.
## ctx keys (all optional, 0 when missing): occupied, slots, oil_stock,
## oil_capacity, supplies, supplies_cap, eat_seconds, wage, mine_supplies,
## kitchen_room, bunks_room.
static func room_panel(room: PlacedRoom, catalog: RoomCatalog, economy: EconomyConfig,
		texts: Dictionary, ctx: Dictionary) -> Dictionary:
	var lines := PackedStringArray()
	var id: StringName = room.type_id
	var purpose: String = catalog.purpose(id)
	if purpose != "":
		lines.append(purpose)
	lines.append(_t(texts, "room_state_dark" if room.is_dark else "room_state_lit"))
	lines.append(_t(texts, "room_cost") % [catalog.cost_per_tile(id), catalog.supplies_per_tile(id)])
	var rule: String = size_rule(id, catalog, economy, ctx)
	if rule != "" and texts.has("room_size_rule"):
		lines.append(_t(texts, "room_size_rule") % rule)
	var label: String = catalog.slot_label(id)
	if label != "":
		lines.append(_t(texts, "room_slots") % [label, int(ctx.get("occupied", 0)), int(ctx.get("slots", 0))])
	if id == economy.cistern_room:
		lines.append(_t(texts, "room_oil_stock") % [roundi(float(ctx.get("oil_stock", 0.0))), roundi(float(ctx.get("oil_capacity", 0.0)))])
		lines.append(_t(texts, "room_oil_cap") % roundi(economy.oil_capacity_per_tile))
		if economy.oil_inflow_per_tile_per_day > 0.0:
			lines.append(_t(texts, "room_oil_inflow") % [String.num(economy.oil_inflow_per_tile_per_day), economy.oil_price])
	elif id == economy.hoard_room:
		lines.append(_t(texts, "room_supplies_stock") % [int(ctx.get("supplies", 0)), int(ctx.get("supplies_cap", 0))])
		lines.append(_t(texts, "room_supplies_cap") % [economy.supplies_cap_per_hoard_tile, economy.supplies_cap_per_hoard_tile * room.rect.get_area()])
	elif id == StringName(ctx.get("kitchen_room", &"")):
		lines.append(_t(texts, "room_meal") % [economy.meal_supplies, int(ctx.get("eat_seconds", 0))])
	var station: Dictionary = catalog.station_of(id)
	if not station.is_empty():
		if station["resource"] == &"oil":
			lines.append(_t(texts, "room_station_oil") % [int(station["yield_per_shift"]), economy.oil_price])
		else:
			lines.append(_t(texts, "room_station_supplies") % int(station["yield_per_shift"]))
	lines.append(_t(texts, "room_burn") % String.num(economy.oil_burn_per_lit_tile_per_day))
	if id == catalog.command_center_id():
		lines.append("")
		lines.append(_t(texts, "income_header"))
		lines.append(_t(texts, "income_dig") % economy.stub_coin_per_dug_cell)
		lines.append(_t(texts, "income_hour") % economy.stub_coin_per_hour)
		lines.append(_t(texts, "income_wages") % int(ctx.get("wage", 0)))
		lines.append(_t(texts, "income_note"))
	return {"title": catalog.display_name(id), "lines": lines}


## Tooltip for a top-bar resource: key is "funds", "oil" or "supplies".
static func resource_tooltip(key: String, economy: EconomyConfig, texts: Dictionary, ctx: Dictionary) -> String:
	match key:
		"funds":
			return _t(texts, "tip_coin") % [economy.stub_coin_per_dug_cell, economy.stub_coin_per_hour,
				int(ctx.get("wage", 0)), economy.oil_price]
		"oil":
			if economy.oil_inflow_per_tile_per_day <= 0.0 and int(ctx.get("oil_shift_yield", 0)) > 0 and texts.has("tip_oil_tended"):
				return _t(texts, "tip_oil_tended") % [int(ctx["oil_shift_yield"]), economy.oil_price,
					String.num(economy.oil_burn_per_lit_tile_per_day)]
			return _t(texts, "tip_oil") % [String.num(economy.oil_inflow_per_tile_per_day), economy.oil_price,
				String.num(economy.oil_burn_per_lit_tile_per_day)]
		"supplies":
			var tip: String = _t(texts, "tip_supplies") % [int(ctx.get("mine_supplies", 0)), economy.meal_supplies,
				economy.supplies_cap_base, economy.supplies_cap_per_hoard_tile]
			if texts.has("tip_supplies_rock"):
				tip += "\n" + _t(texts, "tip_supplies_rock") % [economy.supplies_per_soft_rock, economy.supplies_per_hard_rock]
			return tip
	return ""


static func _t(texts: Dictionary, key: String) -> String:
	return String(texts.get(key, key))

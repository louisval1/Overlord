class_name RoomInfoText
extends RefCounted
## Pure text builder for the room info panel and the top-bar resource tooltips
## (design/gate-tuning.md section A). Every string comes from hud.json "texts"
## and rooms.json; only numbers are filled in here, from data and the context.

## The room's "adds by furniture" sentence from data ("" if it has none).
## economy and ctx are kept so callers need no change; the text has no numbers to fill.
static func size_rule(id: StringName, catalog: RoomCatalog, _economy: EconomyConfig = null, _ctx: Dictionary = {}) -> String:
	return catalog.size_rule(id)


## Builds the room panel: {"title": String, "lines": PackedStringArray}.
## ctx keys (all optional, 0 when missing): occupied, slots, oil_stock,
## oil_capacity, supplies, supplies_cap, eat_seconds, wage, mine_supplies,
## kitchen_room, bunks_room. "warning" (the red missing-required-piece text,
## "" when none) is returned separately and is also the first entry of "lines".
static func room_panel(room: PlacedRoom, catalog: RoomCatalog, economy: EconomyConfig,
		texts: Dictionary, ctx: Dictionary) -> Dictionary:
	var lines := PackedStringArray()
	var id: StringName = room.type_id
	var warning: String = missing_piece_text(room, catalog)
	if warning != "":
		lines.append(warning)
	var purpose: String = catalog.purpose(id)
	if purpose != "":
		lines.append(purpose)
	lines.append(_t(texts, "room_state_dark" if room.is_dark else "room_state_lit"))
	if catalog.supplies_per_tile(id) <= 0 and texts.has("room_cost_coin"):
		lines.append(_t(texts, "room_cost_coin") % catalog.cost_per_tile(id))
	else:
		lines.append(_t(texts, "room_cost") % [catalog.cost_per_tile(id), catalog.supplies_per_tile(id)])
	var rule: String = size_rule(id, catalog, economy, ctx)
	if rule != "" and texts.has("room_size_rule"):
		lines.append(_t(texts, "room_size_rule") % rule)
	var label: String = catalog.slot_label(id)
	if label != "":
		lines.append(_slots_line(room, catalog, texts, ctx, label))
	if id == economy.cistern_room:
		var stock: int = roundi(float(ctx.get("oil_stock", 0.0)))
		var cap: int = roundi(float(ctx.get("oil_capacity", 0.0)))
		if texts.has("room_oil_tanks"):
			lines.append(_t(texts, "room_oil_tanks") % [stock, cap, catalog.furniture_count(room, "oil_cap")])
		else:
			lines.append(_t(texts, "room_oil_stock") % [stock, cap])
		if economy.oil_inflow_per_tile_per_day > 0.0:
			lines.append(_t(texts, "room_oil_inflow") % [String.num(economy.oil_inflow_per_tile_per_day), economy.oil_price])
	elif id == economy.hoard_room:
		lines.append(_t(texts, "room_supplies_stock") % [int(ctx.get("supplies", 0)), int(ctx.get("supplies_cap", 0))])
		var cap_added: int = catalog.furniture_sum(room, "supplies_cap")
		if cap_added > 0 and texts.has("room_supplies_cap"):
			lines.append(_t(texts, "room_supplies_cap") % cap_added)
	elif id == StringName(ctx.get("kitchen_room", &"")):
		lines.append(_t(texts, "room_meal") % [economy.meal_supplies, int(ctx.get("eat_seconds", 0))])
	var station: Dictionary = catalog.station_of(id)
	if not station.is_empty():
		if station["resource"] == &"oil":
			lines.append(_t(texts, "room_station_oil") % [int(station["yield_per_shift"]), economy.oil_price])
		else:
			lines.append(_t(texts, "room_station_supplies") % int(station["yield_per_shift"]))
	var stations: int = catalog.furniture_sum(room, "stations")
	if stations > 0 and texts.has("room_stations"):
		lines.append(_t(texts, "room_stations") % stations)
	if texts.has("room_space"):
		lines.append(_t(texts, "room_space") % [catalog.furniture_tiles(room), room.total_tiles()])
	lines.append(_t(texts, "room_burn") % String.num(economy.oil_burn_per_lit_tile_per_day))
	if id == catalog.command_center_id():
		lines.append("")
		lines.append(_t(texts, "income_header"))
		lines.append(_t(texts, "income_dig") % economy.stub_coin_per_dug_cell)
		lines.append(_t(texts, "income_hour") % economy.stub_coin_per_hour)
		lines.append(_t(texts, "income_wages") % int(ctx.get("wage", 0)))
		lines.append(_t(texts, "income_note"))
	var title: String = catalog.display_name(id)
	if texts.has("room_title_size"):
		title = _t(texts, "room_title_size") % [title, room.rect.size.x, room.rect.size.y]
	return {"title": title, "lines": lines, "warning": warning}


## "Beds: 2 of 5 in use (5 bunks)" or the older "Beds 2/5 in use" when the new texts are absent.
static func _slots_line(room: PlacedRoom, catalog: RoomCatalog, texts: Dictionary, ctx: Dictionary, label: String) -> String:
	var used: int = int(ctx.get("occupied", 0))
	var total: int = int(ctx.get("slots", 0))
	var word: String = catalog.slot_piece_word(room.type_id)
	if word != "" and texts.has("room_slots_pieces"):
		return _t(texts, "room_slots_pieces") % [label, used, total, catalog.furniture_count(room, String(catalog.slot_key(room.type_id))), word]
	if texts.has("room_slots_of"):
		return _t(texts, "room_slots_of") % [label, used, total]
	return _t(texts, "room_slots") % [label, used, total]


## Red panel text for the first missing required piece of a complete zone ("" if none).
static func missing_piece_text(room: PlacedRoom, catalog: RoomCatalog) -> String:
	if not room.is_complete():
		return ""
	var piece: FurniturePiece = catalog.missing_required(room)
	return "" if piece == null else piece.missing_text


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
				economy.supplies_cap_base]
			if texts.has("tip_supplies_rock"):
				tip += "\n" + _t(texts, "tip_supplies_rock") % [economy.supplies_per_soft_rock, economy.supplies_per_hard_rock]
			return tip
	return ""


static func _t(texts: Dictionary, key: String) -> String:
	return String(texts.get(key, key))

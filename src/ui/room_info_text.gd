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
## ctx keys (all optional, 0 when missing): occupied, slots, supplies, supplies_cap, eat_seconds, wage, mine_supplies,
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
	if id == economy.hoard_room:
		lines.append(_t(texts, "room_supplies_stock") % [int(ctx.get("supplies", 0)), int(ctx.get("supplies_cap", 0))])
		var cap_added: int = catalog.furniture_sum(room, "supplies_cap")
		if cap_added > 0 and texts.has("room_supplies_cap"):
			lines.append(_t(texts, "room_supplies_cap") % cap_added)
	elif id == StringName(ctx.get("kitchen_room", &"")):
		lines.append(_t(texts, "room_meal") % [economy.meal_supplies, int(ctx.get("eat_seconds", 0))])
	var station: Dictionary = catalog.station_of(id)
	if not station.is_empty():
		lines.append(_t(texts, "room_station_supplies") % int(station["yield_per_shift"]))
	var stations: int = catalog.furniture_sum(room, "stations")
	if stations > 0 and texts.has("room_stations"):
		lines.append(_t(texts, "room_stations") % stations)
	if texts.has("room_space"):
		lines.append(_t(texts, "room_space") % [catalog.furniture_tiles(room), room.total_tiles()])
	lines.append_array(breakdown_lines(room, catalog, economy, texts))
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


## Zone breakdown: one line per built piece type ("Bone Bunk x3: +3 beds") and a
## totals line. Adds keys are named by hud.json "bd_add_<key>" (%d units); lamps
## show the lit bonus percent. Empty when nothing is built.
static func breakdown_lines(room: PlacedRoom, catalog: RoomCatalog, economy: EconomyConfig, texts: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	var groups: Array[Dictionary] = catalog.furniture_breakdown(room)
	if groups.is_empty():
		return lines
	lines.append(_t(texts, "bd_header"))
	var totals: Dictionary = {}
	for g: Dictionary in groups:
		var parts := PackedStringArray()
		var adds: Dictionary = g["adds"]
		for key: String in adds:
			var units: int = int(adds[key]) * int(g["count"])
			if units <= 0:
				continue
			totals[key] = int(totals.get(key, 0)) + units
			parts.append(_add_text(key, units, economy, texts))
		var effect: String = ", ".join(parts) if not parts.is_empty() else _t(texts, "bd_decor")
		lines.append(_t(texts, "bd_piece") % [g["name"], g["count"], effect])
	var sums := PackedStringArray()
	for key: String in totals:
		sums.append(_add_text(key, int(totals[key]), economy, texts))
	if not sums.is_empty():
		lines.append(_t(texts, "bd_total") % ", ".join(sums))
	return lines


static func _add_text(key: String, units: int, economy: EconomyConfig, texts: Dictionary) -> String:
	if key == "lamps":
		var pct: int = roundi(LampLight.bonus_for_units(units, economy.lamp_bonus_per_piece, economy.lamp_bonus_cap) * 100.0)
		return _t(texts, "bd_add_lamps") % pct
	var fmt: String = String(texts.get("bd_add_" + key, "+%d " + key))
	return fmt % units


## "Beds: 2 of 5 in use (5 bunks)" or the older "Beds 2/5 in use" when the new texts are absent.
static func _slots_line(room: PlacedRoom, catalog: RoomCatalog, texts: Dictionary, ctx: Dictionary, label: String) -> String:
	var used: int = int(ctx.get("occupied", 0))
	var total: int = int(ctx.get("slots", 0))
	if catalog.slot_key(room.type_id) == &"holding_slots" and texts.has("room_slots_cells"):
		return _t(texts, "room_slots_cells") % [label, used, total] # "Cells: 1/2"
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


## Tooltip for a top-bar resource: key is "funds" or "supplies".
static func resource_tooltip(key: String, economy: EconomyConfig, texts: Dictionary, ctx: Dictionary) -> String:
	match key:
		"funds":
			return _t(texts, "tip_coin") % [economy.stub_coin_per_dug_cell, economy.stub_coin_per_hour,
				int(ctx.get("wage", 0))]
		"supplies":
			var tip: String = _t(texts, "tip_supplies") % [int(ctx.get("mine_supplies", 0)), economy.meal_supplies,
				economy.supplies_cap_base]
			if texts.has("tip_supplies_rock"):
				tip += "\n" + _t(texts, "tip_supplies_rock") % [economy.supplies_per_soft_rock, economy.supplies_per_hard_rock]
			return tip
	return ""


static func _t(texts: Dictionary, key: String) -> String:
	return String(texts.get(key, key))

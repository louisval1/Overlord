class_name PaletteText
extends RefCounted
## Pure text builder for furniture palette rows. Strings come from hud.json "texts"
## (piece_cost, piece_cost_supplies, piece_required, piece_row).

## Cost text: "5 Coin" or "60 Coin + 6 Supplies" (Supplies part omitted when 0).
static func cost_text(row: Dictionary, texts: Dictionary) -> String:
	var supplies: int = int(row.get("supplies", 0))
	if supplies > 0:
		return String(texts.get("piece_cost_supplies", "%d / %d")) % [int(row["coin"]), supplies]
	return String(texts.get("piece_cost", "%d")) % int(row["coin"])


## Row button text: name, cost, required marker; a disabled row adds its reason on a second line.
static func row_text(row: Dictionary, texts: Dictionary) -> String:
	var tag: String = ""
	if bool(row.get("required", false)):
		tag = "  [%s]" % String(texts.get("piece_required", "required"))
	var text: String = String(texts.get("piece_row", "%s %s%s")) % [row["display_name"], cost_text(row, texts), tag]
	if bool(row.get("disabled", false)):
		text += "\n" + String(row.get("reason", ""))
	return text


## One-line "what it does for this zone" for a palette row: its `adds` named by hud.json
## "bd_add_<key>" ("+2 beds", "+2 seats", "+50 Supplies cap"), lamps as "lit +N%" (each lamp
## unit is lamp_bonus_per_piece), "decor" when it adds nothing, and "needs: <piece>" appended
## when the piece needs another one first.
static func effect_text(row: Dictionary, texts: Dictionary, lamp_bonus_per_piece: float = 0.0) -> String:
	var parts := PackedStringArray()
	var piece: FurniturePiece = row.get("piece") as FurniturePiece
	var adds: Dictionary = piece.adds if piece != null else {}
	for key: String in adds:
		var units: int = int(adds[key])
		if units <= 0:
			continue
		if key == "lamps":
			parts.append(String(texts.get("bd_add_lamps", "lit +%d%%")) % roundi(lamp_bonus_per_piece * units * 100.0))
		else:
			parts.append(String(texts.get("bd_add_" + key, "+%d " + key)) % units)
	if parts.is_empty():
		parts.append(String(texts.get("card_decor", "decor")))
	var needs_name: String = String(row.get("needs_name", ""))
	if needs_name != "":
		parts.append(String(texts.get("card_needs", "needs: %s")) % needs_name)
	return ", ".join(parts)


## Card text: name + cost + required marker, the effect line, and the reason line when the
## card is greyed out.
static func card_text(row: Dictionary, texts: Dictionary, lamp_bonus_per_piece: float = 0.0) -> String:
	var tag: String = ""
	if bool(row.get("required", false)):
		tag = "  [%s]" % String(texts.get("piece_required", "required"))
	var text: String = "%s%s\n%s\n%s" % [row["display_name"], tag, cost_text(row, texts), effect_text(row, texts, lamp_bonus_per_piece)]
	if bool(row.get("disabled", false)):
		text += "\n" + String(row.get("reason", ""))
	return text

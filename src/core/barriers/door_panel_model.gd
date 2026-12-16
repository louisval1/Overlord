class_name DoorPanelModel
extends RefCounted
## Pure model of the door panel (design/walls-and-doors.md 3.7): what to show for
## the selected door and the actions behind its buttons. Texts come from
## assets/data/hud.json (`door_*` keys). Sealing is applied at once for now
## (the 3 s crew seal job is a later batch).

var _registry: BarrierRegistry
var _control: DoorControl
var _catalog: BarrierCatalog
var _texts: Dictionary
var _id: int = -1
var _repairs: RepairJobs
var _wallet: Wallet
var _rooms: RoomRegistry
var _room_catalog: RoomCatalog
var _groups: DoorGroups
var _defender_roles: Array[StringName] = []
var _clipboard: Dictionary = {}


func _init(registry: BarrierRegistry, control: DoorControl, catalog: BarrierCatalog, texts: Dictionary = {}) -> void:
	_registry = registry
	_control = control
	_catalog = catalog
	_texts = texts


## Binds the repair jobs so the panel can order and show repairs.
func bind_repairs(repairs: RepairJobs) -> void:
	_repairs = repairs


## Binds the wallet (upgrade affordability).
func bind_wallet(wallet: Wallet) -> void:
	_wallet = wallet


## Binds zones and group controls for the zone row (rooms and catalog name them).
func bind_zones(rooms: RoomRegistry, room_catalog: RoomCatalog, groups: DoorGroups) -> void:
	_rooms = rooms
	_room_catalog = room_catalog
	_groups = groups


## Roles of the "Defenders only" preset (staff.json roles flagged `defender`).
func bind_defenders(roles: Array[StringName]) -> void:
	_defender_roles = roles.duplicate()


## True while the selection is a broken or rubble barrier (door or wall).
func needs_repair() -> bool:
	var rec: BarrierRecord = _record()
	return rec != null and (rec.state == BarrierRecord.STATE_BROKEN or rec.state == BarrierRecord.STATE_RUBBLE)


## Repair line: button text with cost, e.g. "Repair (3 Coin, 2 Supplies)".
func repair_text() -> String:
	var rec: BarrierRecord = _record()
	if rec == null or _repairs == null:
		return ""
	var cost: Dictionary = _repairs.cost_of(rec)
	return String(_texts.get("door_repair", "Repair (%d Coin, %d Supplies)")) % [cost["coin"], cost["supplies"]]


## "A Runner will repair it", "Waiting for Coin" or "".
func repair_status_text() -> String:
	if _repairs == null or _id < 0:
		return ""
	match _repairs.status_of(_id):
		&"queued":
			return String(_texts.get("door_repair_queued", "A Runner will repair it"))
		&"waiting":
			return String(_texts.get("door_repair_waiting", "Waiting for Coin to repair"))
	return ""


## Orders the repair now. False if nothing to repair or it must wait for money.
func request_repair() -> bool:
	return _repairs != null and needs_repair() and _repairs.request(_id)


## True for a door (wall panels hide the door controls).
func is_door() -> bool:
	var rec: BarrierRecord = _record()
	return rec != null and rec.is_door()


## Selects a door by id (-1 clears).
func select(id: int) -> void:
	_id = id


## Selected door id, or -1.
func door_id() -> int:
	return _id


## True while the selection is a live door or wall.
func is_valid() -> bool:
	return _record() != null


## Title, e.g. "Secure door".
func title() -> String:
	var rec: BarrierRecord = _record()
	if rec == null:
		return ""
	if not rec.is_door():
		return String(_texts.get("wall_tier_%s" % rec.tier, "%s wall" % String(rec.tier).capitalize()))
	return String(_texts.get("door_tier_%s" % rec.tier, "%s door" % String(rec.tier).capitalize()))


## "HP 12 / 12".
func hp_text() -> String:
	var rec: BarrierRecord = _record()
	if rec == null:
		return ""
	return String(_texts.get("door_hp", "HP %d / %d")) % [rec.hp, _catalog.hp(rec.kind, rec.tier)]


## "State: Closed".
func state_text() -> String:
	var rec: BarrierRecord = _record()
	if rec == null:
		return ""
	return String(_texts.get("door_state", "State: %s")) % String(_texts.get("door_state_%s" % rec.state, String(rec.state).capitalize()))


## Mode buttons: [{id, label, enabled, active}] in the tier's allowed order.
func modes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rec: BarrierRecord = _record()
	if rec == null:
		return out
	for mode: StringName in _catalog.allowed_modes(rec.tier):
		out.append({
			"id": mode, "label": String(_texts.get("door_mode_%s" % mode, String(mode).capitalize())),
			"enabled": rec.state != BarrierRecord.STATE_BROKEN, "active": rec.mode == mode,
		})
	return out


## Role toggles: [{id, label, checked}] over the tier's default role list.
func roles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rec: BarrierRecord = _record()
	if rec == null:
		return out
	for role: StringName in _catalog.default_roles(rec.tier):
		out.append({
			"id": role, "label": String(_texts.get("door_role_%s" % role, String(role).capitalize())),
			"checked": rec.roles.has(role),
		})
	return out


## Switches the mode. False if refused (not allowed, broken).
func set_mode(mode: StringName) -> bool:
	return _id >= 0 and _control.set_mode(_id, mode)


## Hotkey U: back to Auto.
func cycle_to_auto() -> bool:
	return set_mode(BarrierRecord.MODE_AUTO)


## Adds or removes a role on the pass list.
func set_role(role: StringName, allowed: bool) -> bool:
	var rec: BarrierRecord = _record()
	if rec == null:
		return false
	var list: Array[StringName] = rec.roles.duplicate()
	if allowed and not list.has(role):
		list.append(role)
	elif not allowed:
		list.erase(role)
	return _control.set_roles(_id, list)


## Preset [All]: every role of the tier's list may pass.
func set_roles_all() -> bool:
	var rec: BarrierRecord = _record()
	return rec != null and _control.set_roles(_id, _catalog.default_roles(rec.tier))


## Preset [Defenders only]: only the roles flagged defender (Lookout) may pass.
func set_roles_defenders() -> bool:
	var rec: BarrierRecord = _record()
	if rec == null:
		return false
	var list: Array[StringName] = []
	for role: StringName in _catalog.default_roles(rec.tier):
		if _defender_roles.has(role):
			list.append(role)
	return _control.set_roles(_id, list)


## Copy: remembers mode, roles and crew_may_unbar of the selected door.
func copy_settings() -> bool:
	_clipboard = _control.snapshot(_id) if _id >= 0 else {}
	return not _clipboard.is_empty()


## True when something was copied.
func can_paste() -> bool:
	return not _clipboard.is_empty()


## Paste onto the selected door.
func paste_settings() -> bool:
	return is_door() and _control.apply_snapshot(_id, _clipboard)


## The copied settings (empty if none).
func clipboard() -> Dictionary:
	return _clipboard


## "HP" fill 0..1 for the bar.
func hp_ratio() -> float:
	var rec: BarrierRecord = _record()
	if rec == null:
		return 0.0
	return clampf(float(rec.hp) / float(maxi(1, _catalog.hp(rec.kind, rec.tier))), 0.0, 1.0)


## "Lock 40   Pick: yes   Noise 2" (doors only; "" for walls).
func stats_text() -> String:
	var rec: BarrierRecord = _record()
	if rec == null or not rec.is_door():
		return ""
	var pickable: bool = bool(_catalog.def(rec.kind, rec.tier).get("pickable", false))
	var noise: int = int(_catalog.number(rec.kind, rec.tier, "noise_pick_radius" if pickable else "noise_bash_radius"))
	return String(_texts.get("door_stats", "Lock %d   Pick: %s   Noise %d")) % [
		int(_catalog.number(rec.kind, rec.tier, "lock_rating")),
		String(_texts.get("door_pick_yes" if pickable else "door_pick_no", "yes" if pickable else "no")), noise]


## Next tier up of the same kind that one piece can be changed to, or &"" (top tier, double doors).
func upgrade_tier() -> StringName:
	var rec: BarrierRecord = _record()
	if rec == null or rec.group_id >= 0 or rec.leaf != 0:
		return &""
	var tiers: Array[StringName] = _catalog.tiers(rec.kind)
	var from: int = tiers.find(rec.tier)
	var own: int = _catalog.cost_coin(rec.kind, rec.tier)
	for i: int in range(from + 1, tiers.size()):
		if _catalog.cost_coin(rec.kind, tiers[i]) > own and _catalog.leaves(rec.kind, tiers[i]) == 1:
			return tiers[i]
	return &""


## Cost of the upgrade (the difference): {coin, supplies}.
func upgrade_cost() -> Dictionary:
	var rec: BarrierRecord = _record()
	var next: StringName = upgrade_tier()
	if rec == null or next == &"":
		return {"coin": 0, "supplies": 0}
	return {"coin": _catalog.cost_coin(rec.kind, next) - _catalog.cost_coin(rec.kind, rec.tier),
		"supplies": maxi(0, _catalog.cost_supplies(rec.kind, next) - _catalog.cost_supplies(rec.kind, rec.tier))}


## True when the wallet covers the upgrade (true without a wallet bound).
func can_upgrade() -> bool:
	if upgrade_tier() == &"":
		return false
	var cost: Dictionary = upgrade_cost()
	return _wallet == null or (_wallet.can_afford(cost["coin"]) and _wallet.can_afford_supplies(cost["supplies"]))


## Button text, e.g. "Upgrade to Vault door (60 Coin, 5 Supplies)"; "" at the top tier.
func upgrade_text() -> String:
	var next: StringName = upgrade_tier()
	var rec: BarrierRecord = _record()
	if next == &"" or rec == null:
		return ""
	var cost: Dictionary = upgrade_cost()
	var tier_name: String = String(_texts.get("%s_tier_%s" % [rec.kind, next], String(next).capitalize()))
	return String(_texts.get("door_upgrade", "Upgrade to %s (%d Coin, %d Supplies)")) % [tier_name, cost["coin"], cost["supplies"]]


## Text shown when the upgrade cannot be paid ("" when affordable).
func upgrade_refused_text() -> String:
	if upgrade_tier() == &"" or can_upgrade():
		return ""
	return String(_texts.get("door_upgrade_refused", "Not enough Coin or Supplies to upgrade"))


## Upgrades in place (mode and roles kept). False if refused.
func upgrade() -> bool:
	var rec: BarrierRecord = _record()
	var next: StringName = upgrade_tier()
	return rec != null and next != &"" and _registry.change(_id, rec.kind, next) != null


## Zones touching the selected door: [{id, name, rect}] (rooms on either side).
func zones() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rec: BarrierRecord = _record()
	if rec == null or not rec.is_door() or _rooms == null:
		return out
	var seen: Dictionary = {}
	for cell: Vector2i in [rec.cell_a, rec.cell_b]:
		var room: PlacedRoom = _rooms.room_at(cell)
		if room != null and not seen.has(room.id):
			seen[room.id] = true
			out.append({"id": room.id, "name": _room_catalog.display_name(room.type_id) if _room_catalog != null else String(room.type_id), "rect": room.rect})
	return out


## Sets every door of a zone to a mode; returns the number changed.
func set_zone_mode(zone_id: int, mode: StringName) -> int:
	var room: PlacedRoom = _rooms.get_room(zone_id) if _rooms != null and _groups != null else null
	return _groups.set_mode_in(room.rect, mode) if room != null else 0


## Pastes the copied settings onto every door of a zone; returns the number pasted.
func paste_zone(zone_id: int) -> int:
	var room: PlacedRoom = _rooms.get_room(zone_id) if _rooms != null and _groups != null else null
	return _groups.paste_in(room.rect, _clipboard) if room != null else 0


## Whether crew may unbar this door when sealed.
func crew_may_unbar() -> bool:
	var rec: BarrierRecord = _record()
	return rec != null and rec.crew_may_unbar


func set_crew_may_unbar(value: bool) -> void:
	_control.set_crew_may_unbar(_id, value)


## Removes the door (refund rules of the registry). Returns {coin, supplies}.
func remove() -> Dictionary:
	var refund: Dictionary = _registry.remove(_id) if _id >= 0 else {}
	_id = -1
	return refund


func _record() -> BarrierRecord:
	return _registry.get_record(_id) if _id >= 0 else null

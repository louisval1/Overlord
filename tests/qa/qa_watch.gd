class_name QaWatch
extends RefCounted
## The invariants a QA run checks all the time. Each failing check becomes a finding in the
## report with a stable key, so repeats merge and the baseline can list known ones.
##
## UI checks run on the live control tree (overlap, off-screen, clipped text and buttons).
## Sim checks run every half game-second (units stacked, standing in rock or solid furniture,
## stuck walkers and intruders, duplicate names, negative resources, errors in the log).

const STACK_DISTANCE := 0.2 # cells
const STACK_SECONDS := 20.0
const STUCK_WALK_SECONDS := 90.0
const STUCK_INTRUDER_SECONDS := 150.0
const OVERLAP_MIN_AREA := 16.0 # px^2, ignores rounding at touching borders
const TICKS_PER_SECOND := 10.0
## Pop-ups that are meant to float over the HUD: overlapping them is not a flaw.
const MODAL_PANELS: Array[String] = ["HelpPanel", "GameMenu"]

var report: QaReport
var logger: QaLogger
var window_size := Vector2i(1280, 720)
var bot: QaBot

var _last_pos: Dictionary = {} # unit key -> Vector2
var _still_since: Dictionary = {} # unit key -> sim seconds
var _stack_since: Dictionary = {} # "a|b" -> sim seconds
var _prev_ui: Dictionary = {}


func _init(p_report: QaReport, p_logger: QaLogger) -> void:
	report = p_report
	logger = p_logger


# ---- UI ---------------------------------------------------------------------------------

## Checks the screen as it is now. `label` names the moment (used in finding keys so the
## same flaw on the Zones tab and the Crew tab are two findings).
func ui_check(label: String, where: String) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(window_size))
	var panels: Array[Control] = _outer_panels()
	var shot: String = ""
	var size_tag: String = "%dx%d" % [window_size.x, window_size.y]
	for p: Control in panels:
		var r: Rect2 = p.get_global_rect()
		if not screen.grow(1.0).encloses(r):
			var key_o: String = "ui-offscreen:%s:%s" % [size_tag, _name(p)]
			shot = _shot(shot, label, key_o)
			report.add("major", "ui-offscreen", key_o,
				"Panel '%s' leaves the screen at %s (%s, screen %s) on %s." % [_name(p), size_tag, r, screen, label], where, shot)
	for i: int in panels.size():
		for j: int in range(i + 1, panels.size()):
			var a: Rect2 = panels[i].get_global_rect()
			var b: Rect2 = panels[j].get_global_rect()
			if _is_modal(panels[i]) or _is_modal(panels[j]):
				continue
			var inter: Rect2 = a.intersection(b)
			if inter.size.x * inter.size.y > OVERLAP_MIN_AREA:
				var names: Array[String] = [_name(panels[i]), _name(panels[j])]
				names.sort()
				var key_v: String = "ui-overlap:%s:%s+%s" % [size_tag, names[0], names[1]]
				shot = _shot(shot, label, key_v)
				report.add("major", "ui-overlap", key_v,
					"Panels '%s' and '%s' overlap by %dx%d px at %s (seen on %s)." % [names[0], names[1], int(inter.size.x), int(inter.size.y), size_tag, label], where, shot)
	for n: Node in bot.tree.root.find_children("*", "Button", true, false):
		var b := n as Button
		if not b.is_visible_in_tree() or b.text == "" or _in_scroll(b):
			continue
		if b.size.x + 0.5 < b.get_minimum_size().x:
			var key_b: String = "ui-clipped-button:%s:%s" % [size_tag, _name(b)]
			shot = _shot(shot, label, key_b)
			report.add("major", "ui-clipped-button", key_b,
				"Button '%s' is narrower than its text at %s (%d < %d px) on %s." % [b.text, size_tag, int(b.size.x), int(b.get_minimum_size().x), label], where, shot)
		var host: Control = _panel_of(b)
		if host != null and not host.get_global_rect().grow(1.0).encloses(b.get_global_rect()) and not _in_scroll(b):
			var key_p: String = "ui-button-outside-panel:%s:%s" % [size_tag, _name(b)]
			shot = _shot(shot, label, key_p)
			report.add("major", "ui-button-outside-panel", key_p,
				"Button '%s' sticks out of its panel '%s' at %s on %s." % [b.text, _name(host), size_tag, label], where, shot)
	for n: Node in bot.tree.root.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.text == "" or _in_scroll(l):
			continue
		var clipped: bool = l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING or l.autowrap_mode != TextServer.AUTOWRAP_OFF
		if clipped and l.get_line_count() > l.get_visible_line_count():
			var key_t: String = "ui-clipped-text:%s:%s" % [size_tag, _name(l)]
			shot = _shot(shot, label, key_t)
			report.add("minor", "ui-clipped-text", key_t,
				"Label '%s' is cut off at %s on %s: \"%s\"" % [_name(l), size_tag, label, l.text.left(60)], where, shot)


func _is_modal(p: Control) -> bool:
	return MODAL_PANELS.has(String(p.name).lstrip("@").rstrip("0123456789@"))


func _shot(existing: String, label: String, key: String) -> String:
	if existing != "" or report.has(key):
		return existing
	return bot.shot("ui-%s-%dx%d" % [label.replace(" ", "_").replace("/", "_"), window_size.x, window_size.y])


## Visible, solid-looking panels that are not inside another panel (the things a player sees as windows).
func _outer_panels() -> Array[Control]:
	var out: Array[Control] = []
	var screen := Vector2(window_size)
	for n: Node in bot.tree.root.find_children("*", "PanelContainer", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.mouse_filter == Control.MOUSE_FILTER_IGNORE or c.modulate.a < 0.1:
			continue
		var r: Rect2 = c.get_global_rect()
		if r.size.x < 8.0 or r.size.y < 8.0:
			continue
		if r.size.x > screen.x * 0.9 and r.size.y > screen.y * 0.9:
			continue
		if _panel_of(c) != null:
			continue
		out.append(c)
	return out


## The nearest PanelContainer ancestor (not the node itself), or null.
func _panel_of(node: Control) -> Control:
	var p: Node = node.get_parent()
	while p != null:
		if p is PanelContainer and (p as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return p as Control
		p = p.get_parent()
	return null


func _in_scroll(node: Node) -> bool:
	var p: Node = node.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _name(node: Node) -> String:
	var parts: Array[String] = []
	var p: Node = node
	while p != null and parts.size() < 3 and p != bot.tree.root:
		parts.append(String(p.name).lstrip("@").rstrip("0123456789@"))
		p = p.get_parent()
	parts.reverse()
	return "/".join(parts)


# ---- Sim --------------------------------------------------------------------------------

## One half-second slice of the running game.
func sim_check(main: Node, where: String) -> void:
	var now: float = float(main._clock.total_ticks()) / TICKS_PER_SECOND
	for e: String in logger.drain():
		report.add("blocker", "engine-error", "engine-error:%s" % e.left(120), "Engine or script error: %s" % e, where)
	_check_crew(main, now, where)
	_check_intruders(main, now, where)
	var w: Wallet = main._wallet
	if w.funds < -500:
		report.add("major", "economy", "economy:funds-below-minus-500", "Coin fell to %d." % w.funds, where)
	if w.supplies < 0:
		report.add("major", "economy", "economy:negative-supplies", "Supplies went negative (%d)." % w.supplies, where)


func _check_crew(main: Node, now: float, where: String) -> void:
	var staff: StaffController = main._staff
	var members: Array[StaffMember] = main._roster_service.roster.members()
	var names: Dictionary = {}
	var solid: Dictionary = _solid_cells(main)
	var movers: Array[StaffMember] = []
	for m: StaffMember in members:
		if names.has(m.name):
			report.add("major", "duplicate-name", "duplicate-name:%s" % m.name, "Two crew members are both called '%s'." % m.name, where)
		names[m.name] = true
		var pos: Vector2 = staff.position_of(m.id)
		var cell := Vector2i(pos.floor())
		if solid.has(cell):
			report.add("major", "unit-in-furniture", "unit-in-furniture:crew:%s" % solid[cell],
				"%s stands inside solid furniture (%s) at cell %s (state %s, job %d)." % [m.name, solid[cell], cell, m.state, m.job_id], where, _unit_shot(main, pos, "in-furniture", "unit-in-furniture:crew:%s" % solid[cell]))
		elif not main._nav.is_walkable(m.cell):
			report.add("major", "unit-in-rock", "unit-in-rock:crew",
				"%s stands on a cell that is not walkable (%s)." % [m.name, m.cell], where, _unit_shot(main, pos, "in-rock", "unit-in-rock:crew"))
		# Stuck: walking but not moving.
		var key: String = "c%d" % m.id
		var moving_state: bool = m.state == StaffMember.WALKING or m.state == StaffMember.SEEKING
		if m.state != StaffMember.WORKING and m.state != StaffMember.SLEEPING and m.state != StaffMember.EATING and m.state != StaffMember.UNWINDING and not m.asleep:
			movers.append(m) # standing or walking in the open: two of them must not share a spot
		_track_stuck(key, pos, moving_state, now, STUCK_WALK_SECONDS, "crew", m.name, where, main, pos)
	_track_stacks(main, movers, staff, now, where)


func _check_intruders(main: Node, now: float, where: String) -> void:
	var ctl: IntruderController = main._intruders
	var solid: Dictionary = _solid_cells(main)
	for it: Intruder in ctl.roster.all():
		var pos: Vector2 = ctl.position_of(it.id)
		var cell := Vector2i(pos.floor())
		if solid.has(cell):
			report.add("major", "unit-in-furniture", "unit-in-furniture:intruder:%s" % solid[cell],
				"An intruder (%s) stands inside solid furniture (%s) at %s." % [it.type_id, solid[cell], cell], where, _unit_shot(main, pos, "intruder-in-furniture", "unit-in-furniture:intruder:%s" % solid[cell]))
		var walking: bool = ctl.WALKING_MODES.has(it.mode) and it.netted_left <= 0.0
		_track_stuck("i%d" % it.id, pos, walking, now, STUCK_INTRUDER_SECONDS, "intruder", String(it.type_id), where, main, pos)


func _track_stuck(key: String, pos: Vector2, should_move: bool, now: float, limit: float,
		kind: String, label: String, where: String, main: Node, shot_pos: Vector2) -> void:
	if not should_move or not _last_pos.has(key) or (_last_pos[key] as Vector2).distance_to(pos) > 0.05:
		_last_pos[key] = pos
		_still_since[key] = now
		return
	if now - float(_still_since[key]) > limit:
		report.add("major", "stuck-unit", "stuck-unit:%s:%s" % [kind, label if kind == "intruder" else "walker"],
			"A %s (%s) has been walking but has not moved for %d game-seconds at %s." % [kind, label, int(now - float(_still_since[key])), Vector2i(pos.floor())],
			where, _unit_shot(main, shot_pos, "stuck", "stuck-unit:%s:%s" % [kind, label if kind == "intruder" else "walker"]))
		_still_since[key] = now # report again only after another full window


func _track_stacks(main: Node, movers: Array[StaffMember], staff: StaffController, now: float, where: String) -> void:
	var seen: Dictionary = {}
	for i: int in movers.size():
		for j: int in range(i + 1, movers.size()):
			var a: Vector2 = staff.position_of(movers[i].id)
			var b: Vector2 = staff.position_of(movers[j].id)
			if a.distance_to(b) > STACK_DISTANCE:
				continue
			var k: String = "%d|%d" % [movers[i].id, movers[j].id]
			seen[k] = true
			if not _stack_since.has(k):
				_stack_since[k] = now
			elif now - float(_stack_since[k]) > STACK_SECONDS:
				report.add("major", "units-stacked", "units-stacked:crew",
					"%s (%s) and %s (%s) have walked on top of each other for %d game-seconds at %s." % [movers[i].name, movers[i].state, movers[j].name, movers[j].state, int(now - float(_stack_since[k])), Vector2i(a.floor())],
					where, _unit_shot(main, a, "stacked", "units-stacked:crew"))
				_stack_since[k] = now
	for k: String in _stack_since.keys():
		if not seen.has(k):
			_stack_since.erase(k)


func _solid_cells(main: Node) -> Dictionary:
	var out: Dictionary = {}
	for f: PlacedFurniture in main._furniture_registry.all():
		if not f.built:
			continue
		var piece: FurniturePiece = main._furniture_catalog.get_piece(f.piece_id)
		if piece == null or not piece.solid:
			continue
		for c: Vector2i in f.cells():
			out[c] = String(f.piece_id)
	return out


func _unit_shot(main: Node, pos: Vector2, tag: String, key: String) -> String:
	if bot == null or bot.shots_dir == "" or report.has(key):
		return "" # one screenshot per finding, the first time
	var rig: CameraRig = main.debug_camera()
	if rig != null:
		rig.focus_cell(Vector2i(pos.floor()))
	return bot.shot("%s-%d" % [tag, bot.report.screenshots.size()])

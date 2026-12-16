class_name QaBot
extends RefCounted
## A bot that plays Overlord through real input events (mouse, keys), the way a player does:
## it finds buttons on screen, clicks their centre, drags over the map by unprojecting cells
## through the camera. Services are only read (to check results), never used to act, except
## where a step says it is "fast-forwarding" the clock.

var tree: SceneTree
var main: Node
var report: QaReport
var watch: QaWatch
var scenario: String = ""
var step_name: String = ""
var shots_dir: String = ""
var shot_prefix: String = ""
var window_size := Vector2i(1280, 720)
var _mouse := Vector2.ZERO
var keep_rendering := false
## Set once the click-selects-crew bug is seen: the bot then sets the box anchor to the button it clicks.
var fix_box_select := false
const FRAME_PAD_MS := 6
const TIME_SCALE := 3.0


func _init(p_tree: SceneTree, p_report: QaReport) -> void:
	tree = p_tree
	report = p_report


## Loads a fresh Main scene (freeing the last one) and settles a few frames.
func start_game(save_pending: Variant = null) -> void:
	if main != null and is_instance_valid(main):
		main.queue_free()
		await tree.process_frame
	main = load("res://src/main.tscn").instantiate()
	tree.root.add_child(main)
	tree.current_scene = main # so Load (reload_current_scene) works as in the real game
	set_rendering(false)
	Engine.time_scale = TIME_SCALE
	await frames(8)


## Drawing is switched off between screenshots: the software renderer is the slow part of a
## run, and the bot does not need pixels to click (it reads transforms and controls).
func set_rendering(on: bool) -> void:
	RenderingServer.render_loop_enabled = on or keep_rendering


## Waits `count` frames. With the render loop off, frames are a millisecond or two, so timers
## and tweens (which run on real time) would never fire; each frame is padded a little and
## the engine clock is sped up, so a 0.25 s UI timer takes about a tenth of a second here.
func frames(count: int) -> void:
	for i: int in count:
		OS.delay_msec(FRAME_PAD_MS)
		await tree.process_frame


func where() -> String:
	return "%s / %s" % [scenario, step_name]


## Starts a named step; ends the previous one.
func begin(label: String) -> void:
	step_name = label


## Records a step result; a failed step is a finding (the bot could not do what a player can).
func expect(ok: bool, label: String, detail: String = "") -> bool:
	report.step(scenario, label, ok)
	if not ok:
		report.add("major", "bot-step-failed", "step:%s:%s" % [scenario, label],
			"The bot could not do what a player would: %s. %s" % [label, detail], where())
	return ok


# ---- input -----------------------------------------------------------------------------

func _send(event: InputEvent) -> void:
	tree.root.push_input(event)


func move_mouse(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.relative = pos - _mouse
	ev.button_mask = 0
	_mouse = pos
	_send(ev)


func _button(pos: Vector2, index: MouseButton, pressed: bool, shift: bool = false) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = index
	ev.pressed = pressed
	ev.button_mask = (1 << (index - 1)) if pressed else 0
	ev.shift_pressed = shift
	_send(ev)


func click(pos: Vector2, index: MouseButton = MOUSE_BUTTON_LEFT, shift: bool = false) -> void:
	move_mouse(pos)
	await frames(1)
	_button(pos, index, true, shift)
	await frames(1)
	_button(pos, index, false, shift)
	await frames(2)


func drag(from: Vector2, to: Vector2, index: MouseButton = MOUSE_BUTTON_LEFT, shift: bool = false) -> void:
	move_mouse(from)
	await frames(1)
	_button(from, index, true, shift)
	await frames(1)
	for i: int in range(1, 6):
		var p: Vector2 = from.lerp(to, float(i) / 5.0)
		var ev := InputEventMouseMotion.new()
		ev.position = p
		ev.global_position = p
		ev.relative = p - _mouse
		ev.button_mask = (1 << (index - 1))
		_mouse = p
		_send(ev)
		await frames(1)
	_button(to, index, false, shift)
	await frames(2)


func key(keycode: Key, ctrl: bool = false, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = pressed
		ev.ctrl_pressed = ctrl
		ev.shift_pressed = shift
		_send(ev)
		await frames(1)
	await frames(1)


# ---- finding things on screen -----------------------------------------------------------

## Every visible, enabled button under the tree whose text or node name contains `needle`.
func buttons_matching(needle: String) -> Array[Button]:
	var out: Array[Button] = []
	for n: Node in tree.root.find_children("*", "Button", true, false):
		var b := n as Button
		if b == null or not b.is_visible_in_tree() or b.disabled:
			continue
		if needle.to_lower() in b.text.to_lower() or needle.to_lower() in String(b.name).to_lower():
			out.append(b)
	return out


func find_button(needle: String) -> Button:
	var list: Array[Button] = buttons_matching(needle)
	if list.is_empty():
		return null
	# Prefer an exact text match, then the shortest label (the closest match).
	list.sort_custom(func(a: Button, b: Button) -> bool:
		return (0 if a.text.to_lower() == needle.to_lower() or String(a.name).to_lower() == needle.to_lower() else 1) \
			< (0 if b.text.to_lower() == needle.to_lower() or String(b.name).to_lower() == needle.to_lower() else 1) \
			or a.text.length() < b.text.length())
	return list[0]


## Clicks a button the way a player does. False (and a finding) when none is on screen.
func press(needle: String, label: String = "") -> bool:
	var b: Button = find_button(needle)
	if b == null:
		return expect(false, label if label != "" else "press '%s'" % needle, "no visible enabled button matches '%s'" % needle)
	if fix_box_select:
		main._press_screen = b.get_global_rect().get_center()
	await click(b.get_global_rect().get_center())
	return true


## Screen point of a grid cell's centre, or INF when it is not on screen.
func cell_screen(cell: Vector2i) -> Vector2:
	var camera: Camera3D = tree.root.get_viewport().get_camera_3d()
	var world: Vector3 = GridMath.cell_to_world(cell, 0.0)
	if camera == null or camera.is_position_behind(world):
		return Vector2(INF, INF)
	return camera.unproject_position(world)


## True when a point is on screen and no HUD panel would eat a click there.
func clear_screen_point(p: Vector2) -> bool:
	var screen := Rect2(Vector2.ZERO, Vector2(window_size))
	if not screen.grow(-4.0).has_point(p):
		return false
	for n: Node in tree.root.find_children("*", "Control", true, false):
		var c := n as Control
		if c == null or not c.is_visible_in_tree() or c.mouse_filter != Control.MOUSE_FILTER_STOP:
			continue
		var r: Rect2 = c.get_global_rect()
		if r.size.x > screen.size.x * 0.9 and r.size.y > screen.size.y * 0.9:
			continue
		if r.has_point(p):
			return false
	return true


## Moves the camera so `cell` is near the screen centre, and waits for it to settle.
func look_at_cell(cell: Vector2i) -> void:
	var rig: CameraRig = main.debug_camera()
	if rig != null:
		rig.focus_cell(cell)
	await settle_camera()


## Waits until the camera's glide has finished (it is time-based, not frame-based).
func settle_camera() -> void:
	var rig: CameraRig = main.debug_camera()
	for i: int in 400:
		await tree.process_frame
		var moving: bool = false
		for t: Variant in [rig._tween, rig._pitch_tween]:
			if t != null and (t as Tween).is_valid() and (t as Tween).is_running():
				moving = true
		if not moving:
			break
	await frames(2)


# ---- screenshots ------------------------------------------------------------------------

## Saves the screen as <shots_dir>/<prefix>-<name>.png (no-op without a shots dir). Returns the path.
func shot(label: String) -> String:
	if shots_dir == "":
		return ""
	RenderingServer.force_draw(false) # one synchronous frame, even with the render loop off
	DirAccess.make_dir_recursive_absolute(shots_dir)
	var path: String = shots_dir.path_join("%s-%s.png" % [shot_prefix, label])
	var img: Image = tree.root.get_texture().get_image()
	if img == null:
		return ""
	img.save_png(path)
	report.screenshots.append(path)
	return path


## Advances the game clock by `seconds` of game time in 0.5 s slices, checking the invariants
## once per slice. A frame is awaited now and then so views and timers keep up.
func fast_forward(seconds: float) -> void:
	var t: float = 0.0
	var slice: int = 0
	while t < seconds:
		main._clock.advance(0.5)
		t += 0.5
		slice += 1
		if watch != null:
			watch.sim_check(main, where())
		if slice % 8 == 0:
			await tree.process_frame


## After Load restarts the scene, point the bot at the new Main.
func follow_reload() -> void:
	await frames(6)
	main = tree.current_scene
	await frames(6)

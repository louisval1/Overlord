class_name UiMotion
extends RefCounted
## One place for UI motion (menu rework, stage 1). Durations come from assets/data/ui_dock.json
## ("motion", milliseconds). Every duration is 0 when the player turned on Reduce motion, when
## the game runs headless (tests, servers) or when `force_instant` is set, so a transition then
## just snaps to its end state. Transitions are tweens on the control itself: starting a new
## one kills the running one (interruptible) and nothing here ever blocks input.

const PATH := "res://assets/data/ui_dock.json"
const TWEEN_META := "_ui_motion_tween"

## Tests set this to force instant transitions whatever the display.
static var force_instant: bool = false
static var _cfg: Dictionary = {}
static var _loaded: bool = false


## The "motion" block of ui_dock.json (loaded once).
static func config() -> Dictionary:
	if not _loaded:
		_loaded = true
		var all: Dictionary = DataFile.load_dict(PATH)
		var motion: Variant = all.get("motion", {})
		_cfg = motion if motion is Dictionary else {}
	return _cfg


## True when transitions must not animate (Reduce motion, headless, test flag).
static func is_instant() -> bool:
	return instant_for(GameSettings.reduce_motion, DisplayServer.get_name() == "headless")


## Pure rule behind is_instant(), for tests.
static func instant_for(reduce_motion: bool, headless: bool) -> bool:
	return force_instant or reduce_motion or headless


## A configured duration in seconds; 0 when motion is off. `key` is a ui_dock.json motion key.
static func seconds(key: String) -> float:
	if is_instant():
		return 0.0
	return maxf(float(config().get(key, 0.0)), 0.0) / 1000.0


## Pixels a flyout slides while it fades.
static func slide_px() -> float:
	return float(config().get("flyout_slide_px", 12.0))


## Fades and slides a control (child of a plain Control, not a container) in or out.
## appear: ends at alpha 1 / offset_left 0. Otherwise it ends at alpha 0 / offset_left -slide.
## `on_done` runs when the end state is reached (immediately when motion is off).
static func flyout(target: Control, appear: bool, on_done: Callable = Callable()) -> void:
	kill(target)
	var end_alpha: float = 1.0 if appear else 0.0
	var end_offset: float = 0.0 if appear else -slide_px()
	var duration: float = seconds("flyout_open_ms" if appear else "flyout_close_ms")
	if duration <= 0.0 or not target.is_inside_tree():
		target.modulate.a = end_alpha
		target.offset_left = end_offset
		if on_done.is_valid():
			on_done.call()
		return
	var tween: Tween = target.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if appear else Tween.EASE_IN)
	tween.tween_property(target, "modulate:a", end_alpha, duration)
	tween.tween_property(target, "offset_left", end_offset, duration)
	if on_done.is_valid():
		tween.chain().tween_callback(on_done)
	target.set_meta(TWEEN_META, tween)


## Stops a running UiMotion tween on `target` (no-op when none).
static func kill(target: Object) -> void:
	if target.has_meta(TWEEN_META):
		var tween: Variant = target.get_meta(TWEEN_META)
		if tween is Tween and (tween as Tween).is_valid():
			(tween as Tween).kill()
		target.remove_meta(TWEEN_META)


## Gives a button hover (brighten) and press (darken) feedback. Disabled buttons do not respond.
static func bind_button(button: BaseButton) -> void:
	button.mouse_entered.connect(_tint.bind(button, "hover"))
	button.mouse_exited.connect(_tint.bind(button, "rest"))
	button.button_down.connect(_tint.bind(button, "press"))
	button.button_up.connect(_tint.bind(button, "hover" if button.is_hovered() else "rest"))


## Colour multiplier of a button state: rest = white, hover = brighter, press = darker.
static func tint_for(state: String) -> Color:
	var cfg: Dictionary = config()
	match state:
		"hover":
			var up: float = 1.0 + float(cfg.get("hover_brighten", 0.12))
			return Color(up, up, up, 1.0)
		"press":
			var down: float = 1.0 - float(cfg.get("press_darken", 0.18))
			return Color(down, down, down, 1.0)
	return Color.WHITE


static func _tint(button: BaseButton, state: String) -> void:
	if not is_instance_valid(button):
		return
	kill_color(button)
	var goal: Color = Color.WHITE if button.disabled else tint_for(state)
	var duration: float = seconds("press_ms" if state == "press" else "hover_ms")
	if duration <= 0.0 or not button.is_inside_tree():
		button.self_modulate = goal
		return
	var tween: Tween = button.create_tween()
	tween.tween_property(button, "self_modulate", goal, duration)
	button.set_meta(TWEEN_META + "_c", tween)


## Stops the colour tween of a button.
static func kill_color(button: Object) -> void:
	var key: String = TWEEN_META + "_c"
	if button.has_meta(key):
		var tween: Variant = button.get_meta(key)
		if tween is Tween and (tween as Tween).is_valid():
			(tween as Tween).kill()
		button.remove_meta(key)

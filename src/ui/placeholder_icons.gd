class_name PlaceholderIcons
extends RefCounted
## Code-drawn stand-in icons for toolbar buttons that have no art yet (replace with
## Codex art when it lands). Amber line art on a transparent 64 px square, like the
## tool icons.


## A top-down map: a framed 3 x 3 grid.
static func top_down() -> Texture2D:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var colour: Color = UiPalette.AMBER
	for i: int in range(4, 60):
		for t: int in 3:
			image.set_pixel(i, 4 + t, colour)
			image.set_pixel(i, 59 - t, colour)
			image.set_pixel(4 + t, i, colour)
			image.set_pixel(59 - t, i, colour)
	for line: int in [21, 40]:
		for i: int in range(4, 60):
			for t: int in 3:
				image.set_pixel(i, line + t, colour)
				image.set_pixel(line + t, i, colour)
	return ImageTexture.create_from_image(image)


## Code-drawn glyph for a dock or flyout icon id (dock_crew, dock_research, lock, ...), 64 px amber
## line art, or null for an unknown id. Replaced by art through UiSkin once files exist.
static func glyph(id: String) -> Texture2D:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var c: Color = UiPalette.AMBER
	match id:
		"dock_crew":
			_ring(image, Vector2(32, 20), 10.0, c)
			_line(image, Vector2(32, 31), Vector2(32, 46), c)
			_line(image, Vector2(14, 56), Vector2(32, 40), c)
			_line(image, Vector2(50, 56), Vector2(32, 40), c)
		"dock_research":
			_box(image, Rect2i(10, 12, 44, 40), c)
			_line(image, Vector2(32, 12), Vector2(32, 52), c)
			_line(image, Vector2(16, 24), Vector2(28, 24), c)
			_line(image, Vector2(36, 24), Vector2(48, 24), c)
			_line(image, Vector2(16, 34), Vector2(28, 34), c)
			_line(image, Vector2(36, 34), Vector2(48, 34), c)
		"dock_zones":
			_box(image, Rect2i(8, 8, 48, 48), c)
			_line(image, Vector2(24, 8), Vector2(24, 56), c)
			_line(image, Vector2(40, 8), Vector2(40, 56), c)
			_line(image, Vector2(8, 24), Vector2(56, 24), c)
			_line(image, Vector2(8, 40), Vector2(56, 40), c)
		"dock_defence":
			_box(image, Rect2i(8, 18, 48, 30), c)
			_line(image, Vector2(8, 33), Vector2(56, 33), c)
			_line(image, Vector2(24, 18), Vector2(24, 33), c)
			_line(image, Vector2(40, 33), Vector2(40, 48), c)
		"dock_dig", "tool_dig":
			_line(image, Vector2(14, 52), Vector2(44, 22), c)
			_line(image, Vector2(24, 14), Vector2(54, 24), c)
			_line(image, Vector2(24, 14), Vector2(44, 22), c)
		"tool_floor":
			_box(image, Rect2i(8, 8, 48, 48), c)
			_line(image, Vector2(32, 8), Vector2(32, 56), c)
			_line(image, Vector2(8, 32), Vector2(56, 32), c)
		"lock":
			_box(image, Rect2i(14, 28, 36, 28), c)
			_ring(image, Vector2(32, 22), 10.0, c)
		_:
			return null
	return ImageTexture.create_from_image(image)


static func _line(image: Image, a: Vector2, b: Vector2, colour: Color) -> void:
	var steps: int = int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(maxi(steps, 1)))
		for dx: int in 3:
			for dy: int in 3:
				_put(image, int(p.x) + dx - 1, int(p.y) + dy - 1, colour)


static func _box(image: Image, rect: Rect2i, colour: Color) -> void:
	_line(image, Vector2(rect.position), Vector2(rect.end.x, rect.position.y), colour)
	_line(image, Vector2(rect.position), Vector2(rect.position.x, rect.end.y), colour)
	_line(image, Vector2(rect.end.x, rect.position.y), Vector2(rect.end), colour)
	_line(image, Vector2(rect.position.x, rect.end.y), Vector2(rect.end), colour)


static func _ring(image: Image, centre: Vector2, radius: float, colour: Color) -> void:
	for i: int in 72:
		var angle: float = TAU * float(i) / 72.0
		var p: Vector2 = centre + Vector2(cos(angle), sin(angle)) * radius
		for dx: int in 3:
			for dy: int in 3:
				_put(image, int(p.x) + dx - 1, int(p.y) + dy - 1, colour)


static func _put(image: Image, x: int, y: int, colour: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, colour)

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

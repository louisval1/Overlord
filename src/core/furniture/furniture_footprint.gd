class_name FurnitureFootprint
extends RefCounted
## Footprint maths shared by PlacedFurniture and the validator.


## Normalises a rotation to 0-3.
static func norm(rotation: int) -> int:
	return posmod(rotation, 4)


## Size after rotation: odd quarter turns swap width and depth.
static func size_for(size: Vector2i, rotation: int) -> Vector2i:
	return Vector2i(size.y, size.x) if norm(rotation) % 2 == 1 else size

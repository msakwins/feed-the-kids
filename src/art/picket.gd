extends RefCounted
## A sign that kids on strike hold: cardboard on a stick, with what they want, or a vegetable crossed out.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Fittings = preload("res://src/art/fittings.gd")

const BOARD := Vector2(0.46, 0.38)


## Its front is toward +z, like the kids. The origin is where the hand is; the board starts `high` above it.
static func build(parent: Node3D, icon: String, crossed: bool, high: float) -> void:
	var middle := high + BOARD.y / 2.0
	Shapes.rbox(parent, Vector3(0.032, middle + 0.25, 0.024), Vector3(0, middle / 2.0 - 0.1, -0.014), Palette.WOOD, 0.008, "wood")
	Shapes.rbox(parent, Vector3(BOARD.x, BOARD.y, 0.014), Vector3(0, middle, 0.004), Palette.CARDBOARD.lightened(0.3), 0.005, "cardboard")
	var front := Shapes.pivot(parent, Vector3(0, middle, 0.014))
	front.rotation.y = PI
	Fittings.picture(front, icon, Vector3.ZERO, BOARD.y * 0.8)
	if crossed:
		Fittings.picture(front, "no", Vector3(0, 0, -0.004), BOARD.y * 0.92)

extends RefCounted
## The rubbish bag, and the wheelie bins it goes in.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const BAG := Color(0.3, 0.32, 0.36)
const TIE := Color(0.95, 0.74, 0.3)
const BIN := Color(0.33, 0.52, 0.42)


static func bag(parent: Node, at := Vector3.ZERO, big := 1.0) -> Node3D:
	var it := Shapes.pivot(parent, at)
	it.scale = Vector3.ONE * big
	Shapes.part(it, Shapes.sack("rubbish", [[0.0, 0.15, 0.14], [0.03, 0.22, 0.2], [0.12, 0.27, 0.25], [0.24, 0.275, 0.25], [0.34, 0.22, 0.2], [0.42, 0.11, 0.1], [0.46, 0.05, 0.05], [0.5, 0.07, 0.07], [0.56, 0.12, 0.1]], 2.2, 0.12), Vector3.ZERO, BAG, "smooth")
	Shapes.cylinder(it, 0.056, 0.03, Vector3(0, 0.46, 0), TIE, "smooth")
	return it


## Its front towards +z. Returns the hinge of its lid.
static func wheelie(parent: Node, at: Vector3, lid: Color) -> Node3D:
	var it := Shapes.pivot(parent, at)
	Shapes.shadow(it, Vector2(0.6, 0.6), Vector3(0, 0.004, 0), 0.14, 0.5)
	Shapes.part(it, Shapes.shell(Vector2(0.66, 0.68), 0.09, PackedVector2Array([Vector2(9, 0.12), Vector2(0.1, 0.12), Vector2(0.03, 0.94), Vector2(0.022, 0.95), Vector2(-0.02, 0.95), Vector2(-0.025, 0.94), Vector2(-0.02, 0.88), Vector2(0.005, 0.86), Vector2(0.075, 0.09), Vector2(0.1, 0.07), Vector2(9, 0.07)])), Vector3.ZERO, BIN, "smooth")
	for side: float in [-1.0, 1.0]:
		Shapes.cylinder(it, 0.11, 0.06, Vector3(side * 0.27, 0.11, -0.3), Palette.DARK, "smooth").rotation.z = PI / 2.0
		Shapes.cylinder(it, 0.05, 0.075, Vector3(side * 0.27, 0.11, -0.3), Palette.CREAM, "smooth").rotation.z = PI / 2.0
		Shapes.rbox(it, Vector3(0.03, 0.55, 0.03), Vector3(side * 0.15, 0.5, 0.312), BIN.darkened(0.12), 0.014, "smooth").rotation.x = 0.09
	Shapes.rod(it, Vector3(-0.26, 0.98, -0.4), Vector3(0.26, 0.98, -0.4), 0.025, BIN.darkened(0.2))
	var hinge := Shapes.pivot(it, Vector3(0, 0.96, -0.34))
	Shapes.rbox(hinge, Vector3(0.74, 0.06, 0.76), Vector3(0, 0.02, 0.36), lid, 0.03, "smooth")
	Shapes.rbox(hinge, Vector3(0.58, 0.05, 0.56), Vector3(0, 0.055, 0.36), lid, 0.024, "smooth")
	return hinge

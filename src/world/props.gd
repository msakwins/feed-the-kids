extends RefCounted
## Small decor used in more than one place.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")


## A wall clock. `yaw` turns it to face the room.
static func clock(parent: Node, pos: Vector3, yaw: float) -> void:
	var c := Shapes.pivot(parent, pos)
	c.rotation.y = yaw
	Shapes.wall_shadow(c, Vector2(0.4, 0.4), Vector3(0, -0.03, -0.034), 0.08, 0.4, true)
	Shapes.cylinder(c, 0.2, 0.04, Vector3.ZERO, Palette.DARK).rotation.x = PI / 2.0
	Shapes.cylinder(c, 0.18, 0.045, Vector3(0, 0, 0.002), Palette.CHINA).rotation.x = PI / 2.0
	Shapes.rbox(c, Vector3(0.015, 0.09, 0.005), Vector3(0.02, 0.035, 0.03), Palette.INK, 0.003).rotation.z = -0.5
	Shapes.rbox(c, Vector3(0.01, 0.14, 0.005), Vector3(0, 0.06, 0.032), Palette.INK, 0.003).rotation.z = 0.1


static func plant(parent: Node, base: Vector3) -> void:
	var p := Shapes.pivot(parent, base)
	Shapes.shadow(p, Vector2.ONE * 0.42, Vector3(0, 0.007, 0), 0.16, 0.5, true)
	Shapes.cylinder(p, 0.2, 0.35, Vector3(0, 0.175, 0), Color(0.82, 0.5, 0.35))
	for i in 5:
		var leaf := Shapes.sphere(p, 0.16, 0.36, Vector3(cos(i * 1.3) * 0.1, 0.55 + i * 0.06, sin(i * 1.3) * 0.1), Color(0.35, 0.62, 0.35))
		leaf.rotation = Vector3(cos(i * 2.0) * 0.5, 0, sin(i * 2.0) * 0.5)

extends RefCounted
## The big enamel pot, on the stove (src/stations/pot.gd) or in the hands of a cook who strains pasta: a rounded belly,
## coral below and cream above, a rolled rim, two riveted handles, and its lid.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const RIM := Vector2(0.3, 0.304)  # how far from the middle, how high
const HANDLES := Vector2(0.366, 0.245)


static func body(pot: Node3D) -> void:
	var side := Shapes.lathe(PackedVector2Array([Vector2(0.292, 0.205), Vector2(0.3, 0.19), Vector2(0.306, 0.15), Vector2(0.307, 0.11), Vector2(0.302, 0.07),
		Vector2(0.29, 0.035), Vector2(0.268, 0.01), Vector2(0.24, 0.0), Vector2(0, 0.0)]))
	Shapes.part(pot, Shapes.painted("pot_side", side, func(p: Vector3) -> Color:
		return Color.WHITE.darkened(0.3 * (1.0 - smoothstep(0.0, 0.09, p.y)))), Vector3.ZERO, Palette.CORAL, "enamel")
	var above := Shapes.lathe(PackedVector2Array([Vector2(0.262, 0.0), Vector2(0.264, 0.28), Vector2(0.268, 0.296), Vector2(0.282, 0.307), Vector2(0.299, 0.304), Vector2(0.306, 0.293),
		Vector2(0.302, 0.282), Vector2(0.29, 0.276), Vector2(0.288, 0.262), Vector2(0.292, 0.22), Vector2(0.293, 0.195)]))
	Shapes.part(pot, Shapes.painted("pot_above", above, func(p: Vector3) -> Color:
		var inside := Vector2(p.x, p.z).length() < 0.27
		return Color.WHITE.darkened(0.3 * (1.0 - smoothstep(0.18, 0.3, p.y)) if inside else 0.16 * smoothstep(0.255, 0.275, p.y) * (1.0 - smoothstep(0.275, 0.285, p.y)))), Vector3.ZERO, Palette.CHINA, "enamel")
	Shapes.cylinder(pot, 0.262, 0.012, Vector3(0, 0.016, 0), Palette.CHINA.darkened(0.25), "enamel")  # the bottom, seen from above
	Shapes.ring(pot, 0.284, 0.308, Vector3(0, 0.203, 0), Palette.MUSTARD, "enamel")
	for i in 14:  # little cream daisies around the belly
		var a := (i + 0.5) * TAU / 14.0
		var daisy := Shapes.pivot(pot, Vector3(sin(a) * 0.306, 0.125, cos(a) * 0.306))
		daisy.rotation.y = a
		for j in 5:
			var b := j * TAU / 5.0
			Shapes.sphere(daisy, 0.0095, 0.019, Vector3(sin(b), cos(b), 0) * 0.0125, Palette.CHINA).scale.z = 0.35
		Shapes.sphere(daisy, 0.0075, 0.015, Vector3(0, 0, 0.002), Palette.MUSTARD).scale.z = 0.5
	for x: float in [-1.0, 1.0]:
		Shapes.rbox(pot, Vector3(0.018, 0.06, 0.2), Vector3(x * 0.292, 0.24, 0), Palette.CHINA, 0.009, "enamel")
		for z: float in [-0.066, 0.066]:
			Shapes.rbox(pot, Vector3(0.085, 0.026, 0.028), Vector3(x * 0.33, 0.243, z), Palette.CHINA, 0.012, "enamel")
			Shapes.sphere(pot, 0.009, 0.018, Vector3(x * 0.301, 0.243, z * 1.35), Palette.STEEL)
		Shapes.rbox(pot, Vector3(0.036, 0.036, 0.165), Vector3(x * 0.366, 0.245, 0), Palette.WOOD, 0.017, "wood")
	Shapes.merge(pot)


static func cover(lid: Node3D) -> void:
	var dome := Shapes.lathe(PackedVector2Array([Vector2(0, 0.062), Vector2(0.07, 0.058), Vector2(0.15, 0.045), Vector2(0.22, 0.027), Vector2(0.265, 0.01),
		Vector2(0.292, 0.005), Vector2(0.299, -0.002), Vector2(0.292, -0.008), Vector2(0.25, -0.004), Vector2(0, 0.02)]))
	Shapes.part(lid, Shapes.painted("potlid", dome, func(p: Vector3) -> Color:
		return Color.WHITE.darkened(0.16 * smoothstep(0.24, 0.28, Vector2(p.x, p.z).length()))), Vector3.ZERO, Palette.CORAL, "enamel")
	Shapes.ring(lid, 0.284, 0.302, Vector3(0, -0.001, 0), Palette.CHINA, "enamel")
	Shapes.cylinder(lid, 0.034, 0.012, Vector3(0, 0.066, 0), Palette.CHINA, "enamel")
	Shapes.cylinder(lid, 0.012, 0.03, Vector3(0, 0.08, 0), Palette.STEEL)
	Shapes.sphere(lid, 0.034, 0.042, Vector3(0, 0.108, 0), Palette.WOOD, "wood")
	Shapes.merge(lid)

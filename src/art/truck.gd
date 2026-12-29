extends RefCounted
## The delivery truck, its front towards -z: a yellow cab, a white box that is kept cold, a shutter and a tail lift.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const WIDE := 1.76
const BACK := 1.8  # where the box ends, along z
const FLOOR := 0.54  # of the box
const LIFT := 0.84  # how far the tail lift comes out
const SHUTTER := 1.62  # how high the opening is
const YELLOW := Color(0.95, 0.74, 0.3)
const BLUE := Color(0.27, 0.52, 0.72)
const WHITE := Color(0.9, 0.88, 0.83)
const GLASS := Color(0.32, 0.44, 0.52)
const AMBER := Color(0.95, 0.6, 0.3)
const AXLES := [-1.05, 0.95]


## Returns what moves: [the shutter, hung from its top, and the tail lift, on its hinge].
static func build(to: Node3D) -> Array:
	Shapes.shadow(to, Vector2(WIDE - 0.05, 3.6), Vector3(0, 0.026, 0), 0.25, 0.5)
	Shapes.rbox(to, Vector3(1.1, 0.16, 3.2), Vector3(0, 0.36, 0.05), Palette.DARK, 0.03, "smooth")
	_box(to)
	_cab(to)
	_front(to)
	_wheels(to)
	return _back(to)


static func _box(to: Node3D) -> void:
	var out := Shapes.pivot(to, Vector3(0, 0.46 + 0.925, -0.62))  # a tube, closed in front
	out.rotation.x = PI / 2.0
	var across := Vector2(WIDE + 0.06, 1.85)
	var long := 2.42
	Shapes.part(out, Shapes.shell(across, 0.07, PackedVector2Array([Vector2(0.06, long), Vector2(0.045, long + 0.01), Vector2(0.015, long + 0.01), Vector2(0, long), Vector2(0, 0.06), Vector2(0.02, 0.02), Vector2(0.06, 0), Vector2(9, 0)])), Vector3.ZERO, WHITE, "smooth")
	Shapes.part(out, Shapes.shell(across, 0.07, PackedVector2Array([Vector2(9, 0.08), Vector2(0.06, 0.08), Vector2(0.06, long)])), Vector3.ZERO, WHITE.darkened(0.05), "smooth")
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDE / 2.0 + 0.03)
		Shapes.rbox(to, Vector3(0.024, 1.0, 2.12), Vector3(x, 1.62, 0.59), WHITE.lightened(0.25), 0.011, "smooth")
		Shapes.rbox(to, Vector3(0.026, 0.24, 2.4), Vector3(x, 0.93, 0.58), YELLOW, 0.01, "smooth")
		Shapes.rbox(to, Vector3(0.026, 0.06, 2.4), Vector3(x, 0.74, 0.58), BLUE, 0.01, "smooth")
		Shapes.rbox(to, Vector3(0.05, 0.2, 1.12), Vector3(side * (WIDE / 2.0 - 0.02), 0.4, -0.05), WHITE.darkened(0.12), 0.02, "smooth")
		Shapes.rbox(to, Vector3(0.03, 0.05, 0.1), Vector3(side * (WIDE / 2.0 + 0.01), 0.42, -0.05), AMBER, 0.012, "smooth")
	Shapes.rbox(to, Vector3(1.1, 0.34, 0.26), Vector3(0, 2.08, -0.74), WHITE, 0.07, "smooth")  # what keeps it cold
	for i in 3:
		Shapes.rbox(to, Vector3(0.8, 0.035, 0.02), Vector3(0, 2.0 + i * 0.075, -0.872), Palette.DARK, 0.009, "smooth")


static func _cab(to: Node3D) -> void:
	var cab := Shapes.pivot(to, Vector3(0, 0, -1.18))
	cab.rotation.y = PI / 2.0
	_side(cab, "cab", [Vector2(-0.5, 0.36), Vector2(0.58, 0.36), Vector2(0.58, 1.06), Vector2(0.46, 1.2), Vector2(0.17, 1.95), Vector2(-0.5, 1.95)], WIDE - 0.04, 0.085, YELLOW)
	_side(cab, "door", [Vector2(-0.4, 0.5), Vector2(0.38, 0.5), Vector2(0.38, 1.17), Vector2(0.13, 1.84), Vector2(-0.4, 1.84)], WIDE - 0.018, 0.012, YELLOW.lightened(0.08))
	_side(cab, "pane", [Vector2(-0.31, 1.2), Vector2(0.27, 1.2), Vector2(0.07, 1.75), Vector2(-0.31, 1.75)], WIDE - 0.006, 0.01, GLASS)
	for side: float in [-1.0, 1.0]:  # handles and mirrors
		Shapes.rbox(to, Vector3(0.04, 0.035, 0.15), Vector3(side * (WIDE / 2.0 - 0.002), 1.08, -0.92), Palette.DARK, 0.014, "smooth")
		Shapes.rod(to, Vector3(side * 0.84, 1.72, -1.4), Vector3(side * 1.02, 1.7, -1.5), 0.014, Palette.DARK)
		Shapes.rbox(to, Vector3(0.15, 0.3, 0.07), Vector3(side * 1.04, 1.55, -1.5), Palette.DARK, 0.032, "smooth")
		Shapes.rbox(to, Vector3(0.12, 0.26, 0.02), Vector3(side * 1.04, 1.55, -1.46), GLASS.lightened(0.35), 0.009, "smooth")
	var screen := Shapes.pivot(to, Vector3(0, 1.575, -1.495))
	screen.rotation.x = 0.369
	Shapes.rbox(screen, Vector3(WIDE - 0.2, 0.64, 0.03), Vector3(0, -0.02, -0.004), Palette.DARK, 0.013, "smooth")
	Shapes.rbox(screen, Vector3(WIDE - 0.26, 0.58, 0.03), Vector3(0, -0.02, -0.012), GLASS, 0.013, "smooth")
	for x: float in [-0.5, 0.16]:
		Shapes.rod(screen, Vector3(x, -0.3, -0.035), Vector3(x + 0.34, -0.12, -0.035), 0.009, Palette.DARK)
	Shapes.rbox(to, Vector3(WIDE - 0.16, 0.05, 0.24), Vector3(0, 1.915, -1.44), YELLOW.darkened(0.08), 0.022, "smooth").rotation.x = -0.22
	for x: float in [-0.45, 0.0, 0.45]:
		Shapes.rbox(to, Vector3(0.11, 0.05, 0.07), Vector3(x, 1.965, -1.22), AMBER, 0.022, "smooth")


static func _front(to: Node3D) -> void:
	Shapes.rbox(to, Vector3(1.6, 0.34, 0.05), Vector3(0, 0.84, -1.765), WHITE, 0.022, "smooth")
	Shapes.rbox(to, Vector3(0.8, 0.24, 0.05), Vector3(0, 0.84, -1.775), Palette.DARK, 0.02, "smooth")
	for i in 3:
		Shapes.rbox(to, Vector3(0.74, 0.026, 0.03), Vector3(0, 0.77 + i * 0.07, -1.795), WHITE.darkened(0.15), 0.01, "smooth")
	for side: float in [-1.0, 1.0]:
		for ring: Array in [[0.125, 0.06, Palette.STEEL], [0.105, 0.075, Color(1, 0.96, 0.84)]]:
			Shapes.cylinder(to, ring[0], ring[1], Vector3(side * 0.56, 0.84, -1.78), ring[2], "smooth").rotation.x = PI / 2.0
		Shapes.rbox(to, Vector3(0.07, 0.2, 0.05), Vector3(side * 0.745, 0.84, -1.775), AMBER, 0.02, "smooth")
	Shapes.rbox(to, Vector3(WIDE + 0.02, 0.2, 0.2), Vector3(0, 0.46, -1.74), WHITE, 0.06, "smooth")
	Shapes.rbox(to, Vector3(WIDE - 0.3, 0.07, 0.16), Vector3(0, 0.34, -1.73), Palette.DARK, 0.03, "smooth")
	Shapes.rbox(to, Vector3(0.44, 0.1, 0.02), Vector3(0, 0.47, -1.845), Color(0.97, 0.96, 0.92), 0.009, "smooth")


static func _wheels(to: Node3D) -> void:
	_arch(to, Vector2(0, AXLES[0]), WIDE - 0.02, YELLOW.darkened(0.08))
	for side: float in [-1.0, 1.0]:  # against the walls of the box: crates stand between them
		_arch(to, Vector2(side * (WIDE / 2.0 - 0.0475), AXLES[1]), 0.155, WHITE.darkened(0.12))
		var inside := Shapes.pivot(to, Vector3(side * 0.722, 0.3, AXLES[1]))
		inside.rotation.y = PI / 2.0
		_side(inside, "shut", range(21).map(func(i): return Vector2.from_angle(-0.12 + i * (PI + 0.24) / 20.0) * 0.43), 0.012, 0.003, WHITE.darkened(0.05))
	var r := 0.3
	var tyre := Shapes.lathe(PackedVector2Array([Vector2(0, 0.1), Vector2(r * 0.72, 0.1), Vector2(r * 0.95, 0.08), Vector2(r, 0.04), Vector2(r, -0.04), Vector2(r * 0.95, -0.08), Vector2(r * 0.72, -0.1), Vector2(0, -0.1)]))
	for side: float in [-1.0, 1.0]:
		for z: float in AXLES:
			var out := 0.055 if z > 0.0 else 0.0
			var at := Vector3(side * (WIDE / 2.0 - 0.075 + out), r, z)
			Shapes.part(to, tyre, at, Palette.DARK, "smooth").rotation.z = PI / 2.0
			Shapes.cylinder(to, r * 0.55, 0.215, at, WHITE, "smooth").rotation.z = PI / 2.0
			Shapes.cylinder(to, r * 0.18, 0.235, at, WHITE.darkened(0.25), "smooth").rotation.z = PI / 2.0
			for i in 5:
				var a := i * TAU / 5.0
				Shapes.sphere(to, 0.018, 0.036, Vector3(side * (WIDE / 2.0 + 0.033 + out), r + sin(a) * 0.1, z + cos(a) * 0.1), Palette.STEEL_DARK, "smooth")


## A dark well for wheels, with a rim around it. `at`: its middle, x and z.
static func _arch(to: Node3D, at: Vector2, wide: float, color: Color) -> void:
	var it := Shapes.pivot(to, Vector3(at.x, 0.3, at.y))
	it.rotation.y = PI / 2.0
	var r := 0.37
	var well := []
	var rim := []
	for i in 21:
		var way := Vector2.from_angle(-0.12 + i * (PI + 0.24) / 20.0)
		well.append(way * r)
		rim.append(way * (r + 0.07))
	for i in 21:
		rim.append(Vector2.from_angle(PI + 0.12 - i * (PI + 0.24) / 20.0) * (r - 0.005))
	_side(it, "well%s" % wide, well, wide + 0.012, 0.004, Palette.DARK.darkened(0.2))
	_side(it, "rim%s" % wide, rim, wide + 0.07, 0.016, color)


static func _side(to: Node3D, key: String, outline: Array, thick: float, bevel: float, color: Color) -> void:
	Shapes.part(to, Shapes.slab("truck_" + key, PackedVector2Array(outline), thick, bevel), Vector3.ZERO, color, "smooth")


static func _back(to: Node3D) -> Array:
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(to, Vector3(0.08, 1.8, 0.05), Vector3(side * (WIDE / 2.0 - 0.015), 1.38, BACK), Palette.STEEL, 0.018, "smooth")
		for lamp: Array in [[0.0, Palette.RED], [0.12, AMBER], [0.24, Color(0.97, 0.96, 0.92)]]:
			Shapes.rbox(to, Vector3(0.11, 0.09, 0.04), Vector3(side * (0.77 - lamp[0]), 0.35, BACK + 0.03), lamp[1], 0.016, "smooth")
	Shapes.rbox(to, Vector3(WIDE + 0.05, 0.1, 0.05), Vector3(0, 2.25, BACK), Palette.STEEL, 0.018, "smooth")
	Shapes.rbox(to, Vector3(WIDE - 0.02, 0.13, 0.05), Vector3(0, 0.36, BACK), Palette.DARK, 0.02, "smooth")
	var shutter := Shapes.pivot(to, Vector3(0, 0.56 + SHUTTER, BACK - 0.03))
	var slats := Shapes.pivot(shutter)
	for i in 15:
		Shapes.rbox(slats, Vector3(WIDE - 0.14, SHUTTER / 15.0 - 0.008, 0.035), Vector3(0, -(i + 0.5) * SHUTTER / 15.0, 0), Palette.STEEL.lightened(0.15), 0.014, "smooth")
	Shapes.rbox(slats, Vector3(0.3, 0.05, 0.05), Vector3(0, -SHUTTER + 0.1, 0.02), YELLOW, 0.02, "smooth")
	Shapes.merge(slats)
	var lift := Shapes.pivot(to, Vector3(0, 0.45, BACK + 0.03))
	var plate := Shapes.pivot(lift)
	Shapes.rbox(plate, Vector3(WIDE - 0.02, 0.05, 0.8), Vector3(0, 0, 0.4), Palette.STEEL, 0.02, "smooth")
	for i in 6:
		Shapes.rbox(plate, Vector3(WIDE - 0.3, 0.012, 0.03), Vector3(0, 0.026, 0.1 + i * 0.1), Palette.STEEL_DARK, 0.005, "smooth")
	Shapes.rbox(plate, Vector3(WIDE - 0.02, 0.065, 0.09), Vector3(0, 0.005, 0.77), YELLOW, 0.024, "smooth")
	Shapes.merge(plate)
	return [shutter, lift]


## Closed and folded at 0, open and out at 1.
static func open(parts: Array, share: float) -> void:
	parts[0].scale.y = lerpf(1.0, 0.13, share)
	parts[1].rotation.x = lerpf(-PI / 2.0, 0.0, share)

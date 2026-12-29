extends RefCounted
## The desk where cooks order: its chair, and a round computer. All of it faces -z; the wall is behind.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Woodwork = preload("res://src/art/woodwork.gd")

const SIZE := Vector3(1.24, 0.7, 0.6)
const SCREEN := Vector2(0.49, 0.31)
const FACE := Color(0.93, 0.89, 0.8)
const FRAME := Color(0.42, 0.36, 0.38)
const KEY := 0.0385  # from one to the next


## The desk itself, with drawers and pencils. `parent`: on the floor, against the wall.
static func build(parent: Node3D) -> void:
	var middle := -SIZE.z / 2.0 - 0.01
	_flat(parent, Vector3(SIZE.x, SIZE.z, 0.04), Vector3(0, SIZE.y - 0.02, middle), Palette.WOOD, 0.07, 0.016, "wood")
	for z: float in [-0.07, -0.55]:
		Shapes.rod(parent, Vector3(0.55, 0.0, z), Vector3(0.52, SIZE.y - 0.03, z), 0.024, Palette.WOOD, "wood")
	Shapes.rbox(parent, Vector3(0.36, 0.6, 0.5), Vector3(-0.39, 0.36, -0.3), Palette.COUNTER_BLUE, 0.02, "enamel")
	for i in 3:
		var y := 0.55 - i * 0.187
		_plate(parent, Vector3(0.31, 0.17, 0.024), Vector3(-0.39, y, -0.553), Palette.COUNTER_BLUE, 0.022, 0.009)
		Shapes.sphere(parent, 0.019, 0.034, Vector3(-0.39, y, -0.577), Palette.WOOD, "smooth")
	var mug := Shapes.pivot(parent, Vector3(-0.5, SIZE.y, -0.14))
	Shapes.cylinder(mug, 0.042, 0.1, Vector3(0, 0.05, 0), FACE, "enamel")
	for it: Array in [[0.012, 0.03, Palette.YELLOW, 0.16], [-0.016, -0.02, Palette.CORAL, 0.13], [0.0, 0.0, Palette.WOOD, 0.18]]:
		Shapes.rod(mug, Vector3(it[0] * 0.5, 0.02, 0), Vector3(it[0] * 2.2, it[3], it[1]), 0.007, it[2])


## `parent`: on the floor, in the middle of its seat.
static func chair(parent: Node3D) -> void:
	Shapes.shadow(parent, Vector2(0.36, 0.36), Vector3(0, 0.006, 0), 0.16, 0.4)
	_flat(parent, Vector3(0.42, 0.4, 0.04), Vector3(0, 0.44, 0), Palette.COUNTER_BLUE, 0.1, 0.018)
	_plate(parent, Vector3(0.4, 0.23, 0.032), Vector3(0, 0.75, -0.215), Palette.COUNTER_BLUE, 0.09, 0.014).rotation.x = 0.12
	for x: float in [-1.0, 1.0]:
		Shapes.rod(parent, Vector3(x * 0.13, 0.43, -0.16), Vector3(x * 0.13, 0.72, -0.2), 0.015, Palette.WOOD, "wood")
		for z: float in [-1.0, 1.0]:
			Shapes.rod(parent, Vector3(x * 0.14, 0.43, z * 0.13), Vector3(x * 0.19, 0.0, z * 0.18), 0.018, Palette.WOOD, "wood")
	Shapes.rod(parent, Vector3(-0.165, 0.2, 0.155), Vector3(0.165, 0.2, 0.155), 0.011, Palette.WOOD, "wood")


## Its keyboard and mouse. `parent`: on the desk.
static func keyboard(parent: Node3D) -> void:
	var it := Shapes.pivot(parent, Vector3(0.1, 0.015, -0.47))
	it.rotation.x = -0.07
	_flat(it, Vector3(0.46, 0.17, 0.024), Vector3.ZERO, Palette.COUNTER_BLUE, 0.03, 0.01)
	for row in 3:
		var n: int = [11, 11, 10][row]
		for i in n:
			var color := Palette.YELLOW if row == 2 and i == n - 1 else FACE
			_flat(it, Vector3(0.031, 0.029, 0.013), Vector3(((n - 1) / 2.0 - i) * KEY, 0.017, 0.054 - row * 0.036), color, 0.007, 0.004, "smooth")
	for key: Vector2 in [Vector2(0.142, 0.07), Vector2(0, 0.19), Vector2(-0.142, 0.07)]:  # where, how wide
		_flat(it, Vector3(key.y, 0.029, 0.013), Vector3(key.x, 0.017, -0.054), FACE, 0.007, 0.004, "smooth")
	var mouse := Shapes.pivot(parent, Vector3(-0.21, 0.015, -0.48))
	_flat(mouse, Vector3(0.17, 0.2, 0.006), Vector3(0, -0.008, 0), Palette.CORAL, 0.03, 0.002, "fabric")
	Shapes.sphere(mouse, 0.034, 0.05, Vector3(0, 0.004, 0), FACE, "smooth").scale = Vector3(0.85, 0.95, 1.3)
	Shapes.rod(mouse, Vector3(0, 0.026, -0.03), Vector3(0, 0.03, -0.012), 0.004, FRAME)


## Returns its screen; what it shows goes in front of that. `parent`: on the desk, under the middle of the screen.
static func computer(parent: Node3D) -> MeshInstance3D:
	_flat(parent, Vector3(0.34, 0.26, 0.024), Vector3(0, 0.012, 0), FACE, 0.127, 0.009)
	Shapes.cylinder(parent, 0.05, 0.07, Vector3(0, 0.05, 0), FACE, "enamel")
	var head := Shapes.pivot(parent, Vector3(0, 0.31, 0))
	head.rotation.x = 0.06
	Shapes.part(head, Shapes.kept("computer", _shell), Vector3.ZERO, Palette.COUNTER_BLUE, "enamel")
	_plate(head, Vector3(0.58, 0.42, 0.03), Vector3(0, 0, -0.118), FACE, 0.085, 0.012)
	Shapes.sphere(head, 0.012, 0.016, Vector3(-0.225, -0.175, -0.134), Palette.YELLOW, "smooth")
	for i in 5:
		Shapes.rbox(head, Vector3(0.016, 0.006, 0.055), Vector3((i - 2) * 0.036, 0.249, -0.045), FRAME, 0.003, "smooth")
	_plate(head, Vector3(SCREEN.x + 0.03, SCREEN.y + 0.03, 0.02), Vector3(0, 0.022, -0.13), FRAME, 0.045, 0.006, "smooth")
	return _plate(head, Vector3(SCREEN.x, SCREEN.y, 0.02), Vector3(0, 0.022, -0.134), Palette.PAPER, 0.035, 0.008, "smooth")


## A board with round corners that stands: `size` is wide, high, thick.
static func _plate(parent: Node3D, size: Vector3, at: Vector3, color: Color, corner: float, edge: float, surface := "enamel") -> MeshInstance3D:
	return Shapes.part(parent, Shapes.slab("plate%s%s" % [size, corner], Woodwork.outline(Vector2(size.x, size.y), corner), size.z, edge), at, color, surface)


## The same, lying.
static func _flat(parent: Node3D, size: Vector3, at: Vector3, color: Color, corner: float, edge: float, surface := "enamel") -> void:
	_plate(parent, size, at, color, corner, edge, surface).rotation.x = PI / 2.0


## The body of the computer: a box with round corners, smaller and smaller toward the back.
static func _shell() -> ArrayMesh:
	const EDGE := 0.035
	const WIDE := Vector2(0.33, 0.25)  # half
	const CORNER := 0.11
	const BACK := 0.58  # its size there
	const DEEP := 0.04  # it stays well clear of the wall, and is seen to
	var rings := []  # [half its size, corner, z]
	for i in 6:
		var a := i / 5.0 * PI / 2.0
		rings.append([WIDE - Vector2.ONE * EDGE * (1.0 - sin(a)), CORNER, -0.12 + EDGE * (1.0 - cos(a))])
	for i in 9:
		var t := i / 8.0
		rings.append([WIDE * lerpf(1.0, BACK, smoothstep(0.0, 1.0, t)), CORNER * lerpf(1.0, 0.8, t), DEEP * t])
	for i in range(1, 6):
		var a := i / 5.0 * PI / 2.0
		rings.append([WIDE * BACK - Vector2.ONE * EDGE * (1.0 - cos(a)), 0.08, DEEP + EDGE * sin(a)])
	var loops := rings.map(func(ring): return Array(Woodwork.outline(ring[0] * 2.0, ring[1])).map(func(p: Vector2): return Vector3(p.x, p.y, ring[2])))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in loops.size() - 1:
		var n: int = loops[i].size()
		for k in n:
			for corner: Array in [[0, 0], [1, 0], [0, 1], [0, 1], [1, 0], [1, 1]]:
				st.add_vertex(loops[i + corner[0]][(k + corner[1]) % n])
	var back: Array = loops.back()
	for k in range(1, back.size() - 1):
		for corner: int in [0, k + 1, k]:
			st.add_vertex(back[corner])
	st.generate_normals()
	return Shapes.shared(st)

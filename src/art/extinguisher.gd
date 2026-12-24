extends RefCounted
## The fire extinguisher: slim and red, with a yellow band and a red lever.
## It stands on its base, its label toward -z.

const Shapes = preload("res://src/art/shapes.gd")

const RED := Color(0.8, 0.17, 0.13)
const BLACK := Color(0.17, 0.15, 0.17)
const BRASS := Color(0.85, 0.65, 0.3)
const YELLOW := Color(0.95, 0.72, 0.22)
const LABEL := Color(0.93, 0.89, 0.81)
const TALL := 0.5  # of the body, without the valve
const R := 0.078


static func build(parent: Node3D) -> void:
	var body: PackedVector2Array = [Vector2(0, TALL), Vector2(0.028, TALL - 0.002)]
	for ring: Vector2 in [Vector2(0.52, 0.01), Vector2(0.7, 0.022), Vector2(0.84, 0.038), Vector2(0.93, 0.056), Vector2(0.985, 0.077), Vector2(1.0, 0.1)]:  # the shoulder
		body.append(Vector2(R * ring.x, TALL - ring.y))
	body.append_array([Vector2(R, 0.03), Vector2(R * 0.96, 0.02), Vector2(0, 0.02)])
	Shapes.part(parent, Shapes.lathe(body), Vector3.ZERO, RED, "smooth")
	Shapes.part(parent, Shapes.lathe([Vector2(0, 0.045), Vector2(R + 0.003, 0.045), Vector2(R + 0.006, 0.038), Vector2(R + 0.006, 0.006), Vector2(R, 0.0), Vector2(0, 0.0)]), Vector3.ZERO, BLACK, "smooth")
	Shapes.part(parent, _around(0.29, 0.345, PI), Vector3.ZERO, YELLOW, "smooth")
	Shapes.part(parent, _around(0.13, 0.26, 0.8), Vector3.ZERO, LABEL, "smooth")
	_flame(parent, Vector3(0, 0.159, -R - 0.001), 0.026, RED)
	_flame(parent, Vector3(0, 0.159, -R - 0.0035), 0.0135, YELLOW)
	_valve(parent)
	_hose(parent)


static func _valve(parent: Node3D) -> void:
	Shapes.cylinder(parent, 0.026, 0.03, Vector3(0, TALL + 0.01, 0), BRASS)
	Shapes.rbox(parent, Vector3(0.05, 0.045, 0.06), Vector3(0, TALL + 0.045, 0), BLACK, 0.012)
	Shapes.cylinder(parent, 0.021, 0.014, Vector3(0, TALL + 0.045, -0.035), BRASS).rotation.x = PI / 2.0
	Shapes.cylinder(parent, 0.016, 0.004, Vector3(0, TALL + 0.045, -0.043), LABEL).rotation.x = PI / 2.0
	Shapes.rbox(parent, Vector3(0.004, 0.013, 0.003), Vector3(0.002, TALL + 0.049, -0.046), RED, 0.001).rotation.z = -0.5
	Shapes.rbox(parent, Vector3(0.15, 0.016, 0.03), Vector3(-0.075, TALL + 0.052, 0), BLACK, 0.007).rotation.z = 0.12
	Shapes.rbox(parent, Vector3(0.165, 0.016, 0.032), Vector3(-0.07, TALL + 0.1, 0), RED, 0.007).rotation.z = -0.24
	Shapes.ring(parent, 0.014, 0.019, Vector3(0.018, TALL + 0.078, -0.045), BRASS).rotation.x = PI / 2.0


## Out of the valve, then down along the body to the horn.
static func _hose(parent: Node3D) -> void:
	var path := Curve3D.new()
	path.bake_interval = 0.008
	path.add_point(Vector3(0.02, TALL + 0.045, 0), Vector3.ZERO, Vector3(0.07, 0.02, 0))
	path.add_point(Vector3(R + 0.05, TALL - 0.07, 0), Vector3(0.006, 0.075, 0), Vector3(-0.004, -0.06, 0))
	path.add_point(Vector3(R + 0.022, 0.2, 0), Vector3(0.012, 0.09, 0), Vector3(0, -0.03, 0))
	for at in path.get_baked_points():
		Shapes.sphere(parent, 0.0115, 0.023, at, BLACK, "smooth")
	Shapes.rbox(parent, Vector3(0.05, 0.022, 0.03), Vector3(R + 0.012, 0.225, 0), LABEL, 0.006)
	Shapes.part(parent, Shapes.lathe([Vector2(0, 0.13), Vector2(0.015, 0.13), Vector2(0.017, 0.1), Vector2(0.019, 0.07), Vector2(0.032, 0.0), Vector2(0.027, 0.0), Vector2(0, 0.02)]), Vector3(R + 0.022, 0.075, 0), BLACK, "smooth")


## A sticker around the front of the body: `half` of its angle, PI = all around.
static func _around(low: float, high: float, half: float) -> ArrayMesh:
	const STEPS := 48
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS + 1:
		var a := lerpf(-half, half, i / float(STEPS))
		var out := Vector3(sin(a), 0, -cos(a))
		for y: float in [low, high]:
			made.set_normal(out)
			made.set_uv(Vector2(i / float(STEPS), y))
			made.add_vertex(out * (R + 0.0012) + Vector3(0, y, 0))
		if i < STEPS:
			for corner: int in [0, 2, 1, 1, 2, 3]:
				made.add_index(i * 2 + corner)
	return made.commit()


static func _flame(parent: Node3D, at: Vector3, r: float, color: Color) -> void:
	var shape := Shapes.lathe([Vector2(0, 2.6), Vector2(0.14, 2.2), Vector2(0.5, 1.6), Vector2(0.9, 1.0), Vector2(1.0, 0.65), Vector2(0.75, 0.18), Vector2(0, 0)])
	Shapes.part(parent, shape, at, color, "smooth").scale = Vector3(r, r, 0.0025)

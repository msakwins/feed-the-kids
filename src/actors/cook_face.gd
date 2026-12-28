extends RefCounted
## What a cook has on the face: glasses, freckles, a moustache or a plaster. The skull is a ball that looks at +z.

const Shapes = preload("res://src/art/shapes.gd")

const SKULL := 0.33
const EYE := 0.115  # how far from the middle
const BLACK := Color(0.2, 0.17, 0.22)
const BLUE := Color(0.3, 0.53, 0.8)
const FRECKLE := Color(0.72, 0.42, 0.28)
const FRECKLES := [Vector2(0.1, -0.075), Vector2(0.135, -0.06), Vector2(0.168, -0.08), Vector2(0.118, -0.104), Vector2(0.152, -0.108)]
const PLASTER := Color(0.95, 0.74, 0.55)
const PAD := Color(0.99, 0.87, 0.72)
const LEANS := 0.45  # the plaster


static func build(skull: Node3D, kind: String, hair: Color) -> void:
	match kind:
		"round":
			for side: float in [-1.0, 1.0]:
				Shapes.ring(_glass(skull, side), 0.062, 0.076, Vector3.ZERO, BLACK, "smooth").rotation.x = PI / 2.0
			_arms(skull, BLACK, 0.01)
		"square":
			for side: float in [-1.0, 1.0]:
				var glass := _glass(skull, side)
				for way: float in [-1.0, 1.0]:
					Shapes.rbox(glass, Vector3(0.15, 0.016, 0.014), Vector3(0, way * 0.052, 0), BLUE, 0.007)
					Shapes.rbox(glass, Vector3(0.016, 0.118, 0.014), Vector3(way * 0.067, 0, 0), BLUE, 0.007)
			_arms(skull, BLUE, 0.015)
		"freckles":
			for side: float in [-1.0, 1.0]:
				for at: Vector2 in FRECKLES:
					Shapes.sphere(skull, 0.0085, 0.008, Vector3(side * at.x, at.y, sqrt(SKULL * SKULL - at.length_squared())), FRECKLE).scale.z = 0.6
		"moustache":
			for side: float in [-1.0, 1.0]:
				_whiskers(skull, side, hair)
		"plaster":
			_plaster(skull)


## Half of the moustache: full under the nose, thinner along the cheek, its tip a little up.
static func _whiskers(skull: Node3D, side: float, hair: Color) -> void:
	const STEPS := 9
	var rings := []
	for i in STEPS:
		var t := i / (STEPS - 1.0)
		var x := lerpf(-0.004, 0.108, t)
		var y := -0.08 - 0.014 * sin(t * PI * 0.75) + 0.018 * t * t * t
		var thick := (0.0165 + 0.004 * sin(t * PI)) * sqrt(1.0 - pow(t, 3.0) * 0.985)
		var out := Vector3(x, y, sqrt(SKULL * SKULL - x * x - y * y)).normalized()
		var at := out * (SKULL + 0.002)
		rings.append([Vector3(side * at.x, at.y, at.z), Vector3(side * out.x, out.y, out.z) * thick * 0.8, Vector3(side * -0.25 * t, 1.0, 0.0).normalized() * thick])
	Shapes.part(skull, Shapes.loft("whiskers_%d" % side, rings, 4, 18), Vector3.ZERO, hair, "smooth")


static func _glass(skull: Node3D, side: float) -> Node3D:
	var glass := Shapes.pivot(skull, Vector3(side * EYE, 0.001, 0.325))
	glass.rotation.y = side * 0.24
	return glass


## Over the nose, and to the ears.
static func _arms(skull: Node3D, color: Color, y: float) -> void:
	Shapes.rod(skull, Vector3(-0.045, y, 0.342), Vector3(0.045, y, 0.342), 0.0075, color)
	for side: float in [-1.0, 1.0]:  # around the head, to the ear
		var line := []
		for i in 7:
			var turn := lerpf(0.54, 1.42, i / 6.0)
			var out := Vector3(side * sin(turn), 0, cos(turn))
			line.append([out * (SKULL + 0.007) + Vector3(0, lerpf(y + 0.005, 0.02, i / 6.0), 0), out * 0.007, Vector3(0, 0.007, 0)])
		Shapes.part(skull, Shapes.loft("glasses_%d_%.3f" % [side, y], line, 3, 10), Vector3.ZERO, color)


static func _plaster(skull: Node3D) -> void:
	Shapes.part(skull, _strip(Vector2(0.052, 0.0215), 0.0215, 0.0), Vector3.ZERO, PLASTER, "fabric")
	Shapes.part(skull, _strip(Vector2(0.0225, 0.0165), 0.006, 0.004), Vector3.ZERO, PAD, "fabric")
	for side: float in [-1.0, 1.0]:
		for hole: Vector2 in [Vector2(0.04, 0.007), Vector2(0.04, -0.007), Vector2(0.032, 0.0)]:
			Shapes.sphere(skull, 0.0022, 0.0044, _on_cheek(hole * Vector2(side, 1), 0.006), PLASTER.darkened(0.25))


static func _on_cheek(at: Vector2, out: float) -> Vector3:
	var turned := at.rotated(LEANS)
	var along := 0.56 + turned.x / SKULL
	var up := -0.24 + turned.y / SKULL
	return Vector3(sin(along) * cos(up), sin(up), cos(along) * cos(up)) * (SKULL + 0.001 + out)


## A rounded strip that follows the cheek. `half`: half its size.
static func _strip(half: Vector2, corner: float, out: float) -> ArrayMesh:
	const AROUND := 48
	const HEIGHTS := [0.0055, 0.0055, 0.0055, 0.0055, 0.005, 0.0038, -0.002]  # from the middle to the edge
	var core := half - Vector2.ONE * corner
	var point := func(ring: int, k: int) -> Vector3:
		var a := k * TAU / AROUND
		var way := Vector2(cos(a), sin(a))
		var edge := (way * 9.0).clamp(-Vector2.ONE, Vector2.ONE) * core + way * corner
		return _on_cheek(edge * ring / 6.0, out + HEIGHTS[ring])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for ring in HEIGHTS.size() - 1:
		for k in AROUND:
			for c: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				st.add_vertex(point.call(ring + c[0], k + c[1]))
	st.generate_normals()
	return st.commit()

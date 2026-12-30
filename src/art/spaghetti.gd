extends RefCounted
## Spaghetti: long noodles that turn over each other, and the meat sauce that goes on them.

const Shapes = preload("res://src/art/shapes.gd")
const Sculpt = preload("res://src/art/sculpt.gd")

const NOODLE := Color(0.95, 0.7, 0.32)  # painted on points: it comes out paler
const SAUCE := Color(0.45, 0.14, 0.055)
const MEAT := [Color(0.35, 0.12, 0.055), Color(0.4, 0.135, 0.06), Color(0.46, 0.165, 0.075)]
const SIDES := 5
const STEPS := 15


## `area`: how wide they lie, in a round nest for a plate. `n` noodles, `thick` from their middle, `dome` higher in the middle.
static func noodles(parent: Node, key: String, pos: Vector3, area: Vector2, is_round: bool, n: int, thick: float, dome := 0.0) -> MeshInstance3D:
	return Shapes.part(parent, Shapes.kept("spaghetti|" + key, _noodles.bind(area, is_round, n, thick, dome)), pos, Color.WHITE, "clean")


static func _noodles(area: Vector2, is_round: bool, n: int, thick: float, dome: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var room := area / 2.0 - Vector2.ONE * thick * 1.3
	var columns := maxi(1, roundi(sqrt(n * area.x / area.y)))
	var first := 0
	for i in n:
		var late := i / float(n)  # the last ones lie on top
		var k := (i * 37) % n
		var middle := Vector2((k % columns + rng.randf()) / columns - 0.5, (floorf(k / float(columns)) + rng.randf()) / ceilf(n / float(columns)) - 0.5) * room * 2.0
		var out := rng.randf_range(0.35, 1.0) * thick * 13.0
		if is_round:  # around the nest, tighter and tighter
			middle = Vector2.from_angle(rng.randf() * TAU) * rng.randf() * room.x * 0.2
			out = room.x * lerpf(0.97, 0.22, pow(late, 0.8)) * rng.randf_range(0.86, 1.0)
		var from := rng.randf() * TAU
		var long := rng.randf_range(2.6, 4.6)
		var way := -1.0 if rng.randf() < 0.5 and not is_round else 1.0
		var oval := rng.randf_range(0.6, 1.0) if not is_round else rng.randf_range(0.86, 1.0)
		var lean := rng.randf() * PI
		var wave := rng.randf() * TAU
		var color := NOODLE.darkened(0.16 * (1.0 - late)).lightened(rng.randf_range(0.0, 0.1))
		var points: Array[Vector3] = []
		for step in STEPS + 1:
			var share := step / float(STEPS)
			var a := from + way * long * share
			var at := middle + (Vector2(cos(a), sin(a) * oval) * out * (1.0 + 0.14 * sin(share * 5.0 + wave))).rotated(lean)
			at = at.clamp(-room, room) if not is_round else at.limit_length(room.x)
			var high := (late * 2.6 + 0.55 * sin(share * 9.0 + wave)) * thick
			if is_round:
				high += dome * (1.0 - pow(at.length() / room.x, 2.0)) * late
			points.append(Vector3(at.x, high, at.y))
		for step in STEPS + 1:
			var along := (points[mini(step + 1, STEPS)] - points[maxi(step - 1, 0)]).normalized()
			if along == Vector3.ZERO:
				along = Vector3.RIGHT
			var side := along.cross(Vector3.UP).normalized()
			var up := side.cross(along)
			for s in SIDES:
				var b := s * TAU / SIDES + 0.3
				var normal := side * cos(b) + up * sin(b)
				st.set_color(color.darkened(0.12 * (0.5 - 0.5 * normal.y)))
				st.set_normal(normal)
				st.add_vertex(points[step] + normal * thick)
		for step in STEPS:
			for s in SIDES:
				var a := first + step * SIDES + s
				var b := first + step * SIDES + (s + 1) % SIDES
				for index: int in [a, b, a + SIDES, b, b + SIDES, a + SIDES]:
					st.add_index(index)
		first += (STEPS + 1) * SIDES
	return st.commit()


## Thick meat sauce, `half` as wide on each side of `pos`, `high` in the middle, full of `n` soft lumps of meat, `lump` from their middle.
static func ragu(parent: Node, key: String, pos: Vector3, half: Vector2, high: float, n: int, lump: float, square := 2.0) -> void:
	var line := PackedVector2Array()
	for i in 110:
		var turn := i * TAU / 110.0
		line.append(_edge(turn, half, square))
	var height := func(at: Vector2) -> float:
		return high * (0.42 + 0.58 * sqrt(maxf(0.0, 1.0 - pow(minf(1.0, at.length() / _edge((at / half).angle(), half, square).length()), 3.0))))
	Sculpt.cut(parent, "ragu|" + key, pos, line, height, func(p: Vector3, _side: bool) -> Color: return SAUCE.lightened(0.05 + 0.07 * Sculpt.noise(p.x, p.z, lump * 4.0, 5)), minf(0.005, high * 0.4), -high * 0.5, 18)
	Shapes.part(parent, Shapes.kept("ragu_lumps|" + key, _lumps.bind(half, square, n, lump, height)), pos, Color.WHITE, "clean")


static func _edge(turn: float, half: Vector2, square: float) -> Vector2:
	var way := Vector2.from_angle(turn)
	return way * half / pow(pow(absf(way.x), square) + pow(absf(way.y), square), 1.0 / square) * (1.0 + 0.05 * sin(turn * 5.0 + 0.7) + 0.035 * sin(turn * 9.0))


static func _lumps(half: Vector2, square: float, n: int, lump: float, height: Callable) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	var tools := []
	for shade in MEAT.size():
		var one := SurfaceTool.new()
		one.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(one)
	var crumbs: Array[Mesh] = []  # minced: no two alike, none round
	for which in 5:
		crumbs.append(_crumb(ball, which))
	for i in n:
		var turn := i * 2.39996
		var at := _edge(turn, half, square) * 0.93 * sqrt((i + 0.5) / n) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)) * lump
		var size := lump * rng.randf_range(0.7, 1.35)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))).scaled_local(Vector3(size * 1.25, size * 0.68, size * 0.9))
		tools[rng.randi() % MEAT.size()].append_from(crumbs[i % crumbs.size()], 0, Transform3D(basis, Vector3(at.x, height.call(at) + size * 0.02, at.y)))
	var all := SurfaceTool.new()
	all.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shade in MEAT.size():
		var arrays: Array = tools[shade].commit_to_arrays()
		var colors := PackedColorArray()
		colors.resize(arrays[Mesh.ARRAY_VERTEX].size())
		colors.fill(MEAT[shade])
		arrays[Mesh.ARRAY_COLOR] = colors
		var one := ArrayMesh.new()
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		all.append_from(one, 0, Transform3D.IDENTITY)
	return all.commit()


static func _crumb(ball: SphereMesh, which: int) -> ArrayMesh:
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p := points[i]
		points[i] = p * (1.0 + 0.2 * sin(p.x * 2.6 + which * 1.7) + 0.17 * sin(p.z * 3.1 + which * 2.9) + 0.14 * sin(p.y * 3.4 + p.x * 1.8 + which))
	arrays[Mesh.ARRAY_VERTEX] = points
	var one := ArrayMesh.new()
	one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(one, 0)
	st.generate_normals()
	return st.commit()


## On a plate.
static func helping(parent: Node, pos: Vector3) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	noodles(it, "plate", Vector3(0, 0.005, 0), Vector2.ONE * 0.156, true, 78, 0.0036, 0.026)
	ragu(it, "plate0", Vector3(0, 0.03, 0), Vector2(0.044, 0.04), 0.017, 34, 0.0082)
	return it


## One helping in the pot, on its own to float around.
static func nest(parent: Node, pos: Vector3, wide: float, n: int, thick: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	noodles(it, "nest%d" % n, Vector3.ZERO, Vector2.ONE * wide, true, n, thick, 0.012)
	return it

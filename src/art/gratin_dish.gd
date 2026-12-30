extends RefCounted
## The enamelled dish of the gratins, and the cheese on them.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const CORNER := 0.05
const AROUND := 8  # points for each corner
const HIGH := 0.09
const INSET := 0.034  # from the outside to what is in it
## From the bottom up: how far inside of the edge, and how high.
const OUTSIDE := [Vector2(0.044, 0.0), Vector2(0.036, 0.003), Vector2(0.007, 0.07), Vector2(0.001, 0.075), Vector2(0.0, 0.082), Vector2(0.003, 0.088), Vector2(0.009, HIGH), Vector2(0.014, 0.088)]
const INSIDE := [Vector2(0.014, 0.088), Vector2(0.018, 0.081), Vector2(0.042, 0.016), Vector2(0.052, 0.012)]


static func build(parent: Node3D, size: Vector2) -> void:
	Shapes.part(parent, _wall("outside", size, OUTSIDE), Vector3.ZERO, Palette.COUNTER_BLUE, "enamel")
	Shapes.part(parent, _wall("inside", size, INSIDE), Vector3.ZERO, Palette.COTTON, "enamel")
	var deep := size.y * 0.4
	for side: float in [-1.0, 1.0]:
		var x := size.x / 2.0
		Shapes.rbox(parent, Vector3(0.018, 0.016, deep), Vector3(side * (x + 0.036), 0.079, 0), Palette.COUNTER_BLUE, 0.007, "enamel")
		for z: float in [-1.0, 1.0]:
			Shapes.rbox(parent, Vector3(0.05, 0.016, 0.018), Vector3(side * (x + 0.018), 0.079, z * (deep / 2.0 - 0.009)), Palette.COUNTER_BLUE, 0.007, "enamel")


## Rounded rectangles, one above the other, with the floor in the last one of the inside and the first one of the outside.
static func _wall(what: String, size: Vector2, rings: Array) -> ArrayMesh:
	return _kept("dish_%s|%s" % [what, size], func() -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var loops := rings.map(func(ring): return _loop(size / 2.0 - Vector2.ONE * ring.x, maxf(0.004, CORNER - ring.x), ring.y))
		for k in loops.size() - 1:
			for i in loops[k].size():
				var j: int = (i + 1) % loops[k].size()
				for p: Vector3 in [loops[k][i], loops[k][j], loops[k + 1][j], loops[k][i], loops[k + 1][j], loops[k + 1][i]]:
					st.add_vertex(p)
		var last: Array = loops[-1] if what == "inside" else loops[0]
		for i in last.size():
			var j := (i + 1) % last.size()
			var middle := Vector3(0, last[i].y, 0)
			for p: Vector3 in [last[i], last[j], middle] if what == "inside" else [last[j], last[i], middle]:
				st.add_vertex(p)
		st.index()
		st.generate_normals()
		return st.commit())


static func _loop(half: Vector2, r: float, y: float) -> Array:
	var points := []
	for corner in 4:
		var from: float = corner * PI / 2.0
		var middle: Vector2 = (half - Vector2.ONE * r) * Vector2(1 if corner in [0, 3] else -1, 1 if corner < 2 else -1)
		for i in AROUND + 1:
			var at := middle + Vector2.from_angle(from + PI / 2.0 * i / AROUND) * r
			points.append(Vector3(at.x, y, at.y))
	return points


## Grated cheese all over.
static func shreds(room: Vector2) -> ArrayMesh:
	return _scatter("shreds", room, int(room.x * room.y * 2000.0), func(k: int) -> Transform3D:
		return Transform3D(Basis.from_euler(Vector3(0.22 * sin(k * 1.9), k * 2.31, 0.2 * cos(k * 2.7))), Vector3(0, 0.004 + 0.003 * sin(k * 5.1), 0)),
		Shapes.rounded_box(Vector3(0.036, 0.0045, 0.0045), 0.002, 1))


## Bubbles and crusts once it is baked, darker near the edge.
static func crust(room: Vector2) -> ArrayMesh:
	var bubble := SphereMesh.new()
	bubble.radius = 0.019
	bubble.height = 0.013
	bubble.radial_segments = 14
	bubble.rings = 6
	return _scatter("crust", room, int(room.x * room.y * 260.0), func(k: int) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3(0.7 + 0.5 * absf(sin(k * 1.3)), 0.8 + 0.3 * sin(k * 2.9), 0.6 + 0.4 * absf(cos(k * 2.1)))), Vector3.ZERO), bubble)


## `n` pieces spread over the dish; `turn`: how each one lies.
static func _scatter(what: String, room: Vector2, n: int, turn: Callable, piece: Mesh) -> ArrayMesh:
	return _kept("gratin_%s|%s" % [what, room], func() -> ArrayMesh:
		var st := SurfaceTool.new()
		var spots := RandomNumberGenerator.new()
		spots.seed = 7
		var free := room / 2.0 - Vector2.ONE * 0.014
		for k in n:
			var how: Transform3D = turn.call(k)
			how.origin += Vector3(spots.randf_range(-free.x, free.x), 0, spots.randf_range(-free.y, free.y))
			st.append_from(piece, 0, how)
		return Shapes.painted("gratin_%s|%s" % [what, room], Shapes.shared(st), func(p: Vector3) -> Color:
			var edge := minf(room.x / 2.0 - absf(p.x), room.y / 2.0 - absf(p.z))
			var light := 0.98 + 0.1 * sin(p.x * 61.0) * cos(p.z * 53.0)
			return Color.WHITE * light if what == "shreds" else Color(1.3, 1.2, 0.95) * light * lerpf(0.8, 1.0, smoothstep(0.0, 0.07, edge + 0.02 * sin(p.x * 40.0 + p.z * 31.0)))))


static func _kept(key: String, make: Callable) -> ArrayMesh:
	if not Shapes._has(key):
		Shapes._meshes[key] = make.call()
	return Shapes._meshes[key]


const ROUND := 0.222  # how far its edge is from the middle
const ROUND_FLOOR := 0.014


## The same for a quiche or a tart.
static func round_one(parent: Node, pos: Vector3) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0, ROUND_FLOOR), Vector2(0.193, ROUND_FLOOR), Vector2(0.199, 0.02), Vector2(0.208, 0.05), Vector2(0.213, 0.054)])), Vector3.ZERO, Palette.COTTON, "enamel")
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0.213, 0.054), Vector2(0.22, 0.053), Vector2(ROUND, 0.047), Vector2(0.217, 0.04), Vector2(0.205, 0.008), Vector2(0.196, 0.0), Vector2(0, 0)])), Vector3.ZERO, Palette.COUNTER_BLUE, "enamel")
	return it

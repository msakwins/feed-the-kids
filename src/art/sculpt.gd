extends RefCounted
## Shapes cut out along an outline, whose height and colours change from place to place: toasted
## bread, melted cheese, a slice of quiche. Each one is made once and kept, under its name.

const Shapes = preload("res://src/art/shapes.gd")

const BIG := 10000.0  # offset_polygon rounds small numbers

static var _noise: FastNoiseLite


## From -1 to 1, changing slowly: `size` = about how wide its spots are.
static func noise(x: float, z: float, size: float, seed := 0) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 1.0
		_noise.fractal_octaves = 2
	return _noise.get_noise_3d(x / size, z / size, seed * 7.3)


# --- Outlines ---

## Corners rounded by `r`, then `n` points evenly along it.
static func line_of(points: PackedVector2Array, r: float, n := 64) -> PackedVector2Array:
	var p := Transform2D(0.0, Vector2.ONE * BIG, 0.0, Vector2.ZERO) * points
	if r > 0.0:
		p = Geometry2D.offset_polygon(p, -r * BIG, Geometry2D.JOIN_ROUND)[0]
		p = Geometry2D.offset_polygon(p, r * BIG, Geometry2D.JOIN_ROUND)[0]
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	var long := 0.0
	for i in p.size():
		long += p[i].distance_to(p[(i + 1) % p.size()])
	var out := PackedVector2Array()
	var i := 0
	var gone := 0.0
	for k in n:
		var at := long * k / n
		while gone + p[i].distance_to(p[(i + 1) % p.size()]) < at:
			gone += p[i].distance_to(p[(i + 1) % p.size()])
			i += 1
		out.append(p[i].move_toward(p[(i + 1) % p.size()], at - gone) / BIG)
	return out


static func box(size: Vector2, r: float, n := 40) -> PackedVector2Array:
	var h := size / 2.0
	return line_of(PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]), r, n)


static func circle(r: float, wobble := 0.0, lobes := 5, n := 56) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(Vector2.from_angle(a) * r * (1.0 + wobble * sin(a * lobes + 0.7) + wobble * 0.6 * sin(a * 3.0 + 2.0)))
	return out


# --- Solid ---

## `line`: its outline, round its middle. `high`: a number, or its height at a place (a Vector2). `tint`: a
## colour, or its colour at a point (with whether that is on its side). `round`: how round its top edge is.
## `inside`: how many rings its top has; `down`: how many its side has.
static func cut(parent: Node, key: String, pos: Vector3, line: PackedVector2Array, high, tint, round := 0.004, bottom := 0.0, inside := 3, down := 1) -> MeshInstance3D:
	return Shapes.part(parent, Shapes.kept("cut|" + key, _cut.bind(line, high, tint, round, bottom, inside, down)), pos, Color.WHITE, "clean")


static func _cut(line: PackedVector2Array, high, tint, round: float, bottom: float, inside: int, down: int) -> ArrayMesh:
	const EDGE := 4
	var mid := Vector2.ZERO
	for p in line:
		mid += p / line.size()
	var wide := 0.0
	for p in line:
		wide = maxf(wide, p.distance_to(mid))
	var b := round / wide
	var rings := []  # [share of the way out, way down from the top, side]
	for i in range(1, inside + 1):
		rings.append([(1.0 - b) * i / inside, 0.0, false])
	for i in range(1, EDGE + 1):
		var a := PI / 2.0 * i / EDGE
		rings.append([1.0 - b + b * sin(a), 1.0 - cos(a), i > 2])
	var rows := []  # of [point, side]
	for ring: Array in rings:
		rows.append(Array(line).map(func(p: Vector2):
			var at := mid.lerp(p, ring[0])
			return [Vector3(at.x, _high(high, at) - round * ring[1], at.y), ring[2]]))
	var edge: Array = rows.back()
	for i in range(1, down + 1):
		rows.append(edge.map(func(one): return [Vector3(one[0].x, lerpf(one[0].y, bottom, i / float(down)), one[0].z), true]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var top := [Vector3(mid.x, _high(high, mid), mid.y), false]
	for k in line.size():
		var m := (k + 1) % line.size()
		_add(st, [top, rows[0][k], rows[0][m]], tint)
		for i in rows.size() - 1:
			_add(st, [rows[i][k], rows[i + 1][m], rows[i][m], rows[i][k], rows[i + 1][k], rows[i + 1][m]], tint)
	st.generate_normals()
	return Shapes.shared(st)


static func _high(high, at: Vector2) -> float:
	return high.call(at) if high is Callable else high


static func _add(st: SurfaceTool, corners: Array, tint) -> void:
	for it: Array in corners:
		var color: Color = tint.call(it[0], it[1]) if tint is Callable else tint
		st.set_color(color)
		st.add_vertex(it[0])


## Closes and rounds both ends of the rings of a loft. `r`: the size of the whole thing.
static func close_ends(rings: Array, r: float) -> void:
	for last: bool in [false, true]:
		var one: Array = rings.back() if last else rings.front()
		var next: Array = rings[-2] if last else rings[1]
		var way: Vector3 = ((one[0] - next[0]) as Vector3).normalized() * r
		for step: Array in [[0.012, 0.85], [0.02, 0.5], [0.022, 0.01]]:
			var ring := [one[0] + way * step[0], one[1] * step[1], one[2] * step[1]]
			if last:
				rings.append(ring)
			else:
				rings.push_front(ring)

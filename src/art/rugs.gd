extends RefCounted
## The rugs of the school, flat or nearly: what falls on it must show. The round one is in decor.gd.

const Shapes = preload("res://src/art/shapes.gd")
const PILE := 0.02  # how thick the vegetables are
const ROUND := 0.055  # of their edges, less on small pieces
const STEP := 2.2  # how much one piece stands above another
const HAIR := 0.021  # between two of them
const THICK := 0.03  # what falls on them lies that much higher
const PAPER := Color(1.0, 0.97, 0.9)
const RED := Color(0.88, 0.45, 0.38)
const YELLOW := Color(0.97, 0.76, 0.33)
const BLUE := Color(0.36, 0.58, 0.8)
const TOMATO := Color(0.86, 0.36, 0.3)
const CARROT := Color(0.94, 0.57, 0.27)
const PLUM := Color(0.5, 0.35, 0.56)
const RADISH := Color(0.86, 0.38, 0.5)
const CAP := Color(0.78, 0.5, 0.36)
const LEAF := Color(0.45, 0.65, 0.38)
const PEA := Color(0.64, 0.79, 0.42)
const GREEN := Color(0.45, 0.68, 0.55)


## A flat piece of cloth with this outline, its top at y.


static func cloth(to: Node3D, line: PackedVector2Array, y: float, color: Color) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(line)
	for k in range(0, tris.size(), 3):
		var t := [line[tris[k]], line[tris[k + 1]], line[tris[k + 2]]]
		if (t[1] - t[0]).cross(t[2] - t[0]) < 0.0: t.reverse()
		for p: Vector2 in t:
			st.set_normal(Vector3.UP); st.set_uv(p); st.add_vertex(Vector3(p.x, y, p.y))
	Shapes.part(to, st.commit(), Vector3.ZERO, color, "fabric")


static func shape(f: Callable, n := 120) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n: out.append(f.call(i * TAU / n))
	return out


static func grown(line: PackedVector2Array, by: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2.ONE * 0.001, 0.0, Vector2.ZERO) * Geometry2D.offset_polygon(Transform2D(0.0, Vector2.ONE * 1000.0, 0.0, Vector2.ZERO) * line, by * 1000.0, Geometry2D.JOIN_ROUND)[0]


static func union(all: Array) -> PackedVector2Array:
	var out: PackedVector2Array = all[0]
	for one in all.slice(1): out = Geometry2D.merge_polygons(out, one)[0]
	return out


static func round_at(x: float, z: float, r: float, rz := 0.0) -> PackedVector2Array:
	return shape(func(a): return Vector2(x + cos(a) * r, z + sin(a) * (rz if rz > 0.0 else r)), 64)


static func box(w: float, d: float, r: float) -> PackedVector2Array:
	return grown(PackedVector2Array([Vector2(-w / 2 + r, -d / 2 + r), Vector2(w / 2 - r, -d / 2 + r), Vector2(w / 2 - r, d / 2 - r), Vector2(-w / 2 + r, d / 2 - r)]), r)


static func build(k: int, to: Node3D) -> void:
	match k:
		0:  # wide stripes, fringes at both ends
			cloth(to, box(2.0, 1.3, 0.04), 0.005, PAPER)
			for i in 5:
				cloth(to, PackedVector2Array([Vector2(-0.86 + i * 0.38, -0.65), Vector2(-0.66 + i * 0.38, -0.65), Vector2(-0.66 + i * 0.38, 0.65), Vector2(-0.86 + i * 0.38, 0.65)]), 0.007, [RED, YELLOW, BLUE, YELLOW, RED][i])
			for s: float in [-1.0, 1.0]:
				for i in 22: Shapes.rbox(to, Vector3(0.09, 0.004, 0.022), Vector3(s * 1.04, 0.003, -0.61 + i * 0.058), PAPER, 0.001)
		1:  # a flower
			var f := shape(func(a): return Vector2(cos(a), sin(a)) * (0.76 + 0.2 * absf(cos(a * 3.0)) ** 0.7), 180)
			cloth(to, f, 0.005, YELLOW.darkened(0.03)); cloth(to, grown(f, -0.07), 0.007, PAPER); cloth(to, round_at(0, 0, 0.32), 0.009, YELLOW)
		2:  # a cloud
			var f := union([round_at(-0.55, 0.12, 0.36), round_at(-0.15, -0.2, 0.44), round_at(0.36, -0.08, 0.4), round_at(0.68, 0.18, 0.3), Transform2D(0.0, Vector2(0.05, 0.18)) * box(1.5, 0.6, 0.28)])
			cloth(to, f, 0.005, BLUE); cloth(to, grown(f, -0.06), 0.007, PAPER)
		3:  # a fried egg
			var f := shape(func(a): return Vector2(cos(a) * 1.0, sin(a) * 0.78) * (0.9 + 0.09 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 5.0)), 180)
			cloth(to, f, 0.005, PAPER.darkened(0.08)); cloth(to, grown(f, -0.05), 0.007, PAPER); cloth(to, round_at(-0.1, 0.0, 0.33), 0.009, YELLOW); cloth(to, round_at(-0.2, -0.1, 0.08, 0.05), 0.011, YELLOW.lightened(0.35))
		4:  # a rainbow
			for i in 5:
				var r := 1.0 - i * 0.165
				var line := PackedVector2Array()
				for q in 61: line.append(Vector2(-cos(q * PI / 60.0) * r, 0.5 - sin(q * PI / 60.0) * r))
				cloth(to, line, 0.004 + i * 0.002, [RED, YELLOW, PAPER, BLUE, PAPER][i])
		5:  # squares
			cloth(to, box(1.9, 1.4, 0.1), 0.005, PAPER)
			for x in 6:
				for z in 4:
					if (x + z) % 2 == 0:
						var q := box(0.27, 0.27, 0.045); cloth(to, Transform2D(0.0, Vector2(-0.725 + x * 0.29, -0.435 + z * 0.29)) * q, 0.007, BLUE)
		6:  # an oval, in rings
			for it: Array in [[1.0, GREEN], [0.8, PAPER], [0.66, GREEN.lightened(0.3)], [0.46, PAPER], [0.32, GREEN]]:
				cloth(to, round_at(0, 0, it[0], it[0] - 0.3 if it[0] > 0.5 else it[0] * 0.5), 0.004 + (1.0 - it[0]) * 0.008, it[1])
		7:  # a slice of orange
			for it: Array in [[0.95, Color(0.95, 0.6, 0.3), 0.004], [0.84, PAPER, 0.006]]:
				var line := PackedVector2Array()
				for q in 61: line.append(Vector2(-cos(q * PI / 60.0) * it[0], 0.45 - sin(q * PI / 60.0) * it[0]))
				cloth(to, line, it[2], it[1])
			for i in 5:
				var a0 := i * PI / 5.0 + 0.05; var a1 := (i + 1) * PI / 5.0 - 0.05
				var mid := (a0 + a1) / 2.0
				var line := PackedVector2Array([Vector2(-cos(mid) * 0.13, 0.41 - sin(mid) * 0.13)])
				for q in 13: line.append(Vector2(-cos(lerpf(a0, a1, q / 12.0)) * 0.72, 0.41 - sin(lerpf(a0, a1, q / 12.0)) * 0.72))
				cloth(to, grown(grown(line, -0.03), 0.03), 0.008, Color(0.97, 0.68, 0.36))
		8:  # a tomato
			var f := shape(func(a): return Vector2(cos(a) * 0.95, sin(a) * 0.8) * (0.96 + 0.035 * cos(a * 5.0 + 0.4)), 160)
			_rimmed(to, f, TOMATO)
			_tufted(to, smooth([[-0.68, 0.1], [-0.62, -0.25], [-0.42, -0.42], [-0.5, -0.15], [-0.56, 0.12]]), 0.009, TOMATO.lightened(0.3))
			_tufted(to, shape(func(a): return Vector2(cos(a), sin(a) * 0.72) * (0.13 + 0.3 * pow(absf(cos(a * 2.5 + PI / 4.0)), 2.2)) + Vector2(0.03, -0.42), 200), 0.011, LEAF)
			_tufted(to, smooth([[-0.02, -0.4], [0.02, -0.66], [0.1, -0.82], [0.2, -0.78], [0.12, -0.62], [0.09, -0.4]]), 0.013, LEAF.darkened(0.14))
		9:  # a carrot, a chubby one
			to = Shapes.pivot(to, Vector3.ZERO)
			to.scale = Vector3(1.06, 1, 1.6)
			for it: Array in [[-0.5, 0.42], [0.5, 0.42], [0.0, 0.52]]:
				_tufted(to, Transform2D(it[0], Vector2(-0.38, 0)) * smooth([[0.05, -0.05], [-0.2, -0.13], [-0.42, -0.14], [-0.6, 0.0], [-0.42, 0.14], [-0.2, 0.13], [0.05, 0.05]]), 0.005 + it[1] * 0.004, LEAF if it[0] != 0.0 else LEAF.lightened(0.16))
			_rimmed(to, smooth([[-0.42, 0.0], [-0.36, -0.26], [-0.16, -0.33], [0.3, -0.22], [0.75, -0.09], [0.98, 0.0], [0.75, 0.09], [0.3, 0.22], [-0.16, 0.33], [-0.36, 0.26]]), CARROT, 0.008)
			for it: Array in [[-0.14, -0.19, 0.2], [0.1, 0.14, 0.18], [0.34, -0.1, 0.13], [-0.2, 0.15, 0.12], [0.58, 0.045, 0.08]]:
				_tufted(to, Transform2D(0.0, Vector2(it[0], it[1])) * box(0.034, it[2], 0.016), 0.013, CARROT.darkened(0.17))
		10:  # an aubergine
			to = Shapes.pivot(to, Vector3.ZERO)
			to.scale = Vector3(1.06, 1, 1.42)
			_rimmed(to, smooth([[-0.62, -0.02], [-0.5, -0.24], [-0.2, -0.27], [0.15, -0.4], [0.55, -0.5], [0.88, -0.3], [0.96, 0.05], [0.8, 0.36], [0.45, 0.47], [0.05, 0.36], [-0.25, 0.24], [-0.5, 0.2]]), PLUM)
			_tufted(to, smooth([[0.1, -0.24], [0.45, -0.37], [0.7, -0.27], [0.45, -0.28], [0.15, -0.17]]), 0.009, PLUM.lightened(0.32))
			_tufted(to, smooth([[-0.66, -0.16], [-0.5, -0.3], [-0.22, -0.3], [-0.36, -0.16], [-0.2, -0.04], [-0.36, 0.06], [-0.28, 0.24], [-0.5, 0.25], [-0.66, 0.12]]), 0.011, LEAF)
			_tufted(to, smooth([[-0.6, -0.06], [-0.8, -0.1], [-0.97, -0.2], [-1.0, -0.08], [-0.82, 0.05], [-0.6, 0.08]]), 0.01, LEAF.darkened(0.14))
		11:  # peas in their pod
			_rimmed(to, smooth([[-0.98, -0.16], [-0.7, -0.25], [-0.35, -0.3], [0.0, -0.31], [0.35, -0.3], [0.7, -0.25], [0.98, -0.16], [0.82, 0.12], [0.5, 0.33], [0.0, 0.42], [-0.5, 0.33], [-0.82, 0.12]]), LEAF)
			_tufted(to, smooth([[-0.8, -0.13], [-0.4, -0.21], [0.0, -0.225], [0.4, -0.21], [0.8, -0.13], [0.5, 0.15], [0.0, 0.25], [-0.5, 0.15]]), 0.009, LEAF.darkened(0.2))
			for it: Array in [[-0.53, -0.025, 0.125], [-0.275, 0.0, 0.155], [0.0, 0.01, 0.17], [0.275, 0.0, 0.155], [0.53, -0.025, 0.125]]:
				_tufted(to, round_at(it[0], it[1], it[2]), 0.016, PEA)
				_tufted(to, round_at(it[0] - it[2] * 0.3, it[1] - it[2] * 0.35, it[2] * 0.26, it[2] * 0.18), 0.019, PEA.lightened(0.45))
			_tufted(to, smooth([[-0.93, -0.17], [-1.0, -0.3], [-1.12, -0.36], [-1.14, -0.28], [-1.06, -0.2], [-0.96, -0.1]]), 0.01, LEAF.darkened(0.14))
		12:  # a mushroom
			_rimmed(to, smooth([[-0.24, 0.0], [-0.25, 0.4], [-0.3, 0.66], [-0.1, 0.78], [0.1, 0.78], [0.3, 0.66], [0.25, 0.4], [0.24, 0.0]]), PAPER.darkened(0.03), 0.004)
			_rimmed(to, smooth([[-0.95, 0.08], [-0.88, -0.25], [-0.58, -0.6], [0.0, -0.76], [0.58, -0.6], [0.88, -0.25], [0.95, 0.08], [0.75, 0.24], [0.3, 0.2], [0.0, 0.18], [-0.3, 0.2], [-0.75, 0.24]]), CAP, 0.009)
			for it: Array in [[-0.5, -0.2, 0.14], [0.02, -0.46, 0.15], [0.48, -0.12, 0.16], [-0.06, -0.06, 0.09], [0.5, -0.45, 0.07]]:
				_tufted(to, round_at(it[0], it[1], it[2], it[2] * 0.85), 0.014, PAPER)
		13:  # a radish
			for it: Array in [[-0.55, 0.0], [0.55, 0.0], [0.0, 0.003]]:
				_tufted(to, Transform2D(it[0], Vector2(0, -0.28)) * smooth([[-0.04, 0.05], [-0.1, -0.2], [-0.17, -0.42], [0.0, -0.62], [0.17, -0.42], [0.1, -0.2], [0.04, 0.05]]), 0.005 + it[1], LEAF if it[0] != 0.0 else LEAF.lightened(0.16))
			var root := smooth([[0.0, -0.34], [-0.34, -0.28], [-0.52, 0.02], [-0.42, 0.34], [-0.14, 0.6], [-0.03, 0.9], [0.03, 0.9], [0.14, 0.6], [0.42, 0.34], [0.52, 0.02], [0.34, -0.28]])
			_rimmed(to, root, RADISH, 0.009)
			_tufted(to, Geometry2D.intersect_polygons(grown(root, -0.045), PackedVector2Array([Vector2(-0.6, 0.4), Vector2(-0.25, 0.34), Vector2(0.0, 0.4), Vector2(0.25, 0.34), Vector2(0.6, 0.4), Vector2(0.6, 1.0), Vector2(-0.6, 1.0)]))[0], 0.014, PAPER)
			_tufted(to, smooth([[-0.36, 0.08], [-0.33, -0.12], [-0.2, -0.2], [-0.25, -0.04], [-0.28, 0.1]]), 0.014, RADISH.lightened(0.4))


## With an edge that is a little darker.
static func _rimmed(to: Node3D, line: PackedVector2Array, color: Color, y := 0.005) -> void:
	_tufted(to, line, y, color.darkened(0.13), false)
	_tufted(to, grown(line, -0.05), y + 0.002, color)


## A thick piece of wool with this outline and round edges. `y`: what it lies on, its top is PILE higher.
static func _tufted(to: Node3D, line: PackedVector2Array, y: float, color: Color, is_seen := true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	y = 0.005 + (y - 0.005) * STEP
	var n := line.size()
	var surface := 0.0
	var around := 0.0
	for i in n:
		surface += line[i - 1].cross(line[i]) / 2.0
		around += line[i - 1].distance_to(line[i])
	var bend := minf(ROUND, absf(surface) / around * 0.8)
	var way := -1.0 if Geometry2D.is_polygon_clockwise(line) else 1.0
	var inside := []
	for i in n:
		var on := (line[(i + 1) % n] - line[i - 1]).normalized()
		inside.append(Vector2(-on.y, on.x) * way)
	var rows := []
	for k in 7:
		var a := PI / 2.0 * k / 6.0
		rows.append([bend * (1.0 - cos(a)), y + PILE * sin(a), cos(a) * PILE / bend, sin(a)])
	for i in n:
		var j := (i + 1) % n
		for k in 6:
			var quad := [[i, k], [j, k], [j, k + 1], [i, k + 1]]
			var points := quad.map(func(q): return _edge_point(line, inside, rows, q[0], q[1]))
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				if (points[t[1]][0] - points[t[0]][0]).cross(points[t[2]][0] - points[t[0]][0]).dot(points[t[0]][1] + points[t[2]][1]) > 0.0:
					t.reverse()
				for q: int in t:
					st.set_normal(points[q][1])
					st.set_uv(Vector2(points[q][0].x, points[q][0].z))
					st.add_vertex(points[q][0])
	var top := grown(line, -bend)
	var tris := Geometry2D.triangulate_polygon(top)
	for k in range(0, tris.size(), 3):
		var t := [top[tris[k]], top[tris[k + 1]], top[tris[k + 2]]]
		if (t[1] - t[0]).cross(t[2] - t[0]) < 0.0:
			t.reverse()
		for p: Vector2 in t:
			st.set_normal(Vector3.UP)
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, y + PILE, p.y))
	Shapes.part(to, st.commit(), Vector3.ZERO, color, "fleece")
	_fluff(to, line, top if is_seen else PackedVector2Array(), inside, y, color)


## Short soft hairs: all over the top, and around its edge.
static func _fluff(to: Node3D, line: PackedVector2Array, top: PackedVector2Array, inside: Array, y: float, color: Color) -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = line.size() * 7 + int(y * 10000.0)
	var tufts := [SurfaceTool.new(), SurfaceTool.new()]
	for st: SurfaceTool in tufts:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var area := Rect2(line[0], Vector2.ZERO)
	for p in line:
		area = area.expand(p)
	if not top.is_empty():
		for i in ceili(area.size.x / HAIR):
			for j in ceili(area.size.y / HAIR):
				var p := area.position + (Vector2(i, j) + Vector2(chance.randf(), chance.randf())) * HAIR
				if Geometry2D.is_point_in_polygon(p, top):
					var lean := Vector2.from_angle(chance.randf() * TAU) * 0.008
					_hair(tufts[(i + j) % 2], Vector3(p.x, y + PILE - 0.002, p.y), Vector3(lean.x, chance.randf_range(0.007, 0.012), lean.y), Vector3.UP)
	var far := 0.0
	for i in line.size():
		far += line[i - 1].distance_to(line[i])
		while far > 0.0:
			far -= 0.011
			var p := line[i] + (line[i - 1] - line[i]) * chance.randf()
			var out: Vector2 = -inside[i]
			var high := chance.randf_range(0.15, 0.8)
			var way := Vector3(out.x, 0, out.y).rotated(Vector3.UP, chance.randf_range(-0.5, 0.5))
			_hair(tufts[i % 2], Vector3(p.x, y + PILE * high, p.y) - way * 0.004, way * chance.randf_range(0.008, 0.016) + Vector3(0, 0.004, 0), (way + Vector3.UP).normalized())
	for i in 2:
		Shapes.part(to, tufts[i].commit(), Vector3.ZERO, color.lightened(0.045) if i == 0 else color.darkened(0.03), "fleece")


static func _hair(st: SurfaceTool, at: Vector3, way: Vector3, normal: Vector3) -> void:
	var side := way.cross(Vector3(0.3, 0.2, 0.9)).normalized() * 0.0055
	var other := way.cross(side).normalized() * 0.0055
	var feet := [at + side, at - side * 0.5 + other * 0.87, at - side * 0.5 - other * 0.87]
	for k in 3:
		var t := [feet[k], feet[(k + 1) % 3], at + way]
		if (t[1] - t[0]).cross(t[2] - t[0]).dot((t[0] + t[1]) / 2.0 - at) > 0.0:
			t.reverse()
		for p: Vector3 in t:
			st.set_normal(normal)
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)


static func _edge_point(line: PackedVector2Array, inside: Array, rows: Array, i: int, k: int) -> Array:
	var row: Array = rows[k]
	var p: Vector2 = line[i] + inside[i] * row[0]
	return [Vector3(p.x, row[1], p.y), Vector3(-inside[i].x * row[2], row[3], -inside[i].y * row[2]).normalized()]


## A soft outline through these points.
static func smooth(points: Array) -> PackedVector2Array:
	var all := points.map(func(p): return Vector2(p[0], p[1]))
	var n := all.size()
	var out := PackedVector2Array()
	for i in n:
		for k in 10:
			out.append(all[i].cubic_interpolate(all[(i + 1) % n], all[i - 1], all[(i + 2) % n], k / 10.0))
	return out

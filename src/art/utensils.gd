

extends RefCounted
## Cooking utensils on their rail: the wooden ones and the metal ones. Each hangs from the origin and goes
## down; the wall is at z = 0 and the kitchen toward -z.

const Shapes = preload("res://src/art/shapes.gd")

const HONEY := Color(0.87, 0.68, 0.45)
const NUT := Color(0.66, 0.46, 0.32)
const GRIP := Color(0.74, 0.53, 0.35)
const LEATHER := Color(0.42, 0.27, 0.2)
const BRASS := Color(0.86, 0.66, 0.3)
const FAT := 1.28  # how much wider than real ones the wooden ones are
const APART := 0.24
const FIRST := 0.36  # x of the one on the left, seen from the kitchen
const LOW := -0.035  # where they start, under the rail
## The handle of the wooden ones: its end is round, and it gets thinner toward the neck. See `_form`.
const HANDLE := [[0.0, 0.0, 0.0, 0, 0, 2], [-0.003, 0.009, 0.006, 0, 0, 2], [-0.012, 0.0145, 0.0095, 0, 0, 2], [-0.04, 0.0155, 0.0105, 0, 0, 2], [-0.12, 0.0125, 0.0095, 0, 0, 2], [-0.2, 0.0098, 0.0088, 0, 0, 2]]


## On the pegs of a board.
static func wooden(parent: Node3D) -> void:
	Shapes.rbox(parent, Vector3(1.0, 0.055, 0.024), Vector3(0, 0.012, -0.012), NUT, 0.012, "wood")
	var kinds := ["spoon", "slotted", "fork", "slanted"]
	for i in kinds.size():
		var x := FIRST - i * APART
		Shapes.rod(parent, Vector3(x, 0.006, -0.01), Vector3(x, 0.014, -0.058), 0.0095, HONEY, "wood")
		_wooden(_hung(parent, Vector3(x, LOW, -0.045), LEATHER), kinds[i], NUT if i % 2 == 1 else HONEY)


## On a rail, `in_front` of the wall.
static func metal(parent: Node3D, in_front: float) -> void:
	var kinds := ["ladle", "skimmer", "whisk", "turner"]
	for i in kinds.size():
		_metal(_hung(parent, Vector3(FIRST - i * APART, LOW, -in_front - 0.004 - (0.018 if kinds[i] == "whisk" else 0.0)), BRASS), kinds[i])


## By a loop.
static func _hung(parent: Node3D, at: Vector3, loop: Color) -> Node3D:
	var it := Shapes.pivot(parent, at)
	for side: float in [-1.0, 1.0]:
		Shapes.rod(it, Vector3(side * 0.009, 0.05, 0), Vector3(side * 0.003, -0.004, 0), 0.003, loop)
	Shapes.rod(it, Vector3(-0.009, 0.05, 0), Vector3(0.009, 0.05, 0), 0.003, loop)
	return it


## One smooth piece, from the top down. Each row: [height, half its width, half its thickness, how hollow, how far
## forward, 2 = oval or more = boxier]. `slant`: of its end; `bowl`: from where to where its hollow is painted darker.
static func _form(it: Node3D, key: String, rows: Array, color: Color, surface: String, slant := 0.0, bowl := []) -> void:
	const BETWEEN := 6
	const AROUND := 56
	var mesh: Mesh = Shapes.kept("utensil|" + key, func():
		var all := []
		for i in rows.size() - 1:
			for step in BETWEEN:
				all.append(range(6).map(func(k): return cubic_interpolate(rows[i][k], rows[i + 1][k], rows[maxi(i - 1, 0)][k], rows[mini(i + 2, rows.size() - 1)][k], step / float(BETWEEN))))
		all.append(rows.back())
		var last: float = rows.back()[0]
		var place := func(row: Array, s: int) -> Vector3:
			var a := TAU * (s % AROUND) / AROUND
			var c := cos(a)
			var n := sin(a)
			var power: float = 2.0 / maxf(row[5], 2.0)
			var u: float = signf(c) * pow(absf(c), power)
			var x := maxf(row[1], 0.0004) * u
			var z := maxf(row[2], 0.0004) * signf(n) * pow(absf(n), power)
			var dish: float = row[3] * (maxf(0.0, 1.0 - pow(u / 0.86, 2.0)) if n < 0.0 else 0.95 * (1.0 - u * u))
			return Vector3(x, row[0] + x * slant * smoothstep(-0.29, last, row[0]), z + dish - row[4])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		for i in all.size() - 1:
			for s in AROUND:
				var a: Vector3 = place.call(all[i], s)
				var b: Vector3 = place.call(all[i], s + 1)
				var c: Vector3 = place.call(all[i + 1], s + 1)
				var d: Vector3 = place.call(all[i + 1], s)
				for tri: Array in [[a, c, b], [a, d, c]]:
					if (tri[1] - tri[0]).cross(tri[2] - tri[0]).length() > 1e-12:
						for p: Vector3 in tri:
							st.add_vertex(p)
		st.generate_normals()
		return Shapes.shared(st))
	if not bowl.is_empty():
		var middle: float = (bowl[0] + bowl[1]) / 2.0
		var long: float = (bowl[0] - bowl[1]) / 2.0
		var half: float = rows.map(func(row): return row[1]).max() * 0.86
		mesh = Shapes.painted("utensil|" + key, mesh, func(at: Vector3) -> Color:
			var way := Vector2(at.x / half, (at.y - middle) / long)
			if way.length() > 1.0:
				return Color.WHITE
			var inside := smoothstep(1.0, 0.8, way.length())
			return Color.WHITE.darkened(inside * (0.2 + 0.2 * way.y)))
	Shapes.part(it, mesh, Vector3.ZERO, color, surface)


static func _wooden(it: Node3D, kind: String, color: Color) -> void:
	match kind:
		"spoon":
			_form(it, kind, _wide(HANDLE + [[-0.238, 0.0125, 0.0088, 0.0, 0.0, 2], [-0.256, 0.021, 0.008, 0.0, 0.002, 2], [-0.275, 0.034, 0.0075, 0.012, 0.007, 2], [-0.305, 0.0465, 0.007, 0.027, 0.014, 2], [-0.338, 0.0505, 0.007, 0.03, 0.017, 2], [-0.37, 0.044, 0.007, 0.022, 0.017, 2], [-0.392, 0.03, 0.0065, 0.009, 0.015, 2], [-0.404, 0.0145, 0.005, 0.0, 0.013, 2], [-0.408, 0.0, 0.0, 0, 0.013, 2]]), color, "wood", 0.0, [-0.262, -0.396])
		"slanted":
			_form(it, kind, _wide(HANDLE + [[-0.24, 0.0125, 0.0085, 0, 0, 2], [-0.27, 0.027, 0.0078, 0, 0, 2.6], [-0.3, 0.041, 0.007, 0, 0.001, 3.2], [-0.34, 0.047, 0.006, 0, 0.003, 3.6], [-0.385, 0.05, 0.0048, 0, 0.005, 4], [-0.401, 0.0485, 0.004, 0, 0.006, 4], [-0.408, 0.042, 0.0022, 0, 0.006, 4], [-0.409, 0.034, 0.0006, 0, 0.006, 4]]), color, "wood", 0.42)
		"slotted":
			_form(it, kind, _wide(HANDLE + [[-0.232, 0.0108, 0.0088, 0, 0, 2], [-0.255, 0.0125, 0.0074, 0, 0, 2], [-0.275, 0.0115, 0.004, 0, 0, 2], [-0.285, 0.0, 0.0, 0, 0, 2]]), color, "wood")
			_blade(it, "wooden_blade", 0.0132 * FAT, 0.0055, FAT, 0.0103, color, "wood")
		"fork":
			_form(it, kind, _wide(HANDLE + [[-0.238, 0.0125, 0.0088, 0, 0, 2], [-0.262, 0.026, 0.008, 0, 0.0, 2.2], [-0.288, 0.041, 0.0075, 0, 0.001, 2.6], [-0.312, 0.0465, 0.007, 0, 0.002, 3], [-0.324, 0.0455, 0.0062, 0, 0.003, 3], [-0.329, 0.04, 0.003, 0, 0.003, 3]]), color, "wood")
			for i in 3:
				var tine := Shapes.pivot(it, Vector3((i - 1) * 0.0335 * FAT, 0, 0))
				_form(tine, "tine", _wide([[-0.3, 0.008, 0.002, 0, 0.001, 2.4], [-0.316, 0.0118, 0.005, 0, 0.002, 2.4], [-0.334, 0.0122, 0.0066, 0, 0.003, 2.4], [-0.365, 0.0108, 0.0062, 0, 0.006, 2.2], [-0.392, 0.0085, 0.0055, 0, 0.01, 2], [-0.403, 0.0055, 0.004, 0, 0.012, 2], [-0.407, 0.0, 0.0, 0, 0.012, 2]]), color, "wood")


## Rows, as wide as FAT says.
static func _wide(rows: Array) -> Array:
	return rows.map(func(row): return [row[0], row[1] * FAT, row[2] * FAT] + row.slice(3))


static func _metal(it: Node3D, kind: String) -> void:
	match kind:
		"ladle":
			_metal_stem(it, -0.303)
			var cup := Shapes.pivot(it, Vector3(0, -0.335, -0.055))
			cup.rotation.x = -0.62
			Shapes.part(cup, _cup(), Vector3.ZERO, BRASS, "smooth")
		"skimmer":
			_metal_stem(it, -0.285)
			var disc := Shapes.pivot(it, Vector3(0, -0.335, -0.011))
			disc.rotation.x = PI / 2.0
			Shapes.part(disc, Shapes.turned([Vector2(0, 0.018), Vector2(0.036, 0.015), Vector2(0.055, 0.006), Vector2(0.062, 0.001), Vector2(0.064, -0.004), Vector2(0.061, -0.006), Vector2(0.054, 0.0), Vector2(0.035, 0.009), Vector2(0, 0.012)]), Vector3.ZERO, BRASS, "smooth")
			for ring: Array in [[1, 0.0], [6, 0.018], [12, 0.037]]:
				for k in ring[0]:
					var a: float = k * TAU / ring[0]
					Shapes.sphere(it, 0.0045, 0.009, Vector3(cos(a) * ring[1], -0.335 + sin(a) * ring[1], 0.0005 - 0.004 * pow(ring[1] / 0.037, 2.0)), BRASS.darkened(0.6), "smooth").scale.z = 0.5
		"whisk":
			_form(it, "whisk_grip", [[0.0, 0.0, 0.0, 0, 0, 2], [-0.003, 0.0095, 0.0095, 0, 0, 2], [-0.013, 0.0165, 0.0165, 0, 0, 2], [-0.05, 0.0195, 0.0195, 0, 0, 2], [-0.095, 0.0155, 0.0155, 0, 0, 2], [-0.128, 0.0165, 0.0165, 0, 0, 2]], GRIP, "wood")
			_form(it, "whisk_ring", [[-0.125, 0.0175, 0.0175, 0, 0, 2], [-0.128, 0.0188, 0.0188, 0, 0, 2], [-0.15, 0.0165, 0.0165, 0, 0, 2], [-0.158, 0.012, 0.012, 0, 0, 2], [-0.16, 0, 0, 0, 0, 2]], BRASS, "smooth")
			for k in 4:
				var turn := k * PI / 4.0 + 0.3
				var out := Vector3(cos(turn), 0, sin(turn) * 0.7)
				var from := out * 0.008 + Vector3(0, -0.153, 0)
				for i in range(1, 41):
					var a := i * TAU / 40.0
					var down := (1.0 - cos(a)) / 2.0
					var from_middle := lerpf(0.008, 0.062, smoothstep(0.0, 1.0, down / 0.66)) if down < 0.66 else 0.062 * sqrt(maxf(0.0, 1.0 - pow((down - 0.66) / 0.34, 2.0)))
					var next := out * (1.0 if i <= 20 else -1.0) * from_middle + Vector3(0, -0.153 - 0.225 * down, 0)
					Shapes.rod(it, from, next, 0.0032, BRASS)
					Shapes.sphere(it, 0.0032, 0.0064, next, BRASS, "smooth")
					from = next
		"turner":
			_metal_stem(it, -0.262)
			_blade(it, "steel_blade", 0.0052, 0.0022, 1.0, 0.0068, BRASS, "smooth")


## The end of a spatula, in one piece, with slots cut through it.
static func _blade(it: Node3D, key: String, thick: float, bevel: float, fat: float, neck: float, color: Color, surface: String) -> void:
	const STEPS := 5
	var mesh: Mesh = Shapes.kept("utensil|" + key, func():
		var half := [Vector2(neck * 0.5, -0.226), Vector2(neck * 0.85, -0.23), Vector2(neck, -0.243), Vector2(0.021, -0.26), Vector2(0.0375, -0.277), Vector2(0.0465, -0.296), Vector2(0.0475, -0.32), Vector2(0.048, -0.385), Vector2(0.0465, -0.401), Vector2(0.038, -0.41), Vector2(0.02, -0.4115)]
		var edge := PackedVector2Array()
		for i in half.size() - 1:
			for k in 5:
				edge.append((half[i] as Vector2).cubic_interpolate(half[i + 1], half[maxi(i - 1, 0)], half[mini(i + 2, half.size() - 1)], k / 5.0) * Vector2(fat, 1.0))
		edge.append(half[-1] * Vector2(fat, 1.0))
		for i in range(edge.size() - 1, -1, -1):
			edge.append(edge[i] * Vector2(-1, 1))
		var loops := [edge]
		for x: float in [-0.0245, 0.0, 0.0245]:
			var slot := PackedVector2Array()
			for k in 26:
				var a := PI * (k % 13) / 12.0 + (0.0 if k < 13 else PI)
				slot.append(Vector2(x * fat, -0.308 if k < 13 else -0.379) + Vector2(cos(a), sin(a)) * 0.0052 * fat)
			loops.append(slot)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var flat := []  # what is left of each on the two flat sides
		for l in loops.size():
			var line: PackedVector2Array = loops[l]
			var n := line.size()
			var way := []
			for i in n:
				var side: Vector2 = (line[(i + 1) % n] - line[(i - 1 + n) % n]).normalized().orthogonal()
				var probe := line[i] + side * 0.0006
				way.append(side if Geometry2D.is_point_in_polygon(probe, line) == (l > 0) else -side)
			flat.append(PackedVector2Array(range(n).map(func(i): return line[i] - way[i] * (bevel - 0.0005))))
			for r in STEPS * 2 + 1:
				for i in n:
					var quad := []
					for corner: Array in [[r, i], [r, (i + 1) % n], [r + 1, (i + 1) % n], [r + 1, i]]:
						var step: int = corner[0]
						var high := 1.0 if step <= STEPS else -1.0
						var a := PI / 2.0 * (1.0 - step / float(STEPS) if step <= STEPS else (step - STEPS - 1) / float(STEPS))
						var to: Vector2 = way[corner[1]]
						var at := line[corner[1]] - to * bevel * (1.0 - cos(a))
						quad.append([Vector3(at.x, at.y, high * (thick / 2.0 - bevel + bevel * sin(a))), Vector3(to.x * cos(a), to.y * cos(a), high * sin(a))])
					_face(st, [quad[0], quad[1], quad[2]])
					_face(st, [quad[0], quad[2], quad[3]])
		var cuts := [-0.2, -0.0245 * fat, 0.0, 0.0245 * fat, 0.2]
		for c in 4:
			var parts := Geometry2D.intersect_polygons(flat[0], PackedVector2Array([Vector2(cuts[c], -0.5), Vector2(cuts[c + 1], -0.5), Vector2(cuts[c + 1], 0.0), Vector2(cuts[c], 0.0)]))
			for l in range(1, 4):
				var left := []
				for one: PackedVector2Array in parts:
					left.append_array(Geometry2D.clip_polygons(one, flat[l]))
				parts.assign(left)
			for one: PackedVector2Array in parts:
				var triangles := Geometry2D.triangulate_polygon(one)
				for i in range(0, triangles.size(), 3):
					for side: float in [-1.0, 1.0]:
						_face(st, range(3).map(func(k): return [Vector3(one[triangles[i + k]].x, one[triangles[i + k]].y, side * thick / 2.0), Vector3(0, 0, side)]))
		return Shapes.shared(st))
	Shapes.part(it, mesh, Vector3.ZERO, color, surface)


## Three [place, normal], seen from the side the normals look to.
static func _face(st: SurfaceTool, corners: Array) -> void:
	var out: Vector3 = (corners[1][0] - corners[0][0]).cross(corners[2][0] - corners[0][0])
	if out.length() < 1e-13:
		return
	if out.dot(corners[0][1] + corners[1][1] + corners[2][1]) > 0.0:
		corners.reverse()
	for corner: Array in corners:
		st.set_normal(corner[1])
		st.add_vertex(corner[0])


## The bowl of a ladle, seen from the side: outside from the bottom up, a thick lip, then inside down.
static func _cup() -> Mesh:
	var line := PackedVector2Array()
	for k in 13:
		var a := k / 12.0 * PI / 2.0
		line.append(Vector2(sin(a) * 0.057, -cos(a) * 0.052))
	line.append_array([Vector2(0.0605, 0.002), Vector2(0.0615, 0.005), Vector2(0.06, 0.008), Vector2(0.056, 0.0075), Vector2(0.0535, 0.004)])
	for k in 13:
		var a := (12 - k) / 12.0 * PI / 2.0
		line.append(Vector2(sin(a) * 0.052, -cos(a) * 0.046))
	line.reverse()
	return Shapes.lathe(line, 72)


## A wooden grip, a metal ring, then a flat stem down to `low`.
static func _metal_stem(it: Node3D, low: float) -> void:
	_form(it, "grip", [[0.0, 0.0, 0.0, 0, 0, 2], [-0.003, 0.009, 0.007, 0, 0, 2], [-0.012, 0.0145, 0.011, 0, 0, 2], [-0.05, 0.016, 0.0125, 0, 0, 2], [-0.1, 0.0125, 0.0105, 0, 0, 2], [-0.135, 0.0115, 0.01, 0, 0, 2]], GRIP, "wood")
	_form(it, "ring", [[-0.132, 0.0128, 0.0112, 0, 0, 2], [-0.135, 0.0135, 0.012, 0, 0, 2], [-0.15, 0.012, 0.0105, 0, 0, 2], [-0.158, 0.008, 0.006, 0, 0, 2]], BRASS, "smooth")
	_form(it, "stem%s" % low, [[-0.15, 0.0075, 0.0042, 0, 0, 3], [lerpf(-0.15, low, 0.5), 0.0062, 0.0036, 0, 0, 3], [low, 0.008, 0.0032, 0, 0, 3]], BRASS, "smooth")

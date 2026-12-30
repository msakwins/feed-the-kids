extends RefCounted
## What each gratin looks like from above once it is baked: lasagnes, hachis parmentier, gratin
## dauphinois and tartiflette can be told apart. The same in the oven, in the big dish and on a plate.

const Shapes = preload("res://src/art/shapes.gd")
const Sculpt = preload("res://src/art/sculpt.gd")

const CHEESE := Color(1.0, 0.85, 0.47)
const BROWN := Color(0.82, 0.48, 0.17)
const SAUCE := Color(0.74, 0.2, 0.1)
const MASH := Color(1.0, 0.87, 0.55)
const CREAM := Color(1.0, 0.9, 0.66)
const POTATO := Color(1.0, 0.83, 0.42)
const HAM := Color(0.93, 0.5, 0.45)
const LEAF := Color(0.3, 0.55, 0.2)


## `room`: how wide and deep it is, its middle at `at`. `px`: how big things are on it.
## Two pieces: what covers the dish, and what lies on it.
static func lay(parent: Node, kind: String, room: Vector2, at: Vector3, px: float) -> Array[MeshInstance3D]:
	var key := "gratin_top|%s|%.3f|%.3f|%.2f" % [kind, room.x, room.y, px]
	var out: Array[MeshInstance3D] = [Shapes.part(parent, Shapes.kept(key, _cover.bind(kind, room, px)), at, Color.WHITE, "clean")]
	if not kind in ["hachis", "lasagna"]:
		out.append(Shapes.part(parent, Shapes.kept(key + "|on", _on_it.bind(kind, room, px)), at, Color.WHITE, "clean"))
	return out


static func _cover(kind: String, room: Vector2, px: float) -> ArrayMesh:
	var n := Vector2i((room / (0.0052 * px)).round())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in n.y + 1:
		for x in n.x + 1:
			var at := (Vector2(x, y) / Vector2(n) - Vector2.ONE * 0.5) * room
			var edge := minf(room.x / 2.0 - absf(at.x), room.y / 2.0 - absf(at.y)) / px
			var look := _look(kind, at / px, room / px)
			look[1] = (look[1] as Color).lerp(BROWN, 0.45 * (1.0 - smoothstep(0.0, 0.014, edge + 0.006 * Sculpt.noise(at.x, at.y, 0.02 * px, 6))))
			st.set_color(_rich(look[1]))
			st.add_vertex(Vector3(at.x, (look[0] - 0.007 * pow(1.0 - minf(edge / 0.007, 1.0), 2.0)) * px, at.y))
	for y in n.y:
		for x in n.x:
			var a := y * (n.x + 1) + x
			for k: int in [a, a + 1, a + n.x + 2, a, a + n.x + 2, a + n.x + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## Colours painted on points come out paler than the others.
static func _rich(c: Color) -> Color:
	return Color(pow(c.r, 1.5), pow(c.g, 1.5), pow(c.b, 1.5))


## [its height, its colour] at a place.
static func _look(kind: String, at: Vector2, room := Vector2.ZERO) -> Array:
	var spots := Sculpt.noise(at.x, at.y, 0.028, 11)
	match kind:
		"lasagna":
			var big := Sculpt.noise(at.x, at.y, 0.06, 2)
			var high := 0.006 + 0.0022 * big + 0.0008 * spots
			var color := CHEESE.lightened(0.1).lerp(BROWN, clampf(0.5 * smoothstep(-0.3, 0.7, big) + 0.55 * smoothstep(0.25, 0.6, spots), 0.0, 0.85))
			if room.x < 0.25:  # a portion
				return [high, color]
			# Cut: the sauce is seen in between.
			var way := Vector2(absf(fposmod(at.x / room.x * 4.0 + 0.5, 1.0) - 0.5) * room.x / 4.0, absf(at.y))
			var cut := 1.0 - smoothstep(0.0012, 0.0042, minf(way.x, way.y))
			return [high - 0.008 * cut, color.lerp(SAUCE, cut)]
		"hachis":  # the lines of a fork
			var line := 0.5 + 0.5 * sin((at.y + 0.0065 * sin(at.x * 42.0)) * TAU / 0.0165)
			return [0.0015 + 0.0062 * line, MASH.lerp(BROWN, clampf(line * line * (0.85 + 0.8 * spots) + 0.08, 0.0, 0.97))]
		"tartiflette":
			return [0.005 + 0.005 * Sculpt.noise(at.x, at.y, 0.04, 9), CHEESE.lightened(0.12).lerp(BROWN, 0.85 * smoothstep(0.12, 0.62, spots))]
	return [0.001 + 0.001 * spots, CREAM]


static func _on_it(kind: String, room: Vector2, px: float) -> ArrayMesh:
	var all := SurfaceTool.new()
	all.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	if kind == "dauphinois":  # rows of potato slices, each on the next one
		var slice := Shapes.lathe(PackedVector2Array([Vector2(0, 0.0024), Vector2(0.0125, 0.0024), Vector2(0.0205, 0.0021), Vector2(0.0225, 0.0), Vector2(0.0205, -0.0022)]), 18)
		var rows := maxi(2, roundi(room.y / (0.0315 * px)))
		var per_row := maxi(3, roundi((room.x - 0.044 * px) / (0.0195 * px)) + 1)
		for row in rows:
			for i in per_row:
				var way := -1.0 if row % 2 else 1.0
				var x := (i / float(per_row - 1) - 0.5) * (room.x - 0.045 * px) * way
				var z := ((row + 0.5) / rows - 0.5) * (room.y - 0.012 * px) + rng.randf_range(-0.0016, 0.0016) * px
				var brown := rng.randf_range(0.1, 0.5)
				_add(all, slice, Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.3 * way)).scaled(Vector3.ONE * px), Vector3(x, 0.0075 * px, z)), func(p: Vector3) -> Color:
					return POTATO.lightened(0.1).lerp(BROWN, clampf(smoothstep(0.012, 0.0225, Vector2(p.x, p.z).length()) * 0.75 + brown - 0.15, 0.0, 0.9)))
	else:
		var n := roundi(room.x * room.y / (0.0011 * px * px))
		var places := func(count: int, turn: float) -> Array:
			return range(count).map(func(i):
				var spot := Vector2(fposmod(0.5 + i * 0.7549 + turn, 1.0) - 0.5, fposmod(0.5 + i * 0.5698 + turn * 1.7, 1.0) - 0.5)
				return spot * (room - Vector2.ONE * 0.024 * px))
		if kind == "tartiflette":
			for at: Vector2 in places.call(n, 0.1):
				var high: float = _look(kind, at / px)[0]
				var shade := rng.randf_range(-0.08, 0.14)
				_add(all, Shapes.rounded_box(Vector3(0.0165, 0.0085, 0.0105), 0.0026, 2), Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))).scaled(Vector3.ONE * px), Vector3(at.x, (high + 0.002) * px, at.y)), func(_p: Vector3) -> Color:
					return HAM.lightened(maxf(shade, 0.0)).darkened(maxf(-shade, 0.0)))
		for at: Vector2 in places.call(roundi(n * (0.6 if kind == "tartiflette" else 0.42)), 0.37):
			var high: float = _look(kind, at / px)[0]
			var wide := 0.0062 if kind == "tartiflette" else 0.0115
			_add(all, leaf(), Transform3D(Basis.from_euler(Vector3(0.12, rng.randf() * TAU, 0.15)).scaled(Vector3(wide * 0.72, wide * 0.7, wide) * px), Vector3(at.x, (high + 0.0022) * px, at.y)), func(p: Vector3) -> Color:
				return LEAF.lightened(0.16 * absf(p.x)))
	all.index()
	return Shapes.shared(all)


## A leaf of basil, its tip toward +z, one long each way.
static func leaf() -> ArrayMesh:
	return Shapes.loft("basil_leaf", [[Vector3(0, 0, -1), Vector3.ZERO, Vector3.ZERO], [Vector3(0, 0.08, -0.8), Vector3(0.34, 0, 0), Vector3(0, 0.08, 0)], [Vector3(0, 0.16, -0.4), Vector3(0.6, 0, 0), Vector3(0, 0.1, 0)],
		[Vector3(0, 0.18, 0.05), Vector3(0.58, 0, 0), Vector3(0, 0.1, 0)], [Vector3(0, 0.12, 0.5), Vector3(0.36, 0, 0), Vector3(0, 0.08, 0)], [Vector3(0, 0, 0.85), Vector3(0.1, 0, 0), Vector3(0, 0.04, 0)], [Vector3(0, -0.03, 1), Vector3.ZERO, Vector3.ZERO]], 3, 14)


static func _add(all: SurfaceTool, mesh: Mesh, at: Transform3D, tint: Callable) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var colors := PackedColorArray()
	for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		colors.append(_rich(tint.call(p)))
	arrays[Mesh.ARRAY_COLOR] = colors
	var one := ArrayMesh.new()
	one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	all.append_from(one, 0, at)

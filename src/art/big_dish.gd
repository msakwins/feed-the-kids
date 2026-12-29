extends Node3D
## A dish cooked in the pot, filling its tray from side to side. It looks full until nothing is left.

const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const Sculpt = preload("res://src/art/sculpt.gd")
const Classics = preload("res://src/art/classics.gd")
const Dishes = preload("res://src/art/dishes.gd")
const Food = preload("res://src/art/food.gd")
const Rice = preload("res://src/art/rice.gd")

const KINDS := ["lentils", "couscous", "chili", "curry", "paella", "beef_carrots", "ratatouille", "mash"]
const SAUCE := Vector2(0.46, 0.33)  # half of the tray it goes over
const USUAL := 0.149  # the side of a helping on the counter: what lies on it is made for that size
## [colour, size of a grain, how far apart they are] of what is made of grains
const GRAINS := {"lentils": [Dishes.LENTILS, Vector3(0.0048, 0.003, 0.0048), 0.0105], "couscous": [Dishes.SEMOLINA, Vector3(0.0036, 0.0032, 0.0036), 0.0095],
	"chili": [Dishes.CHILI, Vector3(0.0105, 0.0062, 0.0068), 0.019]}

var _high := 0.04
var _kind := ""
var _area: Vector2
var _px := 1.0  # how big things are


## `area`: the room in the tray, its floor at `pos`. `n`: how many helpings fill it, up to `high`.
func fill(parent: Node, pos: Vector3, kind: String, area: Vector2, n: int, high: float) -> Node3D:
	parent.add_child(self)
	position = pos
	_kind = kind
	_area = area
	_high = high
	_px = sqrt(area.x * area.y / n) / USUAL
	Settle.copy(self, Vector3.ZERO, "big|%s|%d" % [kind, n], _make.bind(n))
	return self


## 0 = empty, 1 = full.
func show_part(part: float) -> void:
	visible = part > 0.0


func _make(parent: Node3D, n: int) -> void:
	_make_bed(parent)
	var on := Shapes.pivot(parent, Vector3(0, _high, 0))
	if _kind == "curry":
		_pour(on)
	for i in n:
		_lay(on, i, n)


func _make_bed(parent: Node3D) -> void:
	var line := Sculpt.box(_area, 0.02, 72)
	match _kind:
		"mash":
			var wave := func(at: Vector2) -> float:  # the back of a spoon
				return _high + 0.005 * _px * sin((at.x + 0.35 * sin(at.y * 14.0 / _px) * 0.06) * 95.0 / _px) + 0.002 * Sculpt.noise(at.x, at.y, 0.05, 2)
			_sheet(parent, wave, func(p: Vector3) -> Color: return Color(0.79, 0.62, 0.35).lerp(Color(0.89, 0.75, 0.5), smoothstep(-0.005, 0.005, (p.y - _high) / _px)))
		"beef_carrots":
			Sculpt.cut(parent, _name(), Vector3.ZERO, line, func(at: Vector2) -> float: return _high + 0.002 * Sculpt.noise(at.x, at.y, 0.06, 4), func(p: Vector3, _side: bool) -> Color:
				return Color(0.5, 0.24, 0.11).lerp(Color(0.66, 0.34, 0.15), 0.4 + 0.8 * Sculpt.noise(p.x, p.z, 0.05, 2)), 0.004, 0.0, 24)
		"ratatouille":
			Sculpt.cut(parent, _name(), Vector3.ZERO, line, _high, Color(0.9, 0.3, 0.17), 0.004)
		"curry", "paella":
			Rice.bed(parent, "rice_" + _name(), _area, _high, Dishes.RICE if _kind == "curry" else Dishes.SAFFRON, _px, _is_under_sauce)
		_:
			_grains(parent, line)


func _name() -> String:
	return "big_%s_%.3f" % [_kind, _area.x]


## A grid as wide as the tray, for what has small waves.
func _sheet(parent: Node, high: Callable, tint: Callable) -> void:
	Shapes.part(parent, Shapes.kept(_name(), func() -> ArrayMesh:
		var n := Vector2i((_area / (0.0055 * _px)).round())
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y in n.y + 1:
			for x in n.x + 1:
				var at := (Vector2(x, y) / Vector2(n) - Vector2.ONE * 0.5) * _area
				var p := Vector3(at.x, high.call(at), at.y)
				st.set_color(tint.call(p))
				st.add_vertex(p)
		for y in n.y:
			for x in n.x:
				var a := y * (n.x + 1) + x
				for k: int in [a, a + 1, a + n.x + 2, a, a + n.x + 2, a + n.x + 1]:
					st.add_index(k)
		st.generate_normals()
		return st.commit()), Vector3.ZERO, Color.WHITE, "clean")


func _grains(parent: Node, line: PackedVector2Array) -> void:
	var look: Array = GRAINS[_kind]
	var color: Color = look[0]
	Sculpt.cut(parent, _name(), Vector3.ZERO, line, _high - 0.001, color.darkened(0.2), 0.004)
	Shapes.part(parent, Shapes.kept(_name() + "_grains", func() -> ArrayMesh:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 8 if _kind == "chili" else 6
		ball.rings = 3 if _kind == "chili" else 1
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(_kind)  # two that take up the very same room would pass for one, see settle.gd
		var size: Vector3 = look[1] * _px
		var step: float = look[2] * _px
		var tools := []
		for shade in 3:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools.append(st)
		var n := Vector2i(((_area - Vector2.ONE * 0.008) / step).floor())
		for y in n.y:
			for x in n.x:
				var at := (Vector2(x, y) - Vector2(n - Vector2i.ONE) / 2.0) * step + Vector2(rng.randf_range(-0.42, 0.42), rng.randf_range(-0.42, 0.42)) * step
				var turn := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3)))
				tools[rng.randi() % 3].append_from(ball, 0, Transform3D(turn.scaled_local(size), Vector3(at.x, _high + size.y * rng.randf_range(-0.3, 0.5), at.y)))
		var all := SurfaceTool.new()
		all.begin(Mesh.PRIMITIVE_TRIANGLES)
		for shade in 3:
			var arrays: Array = tools[shade].commit_to_arrays()
			var colors := PackedColorArray()
			colors.resize(arrays[Mesh.ARRAY_VERTEX].size())
			colors.fill([color.darkened(0.08), color, color.lightened(0.14)][shade])
			arrays[Mesh.ARRAY_COLOR] = colors
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			all.append_from(one, 0, Transform3D.IDENTITY)
		return all.commit()), Vector3.ZERO, Color.WHITE, "clean")


func _is_under_sauce(at: Vector2) -> bool:
	return _kind == "curry" and at.length() < _sauce_edge((at / (_area * SAUCE)).angle()).length() - 0.007 * _px


func _sauce_edge(turn: float) -> Vector2:
	var way := Vector2.from_angle(turn)
	var edge := 1.0 / pow(pow(absf(way.x), 6.0) + pow(absf(way.y), 6.0), 1.0 / 6.0)
	return way * edge * _area * SAUCE * (1.0 + 0.035 * sin(turn * 9.0) + 0.02 * sin(turn * 5.0 + 1.0))


## The sauce of the curry, all along the middle of the rice.
func _pour(parent: Node3D) -> void:
	var line := PackedVector2Array()
	for i in 120:
		line.append(_sauce_edge(TAU * i / 120.0))
	Sculpt.cut(parent, _name() + "_sauce", Vector3.ZERO, line, func(at: Vector2) -> float: return 0.014 * _px + 0.0015 * Sculpt.noise(at.x, at.y, 0.05, 3), func(p: Vector3, _side: bool) -> Color:
		return Dishes.CURRY.darkened(0.06).lerp(Dishes.CURRY.lightened(0.14), 0.5 + 0.8 * Sculpt.noise(p.x, p.z, 0.05, 5)), 0.005, -0.008 * _px, 22)


## Where the `i`th of `n` things lies, spread evenly over the tray (or its middle, for `part`).
func _spot(i: int, n: int, part := Vector2.ONE, seed := 0) -> Vector2:
	i = (i * 37 + 11) % n if n % 37 != 0 else i  # so that neighbours are not turned nearly the same way
	var room := _area * part - Vector2.ONE * 0.03 * _px
	var columns := maxi(1, roundi(sqrt(n * room.x / room.y)))
	var rows := ceili(n / float(columns))
	var row := i / columns
	var here := mini(columns, n - row * columns)  # in this row
	var at := Vector2((i % columns + 0.5 + (0.25 if row % 2 else -0.25) * float(here == columns)) / here, (row + 0.5) / rows) - Vector2.ONE * 0.5
	var off := Vector2(sin(i * 12.9 + seed), cos(i * 7.7 + seed * 2.0)) * 0.22 / Vector2(columns, rows)
	return (at + off).clamp(-Vector2.ONE * 0.5, Vector2.ONE * 0.5) * room


## A pivot at that place, `y` over the top of the dish, on which things have their usual size.
func _at(parent: Node3D, spot: Vector2, y := 0.0, turn := 0.0) -> Node3D:
	var it := Shapes.pivot(parent, Vector3(spot.x, y * _px, spot.y))
	it.rotation.y = turn
	it.scale = Vector3.ONE * _px
	return it


## What comes with one helping.
func _lay(parent: Node3D, i: int, n: int) -> void:
	match _kind:
		"lentils", "couscous":
			_lay_sausages(parent, i, n)
		"chili":
			for k in 5:
				_cube(parent, _spot(i * 5 + k, n * 5), Food.STEAK_DONE, 0.021, i * 5 + k)
			for k in 4:
				_cube(parent, _spot(i * 4 + k, n * 4, Vector2.ONE, 5), Dishes.CORN, 0.0125, i * 4 + k)
			_herbs(parent, i, n, 3)
		"curry":
			for k in 4:
				_cube(parent, _spot(i * 4 + k, n * 4, Vector2(0.86, 0.6)), Food.CHICKEN_DONE.lightened(0.18), 0.027, i * 4 + k, 0.017)
			_herbs(parent, i, n, 3, Vector2(0.86, 0.6), 0.015)
		"paella":
			for k in 2:
				Dishes.prawn(_at(parent, _spot(i * 2 + k, n * 2), 0.01, i * 2.4 + k * 1.9), Vector3.ZERO, 0.082)
			_cube(parent, _spot(i, n, Vector2.ONE, 9), Food.CHICKEN_DONE, 0.03, i)
			for k in 7:
				Shapes.sphere(_at(parent, _spot(i * 7 + k, n * 7, Vector2.ONE, 3), 0.003), 0.0068, 0.0136, Vector3.ZERO, Food.PEAS_DONE)
			for k in 2:
				Shapes.rbox(_at(parent, _spot(i * 2 + k, n * 2, Vector2.ONE, 14), 0.006, i * 1.4 + k * 2.0), Vector3(0.042, 0.006, 0.009), Vector3.ZERO, Food.TOMATO, 0.003).rotation.z = 0.1
		"beef_carrots":
			for k in 3:
				var spot := _at(parent, _spot(i * 3 + k, n * 3), -0.004, i * 1.2 + k * 2.1)
				spot.rotation.x = 0.16 * sin(i * 2.1 + k)
				spot.scale *= 0.054 + 0.006 * (k % 2)
				Classics.chunk(spot, Vector3(0, -0.36, 0))
			for k in 4:
				var one := _at(parent, _spot(i * 4 + k, n * 4, Vector2.ONE, 5), 0.003, i + k)
				one.rotation.x = 0.3 * sin(i * 1.7 + k)
				one.rotation.z = 0.3 * cos(i * 2.3 + k)
				Shapes.part(one, Food._carrot_round(1.0), Vector3.ZERO, Food.CARROT_DONE, "clean").scale = Vector3.ONE * 1.25
			_herbs(parent, i, n, 4)
		"ratatouille":
			_lay_rounds(parent, i, n)
		"mash":
			if i % 2 == 0:
				var spot := _at(parent, _spot(int(i / 2.0), ceili(n / 2.0)), 0.004, i * 1.3)
				Shapes.rbox(spot, Vector3(0.036, 0.016, 0.032), Vector3(0, 0.004, 0), Color(0.92, 0.62, 0.12), 0.006, "clean").rotation = Vector3(0.08, 0, 0.1)
				Shapes.cylinder(spot, 0.032, 0.004, Vector3(0.003, -0.001, 0.004), Color(0.92, 0.68, 0.24), "clean").scale.z = 0.85


## Two for each helping, in rows across the tray, with their vegetables in between.
func _lay_sausages(parent: Node3D, i: int, n: int) -> void:
	var columns := 4
	var rows := ceili(n * 2.0 / columns)
	var long := minf(0.142, _area.x / columns * 0.93 / _px)
	for k in 2:
		var j := i * 2 + k
		var row := int(j / float(columns))
		var at := Vector2((j % columns + 0.5) / columns - 0.5 + (0.022 if row % 2 else -0.022), (row + 0.5) / rows - 0.5) * (_area - Vector2.ONE * 0.012)
		var on := _at(parent, at, 0.011, 0.24 * sin(j * 2.3) + 0.12)
		if _kind == "lentils":
			Dishes.sausage(on, Vector3.ZERO, Dishes.SAUSAGE, long, 0.142 / long * 0.92)
		else:
			Dishes.sausage(on, Vector3.ZERO, Dishes.MERGUEZ, long, 0.108 / long)
	for k in 5:
		if _kind == "lentils":
			_cube(parent, _spot(i * 5 + k, n * 5), Food.CARROT_DONE, 0.013, i * 5 + k)
		elif k < 2:
			var one := _at(parent, _spot(i * 2 + k, n * 2, Vector2.ONE, 4), 0.004, i + k)
			one.rotation.x = 0.35 * sin(i * 1.7 + k)
			Shapes.part(one, Food._carrot_round(1.0), Vector3.ZERO, Food.CARROT_DONE)
		else:
			Shapes.sphere(_at(parent, _spot(i * 3 + k - 2, n * 3, Vector2.ONE, 8), 0.004), 0.0078, 0.0156, Vector3.ZERO, Food.CRUST.lightened(0.2))
	_herbs(parent, i, n, 2)


## Rows of rounds, each leaning on the next one.
func _lay_rounds(parent: Node3D, i: int, n: int) -> void:
	const STEP := 0.021
	const WIDE := 0.036
	var room := _area - Vector2(0.02, 0.006) * _px
	var rows := roundi(room.y / (WIDE * 1.72 * _px))
	var per_row := int(room.x / (STEP * _px))
	var all := rows * per_row
	for j in range(int(all * i / float(n)), int(all * (i + 1) / float(n))):
		var row := int(j / float(per_row))
		var way := -1.0 if row % 2 else 1.0  # one row leans left, the next one right
		var at := Vector2(((j % per_row + 0.5) / per_row - 0.5) * (room.x - WIDE * _px), ((row + 0.5) / rows - 0.5) * room.y)
		var on := _at(parent, at + Vector2(0, 0.002 * sin(j * 2.7)) * _px, 0.011)
		on.basis = Basis(Vector3.BACK, way * 0.72) * Basis(Vector3.UP, j * 1.3) * Basis.from_scale(on.scale)
		Classics.fresh_round(on, Vector3.ZERO, Classics.ROUNDS.keys()[(j + row) % 3], WIDE * (1.0 + 0.04 * sin(j * 1.9)))
	if i % 2 == 0:
		_herbs(parent, i, n, 1, Vector2.ONE, 0.034)


func _cube(parent: Node3D, spot: Vector2, color: Color, px: float, i: int, y := 0.0) -> void:
	var on := _at(parent, spot, y + px * 0.16, i * 1.3)
	Shapes.rbox(on, Vector3(px * 1.25, px * 0.8, px), Vector3.ZERO, Food.Materials.shaded(color, 0.08 * sin(i * 1.7)), px * 0.28).rotation = Vector3(0.25 * sin(i * 2.0), 0, 0.25 * cos(i * 3.0))


func _herbs(parent: Node3D, i: int, n: int, each: int, part := Vector2.ONE, y := 0.006) -> void:
	for k in each:
		Classics.petal(_at(parent, _spot(i * each + k, n * each, part, 21), y), Vector3.ZERO, 0.0125, i * 1.9 + k)

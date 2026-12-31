extends Node3D
## A dish cooked in the pot, filling its tray from side to side. What is left of it once kids are served: served.gd.

const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const Sculpt = preload("res://src/art/sculpt.gd")
const Classics = preload("res://src/art/classics.gd")
const Dishes = preload("res://src/art/dishes.gd")
const Food = preload("res://src/art/food.gd")
const Rice = preload("res://src/art/rice.gd")
const Heap = preload("res://src/art/heap.gd")

const GratinTop = preload("res://src/art/gratin_top.gd")
const Spaghetti = preload("res://src/art/spaghetti.gd")

const KINDS := ["pasta", "tomato_pasta", "carbonara", "lentils", "couscous", "chili", "curry", "paella", "beef_carrots", "ratatouille", "mash",
	"fries", "carrots", "beans", "broccoli", "peas", "lasagna", "hachis", "dauphinois", "tartiflette"]
const SAUCE := Vector2(0.46, 0.33)  # half of the tray it goes over
const USUAL := 0.149  # the side of a helping on the counter: what lies on it is made for that size
## What is loose -> [its colour, the room for each piece, how much of it is made: only the top is seen].
const LOOSE := {"tomato_pasta": [Food.PASTA_TOMATO, 0.00098, 0.03], "carbonara": [Food.PASTA_CREAM, 0.00098, 0.03],
	"fries": [Food.FRIES_GOLD, 0.0013, 0.032], "carrots": [Food.CARROT_DONE, 0.00115, 0.026], "beans": [Food.BEANS_DONE, 0.0008, 0.026], "broccoli": [Color(0.22, 0.47, 0.16), 0.00185, 0.034]}
## [colour, size of a grain, how far apart they are] of what is made of grains
const GRAINS := {"lentils": [Dishes.LENTILS, Vector3(0.0048, 0.003, 0.0048), 0.0105], "couscous": [Dishes.SEMOLINA, Vector3(0.0036, 0.0032, 0.0036), 0.0095],
	"chili": [Dishes.CHILI, Vector3(0.0105, 0.0062, 0.0068), 0.019], "peas": [Food.PEAS_DONE, Vector3(0.0083, 0.0083, 0.0083), 0.0146]}


var _high := 0.04
var _kind := ""
var _area: Vector2
var _px := 1.0  # how big things are
var _pile: Heap  # what is loose: how high it is everywhere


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
		"pasta":
			Sculpt.cut(parent, _name(), Vector3.ZERO, line, _high - 0.012 * _px, Spaghetti.NOODLE.darkened(0.25), 0.004)
			Spaghetti.noodles(parent, _name(), Vector3(0, _high - 0.011 * _px, 0), _area, false, 230, 0.0043 * _px)
			Spaghetti.ragu(parent, _name(), Vector3(0, _high - 0.001 * _px, 0), _area * Vector2(0.4, 0.29), 0.017 * _px, 150, 0.0105 * _px, 5.0)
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
		"lasagna", "hachis", "dauphinois", "tartiflette":
			GratinTop.lay(parent, _kind, _area, Vector3(0, _high, 0), _px * USUAL / 0.118 * 0.92)
		_ when _kind in LOOSE:
			_loose(parent, line)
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
		ball.radial_segments = {"chili": 8, "peas": 10}.get(_kind, 6)
		ball.rings = {"chili": 3, "peas": 5}.get(_kind, 1)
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
				tools[rng.randi() % 3].append_from(ball, 0, Transform3D(turn.scaled_local(size), Vector3(at.x, _high + size.y * rng.randf_range(-0.5, 0.7), at.y)))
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


## Pasta, vegetables: dropped one by one on what is under them.
func _loose(parent: Node, line: PackedVector2Array) -> void:
	var color: Color = LOOSE[_kind][0]
	var deep: float = LOOSE[_kind][2]
	Sculpt.cut(parent, _name(), Vector3.ZERO, line, _high - deep * _px, color.darkened(0.3), 0.004)
	Shapes.part(parent, Shapes.kept(_name() + "_loose", func() -> ArrayMesh:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var places := _pile_up()
		var tools := []
		for shade in SHADES.size():
			tools.append(SurfaceTool.new())
		var mesh := _coloured(Food.loose(_kind).mesh)
		for place in places:
			var light := smoothstep(0.1, 0.8, place.origin.y / _px / deep)
			tools[clampi(roundi(light * 3.0 + rng.randf_range(-0.6, 0.6)), 0, SHADES.size() - 1)].append_from(mesh, 0, place.scaled_local(Vector3.ONE * _px))
		var all := SurfaceTool.new()
		all.begin(Mesh.PRIMITIVE_TRIANGLES)
		for shade in SHADES.size():
			var arrays: Array = tools[shade].commit_to_arrays()
			if arrays[Mesh.ARRAY_COLOR] == null:  # none is that dark
				continue
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i in colors.size():
				colors[i] = colors[i].linear_to_srgb() * color * SHADES[shade]
				colors[i].a = 1.0
			arrays[Mesh.ARRAY_COLOR] = colors
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			all.append_from(one, 0, Transform3D.IDENTITY)
		return all.commit()), Vector3(0, _high - deep * _px, 0), Color.WHITE, "clean")


## The same with a colour on each of its points.
static func _coloured(mesh: Mesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_COLOR] == null:
		var colors := PackedColorArray()
		colors.resize(arrays[Mesh.ARRAY_VERTEX].size())
		colors.fill(Color.WHITE)
		arrays[Mesh.ARRAY_COLOR] = colors
	var one := ArrayMesh.new()
	one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return one


const SHADES := [0.8, 0.9, 0.97, 1.03]


func _pile_up() -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_kind)
	var piece := Food.loose(_kind)
	for size: String in ["half", "thick"]:
		piece[size] *= _px
	if _pile == null:
		_pile = Heap.new()
	_pile.dome = 0.0
	_pile._heights.clear()
	return _pile.places_of(piece, roundi(_area.x * _area.y / (LOOSE[_kind][1] * _px * _px)), _area - Vector2.ONE * 0.004, false, rng)


## How high they come at a place, over the top of the dish.
func _pasta_height(at: Vector2) -> float:
	if _pile == null:
		_pile_up()
	return _pile.height_at(at, 0.022 * _px) - LOOSE[_kind][2] * _px


func _exit_tree() -> void:
	if _pile != null:
		_pile.free()
		_pile = null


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
	if _area.x < _area.y and _kind in ["paella", "beef_carrots"]:  # half a tray: nothing sticks out where it is cut
		room.x -= 0.05 * _px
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
		"tomato_pasta":
			for k in 4:
				var spot := _spot(i * 4 + k, n * 4)
				_cube(parent, spot, Food.TOMATO, 0.021, i * 4 + k, _pasta_height(spot) / _px + 0.003)
			for k in 3:
				var spot := _spot(i * 3 + k, n * 3, Vector2.ONE * 0.94, 6)
				Food.basil(_at(parent, spot, _pasta_height(spot) / _px + 0.01), Vector3.ZERO, 0.0165, i * 1.9 + k * 2.2)
		"carbonara":
			for k in 7:
				var spot := _spot(i * 7 + k, n * 7)
				var one := _at(parent, spot, _pasta_height(spot) / _px + 0.004, i * 1.7 + k)
				Shapes.rbox(one, Vector3(0.024, 0.0095, 0.0115), Vector3.ZERO, Food.Materials.shaded(Food.BACON, 0.12 * sin(i * 1.7 + k)), 0.003).rotation = Vector3(0.2 * sin(k * 2.0), 0, 0.25 * cos(i + k * 3.0))
			for k in 5:
				var spot := _spot(i * 5 + k, n * 5, Vector2.ONE, 21)
				Classics.petal(_at(parent, spot, _pasta_height(spot) / _px + 0.007), Vector3.ZERO, 0.011, i * 1.9 + k)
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
	var columns := 4 if _area.x > _area.y else 2  # half a tray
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

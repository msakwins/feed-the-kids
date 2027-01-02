extends RefCounted
## The roofs of the school: blue tiles, white along the bottom, and a little tower with a clock and a bell.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Settle = preload("res://src/art/settle.gd")

const TILES := [Color(0.36, 0.5, 0.66), Color(0.33, 0.46, 0.61), Color(0.4, 0.54, 0.69)]
const SNOWY := Color(1.0, 1.0, 1.0)
const TILE := Vector2(0.5, 0.44)  # how wide, how far up
const THICK := 0.07
const LIFT := 0.035  # the bottom of a tile lies on the one below
const GLASS := Color(0.42, 0.56, 0.64)
const TOWER := 1.7  # how wide

static var _made := {}  # [size, snowy] -> its tiles
static var _look: StandardMaterial3D


## One side: it starts at `at`, goes along x for `long`, and goes up toward +z.
static func side(on: Node3D, at: Vector3, turn: float, long: float, deep: float, rise: float, season: int, gutter := true) -> Node3D:
	var snowy := season == Seasons.WINTER
	var it := Shapes.pivot(on, at)
	it.rotation.y = turn
	var slope := Shapes.pivot(it)
	slope.rotation.x = -atan2(rise, deep)
	_lay(slope, Vector2(long, Vector2(deep, rise).length()), snowy)
	if gutter:
		Shapes.rbox(it, Vector3(long + 0.1, 0.16, 0.16), Vector3(long / 2.0, -0.06, 0), Palette.COTTON, 0.05, "smooth")
		Shapes.rbox(it, Vector3(long, 0.05, 0.55), Vector3(long / 2.0, -0.09, 0.26), Palette.COTTON, 0.01, "smooth")  # under it, up to the wall
	Shapes.rbox(it, Vector3(long + 0.1, 0.2, 0.26), Vector3(long / 2.0, rise + 0.06, deep), SNOWY if snowy else TILES[0].darkened(0.08), 0.09, "smooth")
	return it


## Two sides over a wall that ends in a point, toward -z. `at`: the middle of the bottom of that wall.
static func gable(on: Node3D, at: Vector3, wide: float, high: float, deep: float, season: int) -> void:
	var it := Shapes.pivot(on, at)
	var wall := Shapes.slab("gable%s" % Vector2(wide, high), PackedVector2Array([Vector2(-wide / 2.0, 0), Vector2(wide / 2.0, 0), Vector2(0, high)]), 0.1, 0.01)
	Shapes.part(it, wall, Vector3.ZERO, Palette.HALL_WALL, "plaster")
	for way: float in [-1.0, 1.0]:
		side(it, Vector3(way * wide / 2.0, 0.02, deep + 0.25 if way < 0.0 else -0.25), -way * PI / 2.0, deep + 0.5, wide / 2.0, high, season, false)
	_window(it, Vector3(0, high * 0.37, -0.07), 0.36)


static func _window(on: Node3D, at: Vector3, r: float) -> void:
	Shapes.cylinder(on, r, 0.08, at, Palette.COTTON, "smooth").rotation.x = PI / 2.0
	Shapes.cylinder(on, r - 0.07, 0.1, at, GLASS, "smooth").rotation.x = PI / 2.0
	Shapes.rbox(on, Vector3(r * 1.8, 0.045, 0.12), at, Palette.COTTON, 0.01, "smooth")
	Shapes.rbox(on, Vector3(0.045, r * 1.8, 0.12), at, Palette.COTTON, 0.01, "smooth")


## Its clock is toward -z. `at`: the middle of its walls, which start inside the roof.
static func tower(on: Node3D, at: Vector3, season: int) -> void:
	var it := Shapes.pivot(on, at)
	Shapes.rbox(it, Vector3(TOWER, 2.3, TOWER), Vector3.ZERO, Palette.HALL_WALL, 0.04, "plaster")
	var face := Vector3(0, 0.45, -TOWER / 2.0)
	Shapes.cylinder(it, 0.6, 0.06, face - Vector3(0, 0, 0.02), Palette.COUNTER_BLUE, "smooth").rotation.x = PI / 2.0
	Shapes.cylinder(it, 0.52, 0.08, face - Vector3(0, 0, 0.03), Palette.COTTON, "smooth").rotation.x = PI / 2.0
	Shapes.rbox(it, Vector3(0.06, 0.36, 0.03), face + Vector3(0, 0.15, -0.09), Palette.DARK, 0.01, "smooth")
	Shapes.rbox(it, Vector3(0.26, 0.05, 0.03), face + Vector3(-0.11, 0, -0.09), Palette.DARK, 0.01, "smooth")
	Shapes.rbox(it, Vector3(TOWER + 0.25, 0.14, TOWER + 0.25), Vector3(0, 1.2, 0), Palette.COTTON, 0.05, "smooth")
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.6, 0.6]:
			Shapes.rbox(it, Vector3(0.13, 0.95, 0.13), Vector3(x, 1.72, z), Palette.COTTON, 0.03, "smooth")
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0, 0.42), Vector2(0.1, 0.4), Vector2(0.17, 0.25), Vector2(0.2, 0.1), Vector2(0.29, 0.0), Vector2(0, 0.0)])), Vector3(0, 1.55, 0), Palette.MUSTARD, "smooth")
	Shapes.part(it, _hat(0.98, 1.2), Vector3(0, 2.15, 0), SNOWY if season == Seasons.WINTER else TILES[0], "smooth")
	Shapes.sphere(it, 0.09, 0.18, Vector3(0, 3.38, 0), Palette.MUSTARD, "smooth")


## Four sides up to a point.
static func _hat(half: float, high: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half)]
	for i in 4:
		_face(st, [around[i], around[(i + 1) % 4], Vector3(0, high, 0)], Vector3(0, high / 2.0, 0), Color.WHITE)
	_face(st, [around[0], around[1], around[2]], Vector3.UP, Color.WHITE)
	_face(st, [around[0], around[2], around[3]], Vector3.UP, Color.WHITE)
	return st.commit()


## Away from `inside`, whatever the order of its corners.
static func _face(st: SurfaceTool, corners: Array, inside: Vector3, color: Color) -> void:
	var normal: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	if normal.dot(corners[0] - inside) < 0.0:
		normal = -normal
		corners = [corners[0], corners[2], corners[1]] if corners.size() == 3 else [corners[0], corners[3], corners[2], corners[1]]
	for i: int in [0, 1, 2] if corners.size() == 3 else [0, 1, 2, 0, 2, 3]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(corners[i])


## All the tiles in one piece, in rows that start half a tile farther one time out of two. x is along, z is up the roof.
static func _lay(on: Node3D, size: Vector2, snowy: bool) -> void:
	var key := [size, snowy]
	if not _made.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := ceili(size.y / TILE.y)
		var up := size.y / rows
		for j in rows:
			for i in ceili(size.x / TILE.x) + 1:
				var from := maxf(0.0, (i - 0.5 * (j % 2)) * TILE.x) + 0.008
				var to := minf(size.x, (i + 1 - 0.5 * (j % 2)) * TILE.x) - 0.008
				if to - from > 0.03:
					_tile(st, from, to, j * up, up + 0.02, _color(i, j, snowy))
		_made[key] = st.commit()
	if _look == null:
		_look = StandardMaterial3D.new()
		_look.vertex_color_use_as_albedo = true
		_look.vertex_color_is_srgb = true
		_look.roughness = 0.85
	var under := BoxMesh.new()
	under.size = Vector3(size.x, 0.05, size.y)
	Shapes.part(on, under, Vector3(size.x / 2.0, -0.03, size.y / 2.0), SNOWY.darkened(0.05) if snowy else TILES[1].darkened(0.12), "smooth")
	var it := Shapes.part(on, _made[key], Vector3.ZERO, Color.WHITE, "smooth")
	it.material_override = _look
	it.set_meta(Settle.APART, true)


static func _color(i: int, j: int, snowy: bool) -> Color:
	var number := (i * 7 + j * 5 + i * j) % 3
	return SNOWY.darkened(0.015 * number) if snowy else TILES[number]


## Its lower edge is thick and a little round.
static func _tile(st: SurfaceTool, from: float, to: float, low: float, long: float, color: Color) -> void:
	var bend := 0.025
	var line := [Vector2(low, 0.0), Vector2(low, LIFT + THICK - bend), Vector2(low + bend, LIFT + THICK), Vector2(low + long, THICK * 0.6)]  # z and y
	for k in 3:
		var a: Vector2 = line[k]
		var b: Vector2 = line[k + 1]
		_face(st, [Vector3(from, a.y, a.x), Vector3(to, a.y, a.x), Vector3(to, b.y, b.x), Vector3(from, b.y, b.x)], Vector3((from + to) / 2.0, 0.0, low + long * 0.6), color)
	for x: float in [from, to]:
		_face(st, [Vector3(x, 0, low), Vector3(x, LIFT + THICK, low + bend), Vector3(x, THICK * 0.6, low + long), Vector3(x, 0, low + long)], Vector3((from + to) / 2.0, 0, low + long / 2.0), color.darkened(0.06))

extends RefCounted
## Furniture of a French school in the styles players choose from: tables with their seats, and shelves.

const Shapes = preload("res://src/art/shapes.gd")
const Config = preload("res://src/game/config.gd")

## `color`: the wood; `second`: legs and frames; `top`: the laminate. `tones`: how much darker or lighter each
## board is, in turn. `with`: it comes along with that other style. Of stools, `seat`, `pad` (a cushion) and `leg` can have their own colours. `split`: tops are made of boards, this far apart.
const STYLES := [
	{"kind": "boards", "color": Color(0.8, 0.58, 0.38), "second": Color(0.736, 0.534, 0.35), "tones": [0.0, 0.07, -0.05, 0.04, -0.02], "split": 0.012, "edge": 0.02, "surface": "smooth"},  # honey boards, with benches
	{"kind": "chairs", "color": Color(0.76, 0.51, 0.31), "second": Color(0.24, 0.33, 0.3), "top": Color(0.84, 0.75, 0.6), "tones": [0.0], "split": 0.0, "edge": 0.016, "surface": "wood"},  # a canteen: laminate, plywood chairs, green metal
	{"kind": "stools", "color": Color(0.8, 0.58, 0.38), "second": Color(0.736, 0.534, 0.35), "tones": [0.0], "split": 0.0, "edge": 0.02, "surface": "smooth"},  # a rounded top, with round stools
	{"kind": "painted", "color": Color(0.8, 0.58, 0.38), "second": Color(0.2, 0.5, 0.78), "tones": [0.0, 0.07, -0.05, 0.04, -0.02], "split": 0.012, "edge": 0.02, "surface": "smooth"},  # the benches, on blue legs
	{"kind": "painted", "look": "yellow", "with": 3, "color": Color(0.8, 0.58, 0.38), "second": Color(0.95, 0.72, 0.2), "tones": [0.0, 0.07, -0.05, 0.04, -0.02], "split": 0.012, "edge": 0.02, "surface": "smooth"},
	{"kind": "painted", "look": "red", "with": 3, "color": Color(0.8, 0.58, 0.38), "second": Color(0.86, 0.36, 0.26), "tones": [0.0, 0.07, -0.05, 0.04, -0.02], "split": 0.012, "edge": 0.02, "surface": "smooth"},
	{"kind": "painted", "look": "cream", "with": 3, "color": Color(0.8, 0.58, 0.38), "second": Color(0.93, 0.88, 0.78), "tones": [0.0, 0.07, -0.05, 0.04, -0.02], "split": 0.012, "edge": 0.02, "surface": "smooth"},
	{"kind": "painted", "look": "green", "with": 3, "color": Color(0.8, 0.58, 0.38), "second": Color(0.45, 0.68, 0.5), "tones": [0.0, 0.07, -0.05, 0.04, -0.02], "split": 0.012, "edge": 0.02, "surface": "smooth"},
	{"kind": "painted", "look": "sky", "with": 3, "color": Color(0.8, 0.58, 0.38), "second": Color(0.55, 0.78, 0.86), "tones": [0.0, 0.07, -0.05, 0.04, -0.02], "split": 0.012, "edge": 0.02, "surface": "smooth"},
	{"kind": "painted", "look": "brown", "with": 3, "color": Color(0.8, 0.58, 0.38), "second": Color(0.45, 0.28, 0.18), "tones": [0.0, 0.07, -0.05, 0.04, -0.02], "split": 0.012, "edge": 0.02, "surface": "smooth"},
	{"kind": "stools", "look": "blue", "with": 2, "color": Color(0.8, 0.58, 0.38), "second": Color(0.736, 0.534, 0.35), "tones": [0.0], "split": 0.0, "edge": 0.02, "surface": "smooth", "seat": Color(0.2, 0.5, 0.78), "dots": [Color(0.8, 0.58, 0.38), Color(0.2, 0.5, 0.78)]},
	{"kind": "stools", "look": "pad", "with": 2, "color": Color(0.8, 0.58, 0.38), "second": Color(0.736, 0.534, 0.35), "tones": [0.0], "split": 0.0, "edge": 0.02, "surface": "smooth", "pad": Color(0.95, 0.72, 0.2), "dots": [Color(0.8, 0.58, 0.38), Color(0.95, 0.72, 0.2)]},
	{"kind": "stools", "look": "cream", "with": 2, "color": Color(0.8, 0.58, 0.38), "second": Color(0.736, 0.534, 0.35), "tones": [0.0], "split": 0.0, "edge": 0.02, "surface": "smooth", "leg": Color(0.93, 0.88, 0.78), "dots": [Color(0.8, 0.58, 0.38), Color(0.93, 0.88, 0.78)]},
	{"kind": "stools", "look": "square", "with": 2, "color": Color(0.8, 0.58, 0.38), "second": Color(0.736, 0.534, 0.35), "tones": [0.0], "split": 0.0, "edge": 0.02, "surface": "smooth", "corner": 0.07, "dots": [Color(0.8, 0.58, 0.38), Color(0.736, 0.534, 0.35)]},
]
const FOR_SHELVES := 2  # shelves only come in the first ones
const TUBE := 0.019

static var _back: ArrayMesh

var _style: Dictionary
var _flat: Node3D  # boards that lie: the grain runs along x
var _up: Node3D  # boards that stand: turned, so that it runs up
var _count := 0


## The style it comes with.
static func family(style: int) -> int:
	return STYLES[style].get("with", style)


func _init(parent: Node3D, style: int) -> void:
	_style = STYLES[style]
	_flat = Shapes.pivot(parent)
	_up = Shapes.pivot(parent)
	_up.rotation.z = PI / 2.0


## A board as it is seen: `size` and `pos` in the parent.
func _board(size: Vector3, pos: Vector3, edge: float, dark := 0.0, stands := false) -> void:
	var k: float = dark + _style.tones[_count % _style.tones.size()]
	_count += 1
	var color: Color = _style.color.darkened(k) if k > 0.0 else _style.color.lightened(-k)
	if dark > 0.0 and _style.kind == "painted":  # legs and what holds them
		color = _style.second
	if stands:
		Shapes.rbox(_up, Vector3(size.y, size.x, size.z), Vector3(pos.y, -pos.x, pos.z), color, edge, _style.surface)
	else:
		Shapes.rbox(_flat, size, pos, color, edge, _style.surface)


## A flat top, in boards about `wide` across.
func _top(size: Vector3, pos: Vector3, wide := 0.24) -> void:
	var n := maxi(1, roundi(size.z / wide)) if _style.split > 0.0 else 1
	for i in n:
		_board(Vector3(size.x, size.y, size.z / n - _style.split), pos + Vector3(0, 0, ((i + 0.5) / n - 0.5) * size.z), _style.edge)


## In one piece, with round corners.
func _plate(size: Vector3, pos: Vector3, corner: float, color: Color, surface: String) -> void:
	var it := Shapes.part(_flat, Shapes.slab("plate%s%.2f" % [size, corner], outline(Vector2(size.x, size.z), corner), size.y, size.y * 0.42), pos, color, surface)
	it.rotation.x = PI / 2.0


## A laminate top: a wooden body whose edge shows, and the coloured sheet on it.
func _laminate(size: Vector3, pos: Vector3, corner: float) -> void:
	_plate(size, pos, corner, _style.color, "wood")
	_plate(Vector3(size.x - 0.035, 0.012, size.z - 0.035), pos + Vector3(0, size.y / 2.0, 0), maxf(corner - 0.017, 0.02), _style.top, "smooth")


## A rectangle with round corners, for Shapes.slab.
static func outline(size: Vector2, corner: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in 4:
		var middle := Vector2([1, -1, -1, 1][q] * (size.x / 2.0 - corner), [1, 1, -1, -1][q] * (size.y / 2.0 - corner))
		for i in 9:
			out.append(middle + Vector2.from_angle((q + i / 8.0) * PI / 2.0) * corner)
	return out


func _tube(points: Array, thick := TUBE) -> void:
	for i in points.size() - 1:
		Shapes.rod(_flat, points[i], points[i + 1], thick, _style.second)
	for i in range(1, points.size() - 1):
		Shapes.sphere(_flat, thick, thick * 2.0, points[i], _style.second, "smooth")


func _foot(at: Vector3) -> void:
	Shapes.cylinder(_flat, 0.026, 0.035, at + Vector3(0, 0.0175, 0), Color(0.24, 0.2, 0.22), "smooth")


## The back of a chair, bent around whoever sits: 40 cm wide, round at its ends, open toward -z.
static func _bent_back() -> ArrayMesh:
	if _back != null:
		return _back
	const LONG := 24
	const AROUND := 20
	var rings := []
	for i in LONG + 1:
		var u := sin((i / float(LONG) - 0.5) * PI)
		var full := pow(maxf(0.0, 1.0 - pow(absf(u), 5.0)), 0.4)
		var ring := []
		for k in AROUND:
			var a := TAU * k / AROUND
			var y := signf(sin(a)) * pow(absf(sin(a)), 0.35) * (0.02 + 0.065 * full)
			var z := signf(cos(a)) * pow(absf(cos(a)), 0.6) * 0.0115 * minf(1.0, full + 0.35)
			ring.append(Vector3(u * 0.2, y, z + 0.035 * (1.0 - u * u)))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in LONG:
		for k in AROUND:
			var n := (k + 1) % AROUND
			for v: Vector3 in [rings[i][k], rings[i + 1][n], rings[i + 1][k], rings[i][k], rings[i][n], rings[i + 1][n]]:
				st.add_vertex(v)
	for end in 2:
		var ring: Array = rings[end * LONG]
		for k in range(1, AROUND - 1):
			for v: Vector3 in ([ring[0], ring[k + 1], ring[k]] if end == 0 else [ring[0], ring[k], ring[k + 1]]):
				st.add_vertex(v)
	st.generate_normals()
	_back = st.commit()
	return _back


## Legs of metal tube that spread a little.
func _spread_leg(from: Vector3, foot: Vector3, thick: float) -> void:
	var high := from.distance_to(foot)
	var p := PackedVector2Array([Vector2(0, high / 2.0), Vector2(thick, high / 2.0), Vector2(thick * 0.66, -high / 2.0), Vector2(0, -high / 2.0)])
	var it := Shapes.part(_flat, Shapes.lathe(p, 16), (from + foot) / 2.0, _style.second, "smooth")
	it.quaternion = Quaternion(Vector3.UP, (from - foot).normalized())
	_foot(foot)


## `name`: the same for all that are made alike, put together only once.
func _done(name: String) -> void:
	name = "wood|%s%s|%s" % [_style.kind, _style.get("look", ""), name]
	Shapes.merge(_flat, name + "|flat")
	Shapes.merge(_up, name + "|up")


## `size`: of the top, whose surface is at `height`. Seats at `bench_z` on both sides, two on each.
static func table(parent: Node3D, style: int, size: Vector2, height: float, bench_height: float, bench_z: float) -> void:
	var it := new(parent, style)
	match it._style.kind:
		"stools":
			it._table_stools(size, height, bench_height, bench_z)
		"boards", "painted":
			it._table_boards(size, height, bench_height, bench_z)
		"chairs":
			it._table_chairs(size, height, bench_height, bench_z)
	it._done("table %s" % size)


func _table_boards(size: Vector2, height: float, bench_height: float, bench_z: float) -> void:
	const DARKER := 0.08
	_top(Vector3(size.x, 0.06, size.y), Vector3(0, height - 0.03, 0))
	var leg := Vector2(size.x / 2.0 - 0.17, size.y / 2.0 - 0.13)
	for x: float in [-leg.x, leg.x]:
		for z: float in [-leg.y, leg.y]:
			_board(Vector3(0.085, height - 0.06, 0.085), Vector3(x, (height - 0.06) / 2.0, z), 0.02, DARKER, true)
		_board(Vector3(0.05, 0.075, leg.y * 2.0), Vector3(x, height - 0.095, 0), 0.01, DARKER)
	_board(Vector3(leg.x * 2.0, 0.075, 0.045), Vector3(0, height - 0.095, 0), 0.01, DARKER)
	for z: float in [-bench_z, bench_z]:
		_top(Vector3(size.x - 0.2, 0.055, 0.37), Vector3(0, bench_height - 0.0275, z), 0.185)
		for x: float in [-leg.x + 0.12, leg.x - 0.12]:
			_board(Vector3(0.075, bench_height - 0.055, 0.29), Vector3(x, (bench_height - 0.055) / 2.0, z), 0.015, DARKER, true)
		_board(Vector3(leg.x * 2.0 - 0.24, 0.06, 0.035), Vector3(0, bench_height - 0.09, z), 0.01, DARKER)


func _table_stools(size: Vector2, height: float, seat: float, away: float) -> void:
	_plate(Vector3(size.x, 0.055, size.y), Vector3(0, height - 0.0275, 0), 0.1 if _style.has("corner") else 0.26, _style.color, "smooth")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_wooden_leg(Vector3(x * (size.x / 2.0 - 0.3), height - 0.05, z * (size.y / 2.0 - 0.24)), Vector3(x * (size.x / 2.0 - 0.2), 0, z * (size.y / 2.0 - 0.15)), 0.042)
	for x: float in [-Config.SEAT_X, Config.SEAT_X]:
		for z: float in [-away, away]:
			var at := Vector3(x, 0, z)
			_plate(Vector3(0.38, 0.05, 0.38), at + Vector3(0, seat - 0.025, 0), _style.get("corner", 0.188), _style.get("seat", _style.color), "smooth")
			if _style.has("pad"):
				_plate(Vector3(0.35, 0.05, 0.35), at + Vector3(0, seat + 0.012, 0), 0.173, _style.pad, "smooth")
			for i in 4:
				var out := Vector3(1, 0, 0).rotated(Vector3.UP, (i + 0.5) * PI / 2.0)
				_wooden_leg(at + out * 0.11 + Vector3(0, seat - 0.04, 0), at + out * 0.19, 0.026)


## Round, thinner at its foot.
func _wooden_leg(from: Vector3, foot: Vector3, thick: float) -> void:
	var high := from.distance_to(foot)
	var p := PackedVector2Array([Vector2(0, high / 2.0), Vector2(thick, high / 2.0), Vector2(thick * 0.6, -high / 2.0 + 0.01), Vector2(thick * 0.5, -high / 2.0), Vector2(0, -high / 2.0)])
	var it := Shapes.part(_flat, Shapes.lathe(p, 20), (from + foot) / 2.0, _style.get("leg", _style.second), "smooth")
	it.quaternion = Quaternion(Vector3.UP, (from - foot).normalized())


## A laminate canteen table and four plywood chairs on metal tubes.
func _table_chairs(size: Vector2, height: float, seat: float, away: float) -> void:
	_laminate(Vector3(size.x, 0.05, size.y), Vector3(0, height - 0.031, 0), 0.09)
	var foot := size / 2.0 - Vector2(0.22, 0.16)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_spread_leg(Vector3(x * foot.x, height - 0.05, z * foot.y), Vector3(x * (foot.x + 0.1), 0, z * (foot.y + 0.08)), 0.03)
	for z: float in [-foot.y, foot.y]:
		_tube([Vector3(-foot.x, height - 0.075, z), Vector3(foot.x, height - 0.075, z)])
	for x: float in [-foot.x, foot.x]:
		_tube([Vector3(x, height - 0.075, -foot.y), Vector3(x, height - 0.075, foot.y)])
	for x: float in [-Config.SEAT_X, Config.SEAT_X]:
		for side: float in [-1.0, 1.0]:
			_chair(Vector3(x, 0, side * away), side, seat)


## `out`: which way its back is, along z.
func _chair(at: Vector3, out: float, seat: float) -> void:
	_plate(Vector3(0.42, 0.024, 0.38), at + Vector3(0, seat - 0.012, 0), 0.09, _style.color, "wood")
	var back := Shapes.part(_flat, _bent_back(), at + Vector3(0, seat + 0.32, out * 0.195), _style.color, "wood")
	back.rotation = Vector3(0.12, 0 if out > 0.0 else PI, 0)
	for x: float in [-0.17, 0.17]:
		_tube([at + Vector3(x, seat + 0.37, out * 0.205), at + Vector3(x, seat - 0.03, out * 0.16), at + Vector3(x, seat - 0.03, -out * 0.15)], 0.0145)
		_spread_leg(at + Vector3(x, seat - 0.03, out * 0.15), at + Vector3(x * 1.2, 0, out * 0.2), 0.021)
		_spread_leg(at + Vector3(x, seat - 0.03, -out * 0.14), at + Vector3(x * 1.2, 0, -out * 0.18), 0.021)


## Shelves at these heights, open toward -z.
static func shelves(parent: Node3D, style: int, size: Vector3, heights: Array) -> void:
	var it := new(parent, style)
	it._shelves(size, heights)
	it._done("shelves %s %s" % [size, heights])


func _shelves(size: Vector3, heights: Array) -> void:
	var half := size / 2.0
	var kind: String = _style.kind
	for y: float in heights:
		if kind == "chairs":
			_plate(Vector3(size.x - 0.06, 0.032, size.z - 0.02), Vector3(0, y, 0), 0.04, _style.color, "wood")
			_plate(Vector3(size.x - 0.09, 0.012, size.z - 0.05), Vector3(0, y + 0.015, 0), 0.03, _style.top, "smooth")
		else:
			_top(Vector3(size.x - 0.09, 0.04, size.z - 0.02), Vector3(0, y, 0), 0.25)
	for x: float in [-1.0, 1.0]:
		match kind:
			"boards":
				for z: float in [-1.0, 1.0]:  # four posts, and nothing behind
					_board(Vector3(0.07, size.y, 0.07), Vector3(x * (half.x - 0.035), 0, z * (half.z - 0.035)), 0.016, 0.08, true)
				for y: float in heights:
					_board(Vector3(0.04, 0.05, size.z - 0.14), Vector3(x * (half.x - 0.035), y - 0.02, 0), 0.008, 0.08)
			"chairs":
				var out := x * (half.x - 0.045)
				_tube([Vector3(out, -half.y, -half.z + 0.035), Vector3(out, half.y - 0.07, -half.z + 0.035), Vector3(out, half.y - 0.02, -half.z + 0.085), Vector3(out, half.y - 0.02, half.z - 0.085), Vector3(out, half.y - 0.07, half.z - 0.035), Vector3(out, -half.y, half.z - 0.035)], 0.022)
				for y: float in heights:
					_tube([Vector3(out, y - 0.03, -half.z + 0.04), Vector3(out, y - 0.03, half.z - 0.04)], 0.014)

extends RefCounted
## Hairstyles of kids and cooks, like a vinyl toy's: one smooth shell sculpted into a few
## big locks, plus simple round shapes (curls, a bun, pigtails). Everyone with
## a style shares its mesh; the material gives the colour.
##
## On the head, `turn` goes around (0 = forehead, positive = the kid's left)
## and `up` is the height, both in radians.

const Shapes = preload("res://src/art/shapes.gd")

const HEAD := 0.326  # just inside the skull, so the hair always touches it
const COLUMNS := 160
const ROWS := 30
const HAT_TILT := 0.22  # how far back a beanie is worn
const COOK_TILT := HAT_TILT * 0.8  # the same for cooks' hats
const BRIM := 0.1  # height of the lower edge of a hat, along its own tilt
const LIP := 0.2  # how far from its edge (radians) the hair rounds off

## A shell: `fringe`, `side`, `ear`, `nape` = how low the hair goes there;
## `temple` = where the forehead ends; `thick` = how far it stands off the head;
## `locks` = how many around the head; `lean` = how much they sweep sideways;
## `points` = how pointed the ends are; `groove` = how deep between two locks.
const SHELLS := {
	"bob": {"fringe": 0.42, "side": -0.7, "ear": -0.74, "nape": -0.8, "temple": 0.98, "thick": 0.062, "locks": 13, "lean": 0.12, "points": 0.1, "groove": 0.2, "flare": 0.022},
	"short": {"fringe": 0.52, "side": 0.02, "ear": 0.2, "nape": -0.4, "temple": 1.0, "thick": 0.055, "locks": 12, "lean": 0.75, "points": 0.17, "groove": 0.26, "flare": 0.0},
	"curls": {"fringe": 0.6, "side": 0.1, "ear": 0.2, "nape": -0.4, "temple": 1.0, "thick": 0.035, "locks": 12, "lean": 0.0, "points": 0.0, "groove": 0.0, "flare": 0.0},
	"braids": {"fringe": 0.5, "side": 0.06, "ear": 0.16, "nape": -0.35, "temple": 1.0, "thick": 0.045, "locks": 12, "lean": 0.35, "points": 0.1, "groove": 0.2, "flare": 0.0},
	"bun": {"fringe": 0.62, "side": 0.12, "ear": 0.22, "nape": -0.3, "temple": 1.0, "thick": 0.036, "locks": 16, "lean": 0.0, "points": 0.03, "groove": 0.24, "flare": 0.0},
	"long": {"fringe": 0.44, "side": -0.95, "ear": -1.05, "nape": -1.12, "temple": 0.92, "thick": 0.058, "locks": 14, "lean": 0.08, "points": 0.07, "groove": 0.18, "flare": 0.035},
	"ponytail": {"fringe": 0.6, "side": 0.12, "ear": 0.22, "nape": -0.25, "temple": 1.0, "thick": 0.04, "locks": 16, "lean": 0.2, "points": 0.05, "groove": 0.22, "flare": 0.0},
	"afro": {"fringe": 0.6, "side": 0.1, "ear": 0.2, "nape": -0.4, "temple": 1.0, "thick": 0.05, "locks": 12, "lean": 0.0, "points": 0.0, "groove": 0.0, "flare": 0.0},
	"spikes": {"fringe": 0.62, "side": 0.05, "ear": 0.2, "nape": -0.36, "temple": 1.0, "thick": 0.045, "locks": 12, "lean": 0.2, "points": 0.16, "groove": 0.24, "flare": 0.0},
	"two_buns": {"fringe": 0.46, "side": 0.06, "ear": 0.18, "nape": -0.3, "temple": 1.0, "thick": 0.04, "locks": 14, "lean": 0.1, "points": 0.08, "groove": 0.2, "flare": 0.0},
	"bowl": {"fringe": 0.33, "side": 0.12, "ear": 0.08, "nape": -0.3, "temple": 1.05, "thick": 0.075, "locks": 18, "lean": 0.0, "points": 0.03, "groove": 0.13, "flare": 0.012},
	"crop": {"fringe": 0.66, "side": 0.2, "ear": 0.3, "nape": -0.3, "temple": 0.98, "thick": 0.016, "locks": 12, "lean": 0.0, "points": 0.0, "groove": 0.0, "flare": 0.0},
	"wavy": {"fringe": 0.56, "side": 0.0, "ear": -0.3, "nape": -0.5, "temple": 0.9, "thick": 0.06, "locks": 11, "lean": 0.7, "points": 0.12, "groove": 0.28, "flare": 0.02},
	"under_hat_bob": {"fringe": 0.42, "side": -0.7, "ear": -0.74, "nape": -0.8, "temple": 0.98, "thick": 0.06, "locks": 13, "lean": 0.12, "points": 0.1, "groove": 0.2, "flare": 0.022},
	"under_hat_bun": {"fringe": 0.5, "side": 0.08, "ear": 0.2, "nape": -0.34, "temple": 1.0, "thick": 0.036, "locks": 16, "lean": 0.0, "points": 0.03, "groove": 0.24, "flare": 0.0},
	"under_hat_braids": {"fringe": 0.44, "side": 0.04, "ear": 0.16, "nape": -0.35, "temple": 1.0, "thick": 0.042, "locks": 12, "lean": 0.35, "points": 0.1, "groove": 0.2, "flare": 0.0},
	"under_hat_curls": {"fringe": 0.5, "side": 0.1, "ear": 0.2, "nape": -0.4, "temple": 1.0, "thick": 0.03, "locks": 12, "lean": 0.0, "points": 0.0, "groove": 0.0, "flare": 0.0},
	"under_hat_long": {"fringe": 0.42, "side": -0.85, "ear": -0.95, "nape": -1.0, "temple": 0.95, "thick": 0.056, "locks": 12, "lean": 0.3, "points": 0.1, "groove": 0.22, "flare": 0.02},
	"under_hat_short": {"fringe": 0.43, "side": 0.0, "ear": 0.16, "nape": -0.42, "temple": 1.0, "thick": 0.045, "locks": 12, "lean": 0.5, "points": 0.12, "groove": 0.22, "flare": 0.0},
}

const BUN_BELOW_HAT := Vector3(0, -0.135, -0.385)
const TAIL := Vector3(0.345, 0.02, -0.07)  # where a pigtail starts
const TAIL_BELOW_HAT := Vector3(0.335, -0.05, -0.11)

var _look: Dictionary
var _under_hat := false
var _tool := SurfaceTool.new()


static func mesh(style: String) -> ArrayMesh:
	var key := "hair|" + style
	if not Shapes._meshes.has(key):
		Shapes._meshes[key] = new()._sculpt(style)
	return Shapes._meshes[key]


func _sculpt(style: String) -> ArrayMesh:
	_look = SHELLS[style]
	_under_hat = style.begins_with("under_hat")
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_smooth_group(0)
	_shell()
	match style:
		"short":
			_tuft(Vector3(0.02, 0.36, 0.07), Vector3(0.05, 0.11, 0.1), 0.06)
			_tuft(Vector3(-0.07, 0.35, 0.02), Vector3(-0.08, 0.08, 0.06), 0.052)
			_tuft(Vector3(0.09, 0.34, -0.02), Vector3(0.11, 0.07, 0.03), 0.05)
		"curls":
			_curls()
		"afro":
			for i in 64:
				var y := 1.0 - 1.4 * (i + 0.5) / 64
				var a := i * 2.39996
				var flat := sqrt(1.0 - y * y)
				var at := Vector3(sin(a) * flat, y, cos(a) * flat)
				if at.z > 0.2 and y < 0.5 or at.z > -0.15 and y < 0.05:
					continue
				_ball(at * (HEAD + 0.1), Vector3.ONE * (0.112 + 0.01 * sin(i * 1.7)))
		"spikes":
			for i in 11:
				var a := i * 2.39996
				var r := 0.05 + 0.021 * i
				_tuft(Vector3(sin(a) * r, 0.352 - r * r * 1.45, cos(a) * r * 0.9 - 0.02), Vector3(sin(a) * r * 0.75, 0.15 - 0.004 * i, cos(a) * r * 0.75 + 0.02) * Vector3(0.8, 0.62, 0.8), 0.092)
		"two_buns":
			for side: float in [-1.0, 1.0]:
				_ball(Vector3(side * 0.215, 0.345, -0.03), Vector3(0.1, 0.092, 0.1))
		"wavy":
			for row in 3:
				for i in 11:
					var a := PI + (i - 5 + 0.5 * (row % 2)) * 0.36
					_ball(Vector3(sin(a) * (0.335 + 0.012 * row), 0.02 - row * 0.105, cos(a) * (0.335 + 0.012 * row)), Vector3(0.082, 0.078, 0.078))
		"ponytail":
			_ball(Vector3(0, 0.31, -0.24), Vector3(0.075, 0.07, 0.07))
			_ball(Vector3(0.03, 0.4, -0.31), Vector3(0.095, 0.1, 0.095))
			_ball(Vector3(0.09, 0.33, -0.39), Vector3(0.1, 0.12, 0.095))
			_ball(Vector3(0.16, 0.2, -0.41), Vector3(0.09, 0.12, 0.085))
			_ball(Vector3(0.21, 0.08, -0.4), Vector3(0.06, 0.09, 0.06))
		"under_hat_curls":
			_curls_below_hat()
		"bun":
			_ball(Vector3(0, 0.43, -0.06), Vector3(0.125, 0.11, 0.125))
		"under_hat_bun":  # low on the neck
			_ball(BUN_BELOW_HAT, Vector3(0.105, 0.098, 0.09))
		"braids", "under_hat_braids":
			for side: float in [-1.0, 1.0]:
				_pigtail(side)
	_tool.generate_normals()
	return Shapes.shared(_tool)


# --- The shell ---

func _shell() -> void:
	var edge := PackedFloat32Array()
	for c in COLUMNS:
		edge.append(_edge(_turn(c)))
	var points := []
	var shades := []
	for r in ROWS + 1:
		var line := PackedVector3Array()
		var tones := PackedFloat32Array()
		for c in COLUMNS:
			var turn := _turn(c)
			var t := r / float(ROWS)
			var up := lerpf(PI / 2.0, edge[c], t)
			var bump := _lock(turn, t)
			var inner := minf(1.0, _to_edge(edge, c, turn, up) / LIP)
			var stand := _thickness(turn, up, t) * lerpf(1.0, 1.0 - _look.groove + _look.groove * bump, smoothstep(0.1, 0.5, t))
			var round_off := sqrt(1.0 - pow(1.0 - inner, 2.0))
			line.append(_toward(turn, up) * (HEAD + stand * round_off))
			tones.append(_tone(up, bump, t, inner))
		points.append(line)
		shades.append(tones)
	for r in ROWS:
		for c in COLUMNS:
			var d := (c + 1) % COLUMNS
			_triangle([points[r][c], points[r][d], points[r + 1][d]], [shades[r][c], shades[r][d], shades[r + 1][d]])
			_triangle([points[r][c], points[r + 1][d], points[r + 1][c]], [shades[r][c], shades[r + 1][d], shades[r + 1][c]])


func _turn(column: int) -> float:
	return TAU * column / COLUMNS - PI


static func _toward(turn: float, up: float) -> Vector3:
	return Vector3(sin(turn) * cos(up), sin(up), cos(turn) * cos(up))


## How low the hair goes: fringe, sideburn, over the ear, nape.
func _edge(turn: float) -> float:
	var a := absf(turn)
	var low := lerpf(_look.fringe, _look.side, smoothstep(_look.temple - 0.12, _look.temple + 0.12, a))
	low = lerpf(low, _look.ear, smoothstep(1.2, 1.4, a))
	low = lerpf(low, _look.nape, smoothstep(1.72, 2.15, a))
	return low + _look.points * (0.45 - _lock(turn, 1.0))


## 1 in the middle of a lock, 0 between two. `t` = 0 at the crown, 1 at the edge.
func _lock(turn: float, t: float) -> float:
	var along := fposmod((turn + _look.lean * (1.0 - t)) * _look.locks / TAU + 0.35, 1.0)
	return 1.0 - pow(absf(along * 2.0 - 1.0), 2.2)


func _thickness(turn: float, up: float, t: float) -> float:
	var stand: float = _look.thick + _look.flare * smoothstep(0.55, 1.0, t) * smoothstep(0.7, 1.3, absf(turn))
	if _under_hat:  # hidden in the hat, thin where it comes out, then filling out gently
		var height := _toward(turn, up).dot(Vector3(0, cos(COOK_TILT), -sin(COOK_TILT))) * HEAD
		stand *= lerpf(0.28, 1.0, smoothstep(BRIM - 0.01, BRIM - 0.17, height)) * smoothstep(BRIM + 0.1, BRIM + 0.04, height)
	return stand


## Angle from a point to the nearest part of the edge.
func _to_edge(edge: PackedFloat32Array, column: int, turn: float, up: float) -> float:
	const REACH := 9
	var here := _toward(turn, up)
	var nearest := 10.0
	for k in range(-REACH, REACH + 1):
		var c := posmod(column + k, COLUMNS)
		nearest = minf(nearest, here.distance_to(_toward(_turn(c), edge[c])))
	return nearest


## Painted light: darker between locks and at the ends, a soft shine near the top.
func _tone(up: float, bump: float, t: float, inner: float) -> float:
	var tone := 0.84 + 0.1 * lerpf(1.0, bump, smoothstep(0.15, 0.6, t)) - 0.08 * (1.0 - inner)
	return tone + 0.13 * exp(-pow((up - 0.82 - 0.05 * bump) / 0.13, 2.0))


# --- Round shapes ---

## Big soft curls all over, leaving the face clear.
func _curls() -> void:
	const CURLS := 46
	for i in CURLS:
		var y := 1.0 - 1.32 * (i + 0.5) / CURLS
		var a := i * 2.39996  # the golden angle: evenly spread
		var flat := sqrt(1.0 - y * y)
		var at := Vector3(sin(a) * flat, y, cos(a) * flat)
		if at.z > 0.15 and y < 0.5 or at.z > -0.25 and y < 0.12:
			continue
		var size := 0.088 + 0.012 * sin(i * 1.7)
		_ball(at * (HEAD + 0.03), Vector3(size, size, size))


## Two rows of them from ear to ear, that stop under the hat's edge.
func _curls_below_hat() -> void:
	for row: Array in [[8, 0.082, BRIM - 0.088, 1.78], [7, 0.078, BRIM - 0.205, 2.0]]:  # how many, how big, how high, from which turn
		for i: int in row[0]:
			var turn: float = PI + (PI - row[3]) * (2.0 * i / (row[0] - 1.0) - 1.0)
			var away: float = sqrt(pow(HEAD + 0.02, 2.0) - row[2] * row[2])
			var size: float = row[1] + 0.005 * sin(i * 2.1)
			_ball(Vector3(sin(turn) * away, row[2], cos(turn) * away).rotated(Vector3.RIGHT, -COOK_TILT), Vector3.ONE * size)


func _ball(at: Vector3, radii: Vector3) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	_add(sphere, func(p: Vector3) -> Vector3: return at + p * radii)


## A lock that stands up: thick at its base, bending toward `reach`.
func _tuft(at: Vector3, reach: Vector3, width: float) -> void:
	var rings := [[Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]]
	for step: Vector2 in [Vector2(0.05, 0.9), Vector2(0.35, 1.0), Vector2(0.7, 0.66), Vector2(0.92, 0.26)]:
		var t := step.x
		var middle := Vector3(reach.x * t * t, reach.y * t, reach.z * t * t)
		rings.append([middle, Vector3(width * step.y, 0, 0), Vector3(0, 0, width * step.y * 0.8)])
	rings.append([reach, Vector3.ZERO, Vector3.ZERO])
	_add(Shapes.loft("tuft%s" % reach, rings, 4, 18), func(p: Vector3) -> Vector3: return at + p)


## A plump pigtail, tied high, curling out at its tip.
func _pigtail(side: float) -> void:
	var from := TAIL_BELOW_HAT if _under_hat else TAIL
	var rings := [[Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]]
	for step: Array in [[Vector2(0.02, -0.01), 0.032], [Vector2(0.06, -0.07), 0.074], [Vector2(0.075, -0.16), 0.086], [Vector2(0.07, -0.25), 0.066], [Vector2(0.085, -0.32), 0.032]]:
		rings.append([Vector3(side * step[0].x, step[0].y, 0), Vector3(step[1], 0, 0), Vector3(0, 0, step[1])])
	rings.append([Vector3(side * 0.11, -0.36, 0), Vector3.ZERO, Vector3.ZERO])
	_add(Shapes.loft("pigtail%d" % side, rings, 4, 20), func(p: Vector3) -> Vector3: return from * Vector3(side, 1, 1) + p)


# --- Building the mesh ---

func _add(shape: Mesh, place: Callable) -> void:
	var arrays := shape.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = PackedInt32Array(range(points.size())) if arrays[Mesh.ARRAY_INDEX] == null else arrays[Mesh.ARRAY_INDEX]
	var box := shape.get_aabb()
	for i in range(0, order.size(), 3):
		var corners := []
		var tones := []
		for k in 3:
			var p := points[order[i + k]]
			var height := (p.y - box.position.y) / box.size.y
			corners.append(place.call(p))
			tones.append(0.8 + 0.14 * smoothstep(0.1, 0.6, height) + 0.1 * exp(-pow((height - 0.78) / 0.1, 2.0)))
		_triangle(corners, tones)


func _triangle(corners: Array, tones: Array) -> void:
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).length() < 1e-10:
		return
	for k in 3:
		_tool.set_color(Color(tones[k], tones[k] * 0.985, tones[k] * 0.97))
		_tool.add_vertex(corners[k])

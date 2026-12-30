extends MultiMeshInstance3D
## A heap of loose food (fries, carrot rounds, beans) that fills a container.
## Pieces are dropped one by one, and each rests on those already there: so
## the first ones cover the bottom, the next ones pile up, and showing only
## some of them is still a heap. All pieces are drawn in one go.

const CELL := 0.006  # the heap's height is remembered on a grid this fine
const TRIES := 7  # places tried for each piece; it takes the lowest
const PACKED := 0.7  # pieces settle into each other a little
const DOME := 0.03  # how much more willingly they pile up in the middle

static var _made := {}  # what fills them -> its pieces, already piled up

var dome := DOME

var _area: Vector2
var _round := false
var _heights := PackedFloat32Array()
var _columns := 0
var _rows := 0


## `piece`: {"mesh", "turn" (lays it along x), "half" (its half length), "thick", "roll"}, see food.gd.
## `area`: the room inside the container.
func fill(piece: Dictionary, n: int, area: Vector2, is_round := false, seed := 1) -> void:
	var key := [piece.mesh, n, area, is_round, seed]
	if not _made.has(key):
		_made[key] = _pile_up(piece, n, area, is_round, seed)
	multimesh = _same(_made[key])


## Each heap shows its own part of the pile.
static func _same(all: MultiMesh) -> MultiMesh:
	var one := MultiMesh.new()
	one.transform_format = all.transform_format
	one.use_colors = all.use_colors
	one.mesh = all.mesh
	one.instance_count = all.instance_count
	if not all.buffer.is_empty():
		one.buffer = all.buffer
	return one


func _pile_up(piece: Dictionary, n: int, area: Vector2, is_round: bool, seed: int) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var places := places_of(piece, n, area, is_round, rng)
	var top := 0.0
	for place in places:
		top = maxf(top, place.origin.y)
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = true
	all.mesh = piece.mesh
	all.instance_count = n
	for i in n:
		all.set_instance_transform(i, places[i])
		# Deeper pieces are a little darker, and no two are quite the same.
		var light := lerpf(0.8, 1.0, places[i].origin.y / top) + rng.randf_range(-0.05, 0.05)
		all.set_instance_color(i, Color(light, light * 0.985, light * 0.96))
	return all


## Where each of the `n` pieces ends up.
func places_of(piece: Dictionary, n: int, area: Vector2, is_round: bool, rng: RandomNumberGenerator) -> Array[Transform3D]:
	_area = area
	_round = is_round
	_columns = ceili(area.x / CELL) + 1
	_rows = ceili(area.y / CELL) + 1
	_heights.resize(_columns * _rows)
	var places: Array[Transform3D] = []
	for i in n:
		places.append(_drop(piece, rng))
	return places


## How high the pieces are around `at`, once `places_of` has been called.
func height_at(at: Vector2, around: float) -> float:
	var all := 0.0
	for x in range(-2, 3):
		for y in range(-2, 3):
			all += _heights[_cell(at + Vector2(x, y) * around / 2.0)]
	return all / 25.0


## Shows only part of the heap: 0 = empty, 1 = full.
func show_part(part: float) -> void:
	multimesh.visible_instance_count = roundi(multimesh.instance_count * part)


## Finds a low place for one more piece, and raises the heap there.
func _drop(piece: Dictionary, rng: RandomNumberGenerator) -> Transform3D:
	var best := {}
	for i in TRIES:
		var yaw := rng.randf_range(0.0, PI)
		var along: Vector2 = Vector2(cos(yaw), sin(yaw)) * piece.half
		var room: Vector2 = (_area / 2.0 - along.abs() - Vector2.ONE * piece.thick / 2.0).max(Vector2.ZERO)
		var at := Vector2(rng.randf_range(-room.x, room.x), rng.randf_range(-room.y, room.y))
		if _round:
			at = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * maxf(0.0, _area.x / 2.0 - piece.half)
		var rest := _rest(at, along)
		var score: float = rest.y + dome * (at / (_area / 2.0)).length_squared()
		if best.is_empty() or score < best.score:
			best = {"score": score, "at": at, "along": along, "yaw": yaw, "y": rest.y, "slope": rest.slope}
	_raise(best, piece.thick)
	var lean := atan2(best.slope, piece.half)
	var turn: Basis = Basis(Vector3.UP, -best.yaw) * Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, rng.randf_range(-piece.roll, piece.roll)) * piece.turn
	return Transform3D(turn.scaled_local(Vector3.ONE * rng.randf_range(0.88, 1.06)), Vector3(best.at.x, best.y + piece.thick / 2.0, best.at.y))


## How a stick centred on `at` lies: it leans on the highest point under each half.
func _rest(at: Vector2, along: Vector2) -> Dictionary:
	var left := Vector2(-1, -1)  # (place along the stick, height)
	var right := Vector2(1, -1)
	var points: Array[Vector2] = []
	for k in range(-3, 4):
		var t := k / 3.0
		var point := Vector2(t, _heights[_cell(at + along * t)])
		points.append(point)
		if k < 0 and point.y > left.y:
			left = point
		elif k > 0 and point.y > right.y:
			right = point
	var slope := clampf((right.y - left.y) / (right.x - left.x), -along.length() * 0.6, along.length() * 0.6)
	var y := 0.0
	for point in points:
		y = maxf(y, point.y - slope * point.x)
	return {"y": y, "slope": slope}


func _raise(place: Dictionary, thick: float) -> void:
	var across: Vector2 = place.along.orthogonal().normalized() * thick / 2.0
	var steps := ceili(place.along.length() / CELL)
	for k in range(-steps, steps + 1):
		var t := k / float(steps)
		for side: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var cell := _cell(place.at + place.along * t + across * side)
			_heights[cell] = maxf(_heights[cell], place.y + place.slope * t + thick * PACKED)


func _cell(at: Vector2) -> int:
	var c := clampi(roundi((at.x + _area.x / 2.0) / CELL), 0, _columns - 1)
	var r := clampi(roundi((at.y + _area.y / 2.0) / CELL), 0, _rows - 1)
	return r * _columns + c

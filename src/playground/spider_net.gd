extends "res://src/playground/toy.gd"
## The araignée: a mast with ropes all around. Cooks climb on it, up, down and around.

const LOG := Color(0.72, 0.52, 0.34)
const ROPE := Color(0.7, 0.58, 0.4)
const HIGH := 3.0
const WIDE := 1.9
const SIDES := 8
const ROWS := 6
const CLIMB := 1.35  # metres a second
const TOP := 1.75  # the highest their feet go
const OFF := 0.3  # a cook, from the ropes

var _angle := 0.0
var _up := 0.0


func _init() -> void:
	holds = 4
	words = "grimper"


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	for level: Array in [[0.0, 0.5], [0.5, 1.0], [1.0, 1.6], [1.6, 2.4]]:  # it gets narrower
		var wide := _from_mast((level[0] + level[1]) / 2.0) * 1.85
		for turn: float in [0.0, PI / 4.0]:
			_block(Vector3(wide * 0.92, level[1] - level[0], wide * 0.92), Vector3(0, (level[0] + level[1]) / 2.0, 0), turn)


func _knot(i: int, row: int) -> Vector3:
	var a := (i + 0.5) * TAU / SIDES
	var down := row / float(ROWS)
	var out := lerpf(0.07, WIDE, pow(down, 1.12))
	return Vector3(cos(a) * out, lerpf(HIGH - 0.05, 0.06, down), sin(a) * out)


## How far the ropes are from the mast, at this height.
static func _from_mast(high: float) -> float:
	return lerpf(0.07, WIDE, pow(clampf(inverse_lerp(HIGH - 0.05, 0.06, high), 0.0, 1.0), 1.12))


func _build_toy(on: Node3D) -> void:
	Shapes.cylinder(on, 0.075, HIGH + 0.1, Vector3(0, HIGH / 2.0, 0), LOG, "smooth")
	Shapes.sphere(on, 0.13, 0.26, Vector3(0, HIGH + 0.1, 0), Palette.RED, "smooth")
	Shapes.shadow(on, Vector2(0.2, 0.2), Vector3(0, 0.035, 0), 0.25, 0.4, true)
	for i in SIDES:
		for row in ROWS:
			Shapes.rod(on, _knot(i, row), _knot(i, row + 1), 0.022, ROPE, "fabric")
		for row in range(1, ROWS):
			Shapes.rod(on, _knot(i, row), _knot(i + 1, row), 0.017, ROPE, "fabric")
			Shapes.sphere(on, 0.034, 0.068, _knot(i, row), ROPE.darkened(0.25), "smooth")
		Shapes.cylinder(on, 0.07, 0.1, _knot(i, ROWS) * Vector3(1, 0, 1) + Vector3(0, 0.05, 0), LOG.darkened(0.12), "smooth")


func begin(cook: Node3D) -> void:
	var out := look.to_local(cook.global_position)
	_angle = atan2(out.z, out.x)
	_up = 0.12


func carry(cook: Node3D, delta: float, way: Vector2) -> bool:
	_up = clampf(_up - way.y * CLIMB * delta, -0.05, TOP)
	var out := _out_at(_up)
	var turned := -way.x * CLIMB * 0.8 * delta / maxf(out, 0.6)
	_angle += turned
	cook.rotate_y(-turned)
	var to := look.to_global(Vector3(cos(_angle) * out, maxf(0.0, _up), sin(_angle) * out))
	cook.position = cook.position.lerp(to, 1.0 - exp(-16.0 * delta))
	return _up > -0.04  # down on the ground


## Their belly stays clear of the ropes, which come closer to the mast higher up.
func _out_at(high: float) -> float:
	return _from_mast(high + 0.45) + OFF


func way_off(cook: Node3D) -> Vector3:
	var out := Vector3(cook.position.x - global_position.x, 0, cook.position.z - global_position.z).normalized()
	return Vector3(global_position.x, maxf(cook.position.y, 0.05), global_position.z) + out * (_from_mast(0.0) + 0.45 if cook.position.y < 0.6 else maxf(_from_mast(cook.position.y) + 0.45, 0.8))


## Toward the mast.
func facing(cook: Node3D) -> Variant:
	var out := cook.position - global_position
	return Quaternion(Vector3.UP, atan2(out.x, out.z))


func grips(cook: Node3D) -> Array:
	var at := look.to_local(cook.global_position)
	var a := atan2(at.z, at.x)
	var out := []
	for side: float in [1.0, -1.0]:
		var high := at.y + (0.85 if cook.is_local else 0.62) + 0.14 * side * sin(at.y * 5.0)
		var turn := a + side * 0.22 / maxf(0.3, _from_mast(high))
		var far := _from_mast(high)
		out.append(look.to_global(Vector3(cos(turn) * far, high, sin(turn) * far)))
	return out

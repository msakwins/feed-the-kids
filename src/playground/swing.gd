extends "res://src/playground/toy.gd"
## A swing: it goes higher and higher under a cook, in the same way in every game.

const HANGS := 2.28  # height of the bar
const LONG := 1.93
const HIGHEST := 0.85  # radians
const BEAT := 2.3  # radians of its movement in a second
const ROPES := 0.42  # they pass on each side of a cook's head
const SITS := 0.05  # a cook, over the board

var _swing: Node3D
var _high := 0.0
var _phase := 0.0
var _shade: Node3D  # flat on the ground, under the board and who sits on it


func _build_toy(on: Node3D) -> void:
	_swing = Shapes.pivot(on, Vector3(0, HANGS, 0))
	var it := Shapes.pivot(_swing)
	for x: float in [-ROPES, ROPES]:
		Shapes.rod(it, Vector3(x, 0, 0), Vector3(x, -LONG + 0.02, 0), 0.011, Palette.STEEL_DARK)
	Shapes.rbox(it, Vector3(ROPES * 2.0 + 0.06, 0.045, 0.24), Vector3(0, -LONG, 0), Palette.RED, 0.02, "smooth")
	_shade = Shapes.shadow(on, Vector2(0.72, 0.4), Vector3(0, 0.035, 0), 0.22, 0.42, true)


func _process(delta: float) -> void:
	_high = move_toward(_high, 0.0 if riders.is_empty() else HIGHEST, delta * (0.3 if riders.is_empty() else 0.17))
	_phase = _phase + BEAT * delta if _high > 0.0 else 0.0
	_swing.rotation.x = _high * sin(_phase)
	_shade.position.z = -LONG * sin(_swing.rotation.x)


func _seat() -> Vector3:
	return _swing.to_global(Vector3(0, -LONG + SITS, 0))


func begin(cook: Node3D) -> void:
	cook.rotation.y = global_rotation.y + PI  # toward the canteen


## Theirs would tilt and fly with them.
func has_shade() -> bool:
	return true


func carry(cook: Node3D, _delta: float, _way: Vector2) -> bool:
	cook.position = _seat()
	return true


func way_off(_cook: Node3D) -> Vector3:
	return Vector3(0, 0.05, 0) + (global_position + global_basis.z * 0.75) * Vector3(1, 0, 1)


func seat_of(_peer: int) -> Variant:
	return _seat()


## They lean with it.
func facing(_cook: Node3D) -> Variant:
	return _swing.global_basis.get_rotation_quaternion() * Quaternion(Vector3.UP, PI)


## Legs out on the way up in front, folded on the way back.
func kick() -> float:
	return 0.5 - 0.5 * sin(_phase + 0.5) * minf(1.0, _high * 3.0)


func pose_at(_place: Vector3) -> int:
	return SEAT


func grips(_cook: Node3D) -> Array:
	return [_swing.to_global(Vector3(ROPES, -LONG + 0.42, 0)), _swing.to_global(Vector3(-ROPES, -LONG + 0.42, 0))]


func thumbs() -> Array:
	return [_swing.global_basis.y, _swing.global_basis.y]

extends "res://src/playground/toy.gd"
## The tourniquet: up to four cooks stand on it, and it turns faster the longer they stay.

const LOG := Color(0.72, 0.52, 0.34)
const SAND := Color(0.74, 0.62, 0.45)
const FLOOR := 0.22
const FASTEST := 2.6  # radians a second
const STANDS := 0.78  # from the middle
const RAIL := 1.1
const HOLDS_AT := 0.6
const HIGH := 0.72  # of the bars: under the chin

var _disc: Node3D
var _speed := 0.0


func _init() -> void:
	holds = 4


func _build_toy(on: Node3D) -> void:
	Shapes.shadow(on, Vector2(2.6, 2.6), Vector3(0, 0.035, 0), 0.25, 0.2, true)
	_disc = Shapes.pivot(on)
	var it := Shapes.pivot(_disc)
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0, 0.2), Vector2(1.23, 0.2), Vector2(1.28, 0.19), Vector2(1.3, 0.165), Vector2(1.28, 0.13), Vector2(1.2, 0.11), Vector2(0, 0.11)])), Vector3.ZERO, LOG, "smooth")
	for round: Array in [[1.14, 0.2, SAND], [0.74, 0.207, LOG.lightened(0.12)], [0.3, 0.214, LOG]]:
		Shapes.cylinder(it, round[0], 0.03, Vector3(0, round[1], 0), round[2], "smooth")
	Shapes.cylinder(it, 0.055, 0.66, Vector3(0, 0.5, 0), Palette.YELLOW, "smooth")
	Shapes.sphere(it, 0.085, 0.17, Vector3(0, 0.88, 0), Palette.RED, "smooth")
	for i in 6:
		var a := i * TAU / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		Shapes.rod(it, out * RAIL + Vector3(0, 0.2, 0), out * RAIL + Vector3(0, HIGH, 0), 0.027, Palette.YELLOW)
		Shapes.rod(it, out * RAIL + Vector3(0, HIGH, 0), Vector3(0, 0.8, 0) + out * 0.03, 0.027, Palette.YELLOW)
		Shapes.sphere(it, 0.036, 0.072, out * RAIL + Vector3(0, HIGH, 0), Palette.YELLOW, "smooth")


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 0.0 if riders.is_empty() else FASTEST, delta * 0.55)
	_disc.rotation.y = wrapf(_disc.rotation.y + _speed * delta, 0.0, TAU)


## Between two bars.
func _angle_of(peer: int) -> float:
	return (riders.find(peer) * 2 + (1 if riders.find(peer) > 2 else 0) + 0.5) * TAU / 6.0


func _place(peer: int, from_middle: float, high: float, aside := 0.0) -> Vector3:
	var a := _angle_of(peer)
	return _disc.to_global(Vector3(cos(a) * from_middle - sin(a) * aside, high, sin(a) * from_middle + cos(a) * aside))


func carry(cook: Node3D, delta: float, _way: Vector2) -> bool:
	cook.position = _place(cook.peer_id, STANDS, FLOOR)
	cook.rotate_y(_speed * delta)
	return true


func begin(cook: Node3D) -> void:
	cook.rotation.y = _inward(cook.peer_id)


## They face the middle.
func _inward(peer: int) -> float:
	var out := _place(peer, 1.0, 0.0) - global_position
	return atan2(out.x, out.z)


func facing(cook: Node3D) -> Variant:
	return Quaternion(Vector3.UP, _inward(cook.peer_id))


## The bars on both sides.
func grips(cook: Node3D) -> Array:
	if not cook.peer_id in riders:
		return []
	var a := _angle_of(cook.peer_id)
	return [TAU / 12.0, -TAU / 12.0].map(func(aside: float):
		return _disc.to_global(Vector3(cos(a + aside) * HOLDS_AT, lerpf(0.8, HIGH, HOLDS_AT / RAIL) + 0.03, sin(a + aside) * HOLDS_AT)))


func way_off(cook: Node3D) -> Vector3:
	var out := cook.position - global_position
	out.y = 0.0
	return Vector3(global_position.x, 0.05, global_position.z) + out.normalized() * 1.8


func seat_of(peer: int) -> Variant:
	return _place(peer, STANDS, FLOOR) if peer in riders else null

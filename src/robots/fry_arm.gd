extends Node3D
## The arm on the fryer: it lifts the baskets out of the oil as soon as they are done, one after the
## other, so that nothing burns. fryer.gd says where its hand goes.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Robot = preload("res://src/robots/robot.gd")

const FOOT := 0.14  # height of the shoulder
const LONG := [0.4, 0.34]  # upper arm, forearm
const REST := Vector3(0, 0.6, -0.08)

var goal := REST  # of the hand
var _hand := REST
var _turning: Node3D
var _joints: Array[Node3D] = []
var level := 0:  # how many times it was improved
	set(to):
		level = to
		for i in _extras.size():
			_extras[i].visible = level > (0 if i == 0 else 1)
var _extras: Array[Node3D] = []
var _claw: Node3D


func _ready() -> void:
	Shapes.cylinder(self, 0.075, 0.03, Vector3(0, 0.015, 0), Palette.DARK)
	_turning = Shapes.pivot(self)
	Shapes.cylinder(_turning, 0.058, 0.09, Vector3(0, 0.07, 0), Robot.TEAL)
	Shapes.sphere(_turning, 0.052, 0.104, Vector3(0, FOOT, 0), Palette.YELLOW, "smooth")
	for i in 2:
		var joint := Shapes.pivot(_turning)
		Shapes.cylinder(joint, 0.034 - i * 0.005, LONG[i], Vector3(0, LONG[i] / 2.0, 0), Robot.BODY)
		Shapes.sphere(joint, 0.046 - i * 0.006, 0.092 - i * 0.012, Vector3(0, LONG[i], 0), Palette.YELLOW if i == 0 else Robot.TEAL, "smooth")
		_joints.append(joint)
	_extras = [
		Shapes.cylinder(_joints[0], 0.038, 0.035, Vector3(0, 0.24, 0), Robot.ORANGE, "smooth"),
		Shapes.cylinder(_joints[0], 0.038, 0.035, Vector3(0, 0.17, 0), Robot.ORANGE, "smooth"),
		Shapes.sphere(_joints[0], 0.049, 0.098, Vector3(0, LONG[0], 0), Robot.ORANGE, "smooth"),
		Shapes.cylinder(_joints[1], 0.033, 0.03, Vector3(0, 0.17, 0), Robot.ORANGE, "smooth"),
	]
	level = level
	_claw = Shapes.pivot(_turning)
	for x: float in [-1.0, 1.0]:
		Shapes.rbox(_claw, Vector3(0.018, 0.085, 0.026), Vector3(x * 0.034, -0.055, 0), Palette.DARK, 0.007)
	Shapes.rbox(_claw, Vector3(0.09, 0.02, 0.03), Vector3(0, -0.02, 0), Palette.DARK, 0.008)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_hand = _hand.lerp(goal, 1.0 - exp(-7.0 * delta))
	_bend()


## Two bones from the shoulder to the hand, elbow up.
func _bend() -> void:
	_turning.rotation.y = atan2(-_hand.x, -_hand.z)
	var flat := Vector2(Vector2(_hand.x, _hand.z).length(), _hand.y - FOOT)
	var far := clampf(flat.length(), 0.08, LONG[0] + LONG[1] - 0.01)
	var rise := flat.angle()
	var shoulder := rise + acos(clampf((LONG[0] * LONG[0] + far * far - LONG[1] * LONG[1]) / (2.0 * LONG[0] * far), -1.0, 1.0))
	var elbow := Vector2.from_angle(shoulder) * LONG[0]
	var wrist := Vector2.from_angle(rise) * far
	_place(_joints[0], Vector2.ZERO, elbow)
	_place(_joints[1], elbow, wrist)
	_claw.position = Vector3(0, FOOT + wrist.y, -wrist.x)


func _place(bone: Node3D, from: Vector2, to: Vector2) -> void:
	bone.position = Vector3(0, FOOT + from.y, -from.x)
	bone.quaternion = Quaternion(Vector3.UP, Vector3(0, to.y - from.y, from.x - to.x).normalized())

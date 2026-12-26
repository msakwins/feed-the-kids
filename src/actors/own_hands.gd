extends Node3D
## The local cook's own arms, on the bar of a trolley or on what is carried: they reach for it, stay on
## it, and come back once it is let go.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const Materials = preload("res://src/art/materials.gd")
const CookArm = preload("res://src/actors/cook_arm.gd")
const CookClothes = preload("res://src/actors/cook_clothes.gd")

const ELBOW := Vector3(0.33, 1.12, 0.02)  # from the cook's feet: on a bar
const LOW_ELBOW := Vector3(0.33, 0.78, -0.3)  # what they carry: under the hands, or the arms look long
const LONE_ELBOW := Vector3(0.4, 0.78, -0.3)  # when one hand is enough
const REST := Vector3(0.3, 0.85, -0.12)  # where a hand comes from and goes back to
const TIME := 0.22
const FAR := 1.4  # from their feet, or from their eyes
const EYES := 1.48

var look := {}  # the cook's, see cook_look.gd
var _arms: Array[Node3D] = []
var _wrists: Array[Node3D] = []
var _bar := []  # held last
var _thumbs := []  # which way the thumbs point there
var open := [false, false]  # hands that lie flat instead
var line := Vector3.ZERO  # in the world: the right forearm lies along it, for a tool that goes that way
var _line := 0.0  # how much it does
var _way := Vector3.FORWARD  # the last one, seen from the cook
var from_eyes := false  # they go with the view, and not with the feet
var _grip := 0.0  # 0 = arms down, 1 = on the bar


func _ready() -> void:
	var wears := CookClothes.of(look)
	var sleeve: Color = wears.get("sleeve", Palette.COTTON)
	for i in 2:
		var arm := Shapes.pivot(self)
		var forearm := Shapes.pivot(arm)
		forearm.rotation.x = PI / 2.0  # arms hang toward -y, this one points to -z
		Shapes.cylinder(forearm, 0.066, 0.9, Vector3(0, 0.42, 0), sleeve, wears.get("weave", "fabric"))
		_wrists.append(CookArm.lower(forearm, -1.0 if i == 0 else 1.0, sleeve, wears.get("cuff", CookLook.color(look)), CookLook.skin(look), wears))
		_arms.append(arm)
	if from_eyes:
		Materials.hold_near(self)
	visible = false


## `bar`: the two places to hold, in the world, `null` for a hand that is busy; none = let go.
## `thumbs`: which way they point; none = toward each other.
func follow(delta: float, bar: Array, thumbs := []) -> void:
	if not bar.is_empty():
		_bar = bar
		_thumbs = thumbs
	_line = move_toward(_line, 0.0 if line == Vector3.ZERO else 1.0, delta / 0.3)
	if line != Vector3.ZERO:
		_way = Basis(Vector3.UP, global_rotation.y).inverse() * line
	_grip = move_toward(_grip, 1.0 if not bar.is_empty() else 0.0, delta / TIME)
	if bar.is_empty() and _grip > 0.0 and _bar.any(func(at): return at != null and to_local(at).length() > FAR):
		_grip = 0.0  # already too far to let go of it slowly
	visible = _grip > 0.0
	if not visible:
		return
	var share := smoothstep(0.0, 1.0, _grip)
	for i in 2:
		_arms[i].visible = _bar[i] != null
		if _bar[i] == null:
			continue
		var mirror := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
		var feet := Vector3(0, -EYES if from_eyes else 0.0, 0)
		var elbow := (ELBOW if not from_eyes else LONE_ELBOW if _bar[1 - i] == null else LOW_ELBOW) * mirror + feet
		var hand := (REST * mirror + feet).lerp(to_local(_bar[i]), share)
		hand.y += 0.07 * sin(share * PI)  # over the bar, then down on it
		if i == 1 and _line > 0.0:
			var way := _way * Vector3(1, 0, 1)
			elbow = elbow.lerp(Vector3(hand.x, elbow.y, hand.z) - way.normalized() * 0.4, smoothstep(0.0, 1.0, _line))
		if from_eyes:  # below and behind the hand, also when it goes down: or it comes up in the view
			elbow.y = minf(elbow.y, hand.y - 0.1)
			elbow.z = maxf(elbow.z, hand.z + 0.16)
		var side := mirror.x
		var there := global_basis.inverse()
		var inward: Vector3 = Vector3.ZERO if _bar[1 - i] == null else (there * (_bar[1 - i] - _bar[i])).normalized()
		var thumb: Vector3 = inward if _thumbs.is_empty() else (there * _thumbs[i]).normalized()
		var turned := Quaternion(Vector3.UP, side * CookArm.TURNED)
		var forearm := Basis()
		for again in 8:  # how the wrist turns depends on the arm, and the arm on where that brings the hand
			var held := CookArm.inside(turned, side)
			forearm = Basis.looking_at(hand - elbow) * Basis(Vector3.RIGHT, PI / 2.0)
			forearm = Basis(Quaternion((forearm * held).normalized(), (hand - elbow).normalized())) * forearm
			if again < 7:
				turned = turned.slerp(CookArm.grasp(forearm, thumb, inward, side), 0.8)
		_wrists[i].quaternion = Quaternion(Vector3.UP, side * CookArm.TURNED).slerp(turned, share)
		CookArm.close(_wrists[i], share > 0.6 and not open[i])
		_arms[i].basis = forearm * Basis(Vector3.RIGHT, -PI / 2.0)
		_arms[i].position = hand - forearm * CookArm.inside(_wrists[i].quaternion, side)

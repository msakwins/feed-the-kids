extends Node3D
## The local cook's own arms, on the bar of a trolley or on what is carried. In their view each is an upper arm, an
## elbow and a forearm that keep their length: when a hand goes farther, the shoulder follows.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const Materials = preload("res://src/art/materials.gd")
const CookArm = preload("res://src/actors/cook_arm.gd")
const CookClothes = preload("res://src/actors/cook_clothes.gd")

const ELBOW := Vector3(0.33, 1.12, 0.02)  # from the cook's feet: on a bar
const SHOULDER := Vector3(0.3, -0.42, 0.0)  # from the eyes, out of the view
const BENT := 0.36  # from there to the hand: the elbow is always a little bent
const DROPS := Vector3(0.45, -1.0, 0.35)  # which way it goes
const REST := Vector3(0.3, 0.85, -0.12)  # where a hand comes from and goes back to
const TIME := 0.14
const FAR := 1.4  # from their feet, or from their eyes
const EYES := 1.48
const LONG := 0.9  # of a sleeve, out of the view

var look := {}  # the cook's, see cook_look.gd
var _arms: Array[Node3D] = []
var _wrists: Array[Node3D] = []
var _uppers: Array[Node3D] = []
var _bar := []  # held last
var _thumbs := []  # which way the thumbs point there
var open := [false, false]  # hands that lie flat instead
var from_eyes := false  # they go with the view, and not with the feet
var _grip := 0.0  # 0 = arms down, 1 = on the bar


func _ready() -> void:
	var wears := CookClothes.of(look)
	var sleeve: Color = wears.get("sleeve", Palette.COTTON)
	for i in 2:
		var arm := Shapes.pivot(self)
		var forearm := Shapes.pivot(arm)
		forearm.rotation.x = PI / 2.0  # arms hang toward -y, this one points to -z
		if from_eyes:
			var upper := Shapes.pivot(self)
			CookArm.upper(upper, sleeve, wears, LONG)
			_uppers.append(upper)
		else:
			Shapes.cylinder(forearm, 0.066, LONG, Vector3(0, 0.42, 0), sleeve, wears.get("weave", "fabric"))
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
	_grip = move_toward(_grip, 1.0 if not bar.is_empty() else 0.0, delta / TIME)
	if bar.is_empty() and _grip > 0.0 and _bar.any(func(at): return at != null and to_local(at).length() > FAR):
		_grip = 0.0  # already too far to let go of it slowly
	visible = _grip > 0.0
	if not visible:
		return
	var share := smoothstep(0.0, 1.0, _grip)
	for i in 2:
		_arms[i].visible = _bar[i] != null
		if from_eyes:
			_uppers[i].visible = _bar[i] != null
		if _bar[i] == null:
			continue
		var mirror := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
		var feet := Vector3(0, -EYES if from_eyes else 0.0, 0)
		var hand := (REST * mirror + feet).lerp(to_local(_bar[i]), share)
		hand.y += 0.07 * sin(share * PI)  # over the bar, then down on it
		var shoulder := _shoulder(i, hand, mirror) if from_eyes else Vector3.ZERO
		var elbow := _elbow(i, shoulder, hand, mirror) if from_eyes else ELBOW * mirror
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
		if from_eyes:
			var bend := _arms[i].position
			var up := (shoulder - bend).normalized()
			_uppers[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), bend + up * CookArm.UPPER)


## It comes along when the hand is far, and stays lower than the hand and behind it.
func _shoulder(i: int, hand: Vector3, mirror: Vector3) -> Vector3:
	var at := SHOULDER * mirror
	at.y = minf(at.y, hand.y - 0.12)
	return hand + (at - hand).normalized() * BENT


## Where the elbow is, between the two.
func _elbow(i: int, shoulder: Vector3, hand: Vector3, mirror: Vector3) -> Vector3:
	var way := (shoulder - hand) / BENT
	var along := (BENT * BENT + CookArm.LOWER * CookArm.LOWER - CookArm.UPPER * CookArm.UPPER) / (2.0 * BENT)
	var out := DROPS * mirror
	out = (out - way * out.dot(way)).normalized()
	return hand + way * along + out * sqrt(maxf(0.0, CookArm.LOWER * CookArm.LOWER - along * along))

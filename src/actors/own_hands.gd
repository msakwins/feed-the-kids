extends Node3D
## The local cook's own arms, on the bar of a trolley or on what is carried. In their view each is an upper arm, an
## elbow and a forearm that keep their length: when a hand goes farther, the shoulder follows.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const Materials = preload("res://src/art/materials.gd")
const Lighting = preload("res://src/world/lighting.gd")
const CookArm = preload("res://src/actors/cook_arm.gd")
const CookClothes = preload("res://src/actors/cook_clothes.gd")

const ON_BAR := Vector3(0.36, 1.08, 0.12)  # the shoulder on a trolley or a scooter, from the cook's feet…
const BEHIND_BAR := Vector3(0.26, 0.6, -0.02)  # …the same on a trolley: straight from the body, and soon out of the view
const BENDS := 0.13  # …and how far the elbow is out of the straight line to it
const ELBOW_OUT := Vector3(1.0, -0.4, 0.0)  # which way
const SHOULDER := Vector3(0.3, -0.42, 0.0)  # from the eyes, out of the view
const BENT := 0.36  # from there to the hand: the elbow is always a little bent
const DROPS := Vector3(0.45, -1.0, 0.35)  # which way it goes
const REST := Vector3(0.3, 0.85, -0.12)  # where a hand comes from and goes back to
const TIME := 0.14
const EYES := 1.48
const SLIM := Vector3(0.78, 1.0, 0.78)  # their sleeves, which are close to the eyes and to what is held
const BODY := Vector3(0.25, -0.56, 0.05)  # the shoulders they come from when they hold something, as wide apart as a body: closer hands come inward
const TILTS := 0.6  # how much the palms under a plate look at each other
const ROUND_UP := 0.765  # how much the palms on a round dish look up…
const FLAT_UP := 1.897  # …more of it under a thin board…
const HOLDS_UP := 0.45  # how much the palms on the sides of a dish look up, too
const GOES_ON := 0.7  # how much an arm goes straight on after its elbow
const LONG := 0.9  # of a sleeve, out of the view

var look := {}  # the cook's, see cook_look.gd
var _arms: Array[Node3D] = []
var _wrists: Array[Node3D] = []
var _uppers: Array[Node3D] = []
var _bar := []  # held last, as seen from here: hands that let go come along with the cook
var _thumbs := []  # which way the thumbs point there, the same
var open := [false, false]  # hands that lie flat instead
var under := Vector3.ZERO  # what is over the plate they hold; zero = no plate. Their thumbs are then where the fingers point
var sides := false  # against the sides of a crate, thumbs over its edge: their thumbs say where the fingers point then, too
var is_round := false  # …of a round one, that their fingers follow
var is_flat := false  # …on a thin board
var holds_dish := false  # …of a wide dish, which is a little on their fingers
var along := false  # on a handle that goes on from their forearm
var from_eyes := false  # they go with the view, and not with the feet
var _grip := 0.0  # 0 = arms down, 1 = on the bar


func _ready() -> void:
	var wears := CookClothes.of(look)
	var sleeve: Color = wears.get("sleeve", Palette.COTTON)
	for i in 2:
		var arm := Shapes.pivot(self)
		var forearm := Shapes.pivot(arm)
		forearm.rotation.x = PI / 2.0  # arms hang toward -y, this one points to -z
		var upper := Shapes.pivot(self)
		CookArm.upper(upper, sleeve, wears, LONG)
		_uppers.append(upper)
		_wrists.append(CookArm.lower(forearm, -1.0 if i == 0 else 1.0, sleeve, wears.get("cuff", CookLook.color(look)), CookLook.skin(look), wears))
		for part in forearm.get_children() + upper.get_children():
			if part != _wrists[-1] and not part.has_meta("hand"):
				part.scale = SLIM
		_arms.append(arm)
	if from_eyes:
		Materials.hold_near(self)
	Lighting.light_evenly(self)
	Lighting.put_in(self, Lighting.HANDS)
	visible = false


## `bar`: the two places to hold, in the world, `null` for a hand that is busy; none = let go.
## `thumbs`: which way they point; none = toward each other.
func follow(delta: float, bar: Array, thumbs := []) -> void:
	var there := global_basis.inverse()
	if not bar.is_empty():
		_bar = bar.map(func(at): return null if at == null else to_local(at))
		_thumbs = thumbs.map(func(way): return there * way)
	_grip = move_toward(_grip, 1.0 if not bar.is_empty() else 0.0, delta / TIME)
	visible = _grip > 0.0
	if not visible:
		return
	var share := smoothstep(0.0, 1.0, _grip)
	for i in 2:
		_arms[i].visible = _bar[i] != null
		_uppers[i].visible = _bar[i] != null
		if _bar[i] == null:
			continue
		var mirror := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
		var rolls: bool = not from_eyes and _thumbs.is_empty()
		var feet := Vector3(0, -EYES if from_eyes else 0.0, 0)
		var hand := (REST * mirror + feet).lerp(_bar[i], share)
		hand.y += 0.07 * sin(share * PI)  # over the bar, then down on it
		var shoulder := _shoulder(i, hand, mirror) if from_eyes else (BEHIND_BAR if rolls else ON_BAR) * mirror
		var elbow := _elbow(i, shoulder, hand, mirror) if from_eyes else _elbow_on_bar(shoulder, hand, mirror)
		var side := mirror.x
		var inward: Vector3 = Vector3.ZERO if _bar[1 - i] == null else (_bar[1 - i] - _bar[i]).normalized()
		var thumb: Vector3 = inward if _thumbs.is_empty() else _thumbs[i].normalized()
		var turned := Quaternion(Vector3.UP, side * CookArm.TURNED)
		var forearm := Basis()
		var plate: bool = (under != Vector3.ZERO or sides) and not along and not open[i]
		var over := (there * under).normalized()
		if sides:  # what they hold is between them
			over = inward + (over * (FLAT_UP if is_flat else ROUND_UP if is_round else HOLDS_UP) if holds_dish else Vector3.ZERO)
			over = (over - thumb * over.dot(thumb)).normalized()
		elif plate:
			over += inward * TILTS
			over = (over - thumb * over.dot(thumb)).normalized()
		var place := CookArm.RIM if plate else CookArm.PAN if along else CookArm.ROUND
		if from_eyes and (plate or along):
			elbow = elbow.lerp(hand - (hand - BODY * mirror).normalized() * CookArm.LOWER, share)
		if rolls:
			elbow = hand - (hand - shoulder).normalized() * CookArm.LOWER
		for again in 8:  # how the wrist turns depends on the arm, and the arm on where that brings the hand
			var held := CookArm.inside(turned, side, place)
			forearm = Basis.looking_at(hand - elbow) * Basis(Vector3.RIGHT, PI / 2.0)
			forearm = Basis(Quaternion((forearm * held).normalized(), (hand - elbow).normalized())) * forearm
			if again < 7:
				turned = turned.slerp(CookArm.palm_up(forearm, thumb, over, side) if plate else CookArm.along(forearm, thumb, there * under) if along else CookArm.grasp(forearm, thumb, inward, side), 0.8)
		_wrists[i].quaternion = Quaternion(Vector3.UP, side * CookArm.TURNED).slerp(turned, share)
		CookArm.close(_wrists[i], share > 0.6 and not open[i])
		CookArm.on_handle(_wrists[i], side, along)
		if plate and share > 0.6:
			CookArm.pinch(_wrists[i], side, is_round)
		_arms[i].basis = forearm * Basis(Vector3.RIGHT, -PI / 2.0)
		_arms[i].position = hand - forearm * CookArm.inside(_wrists[i].quaternion, side, place)
		var bend := _arms[i].position
		var up := (shoulder - bend).normalized()
		if from_eyes or rolls:
			up = up.slerp(-(_arms[i].basis * Vector3.FORWARD), GOES_ON * share)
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


## A forearm away from the bar, out and down a little; the sleeve goes on from there to the shoulder.
func _elbow_on_bar(shoulder: Vector3, hand: Vector3, mirror: Vector3) -> Vector3:
	var way := (shoulder - hand).normalized()
	var out := ELBOW_OUT * mirror
	out = (out - way * out.dot(way)).normalized()
	return hand + way * sqrt(CookArm.LOWER * CookArm.LOWER - BENDS * BENDS) + out * BENDS

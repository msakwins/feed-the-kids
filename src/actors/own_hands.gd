extends Node3D
## The local cook's own arms, on the bar of a trolley or on what is carried: they reach for it, stay on
## it, and come back once it is let go.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const Materials = preload("res://src/art/materials.gd")
const CookArm = preload("res://src/actors/cook_arm.gd")
const CookClothes = preload("res://src/actors/cook_clothes.gd")

const ELBOW := Vector3(0.33, 1.12, 0.02)  # from the cook's feet
const REST := Vector3(0.3, 0.85, -0.12)  # where a hand comes from and goes back to
const TIME := 0.22
const EYES := 1.48

var look := {}  # the cook's, see cook_look.gd
var _arms: Array[Node3D] = []
var _bar := []  # held last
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
		CookArm.lower(forearm, -1.0 if i == 0 else 1.0, sleeve, wears.get("cuff", CookLook.color(look)), CookLook.skin(look), wears)
		_arms.append(arm)
	if from_eyes:
		Materials.hold_near(self)
	visible = false


## `bar`: the two places to hold, in the world, `null` for a hand that is busy; none = let go.
func follow(delta: float, bar: Array) -> void:
	if not bar.is_empty():
		_bar = bar
	_grip = move_toward(_grip, 1.0 if not bar.is_empty() else 0.0, delta / TIME)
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
		var elbow := ELBOW * mirror + feet
		var hand := (REST * mirror + feet).lerp(to_local(_bar[i]) + Vector3(0, 0.03, 0), share)
		hand.y += 0.07 * sin(share * PI)  # over the bar, then down on it
		_arms[i].basis = Basis.looking_at(hand - elbow)
		_arms[i].position = hand + _arms[i].basis.z * CookArm.LOWER

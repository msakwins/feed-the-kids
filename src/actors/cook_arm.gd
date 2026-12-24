extends RefCounted
## The pieces of a cook's arm, hanging from a joint toward -y. The same on
## friends' cooks and on the arms the local cook sees.

const Shapes = preload("res://src/art/shapes.gd")

const UPPER := 0.175  # shoulder to elbow
const LOWER := 0.205  # elbow to the middle of the hand
## The top of the sleeve, from the shoulder down: [radius, height].
const CAP := [Vector2(0, 0.07), Vector2(0.028, 0.063), Vector2(0.053, 0.043), Vector2(0.071, 0.01), Vector2(0.08, -0.03), Vector2(0.079, -0.08)]


## The sleeve from the shoulder to the elbow: full at the top, like a jacket's.
## `wears`: what an outfit says about its sleeves (cook_clothes.gd).
static func upper(parent: Node3D, sleeve: Color, wears := {}) -> void:
	_rings(parent, wears, [[0.0, 0.0745], [-0.052, 0.0805], [-0.104, 0.0785], [-0.156, 0.0725]])
	if wears.has("side"):  # two lines down the side
		for z: float in [-0.017, 0.017]:
			for x: float in [-1.0, 1.0]:
				var line := Shapes.rbox(parent, Vector3(0.006, 0.17, 0.013), Vector3(x * 0.08, -0.085, z), wears.side, 0.003, "fabric")
				line.rotation.z = x * -0.11
	Shapes.part(parent, Shapes.lathe(PackedVector2Array(CAP + [Vector2(0.073, -0.14), Vector2(0.069, -UPPER), Vector2(0.05, -UPPER - 0.045), Vector2(0, -UPPER - 0.064)]), 32), Vector3.ZERO, sleeve, wears.get("weave", "fabric"))


## From the elbow: the sleeve, its turned-up cuff, the wrist and the hand.
## `side`: -1 or 1, where the thumb is not.
static func lower(parent: Node3D, side: float, sleeve: Color, cuff: Color, skin: Color, wears := {}) -> void:
	_rings(parent, wears, [[-0.03, 0.0695], [-0.076, 0.0665]])
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, 0.066), Vector2(0.045, 0.052), Vector2(0.067, 0.015), Vector2(0.069, -0.02),
		Vector2(0.065, -0.07), Vector2(0.063, -0.115), Vector2(0, -0.118)]), 32), Vector3.ZERO, sleeve, wears.get("weave", "fabric"))
	if wears.has("fur"):
		Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, -0.074), Vector2(0.066, -0.078), Vector2(0.086, -0.092), Vector2(0.093, -0.112),
			Vector2(0.086, -0.133), Vector2(0.066, -0.145), Vector2(0, -0.146)]), 60, 11, 0.03), Vector3.ZERO, cuff, "fleece")
	else:
		Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, -0.09), Vector2(0.066, -0.092), Vector2(0.074, -0.1), Vector2(0.075, -0.122),
			Vector2(0.071, -0.133), Vector2(0.058, -0.134), Vector2(0, -0.126)]), 32), Vector3.ZERO, cuff, wears.get("weave", "fabric"))
	Shapes.cylinder(parent, 0.04, 0.05, Vector3(0, -0.145, 0), skin)
	hand(parent, Vector3(0, -LOWER, 0), side, skin)


## Stripes around a sleeve: [height, radius] of each.
static func _rings(parent: Node3D, wears: Dictionary, places: Array) -> void:
	for at: Array in places if wears.has("rings") else []:
		Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(at[1] - 0.012, at[0] + 0.01), Vector2(at[1] - 0.0005, at[0] + 0.01),
			Vector2(at[1], at[0]), Vector2(at[1] - 0.0005, at[0] - 0.01), Vector2(at[1] - 0.012, at[0] - 0.01)]), 32), Vector3.ZERO, wears.rings, "fabric")


## A soft mitten of a hand: palm, three fingers that curl forward, a thumb.
static func hand(parent: Node3D, at: Vector3, side: float, skin: Color) -> void:
	var palm := Shapes.pivot(parent, at)
	Shapes.sphere(palm, 0.5, 1.0, Vector3(0, 0.008, 0), skin).scale = Vector3(0.078, 0.108, 0.104)
	for i in 3:
		var finger := Shapes.sphere(palm, 0.5, 1.0, Vector3(0, -0.038 + absf(i - 1) * 0.004, -0.031 + i * 0.03), skin)
		finger.scale = Vector3(0.052, 0.062, 0.036)
	var thumb := Shapes.sphere(palm, 0.5, 1.0, Vector3(-side * 0.026, 0.004, -0.046), skin)
	thumb.scale = Vector3(0.036, 0.066, 0.038)
	thumb.rotation = Vector3(0.55, 0, 0)

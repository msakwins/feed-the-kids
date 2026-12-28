extends RefCounted
## A folded kraft bag for a picnic, with pictures of what is in it on its label, facing +z.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Fittings = preload("res://src/art/fittings.gd")
const Items = preload("res://src/game/items.gd")

const KRAFT := Color(0.86, 0.68, 0.47)
const HIGH := 0.235
const HALF := Vector2(0.088, 0.056)  # of its width and its depth
## [height, half width, half depth], from the bottom up.
const LEVELS := [[-HIGH, 0.0, 0.0], [-HIGH, 0.082, 0.05], [-HIGH + 0.006, 0.088, 0.055], [-0.1, 0.09, HALF.y], [-0.05, 0.089, 0.036], [-0.02, 0.088, 0.016], [0.0, 0.088, 0.012], [0.0, 0.0, 0.0]]
const LABEL := 0.105
const PICTURE := 0.085
const MOST := 2  # pictures


## Its top is at y = 0. No label while it is empty.
static func build(parent: Node, foods: Array) -> Node3D:
	var it := Shapes.pivot(parent)
	Shapes.part(it, Shapes.sack("lunch_bag", LEVELS, 6.0, 0.05), Vector3.ZERO, KRAFT, "fabric")
	Shapes.rbox(it, Vector3(0.184, 0.04, 0.034), Vector3(0, -0.018, 0.004), KRAFT.darkened(0.08), 0.01, "fabric")  # folded over
	var shown := foods.slice(0, MOST)
	if shown.is_empty():
		return it
	var label := Shapes.pivot(it, Vector3(0, -0.135, HALF.y + 0.0015))
	label.rotation.y = PI
	Shapes.rbox(label, Vector3(LABEL if shown.size() == 1 else LABEL * 1.35, LABEL if shown.size() == 1 else LABEL * 0.8, 0.004), Vector3.ZERO, Palette.COTTON, 0.03)
	var px := PICTURE if shown.size() == 1 else PICTURE * 0.72
	for i in shown.size():
		Fittings.picture(label, Items.icon_of_food(shown[i]), Vector3(((shown.size() - 1) / 2.0 - i) * px * 1.05, 0, -0.005), px)
	return it


## Flat, one on the other, ready to be opened. `at`: under the lowest one.
static func pile(parent: Node, at: Vector3, n: int) -> void:
	for i in n:
		var one := Shapes.rbox(parent, Vector3(0.18, 0.007, 0.25), at + Vector3(sin(i * 2.4) * 0.004, 0.0035 + i * 0.0072, cos(i * 1.7) * 0.004), KRAFT.darkened(0.05 if i % 2 == 0 else 0.0), 0.003, "fabric")
		one.rotation.y = sin(i * 3.1) * 0.03
		if i == n - 1:  # the bottom, folded flat on it
			Shapes.rbox(one, Vector3(0.176, 0.003, 0.07), Vector3(0, 0.0045, -0.085), KRAFT.darkened(0.1), 0.001, "fabric")

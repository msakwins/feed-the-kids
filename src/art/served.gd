extends RefCounted
## What is left in a big dish once kids are served: half of it, then one helping.

const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const BigDish = preload("res://src/art/big_dish.gd")
const GratinDish = preload("res://src/art/gratin_dish.gd")
const Food = preload("res://src/art/food.gd")

const LAST := 1.1  # the last helping, next to those on plates


## `room`: the inside of the tray, its floor at `pos`. `half`: how many helpings fill half of it as BigDish counts them, cut straight.
static func in_tray(parent: Node, pos: Vector3, kind: String, room: Vector2, high: float, half: int, is_last: bool) -> Node3D:
	var all := Shapes.pivot(parent, pos)
	if is_last:
		Settle.copy(all, Vector3.ZERO, "left|%s" % kind, func(to: Node3D) -> void:
			var one := Shapes.pivot(to, Vector3(-room.x / 4.0, 0, 0))
			one.scale = Vector3.ONE * LAST
			Food.helping(one, Vector3.ZERO, kind))
	else:
		BigDish.new().fill(all, Vector3(-room.x / 4.0, 0, 0), kind, Vector2(room.x / 2.0, room.y), half, high)
	return all


## The same for a gratin, with its dish: `n` squares are left, those on the left side.
static func gratin(parent: Node, pos: Vector3, kind: String, size: Vector2, n: int) -> Node3D:
	var all := Shapes.pivot(parent, pos)
	Settle.copy(all, Vector3.ZERO, "left|%s|%d" % [kind, n], func(to: Node3D) -> void:
		GratinDish.build(to, size)
		var room := size - Vector2.ONE * GratinDish.INSET * 2.0
		for i in n:
			Food.portion(to, Vector3((int(i / 2.0) + 0.5) / 4.0 - 0.5, 0, (i % 2 + 0.5) / 2.0 - 0.5) * Vector3(room.x, 0, room.y) + Vector3(0, 0.0125, 0), kind, room / Vector2(4, 2) * 0.98))
	return all

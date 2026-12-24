extends StaticBody3D
## The rail with its utensils, or the shelf above the sink. It stays where it is, but has styles
## (kitchenware.gd): players choose one with the crosshair on it, while the kitchen is being arranged.

const Shapes = preload("res://src/art/shapes.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Kitchenware = preload("res://src/art/kitchenware.gd")

const STYLES := Kitchenware.STYLES
const TARGETS := {"rail": [Vector3(2.8, 0.62, 0.04), Vector3(0, -0.24, -0.02)], "shelf": [Vector3(1.75, 0.5, 0.27), Vector3(0, 0.02, -0.145)]}  # size and middle

var kind := ""
var _things: Node3D


func setup(what: String) -> void:
	kind = what
	Blocks.shape(self, TARGETS[kind][0])
	get_child(0).position = TARGETS[kind][1]
	set_style(0)


func set_style(style: int) -> void:
	if _things != null:
		_things.free()
	_things = Shapes.pivot(self)
	if kind == "rail":
		Kitchenware.rail(_things, style)
	else:
		Kitchenware.shelf(_things, style)

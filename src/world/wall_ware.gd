extends StaticBody3D
## The shelf above the sink. It has styles
## (kitchenware.gd): players choose one with the crosshair on it, while the kitchen is being arranged.

const Shapes = preload("res://src/art/shapes.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Kitchenware = preload("res://src/art/kitchenware.gd")

const STYLES := Kitchenware.STYLES
const SIZE := Vector3(1.75, 0.5, 0.27)
const MIDDLE := Vector3(0, 0.02, -0.145)

var kind := "shelf"  # its name in layout.gd
var _things: Node3D


func _init() -> void:
	Blocks.shape(self, SIZE)
	get_child(0).position = MIDDLE
	set_style(0)


func set_style(style: int) -> void:
	if _things != null:
		_things.free()
	_things = Shapes.pivot(self)
	Kitchenware.shelf(_things, style)

extends "res://src/world/work_counter.gd"
## Wooden shelves in the kitchen, for what is prepared ahead: places to put things
## down on several levels. Same furniture as in the stock room (woodwork.gd).

const Woodwork = preload("res://src/art/woodwork.gd")
const STYLES := Woodwork.STYLES

const LEVELS := [0.36, 0.74, 1.12]  # above the floor
const THICK := 0.04

var kind := "ready"  # for its style, see layout.gd
var _size: Vector3
var _wood: Node3D


## `n`: spots on each level.
func build(size: Vector3, pos: Vector3, n: int) -> void:
	_size = size
	position = pos
	rotation.y = PI  # they face the kitchen
	for y: float in LEVELS:
		_solid(Vector3(size.x, THICK, size.z), Vector3(0, y - size.y / 2.0, 0))
		for i in n:
			_spots.append(Vector3((size.x - 0.12) * ((i + 0.5) / n - 0.5), y - size.y / 2.0 + THICK / 2.0 + 0.002, 0))
	_solid(Vector3(size.x, size.y, 0.03), Vector3(0, 0, size.z / 2.0 - 0.015))
	Shapes.shadow(self, Vector2(size.x, size.z), Vector3(0, Blocks.KITCHEN_FLOOR - size.y / 2.0, 0), 0.15, 0.4)
	set_style(0)


## Boards only: the crosshair reaches what lies between them.
func _solid(size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	add_child(shape)


func set_style(style: int) -> void:
	if _wood != null:
		_wood.free()
	_wood = Shapes.pivot(self)
	Woodwork.shelves(_wood, style, _size, LEVELS.map(func(y): return y - _size.y / 2.0))

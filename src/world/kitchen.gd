extends Node3D
## Kitchen decor around the stations: sink, shelves.

const Shapes = preload("res://src/art/shapes.gd")
const Crate = preload("res://src/art/crate.gd")
const Palette = preload("res://src/art/palette.gd")
const Food = preload("res://src/art/food.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Props = preload("res://src/world/props.gd")
const Sink = preload("res://src/world/sink.gd")
const WallWare = preload("res://src/world/wall_ware.gd")
const Lighting = preload("res://src/world/lighting.gd")

const KitchenSide := preload("res://src/world/kitchen_side.gd")
const SINK := Vector3(1.42, 0.75, 0.92)
const SINK_PLACE := Vector3(-6.54, 0, -0.1)
const DEEP := 5.95  # z of the back wall everything here was made for
const LAMP := {false: -2.45, true: -1.05}  # x of the warm light over what cooks, in a small kitchen and in a deep one

var sink: Node3D
var shelf := WallWare.new()
var over_sink: Node3D  # the shelf and its shadow
var clock: Node3D
var _lamp: Node3D  # over what cooks
var _back: Node3D  # what goes with the back wall


func _ready() -> void:
	_back = Shapes.pivot(self, Vector3(0, 0, KitchenSide.DEEP - DEEP))
	_lamp = Shapes.pivot(_back)
	Lighting.lamp(_lamp, Vector3(0, 1.75, 5.4), 0.22, 3.0, Color(1.0, 0.9, 0.75))
	_sink()
	_wall_shelf()
	clock = Shapes.pivot(_back, Vector3(2.7, 2.08, 5.95))
	Props.clock(clock, Vector3.ZERO, PI)


## After the walls moved: `back` is z of the one behind.
func fit(right: float, back: float) -> void:
	var is_deep := back >= KitchenSide.DEEP
	_back.position.z = back - DEEP
	clock.visible = is_deep
	_lamp.position.x = LAMP[is_deep]


## Against the left wall: here x runs along the wall and z = 0 is the wall itself.
func _left_wall(z: float) -> Node3D:
	var wall := Shapes.pivot(self, Vector3(-7.0, 0, z))
	wall.rotation.y = -PI / 2.0
	return wall


func _sink() -> void:
	sink = _left_wall(SINK_PLACE.z)
	sink.add_child(Sink.new())


func _wall_shelf() -> void:
	over_sink = _left_wall(SINK_PLACE.z)
	Shapes.wall_shadow(over_sink, Vector2(1.7, 0.05), Vector3(0.0, 1.582, -0.055), 0.12, 0.35)
	shelf.position = Vector3(0, 1.67, -0.03)
	over_sink.add_child(shelf)

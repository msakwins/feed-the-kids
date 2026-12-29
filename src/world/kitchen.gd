extends Node3D
## Kitchen decor around the stations: hood, sink, shelves.

const Shapes = preload("res://src/art/shapes.gd")
const Crate = preload("res://src/art/crate.gd")
const Palette = preload("res://src/art/palette.gd")
const Food = preload("res://src/art/food.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Props = preload("res://src/world/props.gd")
const Sink = preload("res://src/world/sink.gd")
const WallWare = preload("res://src/world/wall_ware.gd")
const Lighting = preload("res://src/world/lighting.gd")

const SINK := Vector3(1.42, 0.75, 0.92)
const SINK_PLACE := Vector3(-6.54, 0, -0.1)
const DEEP := 5.95  # z of the back wall everything here was made for
const HOOD := -3.95  # x of its left end, over the grill
const HOODS := {false: 3.0, true: 5.8}  # how long it is, in a small kitchen and in a deep one: over what cooks there
const HOOD_SIZE := Vector2(0.26, 0.86)  # how high, how deep

var sink: Node3D
var shelf := WallWare.new()
var over_sink: Node3D  # the shelf and its shadow
var clock: Node3D
var _hoods := {}  # like HOODS
var _back: Node3D  # what goes with the back wall
var _extras: Node3D  # only once the kitchen has grown: at first, there is little in it


func _ready() -> void:
	_back = Shapes.pivot(self)
	_extras = Shapes.pivot(self)
	for is_deep: bool in HOODS:
		_hoods[is_deep] = _build_hood(HOODS[is_deep])
	_sink()
	_wall_shelf()
	_wet_floor_sign()
	clock = Shapes.pivot(_back, Vector3(2.7, 2.08, 5.95))
	Props.clock(clock, Vector3.ZERO, PI)


## Slim, with a duct to the ceiling and a warm light under it.
func _build_hood(long: float) -> Node3D:
	var all := Shapes.pivot(_back, Vector3(HOOD + long / 2.0, 0, 0))
	Shapes.wall_shadow(all, Vector2(long, 0.3), Vector3(0, 2.02, 5.985), 0.3, 0.35)
	var high := HOOD_SIZE.x
	var deep := HOOD_SIZE.y
	var hood := Shapes.pivot(all, Vector3(0, 2.15, 5.98 - deep / 2.0))
	Shapes.rbox(hood, Vector3(long, high, deep), Vector3.ZERO, Palette.STEEL, 0.03)
	Shapes.rbox(hood, Vector3(long - 0.1, 0.03, deep - 0.1), Vector3(0, -high / 2.0 - 0.01, 0), Palette.STEEL_DARK, 0.01)
	var filters := roundi(long / 0.56)
	for i in filters:
		Shapes.rbox(hood, Vector3(0.45, 0.012, deep - 0.3), Vector3((i - (filters - 1) / 2.0) * 0.54, -high / 2.0 - 0.03, 0.05), Palette.STEEL_DARK.darkened(0.15), 0.004)
	Shapes.rbox(hood, Vector3(0.6, 0.76, 0.42), Vector3(0, high / 2.0 + 0.36, 0.2), Palette.STEEL, 0.02)
	Shapes.rbox(hood, Vector3(long + 0.04, 0.06, deep + 0.04), Vector3(0, 0.03 - high / 2.0, 0), Palette.STEEL.lightened(0.3), 0.025, "steel")
	Shapes.rbox(hood, Vector3(long + 0.02, 0.03, deep + 0.02), Vector3(0, high / 2.0 - 0.06, 0), Palette.TERRACOTTA, 0.014, "enamel")
	Lighting.lamp(all, Vector3(0, 1.75, 5.4), 0.22, 3.0, Color(1.0, 0.9, 0.75))
	return all


## After the walls moved: `back` is z of the one behind.
func fit(right: float, back: float) -> void:
	var is_deep := back >= DEEP
	_back.position.z = back - DEEP
	clock.visible = is_deep
	_extras.visible = is_deep
	for deep: bool in _hoods:
		_hoods[deep].visible = deep == is_deep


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


## A yellow folding sign near the sink.
func _wet_floor_sign() -> void:
	var sign_root := Shapes.pivot(_extras, Vector3(-5.5, 0, 0.35))
	sign_root.rotation.y = 0.5
	for side: float in [-1.0, 1.0]:
		var leg := Shapes.rbox(sign_root, Vector3(0.28, 0.6, 0.015), Vector3(0, 0.29, side * 0.08), Palette.MUSTARD, 0.01)
		leg.rotation.x = -side * 0.25
		if side < 0.0:
			var text := Label3D.new()
			text.text = "SOL\nGLISSANT"
			text.font_size = 48
			text.pixel_size = 0.00105
			text.modulate = Palette.INK
			text.position = Vector3(0, 0.05, -0.012)
			text.rotation.y = PI
			leg.add_child(text)


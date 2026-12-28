extends Node3D
## Kitchen decor around the stations: hood, sink, shelves, prep table.

const Shapes = preload("res://src/art/shapes.gd")
const Crate = preload("res://src/art/crate.gd")
const Palette = preload("res://src/art/palette.gd")
const Food = preload("res://src/art/food.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Props = preload("res://src/world/props.gd")
const Sink = preload("res://src/world/sink.gd")
const WallWare = preload("res://src/world/wall_ware.gd")
const Lighting = preload("res://src/world/lighting.gd")

const TABLE := Vector3(1.3, 0.75, 0.9)  # with places for four things
const TABLE_PLACE := Vector3(-0.72, 0, 2.2)
const BOARD_TABLE := Vector3(1.36, 0.75, 0.9)  # next to it, for prep_board.gd
const BOARD_PLACE := Vector3(0.68, 0, 2.2)
const SINK := Vector3(1.42, 0.75, 0.92)
const SINK_PLACE := Vector3(-6.54, 0, -0.1)
const DEEP := 5.95  # z of the back wall everything here was made for
const HOOD := -3.95  # x of its left end, over the grill
const HOODS := {false: 3.0, true: 5.8}  # how long it is, in a small kitchen and in a deep one: over what cooks there
const HOOD_SIZE := Vector2(0.26, 0.86)  # how high, how deep

var table: Node3D
var board_table: Node3D
var sink: Node3D
var shelf := WallWare.new()
var over_sink: Node3D  # the shelf and its shadow
var clock: Node3D
var _hoods := {}  # like HOODS
var _back: Node3D  # what goes with the back wall
var _extras: Node3D  # only once the kitchen has grown: at first, there is little in it
var _under_tables: Array[Node3D] = []  # the same


func _ready() -> void:
	_back = Shapes.pivot(self)
	_extras = Shapes.pivot(self)
	for is_deep: bool in HOODS:
		_hoods[is_deep] = _build_hood(HOODS[is_deep])
	_sink()
	_wall_shelf()
	table = _table(TABLE_PLACE, TABLE)
	Crate.wood(Shapes.pivot(_under(table), Vector3(0, 0.315, 0)), Vector3(0.44, 0.22, 0.35))
	board_table = _table(BOARD_PLACE, BOARD_TABLE)
	_potato_sack(_under(board_table), Vector3(0.2, 0.3, 0))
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
	for it in _under_tables:
		it.visible = is_deep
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


## A steel table with a lower shelf. Things can be put down on the first one (work_counter.gd);
## pizzas and gratins are made on the other (prep_board.gd).
func _table(place: Vector3, size: Vector3) -> Node3D:
	var it := Shapes.pivot(self, place)
	Shapes.shadow(it, Vector2(size.x, size.z), Vector3(0, Blocks.KITCHEN_FLOOR, 0), 0.35, 0.35)
	Blocks.solid(it, Vector3(size.x, 0.05, size.z), Vector3(0, 0.72, 0), Palette.STEEL)
	Blocks.solid(it, Vector3(size.x - 0.1, 0.03, size.z - 0.1), Vector3(0, 0.3, 0), Palette.STEEL)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.38, 0.38]:
			Shapes.rbox(it, Vector3(0.05, 0.7, 0.05), Vector3(x * (size.x / 2.0 - 0.1), 0.35, z), Palette.STEEL)
	return it


func _under(it: Node3D) -> Node3D:
	_under_tables.append(Shapes.pivot(it))
	return _under_tables.back()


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


## Open, its edge rolled down.
func _potato_sack(parent: Node, at: Vector3) -> void:
	var cloth := PackedVector2Array([Vector2(0.13, 0.235), Vector2(0.142, 0.262), Vector2(0.162, 0.268), Vector2(0.178, 0.255), Vector2(0.18, 0.232), Vector2(0.166, 0.214), Vector2(0.176, 0.18), Vector2(0.196, 0.11), Vector2(0.194, 0.045), Vector2(0.17, 0.008), Vector2(0.13, 0.0), Vector2(0, 0.0)])
	Shapes.part(parent, Shapes.lathe(cloth, 72, 7, 0.035), at, Palette.JUTE)
	for i in 8:
		var a := i * TAU / 7.0
		var away := 0.0 if i == 7 else 0.092
		Food.potato(parent, 0.056, at + Vector3(cos(a) * away, 0.222 + (0.034 if i == 7 else 0.0), sin(a) * away), Food.POTATO_SKIN).rotation.y = i * 1.9

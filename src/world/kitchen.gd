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

const TABLE := Vector3(2.4, 0.93, 0.9)
const TABLE_PLACE := Vector3(0, 0, 2.2)
const DEEP := 5.95  # z of the back wall everything here was made for
const HOOD := Vector2(-3.95, 5.8)  # x of its left end, how long it is

var table: Node3D
var rail := WallWare.new()
var shelf := WallWare.new()
var _clock: Node3D
var _hood: Node3D
var _back: Node3D  # what goes with the back wall
var _extras: Node3D  # only once the kitchen has grown: at first, there is little in it
var _under_table: Node3D  # the same


func _ready() -> void:
	_back = Shapes.pivot(self)
	_extras = Shapes.pivot(self)
	_build_hood()
	_sink()
	_wall_shelf()
	_utensil_rail()
	_prep_table()
	_wet_floor_sign()
	_clock = Shapes.pivot(_back)
	Props.clock(_clock, Vector3(2.7, 2.4, 5.95), PI)


## From the grill to the fryer, with a duct to the ceiling and a warm light.
func _build_hood() -> void:
	_hood = Shapes.pivot(_back, Vector3(HOOD.x, 0, 0))
	Shapes.wall_shadow(_hood, Vector2(HOOD.y, 0.4), Vector3(HOOD.y / 2.0, 2.2, 5.985), 0.3, 0.35)
	var hood := Shapes.pivot(_hood, Vector3(HOOD.y / 2.0, 2.35, 5.45))
	Shapes.rbox(hood, Vector3(5.8, 0.4, 1.1), Vector3.ZERO, Palette.STEEL, 0.03)
	Shapes.rbox(hood, Vector3(5.7, 0.03, 1.0), Vector3(0, -0.21, 0), Palette.STEEL_DARK, 0.01)
	for i in 10:
		Shapes.rbox(hood, Vector3(0.45, 0.012, 0.7), Vector3(-2.43 + i * 0.54, -0.23, 0.05), Palette.STEEL_DARK.darkened(0.15), 0.004)
	Shapes.rbox(hood, Vector3(0.7, 0.6, 0.5), Vector3(0, 0.5, 0.2), Palette.STEEL, 0.02)
	Shapes.rbox(hood, Vector3(5.84, 0.07, 1.14), Vector3(0, -0.17, 0), Palette.STEEL.lightened(0.3), 0.025, "steel")
	Shapes.rbox(hood, Vector3(5.82, 0.035, 1.12), Vector3(0, 0.12, 0), Palette.TERRACOTTA, 0.014, "enamel")
	for i in 11:  # rivets
		Shapes.sphere(hood, 0.013, 0.02, Vector3(-2.75 + i * 0.55, -0.02, -0.55), Palette.STEEL.lightened(0.3))
	Lighting.lamp(_back, Vector3(-1.05, 1.9, 5.3), 0.22, 3.0, Color(1.0, 0.9, 0.75))


## After the walls moved: `back` is z of the one behind. In a small kitchen, the way to the electrical room is in that one.
func fit(right: float, back: float) -> void:
	var is_deep := back >= DEEP
	_back.position.z = back - DEEP
	_clock.visible = is_deep
	_extras.visible = is_deep
	_under_table.visible = is_deep
	_hood.scale.x = minf(1.0, (right - HOOD.x - (0.35 if is_deep else 1.65)) / HOOD.y)  # it stops before the wall, or the doorway


## Against the left wall: here x runs along the wall and z = 0 is the wall itself.
func _left_wall(z: float) -> Node3D:
	var wall := Shapes.pivot(self, Vector3(-7.0, 0, z))
	wall.rotation.y = -PI / 2.0
	return wall


func _sink() -> void:
	_left_wall(0.95).add_child(Sink.new())


func _wall_shelf() -> void:
	var wall := _left_wall(0.95)
	Shapes.wall_shadow(wall, Vector2(1.7, 0.05), Vector3(0.0, 1.78, -0.055), 0.12, 0.35)
	shelf.position = Vector3(0, 1.868, -0.03)
	wall.add_child(shelf)
	shelf.setup("shelf")


## On the back wall, over the stove.
func _utensil_rail() -> void:
	rail.position = Vector3(-2.45, 1.9, 5.96)
	rail.scale = Vector3.ONE * 1.1
	_back.add_child(rail)
	rail.setup("rail")


## A steel table in the middle. Pizzas and gratins are made on its
## right side (prep_board.gd), things can be put down on its left (work_counter.gd).
func _prep_table() -> void:
	table = Shapes.pivot(self, TABLE_PLACE)
	Shapes.shadow(table, Vector2(2.4, 0.9), Vector3(0, Blocks.KITCHEN_FLOOR, 0), 0.35, 0.35)
	Blocks.solid(table, Vector3(2.4, 0.05, 0.9), Vector3(0, 0.9, 0), Palette.STEEL)
	Blocks.solid(table, Vector3(2.3, 0.03, 0.8), Vector3(0, 0.3, 0), Palette.STEEL)
	for x: float in [-1.1, 1.1]:
		for z: float in [-0.38, 0.38]:
			Shapes.rbox(table, Vector3(0.05, 0.88, 0.05), Vector3(x, 0.44, z), Palette.STEEL)

	# Lower shelf.
	_under_table = Shapes.pivot(table)
	Crate.wood(Shapes.pivot(_under_table, Vector3(-0.7, 0.315, 0)), Vector3(0.44, 0.22, 0.35))
	_potato_sack(_under_table, Vector3(0.5, 0.3, 0))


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
			text.pixel_size = 0.0015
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

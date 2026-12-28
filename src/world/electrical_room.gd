extends Node3D
## The electrical room, behind the left wall of the kitchen, on the right when coming in from the dining hall: the breakers, and what
## cleans, heals and repairs. The desk to order from, the breaker box, the broom, the medikit and the wrench are stations.
## Built to the right of its way in, then turned round: in the canteen, x and z are the opposite of those here.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Fittings = preload("res://src/art/fittings.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")

const LEFT := 7.0  # x of the kitchen's wall
const RIGHT := 11.4
const FRONT := 1.45  # along z: the changing room is behind this wall
const BACK := 4.35
const DOORWAY := Vector2(2.2, 1.1)  # middle and width, along z
const DOOR_HEIGHT := 2.1
const WALL := Color(0.83, 0.78, 0.66)


func _ready() -> void:
	rotation.y = PI
	_walls()
	_doorway()
	_shelf()
	_bucket()
	_pipes()
	Lighting.lamp(self, Vector3(9.2, 2.4, 2.9), 0.36, 5.0, Lighting.WARM)
	Lighting.ceiling_panel(self, Vector3(9.2, 2.97, 2.9))


func _walls() -> void:
	var wide := RIGHT - LEFT
	var deep := BACK - FRONT
	var middle := Vector3((LEFT + RIGHT) / 2.0, 0, (FRONT + BACK) / 2.0)
	Blocks.slab(self, Vector3(wide, 0.2, deep), middle + Vector3(0, -0.1, 0), Palette.HALL_FLOOR)
	var tiles := Blocks.slab(self, Vector3(wide, 0.02, deep), middle + Vector3(0, 0.01, 0), Color.WHITE)
	tiles.material_override = Materials.tiles("floor", 1.4)
	var ceiling := Blocks.slab(self, Vector3(wide + 0.3, 0.2, deep + 0.3), middle + Vector3(0.15, 3.1, 0.15), Palette.CEILING)
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Blocks.solid(self, Vector3(wide + 0.26, 3, 0.3), Vector3(middle.x + 0.17, 1.5, BACK + 0.15), WALL)
	Blocks.barrier(self, Vector3(wide, 3, 0.3), Vector3(middle.x + 0.15, 1.5, FRONT - 0.15))
	Blocks.solid(self, Vector3(0.3, 3, deep), Vector3(RIGHT + 0.15, 1.5, middle.z), WALL)
	Blocks.look(self, Vector3(wide - 0.3, 3, 0.02), Vector3(middle.x + 0.15, 1.5, FRONT + 0.012), WALL)
	for part: Array in [[FRONT, DOORWAY.x - DOORWAY.y / 2.0, 0.0], [DOORWAY.x + DOORWAY.y / 2.0, BACK, 0.0], [DOORWAY.x - DOORWAY.y / 2.0, DOORWAY.x + DOORWAY.y / 2.0, DOOR_HEIGHT]]:  # around the way in
		Blocks.look(self, Vector3(0.02, 3.0 - part[2], part[1] - part[0]), Vector3(LEFT + 0.31, (3.0 + part[2]) / 2.0, (part[0] + part[1]) / 2.0), WALL)
	Shapes.shadow(self, Vector2(wide - 0.3, 0.1), Vector3(middle.x + 0.15, Blocks.KITCHEN_FLOOR, BACK - 0.05), 0.4, 0.3)
	Shapes.shadow(self, Vector2(wide - 0.3, 0.1), Vector3(middle.x + 0.15, Blocks.KITCHEN_FLOOR, FRONT + 0.05), 0.4, 0.3)
	Shapes.shadow(self, Vector2(0.1, deep - 0.1), Vector3(RIGHT - 0.05, Blocks.KITCHEN_FLOOR, middle.z), 0.4, 0.3)


## A wooden frame, and a yellow door left open against the wall.
func _doorway() -> void:
	for side: float in [-1.0, 1.0]:
		Blocks.look(self, Vector3(0.36, DOOR_HEIGHT, 0.09), Vector3(7.15, DOOR_HEIGHT / 2.0, DOORWAY.x + side * (DOORWAY.y / 2.0 - 0.03)), Palette.WOOD)
	Blocks.look(self, Vector3(0.36, 0.09, DOORWAY.y), Vector3(7.15, DOOR_HEIGHT, DOORWAY.x), Palette.WOOD)
	# The sign over the door, seen from the kitchen.
	var plate := Shapes.pivot(self, Vector3(6.985, 2.29, DOORWAY.x))
	plate.rotation.y = PI / 2.0
	plate.scale = Vector3.ONE * 0.7  # under the garlands
	Shapes.rbox(plate, Vector3(0.34, 0.34, 0.02), Vector3.ZERO, Palette.YELLOW, 0.05, "enamel")
	Fittings.picture(plate, "power", Vector3(0, 0, -0.014), 0.27)


## Soaps and cloths, on two planks.
func _shelf() -> void:
	var shelf := Shapes.pivot(self, Vector3(8.75, 0, FRONT + 0.17))
	Blocks.barrier(self, Vector3(1.5, 0.5, 0.3), Vector3(8.75, 1.4, FRONT + 0.17))
	for y: float in [1.2, 1.62]:
		Shapes.rbox(shelf, Vector3(1.5, 0.035, 0.29), Vector3(0, y, 0), Palette.WOOD, 0.01, "wood")
		Shapes.wall_shadow(shelf, Vector2(1.45, 0.03), Vector3(0, y - 0.06, -0.143), 0.07, 0.35)
		for x: float in [-0.6, 0.6]:
			Shapes.rbox(shelf, Vector3(0.03, 0.13, 0.2), Vector3(x, y - 0.075, -0.03), Palette.STEEL_DARK, 0.008)
	var colors := [Palette.DEEP_BLUE, Palette.CORAL, Palette.MUSTARD, Palette.SAGE]
	for i in 4:  # bottles
		var at := Vector3(-0.6 + i * 0.17, 1.22, 0.01 * (i % 2))
		Shapes.rbox(shelf, Vector3(0.11, 0.2, 0.09), at + Vector3(0, 0.1, 0), colors[i], 0.03, "enamel")
		Shapes.rbox(shelf, Vector3(0.08, 0.08, 0.004), at + Vector3(0, 0.095, 0.046), Palette.PAPER, 0.002)
		Shapes.cylinder(shelf, 0.022, 0.05, at + Vector3(0, 0.22, 0), Palette.COTTON)
	for i in 4:  # folded cloths
		Shapes.rbox(shelf, Vector3(0.26, 0.038, 0.2), Vector3(0.42, 1.24 + i * 0.04, 0), [Palette.COTTON, Palette.CORAL.lightened(0.3), Palette.COTTON, Palette.COUNTER_BLUE.lightened(0.2)][i], 0.016, "fabric")
	for i in 3:  # paper rolls
		var roll := Shapes.cylinder(shelf, 0.075, 0.2, Vector3(-0.5 + i * 0.18, 1.74, 0), Palette.COTTON, "fabric")
		Shapes.cylinder(roll, 0.025, 0.204, Vector3.ZERO, Palette.CARDBOARD)
	Shapes.rbox(shelf, Vector3(0.34, 0.2, 0.22), Vector3(0.36, 1.74, 0), Palette.CARDBOARD, 0.01)


## A bucket with a cloth over its rim.
func _bucket() -> void:
	var at := Vector3(9.95, Blocks.KITCHEN_FLOOR, 1.72)
	Blocks.barrier(self, Vector3(0.36, 0.4, 0.36), at + Vector3(0, 0.2, 0))
	Shapes.shadow(self, Vector2(0.34, 0.34), at + Vector3(0, 0.002, 0), 0.12, 0.5, true)
	Shapes.part(self, Shapes.lathe(PackedVector2Array([Vector2(0, 0.05), Vector2(0.12, 0.05), Vector2(0.155, 0.31), Vector2(0.172, 0.318), Vector2(0.178, 0.306), Vector2(0.165, 0.29), Vector2(0.132, 0.0), Vector2(0, 0.0)])), at, Palette.DEEP_BLUE, "enamel")
	Shapes.cylinder(self, 0.142, 0.006, at + Vector3(0, 0.23, 0), Color(0.62, 0.82, 0.9))
	Shapes.rbox(self, Vector3(0.15, 0.16, 0.03), at + Vector3(-0.02, 0.25, 0.172), Palette.MUSTARD, 0.012, "fabric").rotation.x = -0.14


## Along the top of the back wall, and an electricity meter.
func _pipes() -> void:
	for i in 2:
		var pipe := Shapes.cylinder(self, 0.035, RIGHT - LEFT - 0.3, Vector3((LEFT + RIGHT) / 2.0 + 0.15, 2.72 - i * 0.13, BACK - 0.06), [Palette.TERRACOTTA, Palette.COUNTER_BLUE][i], "enamel")
		pipe.rotation.z = PI / 2.0
		for x: float in [7.7, 8.9, 10.1, 11.1]:
			Shapes.rbox(self, Vector3(0.04, 0.09, 0.09), Vector3(x, 2.72 - i * 0.13, BACK - 0.05), Palette.STEEL_DARK, 0.01)
	var meter := Shapes.pivot(self, Vector3(RIGHT - 0.07, 2.05, 2.15))
	meter.rotation.y = PI / 2.0
	Shapes.rbox(meter, Vector3(0.3, 0.4, 0.13), Vector3.ZERO, Palette.CREAM, 0.03, "enamel")
	Fittings.gauge(meter, Vector3(0, 0.07, -0.066), 0.085, Palette.GREEN, 0.4)
	Shapes.rbox(meter, Vector3(0.2, 0.06, 0.012), Vector3(0, -0.11, -0.066), Palette.DARK, 0.005)

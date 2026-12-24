extends Node3D
## The delivery bay, on the left of the kitchen: its walls, its floor, and the
## back door where the truck leaves its crates. The stock room is at the other end
## of the kitchen, so the flat trolley saves many trips.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")

const RIGHT := -7.0  # x of the kitchen's wall
const LEFT := -10.6
const FRONT := 0.9  # along z
const BACK := 4.4
const DOORWAY := Vector2(2.65, 1.5)  # middle and width, along z
const DOOR_HEIGHT := 2.3
const CHANGING := Vector2(-8.05, 1.3)  # the way to the changing room: middle and width, along x


func _ready() -> void:
	_walls()
	_doorway()
	_back_door()
	var middle := Vector3((LEFT + RIGHT) / 2.0, 0, DOORWAY.x)
	Lighting.lamp(self, middle + Vector3(0, 2.5, 0), 0.32, 5.0, Lighting.WARM)
	Lighting.ceiling_panel(self, middle + Vector3(0, 2.97, 0))


func _walls() -> void:
	var wide := RIGHT - LEFT
	var deep := BACK - FRONT
	var middle := Vector3((LEFT + RIGHT) / 2.0, 0, (FRONT + BACK) / 2.0)
	Blocks.slab(self, Vector3(wide, 0.2, deep), middle + Vector3(0, -0.1, 0), Palette.HALL_FLOOR)
	var tiles := Blocks.slab(self, Vector3(wide, 0.02, deep), middle + Vector3(0, 0.01, 0), Color.WHITE)
	tiles.material_override = Materials.tiles("floor", 1.4)
	var ceiling := Blocks.slab(self, Vector3(wide + 0.3, 0.2, deep + 0.6), middle + Vector3(-0.15, 3.1, 0), Palette.CEILING)
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		var z := BACK if side > 0.0 else FRONT
		if side > 0.0:
			Blocks.solid(self, Vector3(wide, 3, 0.3), Vector3(middle.x - 0.3, 1.5, z + 0.15), Palette.HALL_WALL)
		else:
			_front_wall(z - 0.15)
		Shapes.shadow(self, Vector2(wide - 0.3, 0.1), Vector3(middle.x - 0.15, Blocks.KITCHEN_FLOOR, z - side * 0.05), 0.4, 0.3)
		# This side of the kitchen's wall.
		var edge := DOORWAY.x + side * DOORWAY.y / 2.0
		Blocks.look(self, Vector3(0.02, 3, absf(z - edge)), Vector3(RIGHT - 0.31, 1.5, (z + edge) / 2.0), Palette.HALL_WALL)
	Blocks.solid(self, Vector3(0.3, 3, deep + 0.6), Vector3(LEFT - 0.15, 1.5, middle.z), Palette.HALL_WALL)
	Shapes.shadow(self, Vector2(0.1, deep - 0.1), Vector3(LEFT + 0.05, Blocks.KITCHEN_FLOOR, middle.z), 0.4, 0.3)


func _front_wall(z: float) -> void:
	var from := CHANGING.x - CHANGING.y / 2.0
	var to := CHANGING.x + CHANGING.y / 2.0
	for part: Array in [[LEFT - 0.3, from, 0.0], [to, RIGHT - 0.3, 0.0], [from, to, DOOR_HEIGHT]]:
		Blocks.solid(self, Vector3(part[1] - part[0], 3.0 - part[2], 0.3), Vector3((part[0] + part[1]) / 2.0, (3.0 + part[2]) / 2.0, z), Palette.HALL_WALL)


## A wooden frame, always open.
func _doorway() -> void:
	for side: float in [-1.0, 1.0]:
		Blocks.look(self, Vector3(0.36, DOOR_HEIGHT, 0.1), Vector3(RIGHT - 0.15, DOOR_HEIGHT / 2.0, DOORWAY.x + side * (DOORWAY.y / 2.0 - 0.05)), Palette.WOOD)
	Blocks.look(self, Vector3(0.36, 0.1, DOORWAY.y), Vector3(RIGHT - 0.15, DOOR_HEIGHT, DOORWAY.x), Palette.WOOD)


## Two green doors with round windows, shut.
func _back_door() -> void:
	var door := Shapes.pivot(self, Vector3(LEFT, 0, DOORWAY.x))
	door.rotation.y = PI
	Shapes.rbox(door, Vector3(0.06, 2.24, 1.74), Vector3(-0.01, 1.12, 0), Palette.WOOD, 0.02)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(door, Vector3(0.06, 2.1, 0.78), Vector3(-0.03, 1.07, side * 0.395), Palette.HALL_BAND, 0.015, "enamel")
		Shapes.cylinder(door, 0.17, 0.02, Vector3(-0.06, 1.6, side * 0.395), Palette.STEEL).rotation.z = PI / 2.0
		var pane := Shapes.cylinder(door, 0.14, 0.022, Vector3(-0.062, 1.6, side * 0.395), Color.WHITE)
		pane.rotation.z = PI / 2.0
		pane.material_override = Materials.glowing(Color(0.7, 0.86, 0.95), Color(0.4, 0.55, 0.65), 0.6)
		Shapes.rbox(door, Vector3(0.012, 0.22, 0.7), Vector3(-0.065, 0.16, side * 0.395), Palette.STEEL, 0.004)
		Shapes.rbox(door, Vector3(0.05, 0.26, 0.03), Vector3(-0.08, 1.05, side * 0.08), Palette.STEEL_DARK, 0.012)

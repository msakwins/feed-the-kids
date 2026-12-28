extends Node3D
## The stock room, on the right of the kitchen: its walls and its floor.
## What it stores is in the stations.

const Shapes = preload("res://src/art/shapes.gd")
const Crate = preload("res://src/art/crate.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")

const LEFT := 7.0  # x of the kitchen's wall
const RIGHT := 11.1
const DEEP := 5.7  # along z, the room is centred on z = 0
const DOORWAY := Vector2(-1.65, 1.9)  # middle and width, along z
const DOOR_HEIGHT := 2.3
const AT_WALL := Vector3(8.5, 0, -2.58)  # the empty crates, with room for the shelves (canteen.gd) beside them
const PALLET := Vector3(10.55, 0, 2.2)


func _ready() -> void:
	_walls()
	_doorway()
	_boxes()
	_light()


func _walls() -> void:
	var wide := RIGHT - LEFT
	var middle := (LEFT + RIGHT) / 2.0
	Blocks.slab(self, Vector3(wide, 0.2, DEEP + 0.3), Vector3(middle, -0.1, 0), Palette.HALL_FLOOR)
	var tiles := Blocks.slab(self, Vector3(wide, 0.02, DEEP), Vector3(middle, 0.01, 0), Color.WHITE)
	tiles.material_override = Materials.tiles("floor", 1.4)
	var ceiling := Blocks.slab(self, Vector3(wide, 0.2, DEEP + 0.6), Vector3(middle + 0.3, 3.1, 0), Palette.CEILING)
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		var z := side * DEEP / 2.0
		Blocks.solid(self, Vector3(wide, 3, 0.3), Vector3(middle + 0.3, 1.5, z + side * 0.15), Palette.HALL_WALL)
		Shapes.shadow(self, Vector2(wide - 0.3, 0.1), Vector3(middle + 0.15, Blocks.KITCHEN_FLOOR, z - side * 0.05), 0.4, 0.3)
	Blocks.solid(self, Vector3(0.3, 3, DEEP + 0.6), Vector3(RIGHT + 0.15, 1.5, 0), Palette.HALL_WALL)
	Shapes.shadow(self, Vector2(0.1, DEEP - 0.1), Vector3(RIGHT - 0.05, Blocks.KITCHEN_FLOOR, 0), 0.4, 0.3)
	Blocks.look(self, Vector3(0.02, 3, DEEP / 2.0 - DOORWAY.x - DOORWAY.y / 2.0), Vector3(LEFT + 0.31, 1.5, (DEEP / 2.0 + DOORWAY.x + DOORWAY.y / 2.0) / 2.0), Palette.HALL_WALL)


## A wooden frame, always open.
func _doorway() -> void:
	for side: float in [-1.0, 1.0]:
		Blocks.look(self, Vector3(0.36, DOOR_HEIGHT, 0.1), Vector3(LEFT + 0.15, DOOR_HEIGHT / 2.0, DOORWAY.x + side * (DOORWAY.y / 2.0 - 0.05)), Palette.WOOD)
	Blocks.look(self, Vector3(0.36, 0.1, DOORWAY.y), Vector3(LEFT + 0.15, DOOR_HEIGHT, DOORWAY.x), Palette.WOOD)


## Empty crates, on a pallet and by the wall.
func _boxes() -> void:
	var pallet := PALLET
	Blocks.barrier(self, Vector3(0.9, 1.0, 0.9), pallet + Vector3(0, 0.5, 0))
	Shapes.shadow(self, Vector2(0.9, 0.9), pallet + Vector3(0, Blocks.KITCHEN_FLOOR, 0), 0.2, 0.5)
	for i in 4:
		Shapes.rbox(self, Vector3(0.9, 0.03, 0.18), pallet + Vector3(0, 0.12, -0.36 + i * 0.24), Palette.WOOD, 0.006)
	for x: float in [-0.38, 0.0, 0.38]:
		Shapes.rbox(self, Vector3(0.08, 0.08, 0.88), pallet + Vector3(x, 0.065, 0), Palette.WOOD.darkened(0.15), 0.006)
	var size := Vector3(0.44, 0.24, 0.62)
	for i in 5:
		_empty_crate(size, pallet + Vector3(0.225 - (i % 2) * 0.45, 0.137 + int(i / 2.0) * size.y, 0.02 * sin(i * 2.0)), 0.03 * sin(i * 1.7))
	for i in 3:
		_empty_crate(Vector3(0.56, 0.26, 0.38), AT_WALL + Vector3(0, 0.025 + i * 0.26, 0), 0.02 * (i - 1))
	Blocks.barrier(self, Vector3(0.56, 0.84, 0.38), AT_WALL + Vector3(0, 0.42, 0))
	Shapes.shadow(self, Vector2(0.56, 0.38), AT_WALL + Vector3(0, Blocks.KITCHEN_FLOOR, 0), 0.15, 0.5)


func _empty_crate(size: Vector3, at: Vector3, turn: float) -> void:
	var crate := Shapes.pivot(self, at)
	crate.rotation.y = turn
	Crate.wood(crate, size)
	Shapes.merge(crate)


func _light() -> void:
	Lighting.lamp(self, Vector3(9.1, 2.5, 0.0), 0.34, 6.0, Lighting.WARM)
	Lighting.ceiling_panel(self, Vector3(9.1, 2.97, 0.0))

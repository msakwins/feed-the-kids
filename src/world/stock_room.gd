extends Node3D
## The stock room, on the right of the kitchen: its walls and its floor.
## What it stores is in the stations.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const StockWalls = preload("res://src/world/stock_walls.gd")
const Lighting = preload("res://src/world/lighting.gd")

const LEFT := 7.0  # x of the kitchen's wall
const RIGHT := 11.1
const DEEP := 5.7  # along z, the room is centred on z = 0
const DOORWAY := Vector2(-1.65, 2.0)  # middle and width, along z
const DOOR_HEIGHT := 2.5


var floor_look: FloorLook  # its floor…
var wall_look: StockWalls  # …and its walls


func _ready() -> void:
	_walls()
	_doorway()
	_light()


func _walls() -> void:
	var wide := RIGHT - LEFT
	var middle := (LEFT + RIGHT) / 2.0
	Blocks.slab(self, Vector3(wide, 0.2, DEEP + 0.3), Vector3(middle, -0.1, 0), Palette.HALL_FLOOR)
	floor_look.lay(self, Vector3(wide, 0.02, DEEP), Vector3(middle, 0.01, 0), "floor_stock")
	var ceiling := Blocks.slab(self, Vector3(wide, 0.2, DEEP + 0.6), Vector3(middle + 0.3, 3.1, 0), Palette.CEILING)
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		var z := side * DEEP / 2.0
		_wall(Vector3(wide, 3, 0.3), Vector3(middle + 0.3, 1.5, z + side * 0.15))
		Shapes.shadow(self, Vector2(wide - 0.3, 0.1), Vector3(middle + 0.15, Blocks.KITCHEN_FLOOR, z - side * 0.05), 0.4, 0.3)
	_wall(Vector3(0.3, 3, DEEP + 0.6), Vector3(RIGHT + 0.15, 1.5, 0))
	Shapes.shadow(self, Vector2(0.1, DEEP - 0.1), Vector3(RIGHT - 0.05, Blocks.KITCHEN_FLOOR, 0), 0.4, 0.3)
	var door := [DOORWAY.x - DOORWAY.y / 2.0, DOORWAY.x + DOORWAY.y / 2.0]
	for part: Array in [[-DEEP / 2.0, door[0], 0.0], [door[1], DEEP / 2.0, 0.0], [door[0], door[1], DOOR_HEIGHT]]:  # this side of the kitchen's wall, around the way in
		_wall(Vector3(0.02, 3.0 - part[2], part[1] - part[0]), Vector3(LEFT + 0.31, (3.0 + part[2]) / 2.0, (part[0] + part[1]) / 2.0))


func _wall(size: Vector3, pos: Vector3) -> void:
	var body := Blocks.solid(self, size, pos, Color.TRANSPARENT)
	var flat := BoxMesh.new()  # no round edges, which would shade the piece over the door another way
	flat.size = size
	wall_look.add(Shapes.part(body, flat, Vector3.ZERO, Palette.HALL_WALL), body)


## A wooden frame, always open.
func _doorway() -> void:
	for side: float in [-1.0, 1.0]:
		Blocks.look(self, Vector3(0.36, DOOR_HEIGHT, 0.1), Vector3(LEFT + 0.15, DOOR_HEIGHT / 2.0, DOORWAY.x + side * (DOORWAY.y / 2.0 - 0.05)), Palette.WOOD)
	Blocks.look(self, Vector3(0.36, 0.1, DOORWAY.y), Vector3(LEFT + 0.15, DOOR_HEIGHT, DOORWAY.x), Palette.WOOD)


func _light() -> void:
	Lighting.lamp(self, Vector3(9.1, 2.5, 0.0), 0.34, 6.0, Lighting.WARM)
	Lighting.ceiling_panel(self, Vector3(9.1, 2.97, 0.0))

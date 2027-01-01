extends Node3D
## The delivery bay, on the left of the kitchen: its walls, its floor, and the back door to the yard
## where the truck comes. The door opens by itself. The stock room is at the other end
## of the kitchen, so the flat trolley saves many trips.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const Lighting = preload("res://src/world/lighting.gd")

const Yard = preload("res://src/world/yard.gd")

const RIGHT := -7.0  # x of the kitchen's wall
const LEFT := -10.6
const FRONT := 0.9  # along z
const BACK := 4.4
const DOORWAY := Vector2(1.75, 1.6)  # middle and width, along z
const DOOR_HEIGHT := 2.5
const OUT_Z := 2.65  # middle of the door to the yard, along z
const OUT := Yard.DOOR  # the back door: how wide, how high
const LEAF := 1.21  # one of its two sides
const OPENS_AT := 2.0  # how close someone comes before it opens
const CHANGING := Vector2(-8.05, 1.3)  # the way to the changing room: middle and width, along x

var floor_look: FloorLook  # its floor
var game: Node
var _doors: Array[Node3D] = []
var _open := 0.0
var _yard: Yard


func _ready() -> void:
	_yard = Yard.new()
	add_child(_yard)
	_walls()
	_doorway()
	_back_door()
	var middle := Vector3((LEFT + RIGHT) / 2.0, 0, OUT_Z)
	Lighting.lamp(self, middle + Vector3(0, 2.5, 0), 0.32, 5.0, Lighting.WARM)
	Lighting.ceiling_panel(self, middle + Vector3(0, 2.97, 0))


func _walls() -> void:
	var wide := RIGHT - LEFT
	var deep := BACK - FRONT
	var middle := Vector3((LEFT + RIGHT) / 2.0, 0, (FRONT + BACK) / 2.0)
	Blocks.slab(self, Vector3(wide, 0.2, deep), middle + Vector3(0, -0.1, 0), Palette.HALL_FLOOR)
	floor_look.lay(self, Vector3(wide, 0.02, deep), middle + Vector3(0, 0.01, 0), "floor_kitchen")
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
	Blocks.look(self, Vector3(0.02, 3.0 - DOOR_HEIGHT, DOORWAY.y), Vector3(RIGHT - 0.31, (3.0 + DOOR_HEIGHT) / 2.0, DOORWAY.x), Palette.HALL_WALL)
	var door := Vector2(OUT_Z - OUT.x / 2.0, OUT_Z + OUT.x / 2.0)
	for part: Array in [[FRONT - 0.3, door.x, 0.0], [door.y, BACK + 0.3, 0.0], [door.x, door.y, OUT.y]]:  # along z, and from which height
		Blocks.solid(self, Vector3(0.3, 3.0 - part[2], part[1] - part[0]), Vector3(LEFT - 0.15, (3.0 + part[2]) / 2.0, (part[0] + part[1]) / 2.0), Palette.HALL_WALL)
	for side: Array in [[FRONT, door.x], [door.y, BACK]]:
		Shapes.shadow(self, Vector2(0.1, side[1] - side[0] - 0.05), Vector3(LEFT + 0.05, Blocks.KITCHEN_FLOOR, (side[0] + side[1]) / 2.0), 0.4, 0.3)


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


## Two green doors with round windows, in a wooden frame. They swing out into the yard.
func _back_door() -> void:
	var at := Vector3(LEFT - 0.15, 0, OUT_Z)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.38, OUT.y, 0.08), at + Vector3(0, OUT.y / 2.0, side * (OUT.x / 2.0 - 0.03)), Palette.WOOD, 0.02)
	Shapes.rbox(self, Vector3(0.38, 0.08, OUT.x), at + Vector3(0, OUT.y - 0.03, 0), Palette.WOOD, 0.02)
	Shapes.rbox(self, Vector3(0.42, 0.02, OUT.x), at + Vector3(-0.01, 0.022, 0), Palette.STEEL_DARK, 0.004)  # over the shadows on the floor, or they would flicker through it
	for side: float in [-1.0, 1.0]:
		_doors.append(_leaf(side))


func _leaf(side: float) -> Node3D:
	var hinge := Shapes.pivot(self, Vector3(LEFT - 0.24, 0, OUT_Z + side * (LEAF + 0.015)))
	var still := Shapes.pivot(hinge)
	var z := -side * LEAF / 2.0
	Shapes.rbox(still, Vector3(0.06, OUT.y - 0.1, LEAF + 0.012), Vector3(0, OUT.y / 2.0 - 0.02, z - side * 0.006), Palette.HALL_BAND, 0.015, "enamel")
	for face: float in [-1.0, 1.0]:
		Shapes.cylinder(still, 0.17, 0.02, Vector3(face * 0.03, 1.6, z), Palette.STEEL).rotation.z = PI / 2.0
		var pane := Shapes.cylinder(still, 0.14, 0.022, Vector3(face * 0.032, 1.6, z), Color.WHITE)
		pane.rotation.z = PI / 2.0
		pane.material_override = Materials.glowing(Color(0.7, 0.86, 0.95), Color(0.4, 0.55, 0.65), 0.6)
		Shapes.rbox(still, Vector3(0.012, 0.22, LEAF - 0.1), Vector3(face * 0.034, 0.18, z), Palette.STEEL, 0.004)
		Shapes.rbox(still, Vector3(0.05, 0.26, 0.03), Vector3(face * 0.05, 1.05, -side * (LEAF - 0.08)), Palette.STEEL_DARK, 0.012)
	Shapes.merge(still)
	return hinge


## Without the yard behind it when it is shut: much less to draw.
func _process(delta: float) -> void:
	var open := _is_needed()
	var was := _open
	_open = move_toward(_open, 1.0 if open else 0.0, delta * (3.0 if open else 1.6))
	if _open != was:
		var turned := smoothstep(0.0, 1.0, _open) * 1.7
		_doors[0].rotation.y = -turned
		_doors[1].rotation.y = turned
	var cook: Node3D = game.network.local_player
	_yard.visible = _open > 0.0 or cook != null and Yard.holds(cook.position)


func _is_needed() -> bool:
	if not game.is_loaded:
		return false
	var door := Vector3(LEFT, 0, OUT_Z)
	var is_near := func(it: Node3D, reach: float) -> bool:
		return Yard.holds(it.position) or absf(it.position.x - door.x) < reach and absf(it.position.z - door.z) < reach
	return game.stations.truck.visible or is_near.call(game.stations.dolly, 1.0) or game.robots.has("carrier") and is_near.call(game.robots.carrier(), 1.4) or game.network.players.values().any(is_near.bind(OPENS_AT))

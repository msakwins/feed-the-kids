extends Node3D
## The right side of the dining hall. It moves away when the school grows: what is between
## the first wall and the new one is built here too.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const Props = preload("res://src/world/props.gd")
const Toilets = preload("res://src/world/toilets.gd")
const SecretRoom = preload("res://src/world/secret_room.gd")
const Painting = preload("res://src/world/painting.gd")

const FIRST := 7.0  # what is built up to here is in canteen.gd; in a small school, some of it is behind the wall
const CORNER := -11.5  # z of the plant by the far wall
const BAND := 6.8  # where the band of the far wall, in dining_hall.gd, ends
const COLUMN := 2.8  # what each size adds
const BACK := -12.0  # z of the far wall
const FRONT := -3.17  # z of the wall between the hall and the kitchen

var right := 0.0  # x of the wall
var ground: FloorLook  # the floor of the whole hall


## z of the painting.
func secret_z() -> float:
	return SecretRoom.PAINTING_Z[1 if right > FIRST else 0]


func build(to: float) -> void:
	right = to
	var middle := (BACK + FRONT) / 2.0
	var deep := FRONT - BACK
	var secret := secret_z()
	var door := Toilets.WAY_IN
	var parts := [[-12.3, door.x], [door.y, -3.0]]
	Blocks.solid(self, Vector3(0.3, 3.0 - Toilets.DOOR_HIGH, door.y - door.x), Vector3(right + 0.15, (3.0 + Toilets.DOOR_HIGH) / 2.0, (door.x + door.y) / 2.0), Palette.HALL_WALL)
	for part: Array in parts:
		var size := Vector3(0.3, 3, part[1] - part[0])
		var middle_of := Vector3(right + 0.15, 1.5, (part[0] + part[1]) / 2.0)
		if secret > part[0] and secret < part[1]:  # a trolley goes through it, behind the painting
			var way := SecretRoom.WAY_IN / 2.0
			Blocks.look(self, size, middle_of, Palette.HALL_WALL)
			for piece: Array in [[part[0], secret - way], [secret + way, part[1]]]:
				Blocks.barrier(self, Vector3(0.3, 3, piece[1] - piece[0]), Vector3(right + 0.15, 1.5, (piece[0] + piece[1]) / 2.0))
			var painting := Painting.new()
			painting.position = Vector3(right - 0.035, 1.55, secret)
			painting.rotation.y = -PI / 2.0
			add_child(painting)
		else:
			Blocks.solid(self, size, middle_of, Palette.HALL_WALL)
		var from := maxf(part[0], -11.9)
		var until := minf(part[1], -3.2)
		_band(from, until)
		Shapes.shadow(self, Vector2(0.1, until - from), Vector3(right - 0.05, Blocks.HALL_FLOOR, (from + until) / 2.0), 0.5, 0.3)
	Shapes.shadow(self, Vector2(0.1, 9.0), Vector3(right - 0.01, 2.98, -7.5), 0.45, 0.22).rotation.z = PI / 2.0
	if right >= FIRST:
		Props.plant(self, Vector3(right - 0.5, 0, CORNER))
	if right <= FIRST:
		return
	var band := BoxMesh.new()
	band.size = Vector3(right - BAND, 1.0, 0.05)
	Shapes.part(self, band, Vector3((BAND + right) / 2.0, 0.5, BACK + 0.02), Palette.HALL_BAND)
	var more := right - FIRST
	var x := FIRST + more / 2.0
	var under := Blocks.barrier(self, Vector3(more, 0.2, deep), Vector3(x, -0.1, middle))
	under.set_meta(FloorLook.PIECE, "floor_hall")
	var flat := BoxMesh.new()
	flat.size = Vector3(more, 0.2, deep)
	Shapes.part(under, flat, Vector3.ZERO, Color.WHITE).material_override = ground.material
	var ceiling := Blocks.slab(self, Vector3(more, 0.2, deep + 0.3), Vector3(x + 0.3, 3.1, middle - 0.15), Palette.CEILING)
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Blocks.solid(self, Vector3(more + 0.3, 3, 0.3), Vector3(x + 0.15, 1.5, BACK - 0.15), Palette.HALL_WALL)
	Blocks.solid(self, Vector3(more + 0.3, 3, 0.3), Vector3(x + 0.15, 1.5, FRONT + 0.15), Palette.HALL_WALL)
	Shapes.shadow(self, Vector2(more, 0.1), Vector3(x, Blocks.HALL_FLOOR, BACK + 0.05), 0.5, 0.3)
	Shapes.wall_shadow(self, Vector2(more, 0.1), Vector3(x, 2.98, BACK + 0.01), 0.45, 0.22)
	for i in roundi(more / COLUMN):
		Lighting.lamp(self, Vector3(FIRST + (i + 0.7) * COLUMN, 2.5, -7.4), 0.3, 6.5, Lighting.WARM)
	var at := FIRST + 1.0
	while at < right:
		for z: float in [-6.0, -10.0]:
			Lighting.ceiling_panel(self, Vector3(at, 2.97, z))
		at += 3.2


## A calm green band low on the wall, and its baseboard.
func _band(from: float, to: float) -> void:
	var middle := (from + to) / 2.0
	Blocks.look(self, Vector3(0.05, 1.0, to - from), Vector3(right - 0.02, 0.5, middle), Palette.HALL_BAND)
	Shapes.rbox(self, Vector3(0.03, 0.1, to - from), Vector3(right - 0.03, 0.05, middle), Palette.HALL_BAND.darkened(0.2), 0.01)

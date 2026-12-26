extends Node3D
## The right side of the dining hall. It moves away when the school grows: what is between
## the first wall and the new one is built here too.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const Props = preload("res://src/world/props.gd")

const FIRST := 7.0  # what is built up to here is in canteen.gd; in a small school, some of it is behind the wall
const CORNER := -11.5  # z of the plant by the far wall
const BAND := 6.8  # where the band of the far wall, in dining_hall.gd, ends
const COLUMN := 2.8  # what each size adds
const BACK := -12.0  # z of the far wall
const FRONT := -3.17  # z of the wall between the hall and the kitchen

var right := 0.0  # x of the wall
var ground: FloorLook  # the floor of the whole hall


func build(to: float) -> void:
	right = to
	var middle := (BACK + FRONT) / 2.0
	var deep := FRONT - BACK
	Blocks.solid(self, Vector3(0.3, 3, 9.3), Vector3(right + 0.15, 1.5, -7.65), Palette.HALL_WALL)
	Blocks.look(self, Vector3(0.05, 1.0, 8.6), Vector3(right - 0.02, 0.5, -7.6), Palette.HALL_BAND)
	Shapes.rbox(self, Vector3(0.03, 0.1, 8.6), Vector3(right - 0.03, 0.05, -7.6), Palette.HALL_BAND.darkened(0.2), 0.01)
	Shapes.shadow(self, Vector2(0.1, 8.9), Vector3(right - 0.05, Blocks.HALL_FLOOR, -7.5), 0.5, 0.3)
	Shapes.shadow(self, Vector2(0.1, 9.0), Vector3(right - 0.01, 2.98, -7.5), 0.45, 0.22).rotation.z = PI / 2.0
	for z: float in [CORNER, -3.6] if right >= FIRST else []:
		Props.plant(self, Vector3(right - 0.5, 0, z))
	if right <= FIRST:
		return
	var band := BoxMesh.new()
	band.size = Vector3(right - BAND, 1.0, 0.05)
	Shapes.part(self, band, Vector3((BAND + right) / 2.0, 0.5, BACK + 0.02), Palette.HALL_BAND)
	var more := right - FIRST
	var x := FIRST + more / 2.0
	var under := Blocks.solid(self, Vector3(more, 0.2, deep), Vector3(x, -0.1, middle), Color.TRANSPARENT)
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

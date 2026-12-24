extends Node3D
## The glass doors in the far wall of the dining hall, and the playground behind them. Kids come in and
## leave this way: the doors swing out when one of them comes near.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Config = preload("res://src/game/config.gd")

const WALL := -12.0  # z of its inner face
const THICK := 0.3
const MIDDLE: float = Config.ENTRANCE.x
const WIDE := 1.5
const HIGH := 2.25
const LEAF := WIDE / 2.0 - 0.07
const OPENS_AT := 1.25  # how close a kid comes before the doors open
const FRAME := Palette.HALL_BAND
const LEAVES := Color(0.3, 0.52, 0.38)
const SNOW := Color(0.95, 0.97, 1.0)

var game: Node
var _doors: Array[Node3D] = []
var _open := 0.0


func _ready() -> void:
	_build_wall()
	_build_frame()
	for side: float in [-1.0, 1.0]:
		_build_door(side)
	_build_playground()


## The far wall, with a way through.
func _build_wall() -> void:
	var from := MIDDLE - WIDE / 2.0
	var to := MIDDLE + WIDE / 2.0
	var z := WALL - THICK / 2.0
	Blocks.solid(self, Vector3(from + 7.3, 3, THICK), Vector3((from - 7.3) / 2.0, 1.5, z), Palette.HALL_WALL)
	Blocks.solid(self, Vector3(7.0 - to, 3, THICK), Vector3((7.0 + to) / 2.0, 1.5, z), Palette.HALL_WALL)
	_flat(self, Vector3(WIDE, 3.0 - HIGH, THICK), Vector3(MIDDLE, (3.0 + HIGH) / 2.0, z), Palette.HALL_WALL)
	Blocks.barrier(self, Vector3(WIDE, 3, THICK), Vector3(MIDDLE, 1.5, z - 0.1))  # for cooks only: kids walk through
	Blocks.look(self, Vector3(from + 6.98, 1.0, 0.05), Vector3((from - 6.98) / 2.0, 0.5, WALL + 0.02), Palette.HALL_BAND)
	Blocks.look(self, Vector3(6.8 - to, 1.0, 0.05), Vector3((6.8 + to) / 2.0, 0.5, WALL + 0.02), Palette.HALL_BAND)


func _build_frame() -> void:
	var z := WALL - THICK / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.09, HIGH, THICK + 0.1), Vector3(MIDDLE + side * (WIDE / 2.0 - 0.02), HIGH / 2.0, z), FRAME, 0.02, "enamel")
	Shapes.rbox(self, Vector3(WIDE + 0.05, 0.1, THICK + 0.1), Vector3(MIDDLE, HIGH, z), FRAME, 0.02, "enamel")
	Shapes.rbox(self, Vector3(WIDE, 0.012, THICK + 0.06), Vector3(MIDDLE, 0.004, z), Palette.STEEL_DARK, 0.004)


func _build_door(side: float) -> void:
	var hinge := Shapes.pivot(self, Vector3(MIDDLE + side * LEAF, 0, WALL - 0.1))
	var still := Shapes.pivot(hinge)
	var x := -side * LEAF / 2.0
	var color := FRAME.darkened(0.14)
	var tall := HIGH - 0.07
	for edge: float in [-1.0, 1.0]:
		Shapes.rbox(still, Vector3(0.085, tall, 0.05), Vector3(x + edge * (LEAF / 2.0 - 0.045), tall / 2.0 + 0.012, 0), color, 0.014, "enamel")
	for part: Array in [[tall - 0.04, 0.09], [0.32, 0.6]]:
		Shapes.rbox(still, Vector3(LEAF - 0.01, part[1], 0.05), Vector3(x, part[0], 0), color, 0.014, "enamel")
	for face: float in [-1.0, 1.0]:
		Shapes.rbox(still, Vector3(0.028, 0.3, 0.03), Vector3(-side * (LEAF - 0.05), 1.0, face * 0.05), Palette.MUSTARD, 0.012, "enamel")
	Shapes.merge(still)
	var glass := Shapes.rbox(hinge, Vector3(LEAF - 0.17, tall - 0.7, 0.012), Vector3(x, (tall + 0.54) / 2.0, 0), Color(0.8, 0.93, 0.97, 0.22), 0.003)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_doors.append(hinge)


func _process(delta: float) -> void:
	var near: bool = game != null and game.kids.get_children().any(func(kid):
		return absf(kid.position.x - MIDDLE) < 1.0 and absf(kid.position.z - WALL) < OPENS_AT)
	var was := _open
	_open = move_toward(_open, 1.0 if near else 0.0, delta * (4.0 if near else 1.8))
	if _open != was:
		var turned := smoothstep(0.0, 1.0, _open) * 1.75
		_doors[0].rotation.y = turned
		_doors[1].rotation.y = -turned


## What can be seen from inside: the yard under the snow, a tree, hills and the sky.
func _build_playground() -> void:
	var out := Shapes.pivot(self, Vector3(MIDDLE, 0, WALL - THICK))
	_flat(out, Vector3(16, 0.1, 9), Vector3(0, -0.055, -4.5), SNOW.darkened(0.06))
	var sky := _flat(out, Vector3(26, 12, 0.1), Vector3(0, 4, -9), Color.WHITE)
	sky.material_override = Materials.glowing(Color(0.68, 0.87, 0.97), Color(0.5, 0.72, 0.85), 0.55)
	for hill: Array in [[-4.2, 6.5, 2.6, 0.0], [2.6, 8.0, 3.2, 0.1], [7.5, 6.0, 2.3, 0.04]]:
		var one := Shapes.sphere(out, 0.5, 1.0, Vector3(hill[0], 0, -8.3), SNOW.darkened(hill[3]))
		one.scale = Vector3(hill[1], hill[2], 1.2)
	for i in 9:  # a hedge
		var bush := Shapes.sphere(out, 0.5, 1.0, Vector3(-5.6 + i * 1.4, 0.35, -6.6 + 0.12 * (i % 2)), LEAVES.darkened(0.06 * (i % 3)), "fabric")
		bush.scale = Vector3(1.75, 1.15, 0.95)
		Shapes.sphere(out, 0.5, 1.0, bush.position + Vector3(0, 0.3, 0.02), SNOW, "smooth").scale = Vector3(1.6, 0.66, 0.9)
	var tree := Shapes.pivot(out, Vector3(1.35, 0, -4.4))
	Shapes.cylinder(tree, 0.12, 1.7, Vector3(0, 0.85, 0), Palette.WOOD.darkened(0.2), "wood")
	for leaf: Array in [[0.0, 2.2, 0.0, 1.5], [-0.55, 1.95, 0.15, 1.0], [0.55, 1.9, 0.1, 1.05], [0.1, 2.75, 0.0, 1.0]]:
		Shapes.sphere(tree, leaf[3] / 2.0, leaf[3], Vector3(leaf[0], leaf[1], leaf[2]), LEAVES.lightened(0.05), "fabric")
		Shapes.sphere(tree, leaf[3] * 0.47, leaf[3] * 0.94, Vector3(leaf[0], leaf[1] + leaf[3] * 0.09, leaf[2]), SNOW, "smooth")
	Shapes.sphere(out, 0.16, 0.32, Vector3(0.45, 0.16, -2.7), Palette.RED)


func _flat(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var it := Shapes.part(parent, box, at, color)
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it

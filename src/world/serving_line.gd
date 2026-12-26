extends Node3D
## The self-service counter between the kitchen and the hall, and what kids
## pick up along it. Low enough that their faces show above it.

const Shapes = preload("res://src/art/shapes.gd")
const Tableware = preload("res://src/art/tableware.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")

const Z := -3.0
const FROM := -4.0  # its ends, along x…
const TO := 4.0  # …once the kitchen has grown
const DISHES := [0.05, 0.92, 1.79, 2.66]

var _end := TO


## Up to the right wall of a small kitchen.
func build(right: float) -> void:
	_end = minf(TO, right - 0.03)
	_counter()
	_sneeze_guard()
	_start_of_line()


func _counter() -> void:
	var long := _end - FROM
	var x := (_end + FROM) / 2.0
	var over := 0.1 if _end == TO else 0.0  # not into the wall
	Blocks.solid(self, Vector3(long, 0.77, 0.8), Vector3(x, 0.385, Z), Palette.STEEL)
	Blocks.solid(self, Vector3(long + 0.1 + over, 0.06, 0.95), Vector3(x + (over - 0.1) / 2.0, 0.8, Z), Palette.STEEL)
	# Coloured panels on both faces, with a dark kick plate.
	var panels := roundi(long)
	for side: float in [-1.0, 1.0]:
		for i in panels:
			var blue := Palette.COUNTER_BLUE if i % 2 == 0 else Palette.COUNTER_BLUE.lightened(0.18)
			Shapes.rbox(self, Vector3(long / panels - 0.06, 0.56, 0.03), Vector3(FROM + long * (i + 0.5) / panels, 0.42, Z + side * 0.405), blue, -1.0, "enamel")
		Shapes.rbox(self, Vector3(long - 0.04, 0.1, 0.02), Vector3(x, 0.07, Z + side * 0.405), Palette.DARK)
		Shapes.wall_shadow(self, Vector2(long, 0.05), Vector3(x, 0.725, Z + side * 0.423), 0.07, 0.35)
	for dz: float in [-0.62, -0.5]:  # the rails kids slide their trays on
		Shapes.rbox(self, Vector3(long, 0.03, 0.03), Vector3(x, 0.815, Z + dz), Palette.STEEL)


## Glass over the dishes on steel posts, with warm lamps that keep the food hot.
func _sneeze_guard() -> void:
	const GLASS := Color(0.85, 0.95, 1.0, 0.25)
	var to := minf(3.16, _end - 0.06)
	var wide := to + 0.44
	var x := (to - 0.44) / 2.0
	Shapes.rbox(self, Vector3(wide, 0.02, 0.45), Vector3(x, 1.32, -3.15), GLASS, 0.008)
	Shapes.rbox(self, Vector3(wide, 0.3, 0.015), Vector3(x, 1.2, -3.4), GLASS, 0.006).rotation.x = -0.3
	for at: float in [-0.4, to - 0.04]:
		Shapes.cylinder(self, 0.015, 0.48, Vector3(at, 1.08, -2.95), Palette.STEEL)
	for at: float in DISHES.filter(func(dish): return dish < to):
		var bar := Shapes.rbox(self, Vector3(0.6, 0.03, 0.12), Vector3(at, 1.29, Z), Color.WHITE, 0.01)
		bar.material_override = Materials.glowing(Color(1.0, 0.7, 0.4), Color(1.0, 0.55, 0.25), 1.5)
		Lighting.electric(bar)
	Lighting.lamp(self, Vector3(x, 1.15, Z), 0.4, 2.0, Color(1.0, 0.75, 0.5))


## The place of the trays (tray_stack.gd), cutlery bins and napkins.
func _start_of_line() -> void:
	_stands_at(-3.5, -3.15, Vector2(0.46, 0.32))
	_stands_at(-2.9, -3.22, Vector2(0.62, 0.19))
	Tableware.cutlery_bins(self, Vector3(-2.9, Blocks.COUNTER, -3.22))
	_stands_at(-2.4, -3.2, Vector2.ONE * 0.18)
	Shapes.rbox(self, Vector3(0.21, 0.06, 0.21), Vector3(-2.4, 0.86, -3.2), Palette.WOOD, 0.015)
	Shapes.rbox(self, Vector3(0.17, 0.05, 0.17), Vector3(-2.4, 0.895, -3.2), Palette.PAPER, 0.01)


func _stands_at(x: float, z: float, footprint: Vector2, round_base := false) -> void:
	Shapes.shadow(self, footprint, Vector3(x, Blocks.COUNTER + 0.0005, z), 0.05, 0.45, round_base)

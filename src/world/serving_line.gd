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
const TO := 2.1  # …once the kitchen has grown
const DISHES := [-0.7, 0.02, 0.74, 1.46]  # at the far end, to leave cooks room to serve after the starters
const DISHES_CLOSE := [-0.97, -0.305, 0.36, 1.025]  # the same four up to the wall of a small kitchen
const BIG := 1.28  # how much bigger dishes are than in hands: they are seen from far
const BIG_CLOSE := 1.15
const GLASS_BEFORE := 0.38  # how far the glass starts before the first dish

var _end := TO


## Where the dishes are, along x.
static func dishes(right: float) -> Array:
	return DISHES if right > DISHES[-1] + 0.3 else DISHES_CLOSE


static func big(right: float) -> float:
	return BIG if dishes(right) == DISHES else BIG_CLOSE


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
	Blocks.solid(self, Vector3(long, 0.7, 0.8), Vector3(x, 0.35, Z), Palette.STEEL)
	Blocks.solid(self, Vector3(long + 0.1 + over, 0.06, 0.95), Vector3(x + (over - 0.1) / 2.0, 0.73, Z), Palette.STEEL)
	# Coloured panels on both faces, with a dark kick plate.
	var panels := roundi(long)
	for side: float in [-1.0, 1.0]:
		for i in panels:
			var blue := Palette.COUNTER_BLUE if i % 2 == 0 else Palette.COUNTER_BLUE.lightened(0.18)
			Shapes.rbox(self, Vector3(long / panels - 0.06, 0.5, 0.03), Vector3(FROM + long * (i + 0.5) / panels, 0.38, Z + side * 0.405), blue, -1.0, "enamel")
		Shapes.rbox(self, Vector3(long - 0.04, 0.1, 0.02), Vector3(x, 0.07, Z + side * 0.405), Palette.DARK)
		Shapes.wall_shadow(self, Vector2(long, 0.05), Vector3(x, 0.655, Z + side * 0.423), 0.07, 0.35)
	for dz: float in [-0.62, -0.5]:  # the rails kids slide their trays on
		Shapes.rbox(self, Vector3(long, 0.03, 0.03), Vector3(x, 0.745, Z + dz), Palette.STEEL)


## Glass over the dishes on steel posts, with warm lamps that keep the food hot.
func _sneeze_guard() -> void:
	const GLASS := Color(0.85, 0.95, 1.0, 0.25)
	var to := minf(1.86, _end)
	var from: float = dishes(_end)[0] - GLASS_BEFORE
	var wide := to - from
	var x := (to + from) / 2.0
	Shapes.rbox(self, Vector3(wide, 0.02, 0.45), Vector3(x, 1.25, -3.15), GLASS, 0.008)
	Shapes.rbox(self, Vector3(wide, 0.3, 0.015), Vector3(x, 1.13, -3.4), GLASS, 0.006).rotation.x = -0.3
	for at: float in [from + 0.04, to - 0.04]:
		Shapes.cylinder(self, 0.015, 0.48, Vector3(at, 1.01, -2.95), Palette.STEEL)
	for at: float in dishes(_end):
		var bar := Shapes.rbox(self, Vector3(0.6 if dishes(_end) == DISHES else 0.48, 0.03, 0.12), Vector3(at, 1.22, Z), Color.WHITE, 0.01)
		bar.material_override = Materials.glowing(Color(1.0, 0.7, 0.4), Color(1.0, 0.55, 0.25), 1.5)
		Lighting.electric(bar)
	Lighting.lamp(self, Vector3(x, 1.08, Z), 0.4, 2.0, Color(1.0, 0.75, 0.5))


## The place of the trays (tray_stack.gd), cutlery bins and napkins: on the side of the kids, before the starters (starter_fridge.gd). Behind them, plates and glasses are for the cooks.
func _start_of_line() -> void:
	_stands_at(-3.75, -3.15, Vector2(0.46, 0.32))
	_stands_at(-3.33, -3.27, Vector2(0.33, 0.33))
	Tableware.cutlery_bins(self, Vector3(-3.33, Blocks.COUNTER, -3.27))
	_stands_at(-3.33, -3.0, Vector2.ONE * 0.18)
	Shapes.rbox(self, Vector3(0.21, 0.06, 0.21), Vector3(-3.33, 0.79, -3.0), Palette.WOOD, 0.015)
	Shapes.rbox(self, Vector3(0.17, 0.05, 0.17), Vector3(-3.33, 0.825, -3.0), Palette.PAPER, 0.01)


func _stands_at(x: float, z: float, footprint: Vector2, round_base := false) -> void:
	Shapes.shadow(self, footprint, Vector3(x, Blocks.COUNTER + 0.0005, z), 0.05, 0.45, round_base)

extends StaticBody3D
## A counter: they are all the same, and cooks add them one by one (layout.gd). Each holds a small machine
## (worktop.gd), or one thing a cook puts down. Cooks choose what each looks like.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")

const SIZE := Vector3(0.7, 0.72, 0.72)
## What each style is known by, among the colours to choose from.
const STYLES := [
	{"color": Palette.CUPBOARD, "second": Palette.WORKTOP},  # a cupboard with a thick pale top
	{"color": Palette.OAK, "second": Palette.FRAME},  # a table with a drawer and a shelf
]
const SHELF := -0.1775  # where what is below stands
const BOWL := [Vector2(0, 0.012), Vector2(0.06, 0.02), Vector2(0.105, 0.085), Vector2(0.113, 0.088), Vector2(0.11, 0.075), Vector2(0.07, 0.008), Vector2(0.05, 0), Vector2(0, 0)]
const YOLK := Color(0.88, 0.64, 0.18)

var _body: Node3D


func setup(pos: Vector3) -> void:
	Blocks.fill(self, SIZE, pos, Color.TRANSPARENT)
	set_style(0)


## Where what is on it stands.
func spot() -> Vector3:
	return global_transform * Vector3(0, SIZE.y / 2.0 + 0.001, 0)


## One of STYLES.
func set_style(style: int) -> void:
	if _body != null:
		_body.free()
	_body = Shapes.pivot(self)
	if style == 0:
		_build_cupboard()
	else:
		_build_table()
	Shapes.merge(_body, "counter|%d" % style)


## A thick pale top on a blue cupboard, with a door on both sides. Side by side, they make one long counter.
func _build_cupboard() -> void:
	var top := SIZE.y / 2.0
	Shapes.rbox(_body, Vector3(SIZE.x, 0.09, SIZE.z + 0.04), Vector3(0, top - 0.045, 0), Palette.WORKTOP, 0.018, "enamel")
	Shapes.rbox(_body, Vector3(SIZE.x - 0.004, SIZE.y - 0.14, SIZE.z - 0.08), Vector3.ZERO, Palette.CUPBOARD, 0.02, "enamel")
	Shapes.rbox(_body, Vector3(SIZE.x - 0.06, 0.1, SIZE.z - 0.16), Vector3(0, -top + 0.05, 0), Palette.DARK, 0.02)
	var deep := SIZE.z / 2.0 - 0.03
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(_body, Vector3(SIZE.x - 0.08, SIZE.y - 0.32, 0.04), Vector3(0, -0.02, side * deep), Palette.CUPBOARD.lightened(0.14), 0.019, "enamel")
		Shapes.sphere(_body, 0.03, 0.06, Vector3(side * 0.23, 0.17, side * (deep + 0.04)), Palette.KNOB, "enamel")


## A wooden top on four legs, a drawer on both sides, and below a shelf with bowls and a box.
func _build_table() -> void:
	var top := SIZE.y / 2.0
	Shapes.rbox(_body, Vector3(SIZE.x, 0.055, SIZE.z + 0.04), Vector3(0, top - 0.0275, 0), Palette.OAK.lightened(0.16), 0.027, "wood")
	for x: float in [-0.29, 0.29]:
		for z: float in [-0.3, 0.3]:
			Shapes.rbox(_body, Vector3(0.075, SIZE.y - 0.03, 0.075), Vector3(x, -0.015, z), Palette.FRAME, 0.02, "enamel")
	Shapes.rbox(_body, Vector3(0.62, 0.17, 0.64), Vector3(0, 0.215, 0), Palette.FRAME, 0.02, "enamel")
	Shapes.rbox(_body, Vector3(0.64, 0.045, 0.66), Vector3(0, SHELF - 0.0225, 0), Palette.OAK.lightened(0.05), 0.018, "wood")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(_body, Vector3(0.47, 0.12, 0.035), Vector3(0, 0.215, side * 0.32), Palette.COUNTER_BLUE.lightened(0.33), 0.017, "enamel")
		Shapes.sphere(_body, 0.03, 0.05, Vector3(0, 0.215, side * 0.355), Palette.OAK, "wood")
	for i in 3:
		Shapes.part(_body, Shapes.lathe(PackedVector2Array(BOWL)), Vector3(-0.15, SHELF + i * 0.028, 0), [Palette.CHINA, YOLK, Palette.CHINA][i], "enamel")
	Shapes.rbox(_body, Vector3(0.24, 0.17, 0.4), Vector3(0.15, SHELF + 0.085, 0), Palette.OAK.darkened(0.06), 0.02, "wood")
	Shapes.rbox(_body, Vector3(0.1, 0.03, 0.41), Vector3(0.15, SHELF + 0.125, 0), Palette.DARK, 0.012)

extends StaticBody3D
## A counter: they are all the same, and cooks add them one by one (layout.gd). Each holds a small machine
## (worktop.gd), or one thing a cook puts down.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")

const SIZE := Vector3(0.7, 0.72, 0.72)
const SHELF := -0.1775  # where what is below stands
const BOWL := [Vector2(0, 0.012), Vector2(0.06, 0.02), Vector2(0.105, 0.085), Vector2(0.113, 0.088), Vector2(0.11, 0.075), Vector2(0.07, 0.008), Vector2(0.05, 0), Vector2(0, 0)]
const YOLK := Color(0.88, 0.64, 0.18)


func setup(pos: Vector3) -> void:
	Blocks.fill(self, SIZE, pos, Color.TRANSPARENT)
	_build()


## Where what is on it stands.
func spot() -> Vector3:
	return global_transform * Vector3(0, SIZE.y / 2.0 + 0.001, 0)


## A wooden top on four legs, a drawer on both sides, and below a shelf with bowls and a box.
func _build() -> void:
	var top := SIZE.y / 2.0
	Shapes.rbox(self, Vector3(SIZE.x, 0.055, SIZE.z + 0.04), Vector3(0, top - 0.0275, 0), Palette.OAK.lightened(0.16), 0.027, "wood")
	for x: float in [-0.29, 0.29]:
		for z: float in [-0.3, 0.3]:
			Shapes.rbox(self, Vector3(0.075, SIZE.y - 0.03, 0.075), Vector3(x, -0.015, z), Palette.FRAME, 0.02, "enamel")
	Shapes.rbox(self, Vector3(0.62, 0.17, 0.64), Vector3(0, 0.215, 0), Palette.FRAME, 0.02, "enamel")
	Shapes.rbox(self, Vector3(0.64, 0.045, 0.66), Vector3(0, SHELF - 0.0225, 0), Palette.OAK.lightened(0.05), 0.018, "wood")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.47, 0.12, 0.035), Vector3(0, 0.215, side * 0.32), Palette.COUNTER_BLUE.lightened(0.33), 0.017, "enamel")
		Shapes.sphere(self, 0.03, 0.05, Vector3(0, 0.215, side * 0.355), Palette.OAK, "wood")
	for i in 3:
		Shapes.part(self, Shapes.lathe(PackedVector2Array(BOWL)), Vector3(-0.15, SHELF + i * 0.028, 0), [Palette.CHINA, YOLK, Palette.CHINA][i], "enamel")
	Shapes.rbox(self, Vector3(0.24, 0.17, 0.4), Vector3(0.15, SHELF + 0.085, 0), Palette.OAK.darkened(0.06), 0.02, "wood")
	Shapes.rbox(self, Vector3(0.1, 0.03, 0.41), Vector3(0.15, SHELF + 0.125, 0), Palette.DARK, 0.012)

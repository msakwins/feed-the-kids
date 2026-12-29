extends StaticBody3D
## A counter: they are all the same, and cooks add them one by one (layout.gd). Each holds a small machine
## (worktop.gd), or one thing a cook puts down.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")

const SIZE := Vector3(0.7, 0.72, 0.72)


func setup(pos: Vector3) -> void:
	Blocks.fill(self, SIZE, pos, Color.TRANSPARENT)
	_build_cupboards()


## Where what is on it stands.
func spot() -> Vector3:
	return global_transform * Vector3(0, SIZE.y / 2.0 + 0.001, 0)


## A thick pale top on a blue cupboard, with a door on both sides. Side by side, they make one long counter.
func _build_cupboards() -> void:
	var top := SIZE.y / 2.0
	Shapes.rbox(self, Vector3(SIZE.x, 0.09, SIZE.z + 0.04), Vector3(0, top - 0.045, 0), Palette.WORKTOP, 0.018, "enamel")
	Shapes.rbox(self, Vector3(SIZE.x - 0.004, SIZE.y - 0.14, SIZE.z - 0.08), Vector3.ZERO, Palette.CUPBOARD, 0.02, "enamel")
	Shapes.rbox(self, Vector3(SIZE.x - 0.06, 0.1, SIZE.z - 0.16), Vector3(0, -top + 0.05, 0), Palette.DARK, 0.02)
	var deep := SIZE.z / 2.0 - 0.03
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(SIZE.x - 0.08, SIZE.y - 0.32, 0.04), Vector3(0, -0.02, side * deep), Palette.CUPBOARD.lightened(0.14), 0.019, "enamel")
		Shapes.sphere(self, 0.03, 0.06, Vector3(side * 0.23, 0.17, side * (deep + 0.04)), Palette.KNOB, "enamel")

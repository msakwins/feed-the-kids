extends StaticBody3D
## A counter with a few marked spots: the only places where cooks can put
## down what they hold. Each spot has room for one thing.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")

const MAT := Color(0.5, 0.71, 0.66)
const MAT_SIZE := Vector2(0.52, 0.38)

var _spots: Array[Vector3] = []  # from the middle of the counter


## `n` spots in a row along the longest side. `furniture` = with its own
## cupboards; without, only the spots, on a table that is already there.
func setup(size: Vector3, pos: Vector3, n: int, furniture := true) -> void:
	Blocks.fill(self, size, pos, Color.TRANSPARENT)
	if furniture:
		_build_cupboards(size)
	var sideways := size.x < size.z
	for i in n:
		var along := (maxf(size.x, size.z) - 0.1) * ((i + 0.5) / n - 0.5)
		var at := Vector3(0, size.y / 2.0, along) if sideways else Vector3(along, size.y / 2.0, 0)
		Shapes.rbox(self, Vector3(MAT_SIZE.x, 0.008, MAT_SIZE.y), at + Vector3(0, 0.002, 0), MAT, 0.004)
		Shapes.rbox(self, Vector3(MAT_SIZE.x - 0.05, 0.002, MAT_SIZE.y - 0.05), at + Vector3(0, 0.0065, 0), MAT.lightened(0.18), 0.001)
		_spots.append(at + Vector3(0, 0.007, 0))


## Where things can be put now: place -> which way they lie.
func spots() -> Dictionary:
	var out := {}
	for spot in _spots:
		out[global_transform * spot] = global_rotation.y
	return out


## A thick pale top on blue cupboards, with doors on every long side.
func _build_cupboards(size: Vector3) -> void:
	var top := size.y / 2.0
	Shapes.rbox(self, Vector3(size.x + 0.04, 0.09, size.z + 0.04), Vector3(0, top - 0.045, 0), Palette.WORKTOP, 0.042, "enamel")
	Shapes.rbox(self, Vector3(size.x - 0.08, size.y - 0.14, size.z - 0.08), Vector3.ZERO, Palette.CUPBOARD, 0.05, "enamel")
	Shapes.rbox(self, Vector3(size.x - 0.2, 0.1, size.z - 0.16), Vector3(0, -top + 0.05, 0), Palette.DARK, 0.02)
	var sideways := size.x < size.z
	var long := maxf(size.x, size.z) - 0.1
	var deep := minf(size.x, size.z) / 2.0 - 0.03
	var doors := roundi(long / 0.73)
	for side: float in [-1.0, 1.0]:
		var face := Shapes.pivot(self)
		face.rotation.y = (0.0 if side > 0.0 else PI) + (PI / 2.0 if sideways else 0.0)
		for i in doors:
			var x := long * ((i + 0.5) / doors - 0.5)
			Shapes.rbox(face, Vector3(long / doors - 0.05, size.y - 0.32, 0.04), Vector3(x, -0.02, deep), Palette.CUPBOARD.lightened(0.14), 0.019, "enamel")
			Shapes.sphere(face, 0.03, 0.06, Vector3(x, 0.18, deep + 0.04), Palette.KNOB, "enamel")

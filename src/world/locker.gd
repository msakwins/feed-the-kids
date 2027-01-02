extends StaticBody3D
## The locker of one cook in the changing room: oak, with a colour at the top that they choose while they arrange the kitchen.
## Its back is at z = 0 and it stands at y = 0, in front of the wall toward +z.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Materials = preload("res://src/art/materials.gd")

const SIZE := Vector3(0.42, 1.85, 0.42)
const FEET := 0.09
const PAINTS := [Color(0.26, 0.47, 0.71), Palette.YELLOW, Palette.RED, Palette.COTTON, Color(0.5, 0.69, 0.82), Color(0.91, 0.55, 0.32), Color(0.88, 0.58, 0.55), Color(0.45, 0.69, 0.6)]  # the first ones: what each locker has at first

var kind := ""
var STYLES := []  # the paints, from the first one it had
var _colored: Array[MeshInstance3D] = []  # in the room, and in the mirror
var _slits: Array[MeshInstance3D] = []
var _style := 0


func setup(number: int) -> void:
	kind = "locker_%d" % (number + 1)
	for i in PAINTS.size():
		var color: Color = PAINTS[(number + i) % PAINTS.size()]
		STYLES.append({"color": color, "second": color})


func _ready() -> void:
	Blocks.shape(self, Vector3(SIZE.x, SIZE.y + 0.1, SIZE.z))


func set_style(style: int) -> void:
	_style = style
	for piece in _colored:
		piece.material_override = Materials.of(STYLES[style].color, "smooth")
	for piece in _slits:
		piece.material_override = Materials.of(STYLES[style].color.darkened(0.28), "smooth")


## Its look, under this node: once for the room, and once for the mirror.
func build(on: Node3D) -> void:
	var whole := Shapes.pivot(on)
	var at := Vector3(0, SIZE.y / 2.0 + FEET, 0)
	var front := SIZE.z / 2.0
	Shapes.rbox(whole, SIZE, at, Palette.WOOD, 0.025, "wood")
	Shapes.rbox(whole, Vector3(SIZE.x - 0.06, SIZE.y - 0.08, 0.035), at + Vector3(0, 0, front), Palette.WOOD.lightened(0.25), 0.014, "wood")
	Shapes.rbox(whole, Vector3(0.028, 0.2, 0.035), at + Vector3(0.13, 0.02, front + 0.03), Palette.CREAM, 0.012, "enamel")
	Shapes.rbox(whole, Vector3(SIZE.x + 0.01, 0.1, SIZE.z - 0.05), Vector3(0, 0.06, 0), Palette.DARK, 0.01)
	Shapes.merge(whole, "locker")
	_colored.append(Shapes.rbox(on, Vector3(SIZE.x - 0.06, 0.5, 0.037), at + Vector3(0, 0.62, front + 0.004), STYLES[_style].color, 0.014, "smooth"))
	for k in 3:
		_slits.append(Shapes.rbox(on, Vector3(0.2, 0.02, 0.01), at + Vector3(0, SIZE.y * 0.36 - k * 0.055, front + 0.02), STYLES[_style].color.darkened(0.28), 0.004, "smooth"))

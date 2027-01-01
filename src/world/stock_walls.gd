extends Node3D
## The walls of the stock room, in a look cooks choose while they build (see wall_look.gd): plain plaster from the start,
## tiles like the kitchen's, or two paints with a band.

const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const WallLook = preload("res://src/world/wall_look.gd")

const PIECE := "walls_stock"
const STYLES := [
	{"dots": [Color(0.96, 0.8, 0.52), Color(0.93, 0.79, 0.64)]},
	WallLook.KITCHEN[0],
	{"kind": 0, "base": Color(0.87, 0.82, 0.72), "band": Color(0.27, 0.49, 0.71), "more": WallLook.IVORY, "dots": [Color(0.94, 0.89, 0.78), Color(0.27, 0.49, 0.71)]},
	{"kind": 0, "base": Color(0.9, 0.76, 0.47), "band": Color(0.87, 0.83, 0.74), "more": WallLook.IVORY, "dots": [Color(0.96, 0.82, 0.52), Color(0.94, 0.9, 0.81)]},
]

var _faces: Array[MeshInstance3D] = []
var _looks := []  # the material of each style


func _init() -> void:
	for style: Dictionary in STYLES:
		if not style.has("kind"):
			_looks.append(Materials.of(Palette.HALL_WALL))
			continue
		var it := ShaderMaterial.new()
		it.shader = WallLook.TILED if style.has("joint") else WallLook.DRAWN
		for part: String in style.keys().filter(func(key): return key != "dots"):
			it.set_shader_parameter(part, style[part])
		if style.has("band"):
			it.set_shader_parameter("everywhere", true)
		_looks.append(it)


func set_style(style: int) -> void:
	for face in _faces:
		face.material_override = _looks[style]


## One more wall of the room: what is seen, and what the crosshair finds.
func add(face: MeshInstance3D, body: StaticBody3D) -> void:
	_faces.append(face)
	face.material_override = _looks[0]
	body.set_meta(FloorLook.PIECE, PIECE)

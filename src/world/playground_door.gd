extends Node3D
## The glass doors in the far wall of the dining hall, to the playground (playground.gd). Kids come in and
## leave this way, and cooks go out to play: the doors swing out when one of them comes near.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Config = preload("res://src/game/config.gd")

const WALL := -12.0  # z of its inner face
const THICK := 0.3
const MIDDLE: float = Config.ENTRANCE.x
const WIDE := 1.5
const HIGH := 2.25
const LEAF := WIDE / 2.0 - 0.07
const OPENS_AT := 1.25  # how close a kid comes before the doors open…
const OPENS_FOR_COOKS := 1.9  # …and a cook, who is quicker
const FRAME := Palette.HALL_BAND

var game: Node
var _doors: Array[Node3D] = []
var _open := 0.0


func _ready() -> void:
	_build_wall()
	_build_frame()
	for side: float in [-1.0, 1.0]:
		_build_door(side)


## The far wall, with a way through.
func _build_wall() -> void:
	var from := MIDDLE - WIDE / 2.0
	var to := MIDDLE + WIDE / 2.0
	var z := WALL - THICK / 2.0
	Blocks.solid(self, Vector3(from + 7.3, 3, THICK), Vector3((from - 7.3) / 2.0, 1.5, z), Palette.HALL_WALL)
	Blocks.solid(self, Vector3(7.0 - to, 3, THICK), Vector3((7.0 + to) / 2.0, 1.5, z), Palette.HALL_WALL)
	_flat(self, Vector3(WIDE, 3.0 - HIGH, THICK), Vector3(MIDDLE, (3.0 + HIGH) / 2.0, z), Palette.HALL_WALL)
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
	var near: bool = game != null and (game.kids.get_children().any(_comes.bind(OPENS_AT)) or game.network.players.values().any(_comes.bind(OPENS_FOR_COOKS)))
	var was := _open
	_open = move_toward(_open, 1.0 if near else 0.0, delta * (4.0 if near else 1.8))
	if _open != was:
		var turned := smoothstep(0.0, 1.0, _open) * 1.75
		_doors[0].rotation.y = turned
		_doors[1].rotation.y = -turned


func _comes(who: Node3D, close: float) -> bool:
	return absf(who.position.x - MIDDLE) < 1.0 and absf(who.position.z - WALL) < close


func _flat(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var it := Shapes.part(parent, box, at, color)
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it

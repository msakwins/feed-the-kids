extends Node3D
## The two doors of the school, on the left of the playground. Closed, but when a kid goes through.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const HIGH := 2.31
const THICK := 0.055
const GLASS := Color(0.42, 0.56, 0.64)
const OPENS_AT := 1.5  # how close a kid comes before they open
const WIDE_OPEN := 1.5  # how far they turn

var game: Node
var _wide := 0.0
var _doors: Array[Node3D] = []
var _open := 0.0


## Between two posts, `wide` apart along z. The playground is on the +x side.
func build(wide: float) -> void:
	_wide = wide
	for side: float in [-1.0, 1.0]:
		var long := wide / 2.0 - 0.004
		var hinge := Shapes.pivot(self, Vector3(-0.03, 0, side * wide / 2.0))
		var z := -side * long / 2.0
		Shapes.rbox(hinge, Vector3(THICK, HIGH, long), Vector3(0, HIGH / 2.0 + 0.012, z), Palette.HALL_BAND.darkened(0.12), 0.012, "enamel")
		for face: float in [-1.0, 1.0]:
			Shapes.rbox(hinge, Vector3(0.012, 0.72, long - 0.3), Vector3(face * THICK / 2.0, 1.66, z), GLASS, 0.004, "smooth")
			Shapes.rbox(hinge, Vector3(0.012, 0.62, long - 0.3), Vector3(face * THICK / 2.0, 0.55, z), Palette.HALL_BAND.darkened(0.2), 0.004, "enamel")
			Shapes.rbox(hinge, Vector3(0.03, 0.3, 0.028), Vector3(face * (THICK / 2.0 + 0.022), 1.05, -side * (long - 0.075)), Palette.MUSTARD, 0.012, "enamel")
		Shapes.merge(hinge)
		_doors.append(hinge)


func _process(delta: float) -> void:
	var was := _open
	var near: bool = game.kids.get_children().any(func(kid): return absf(kid.position.x - position.x) < OPENS_AT and absf(kid.position.z - position.z) < _wide)
	_open = move_toward(_open, 1.0 if near else 0.0, delta * (4.0 if near else 1.8))
	if _open != was:
		for i in 2:
			_doors[i].rotation.y = (i * 2.0 - 1.0) * WIDE_OPEN * smoothstep(0.0, 1.0, _open)

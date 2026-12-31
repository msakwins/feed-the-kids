extends "res://src/stations/cold_shelf.gd"
## The glass fridge for the desserts, with its two doors: the easy one on the two lower shelves, the cooked one above.

const ROWS := 4
const IN_A_ROW := 8  # two behind each other, four times
const COLUMNS := [-0.51, -0.195, 0.195, 0.51]  # two behind each door, clear of its frame
const LINES := [-0.135, 0.16]  # the front one first
const FIRST := 0.42
const APART := 0.285
const DOOR := Vector2(0.675, 1.14)

var _doors: Array[Node3D] = []

func _init() -> void:
	holds = ROWS * IN_A_ROW
	fills = "E : remplir les desserts"


func _build() -> void:
	var yellow := Palette.SAGE
	var cream := Palette.CREAM.lightened(0.25)
	var back := size.z / 2.0
	Shapes.shadow(self, Vector2(size.x, size.z), Vector3(0, -top + 0.002, 0), 0.1, 0.45)
	Shapes.rbox(self, Vector3(size.x - 0.08, 0.1, size.z - 0.08), Vector3(0, -top + 0.05, 0), Palette.DARK, 0.02)
	Shapes.rbox(self, Vector3(size.x, 0.32, size.z), Vector3(0, -top + 0.24, 0), yellow, 0.06, "enamel")
	Shapes.rbox(self, Vector3(size.x, size.y - 0.3, 0.06), Vector3(0, 0, back - 0.03), yellow, 0.025, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.08, size.y - 0.25, size.z), Vector3(side * (size.x / 2.0 - 0.04), 0.0, 0), yellow, 0.03, "enamel")
	Shapes.rbox(self, Vector3(size.x + 0.04, 0.27, size.z + 0.03), Vector3(0, top - 0.135, 0), yellow, 0.045, "enamel")
	_lit_back(Vector2(size.x - 0.16, 1.15), Vector3(0, 0.08, back - 0.066))
	for row in ROWS:
		Shapes.rbox(self, Vector3(size.x - 0.16, 0.018, size.z - 0.14), Vector3(0, _shelf_y(row) - 0.009, 0.02), Palette.CREAM.lightened(0.35), 0.006, "enamel")
		Shapes.rbox(self, Vector3(size.x - 0.16, 0.03, 0.014), Vector3(0, _shelf_y(row) - 0.005, front + 0.09), Palette.STEEL.lightened(0.2), 0.006, "steel")
	for side: float in [-1.0, 1.0]:
		var hinge := Shapes.pivot(self, Vector3(side * (DOOR.x + 0.004), 0.075, front - 0.004))
		var door := Shapes.pivot(hinge, Vector3(-side * DOOR.x / 2.0, 0, 0))
		Shapes.rbox(door, Vector3(DOOR.x - 0.05, DOOR.y - 0.06, 0.01), Vector3.ZERO, Color(0.82, 0.94, 1.0, 0.13), 0.004)
		for y: float in [-1.0, 1.0]:
			Shapes.rbox(door, Vector3(DOOR.x, 0.06, 0.036), Vector3(0, y * (DOOR.y / 2.0 - 0.03), 0), cream, 0.016, "enamel")
		for x: float in [-1.0, 1.0]:
			Shapes.rbox(door, Vector3(0.06, DOOR.y, 0.036), Vector3(x * (DOOR.x / 2.0 - 0.03), 0, 0), cream, 0.016, "enamel")
		Fittings.handle(door, Vector3(-side * (DOOR.x / 2.0 - 0.03), 0, -0.018), 0.46, true, Palette.STEEL.lightened(0.3), 0.02)
		_doors.append(hinge)
	Shapes.rbox(self, Vector3(0.7, 0.19, 0.02), Vector3(0, top - 0.135, front - 0.018), cream, 0.009, "enamel")
	for i in 3:
		Fittings.picture(self, ["apples", "yogurt", "apples"][i], Vector3((i - 1) * 0.2, top - 0.135, front - 0.031), 0.15)
	_vent(Vector3(0, -top + 0.24, front - 0.006), size.x - 0.5, 4, yellow)
	_contents = Shapes.pivot(self)


func _shelf_y(row: int) -> float:
	return -top + FIRST + row * APART


func _helping_scale() -> float:
	return 1.85


## The front of a shelf first, then behind it.
func _spots() -> Array:
	var out := []
	for row in range(ROWS - 1, -1, -1):
		for i in IN_A_ROW:
			out.append(Vector3(COLUMNS[i % 4], _shelf_y(row), LINES[int(i / 4.0)]))
	return out


func _on_used() -> void:
	_swing_open(_doors[0], "y", 1.4)
	_swing_open(_doors[1], "y", -1.4)


func sticks_out(x: float) -> float:
	return swept(DOOR.x, _doors[0].rotation.y, DOOR.x - absf(x))

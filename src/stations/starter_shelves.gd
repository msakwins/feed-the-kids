extends "res://src/stations/cold_shelf.gd"
## Open shelves for the starters, low enough for kids.

const ROWS := 3
const IN_A_ROW := 4
const DEEP := 2
const FIRST := 0.17  # the lowest shelf, from the floor
const APART := 0.27
const SHELF := 0.47


func _init() -> void:
	holds = ROWS * IN_A_ROW * DEEP
	fills = "E : remplir les entrées"


func _build() -> void:
	var blue := Palette.COUNTER_BLUE
	var back := size.z / 2.0
	Shapes.shadow(self, Vector2(size.x, size.z), Vector3(0, -top + 0.002, 0), 0.08, 0.4)
	Shapes.rbox(self, Vector3(size.x, 0.12, size.z), Vector3(0, -top + 0.06, 0), blue, 0.04, "enamel")
	Shapes.rbox(self, Vector3(size.x - 0.04, size.y - 0.1, 0.035), Vector3(0, 0, back - 0.02), blue, 0.014, "enamel")
	_lit_back(Vector2(size.x - 0.09, size.y - 0.24), Vector3(0, 0, back - 0.045))
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.045, size.y - 0.12, size.z - 0.03), Vector3(side * (size.x / 2.0 - 0.0225), 0, 0.005), blue, 0.018, "enamel")
	for row in ROWS:
		var edge := back - 0.05 - SHELF
		Shapes.rbox(self, Vector3(size.x - 0.09, 0.02, SHELF), Vector3(0, _shelf_y(row) - 0.01, back - 0.05 - SHELF / 2.0), Palette.CREAM.lightened(0.35), 0.007, "enamel")
		Shapes.rbox(self, Vector3(size.x - 0.085, 0.042, 0.02), Vector3(0, _shelf_y(row) + 0.004, edge), Palette.WOOD, 0.008, "wood")
	Shapes.rbox(self, Vector3(size.x + 0.04, 0.12, size.z + 0.03), Vector3(0, top - 0.06, 0), blue, 0.05, "enamel")
	Shapes.rbox(self, Vector3(size.x - 0.14, 0.012, 0.03), Vector3(0, top - 0.123, front + 0.07), Color.WHITE, 0.005).material_override = Materials.glowing(Color(1, 0.98, 0.9), Color(0.9, 0.85, 0.7))
	Shapes.rbox(self, Vector3(0.25, 0.19, 0.025), Vector3(0, top + 0.075, front + 0.05), Palette.CREAM.lightened(0.35), 0.011, "enamel")
	Fittings.picture(self, "grated_carrots", Vector3(0, top + 0.08, front + 0.035), 0.155)
	_contents = Shapes.pivot(self)


func _shelf_y(row: int) -> float:
	return -top + FIRST + row * APART


func _helping_scale() -> float:
	return 1.35


func _spots() -> Array:
	var out := []
	for row in range(ROWS - 1, -1, -1):
		for i in IN_A_ROW * DEEP:
			out.append(Vector3(((i % IN_A_ROW) - 1.5) * 0.215, _shelf_y(row), size.z / 2.0 - 0.43 + int(i / float(IN_A_ROW)) * 0.2))
	return out

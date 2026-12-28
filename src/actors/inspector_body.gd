extends "res://src/actors/cook_body.gd"
## The school inspector: built like a cook, a little taller, in a suit, with a clipboard in both hands.

const CookFace = preload("res://src/actors/cook_face.gd")

const TALLER := 1.1
## `coat`, `shirt`, `tie`: colours. `long`: the coat goes down to the knees. `face`: more of cook_face.gd, over the look's own.
const LOOKS := [
	{"coat": Color(0.36, 0.4, 0.5), "legs": Color(0.32, 0.35, 0.44), "shirt": Palette.COTTON, "tie": Color(0.72, 0.27, 0.27), "long": false, "face": "moustache",
		"look": {"hat": 4, "hair": 0, "face": 1, "outfit": 0, "apron": 0, "color": 5, "hair_color": 2, "skin": 0}},
	{"coat": Color(0.8, 0.68, 0.5), "legs": Color(0.36, 0.33, 0.36), "shirt": Palette.COTTON, "tie": Color(0.3, 0.45, 0.4), "long": true, "face": "",
		"look": {"hat": 5, "hair": 1, "face": 2, "outfit": 0, "apron": 0, "color": 4, "hair_color": 0, "skin": 3}},
	{"coat": Color(0.5, 0.36, 0.3), "legs": Color(0.3, 0.3, 0.38), "shirt": Color(0.86, 0.9, 0.95), "tie": Color(0.85, 0.65, 0.3), "long": false, "face": "",
		"look": {"hat": 4, "hair": 2, "face": 1, "outfit": 0, "apron": 0, "color": 5, "hair_color": 4, "skin": 1}},
]
const BOARD := Vector3(0.23, 0.3, 0.014)
const BOARD_AT := Vector3(0, 0.72, -0.37)  # in front of the belly…
const BOARD_UP := 0.05  # …higher when they write
const TILT := -0.95

static var chosen := 0  # which of LOOKS

var _wears: Dictionary
var _board: Node3D
var _walk: WalkCycle
var _up := 0.0


func dress() -> void:
	_wears = LOOKS[chosen]
	_sleeve = _wears.coat
	_trousers = _wears.legs
	_trousers_cloth = "fabric"
	build(_wears.look)
	scale = BUILD * TALLER
	rotation.y = PI  # cooks face -z
	if _wears.face != "":
		CookFace.build(_head.get_child(0), _wears.face, CookLook.hair(_wears.look))
	_board = _build_board()


func _build_jacket() -> void:
	_apron = _wears.shirt  # the cuffs
	var outline := PackedVector2Array([Vector2(0, 1.085)])
	for i in 25:
		var y := lerpf(FIGURE[-1].y, FIGURE[0].y, i / 24.0)
		outline.append(Vector2(_girth(y), y))
	outline.append_array([Vector2(_girth(FIGURE[0].y) - 0.02, FIGURE[0].y - 0.014), Vector2(0, FIGURE[0].y + 0.01)])
	Shapes.part(_upper, Shapes.lathe(outline, 48), Vector3.ZERO, _wears.coat, "fabric").scale.z = FLAT
	_front(0.7, 1.06, 0.62, 0.006, _wears.shirt)
	for side: float in [-1.0, 1.0]:
		_lapel(side)
	var tie := []
	for i in 10:  # wider and wider, then a point
		var y := 1.03 - i * 0.034
		var wide := lerpf(0.016, 0.034, i / 8.0) if i < 9 else 0.003
		tie.append([_on_jacket(0.0, y, 0.013), Vector3(wide, 0, 0), Vector3(0, 0, 0.009)])
	Shapes.part(_upper, Shapes.loft("tie", tie, 3, 14), Vector3.ZERO, _wears.tie, "fabric")
	Shapes.sphere(_upper, 0.5, 1.0, _on_jacket(0.0, 1.03, 0.022), _wears.tie.darkened(0.08), "fabric").scale = Vector3(0.06, 0.045, 0.04)
	for y: float in [0.56, 0.65]:
		Shapes.sphere(_upper, 0.017, 0.02, _on_jacket(0.0, y, 0.002), _wears.coat.darkened(0.35))
	if _wears.long:
		var skirt := PackedVector2Array([Vector2(0.2, 0.47), Vector2(0.272, 0.46), Vector2(0.29, 0.4), Vector2(0.305, 0.3), Vector2(0.312, 0.23), Vector2(0.3, 0.222), Vector2(0.28, 0.24), Vector2(0.2, 0.4)])
		Shapes.part(_upper, Shapes.lathe(skirt, 48), Vector3.ZERO, _wears.coat, "fabric").scale.z = FLAT
		_band(0.6, 0.65, 0.016, _wears.coat.darkened(0.18))


## The shirt, in a V down to `low`.
func _front(low: float, high: float, half: float, out: float, color: Color) -> void:
	const ROWS := 14
	const COLUMNS := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var at := func(row: int, column: int) -> void:
		var up := row / float(ROWS)
		st.add_vertex(_on_jacket((column / float(COLUMNS) * 2.0 - 1.0) * half * up, lerpf(low, high, up), out))
	for row in ROWS:
		for column in COLUMNS:
			for c: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				at.call(row + c[0], column + c[1])
	st.generate_normals()
	Shapes.part(_upper, Shapes.shared(st), Vector3.ZERO, color, "fabric")


func _lapel(side: float) -> void:
	var line := []
	for i in 9:
		var up := i / 8.0
		var wide := 0.034 * sin(PI * clampf(up * 0.8 + 0.12, 0.0, 1.0))
		var middle := _on_jacket(side * 0.62 * up, lerpf(0.7, 1.05, up), 0.012)
		line.append([middle, Vector3(side * wide, 0, wide * 0.4 * up), Vector3(0, 0, 0.007)])
	Shapes.part(_upper, Shapes.loft("lapel_%d" % side, line, 4, 10), Vector3.ZERO, _wears.coat.lightened(0.08), "fabric")


func _build_apron() -> void:
	pass


func _build_scarf() -> void:
	Shapes.part(_upper, Shapes.lathe(PackedVector2Array([Vector2(0.09, 1.09), Vector2(0.118, 1.088), Vector2(0.135, 1.07), Vector2(0.142, 1.045),
		Vector2(0.135, 1.025), Vector2(0.1, 1.018)]), 40), Vector3.ZERO, _wears.shirt, "fabric").scale.z = 0.92


func _build_board() -> Node3D:
	var board := Shapes.pivot(self, BOARD_AT)
	Shapes.rbox(board, BOARD, Vector3.ZERO, Palette.WOOD.darkened(0.1), 0.012, "wood")
	Shapes.rbox(board, Vector3(BOARD.x - 0.03, BOARD.y - 0.05, 0.004), Vector3(0, -0.012, 0.009), Palette.COTTON, 0.002)
	Shapes.rbox(board, Vector3(0.09, 0.028, 0.02), Vector3(0, BOARD.y / 2.0 - 0.012, 0.012), Color(0.42, 0.42, 0.48), 0.008, "enamel")
	for i in 5:
		Shapes.rbox(board, Vector3(0.12 if i % 2 else 0.15, 0.007, 0.002), Vector3(-0.012, 0.07 - i * 0.036, 0.0115), Color(0.6, 0.62, 0.7), 0.001)
	return board


func animate_visit(delta: float, at: Vector3, is_looking: bool) -> void:
	if _walk == null:
		_walk = WalkCycle.new(at, 4.5)
		_walk.travel = TRAVEL * TALLER
	_walk.update(at, delta)
	_up = move_toward(_up, 1.0 if is_looking else 0.0, delta * 2.0)
	_board.position = BOARD_AT + Vector3(0, BOARD_UP * smoothstep(0.0, 1.0, _up), 0)
	_board.rotation.x = TILT
	var edge := BOARD.x / 2.0 + 0.004
	hold([_board.to_global(Vector3(-edge, -0.02, 0)), _board.to_global(Vector3(edge, -0.02, 0))])
	animate(delta, _walk, 0.0, 0.0)
	_head.rotation.x -= 0.22 * _up


## They come in again from outside.
func stand_at(at: Vector3) -> void:
	if _walk != null:
		_walk.stand(at)

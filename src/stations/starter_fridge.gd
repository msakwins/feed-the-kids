extends "res://src/stations/cold_shelf.gd"
## The glass fridge for the starters, on the serving counter: kids take one on their way to the main dish. Its curved glass
## goes up for them, and cooks fill it from behind, where a door slides. The easy starter is below, the other one above.

const IN_A_ROW := 4
const DEEP := 2
const APART := 0.212  # along x
const LOW := 0.164  # the two shelves, from the counter
const HIGH := 0.341
const CURVE := 0.17  # the radius of the glass, at the top
const STRAIGHT := [0.16, 0.29]  # its lower part, from the counter
const LINE := -0.235  # where it stands, along z
const GLASS := Color(0.82, 0.94, 1.0, 0.16)
const LIFTS := 0.75

var _glass: Node3D
var _slider: Node3D
var _slide: Tween


func _init() -> void:
	holds = IN_A_ROW * DEEP * 2
	fills = "E : remplir les entrées"


## The curve of its sides: across, then up.
static func _curve(i: int, steps: int, from: float) -> Vector2:
	var t := i / float(steps) * PI / 2.0
	return Vector2(LINE + CURVE * (1.0 - cos(t)), from + 0.21 * sin(t))


func _build() -> void:
	var yellow := Palette.SAGE
	var cream := Palette.CREAM.lightened(0.25)
	var steel := Palette.STEEL.lightened(0.25)
	var it := Shapes.pivot(self, Vector3(0, -top, 0))
	Shapes.shadow(it, Vector2(size.x, size.z), Vector3(0, 0.002, 0), 0.06, 0.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			Shapes.cylinder(it, 0.022, 0.03, Vector3(x * (size.x / 2.0 - 0.07), 0.015, z * (size.z / 2.0 - 0.06)), Palette.DARK)
	Shapes.rbox(it, Vector3(size.x, 0.125, size.z), Vector3(0, 0.09, 0), yellow, 0.035, "enamel")
	Shapes.rbox(it, Vector3(size.x - 0.06, 0.012, size.z - 0.05), Vector3(0, 0.157, 0), cream, 0.005, "enamel")
	for i in 4:
		Shapes.rbox(it, Vector3(0.26, 0.009, 0.01), Vector3(0.26, 0.062 + i * 0.018, front - 0.002), yellow.darkened(0.3), 0.004)
	Shapes.rbox(it, Vector3(0.24, 0.085, 0.014), Vector3(-0.3, 0.09, front - 0.004), cream, 0.007, "enamel")
	for i in 2:
		Fittings.picture(it, ["bowl_cucumbers", "grated_carrots"][i], Vector3(-0.245 - i * 0.11, 0.09, front - 0.014), 0.078)
	var side := PackedVector2Array([Vector2(LINE, 0.0)])
	for i in 11:
		side.append(_curve(i, 10, 0.16))
	side.append_array([Vector2(0.25, 0.37), Vector2(0.25, 0.0)])
	for x: float in [-1.0, 1.0]:
		Shapes.part(it, Shapes.slab("starter_side", side, 0.03, 0.008), Vector3(x * (size.x / 2.0 - 0.02), 0.13, 0), yellow, "enamel").rotation.y = -PI / 2.0
	Shapes.rbox(it, Vector3(size.x, 0.035, 0.36), Vector3(0, 0.515, 0.085), yellow, 0.016, "enamel")
	Shapes.rbox(it, Vector3(size.x - 0.1, 0.014, 0.03), Vector3(0, 0.492, -0.05), Color.WHITE, 0.005).material_override = Materials.glowing(Color(1, 0.98, 0.9), Color(0.9, 0.85, 0.7))
	Shapes.rbox(it, Vector3(size.x - 0.05, 0.016, 0.02), Vector3(0, 0.168, LINE), steel, 0.006, "steel")
	Shapes.rbox(it, Vector3(size.x - 0.08, 0.01, 0.43), Vector3(0, HIGH - 0.006, 0.02), Color(0.9, 0.97, 1.0, 0.45), 0.003)
	Shapes.rbox(it, Vector3(size.x - 0.08, 0.018, 0.012), Vector3(0, HIGH - 0.006, -0.197), steel, 0.005, "steel")
	_build_glass(it)
	for i in 2:
		var door := _build_door(it, Vector3(-0.223 + i * 0.446, 0.325, 0.248 + i * 0.014), -1.0 if i == 0 else 1.0, cream, steel)
		if i == 1:
			_slider = door
	_contents = Shapes.pivot(it)


## In strips, all held along the top.
func _build_glass(it: Node3D) -> void:
	var hinge := Vector2(LINE + CURVE, 0.5)
	_glass = Shapes.pivot(it, Vector3(0, hinge.y, hinge.x))
	var last := Vector2(LINE, STRAIGHT[0] + 0.012)
	for i in 11:
		var next := _curve(i, 10, STRAIGHT[1])
		var way := next - last
		var middle := (last + next) / 2.0 - hinge
		Shapes.rbox(_glass, Vector3(size.x - 0.07, way.length(), 0.006), Vector3(0, middle.y, middle.x), GLASS, 0.0).rotation.x = atan2(way.x, way.y)
		last = next


func _build_door(it: Node3D, at: Vector3, bar: float, cream: Color, steel: Color) -> Node3D:
	var door := Shapes.pivot(it, at)
	Shapes.rbox(door, Vector3(0.43, 0.31, 0.006), Vector3.ZERO, GLASS, 0.002)
	for y: float in [-1.0, 1.0]:
		Shapes.rbox(door, Vector3(0.45, 0.022, 0.013), Vector3(0, y * 0.153, 0), cream, 0.005, "enamel")
	for x: float in [-1.0, 1.0]:
		Shapes.rbox(door, Vector3(0.022, 0.32, 0.013), Vector3(x * 0.215, 0, 0), cream, 0.005, "enamel")
	Shapes.rbox(door, Vector3(0.016, 0.11, 0.02), Vector3(bar * 0.17, 0, 0.014), steel, 0.006, "steel")
	return door


func _helping_scale() -> float:
	return 1.3


## The row in front of the kids first.
func _spots() -> Array:
	var out := []
	for y: float in [HIGH, LOW]:
		for i in IN_A_ROW * DEEP:
			out.append(Vector3(((i % IN_A_ROW) - 1.5) * APART, y, 0.1 if i >= IN_A_ROW else -0.115 if y == HIGH else -0.135))
	return out


## Its glass is up while a kid takes one.
func _process(delta: float) -> void:
	var up: bool = visible and game.is_loaded and game.kids.get_children().any(func(kid): return kid.takes == "starter")
	_glass.rotation.x = move_toward(_glass.rotation.x, LIFTS if up else 0.0, delta * 3.5)


func _on_used() -> void:
	if _slide != null:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_slider, "position:x", -0.17, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_slide.tween_interval(OPEN_TIME)
	_slide.tween_property(_slider, "position:x", 0.223, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

extends "res://src/stations/station.gd"
## The breaker box in the electrical room. In a power cut its levers drop; the
## power is back once a cook has pushed them all up. `count` = levers up.

const UP := -0.75  # their angles
const DOWN := 0.75
const ON := Color(0.35, 0.95, 0.45)
const OFF := Color(1.0, 0.25, 0.2)

var _panel: Node3D
var _levers: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []


func reset() -> void:
	super()
	count = Config.LEVERS
	refresh()


## Host only: the power goes off.
func trip() -> void:
	count = 0
	refresh()


func prompt(_hand) -> String:
	return "E : relever une manette" if count < Config.LEVERS else ""


func _use(_peer: int, _hand) -> void:
	if count >= Config.LEVERS:
		return
	count += 1
	if count == Config.LEVERS:
		game.service.restore_power()


## The panel, without its cables.
func outlined() -> Array:
	return [_panel]


func _build() -> void:
	Shapes.wall_shadow(self, Vector2(size.x, size.y), Vector3(0, -0.02, size.z / 2.0 - 0.004), 0.12, 0.4).rotation.y = PI
	_panel = Shapes.pivot(self)
	Shapes.rbox(_panel, size, Vector3.ZERO, Palette.CREAM, 0.03, "enamel")
	Shapes.rbox(_panel, Vector3(size.x - 0.1, 0.5, 0.02), Vector3(0, -0.12, front - 0.001), Palette.DARK, 0.02)
	Shapes.rbox(_panel, Vector3(size.x - 0.1, 0.22, 0.02), Vector3(0, 0.29, front - 0.001), Palette.YELLOW, 0.02, "enamel")
	Fittings.picture(_panel, "power", Vector3(0, 0.29, front - 0.016), 0.19)
	for i in Config.LEVERS:
		var x := (1 - i) * 0.21  # from left to right, seen from the front
		Shapes.rbox(_panel, Vector3(0.15, 0.34, 0.03), Vector3(x, -0.16, front - 0.014), Palette.STEEL, 0.014, "steel")
		Shapes.rbox(_panel, Vector3(0.036, 0.24, 0.012), Vector3(x, -0.16, front - 0.03), Palette.DARK.darkened(0.3), 0.005)
		var lever := Shapes.pivot(_panel, Vector3(x, -0.16, front - 0.02))
		Shapes.cylinder(lever, 0.013, 0.13, Vector3(0, 0, -0.065), Palette.STEEL.lightened(0.2), "steel").rotation.x = PI / 2.0
		Shapes.rbox(lever, Vector3(0.1, 0.045, 0.045), Vector3(0, 0, -0.14), Palette.RED, 0.018, "enamel")
		lever.rotation.x = -UP
		_levers.append(lever)
		var lamp := Shapes.sphere(_panel, 0.02, 0.04, Vector3(x, 0.07, front - 0.014), ON)
		lamp.material_override = Materials.glowing(ON, ON, 1.2)
		_lamps.append(lamp)
	# Cables in a duct, up to the ceiling.
	Shapes.rbox(self, Vector3(0.14, 1.2, 0.06), Vector3(0.12, top + 0.59, size.z / 2.0 - 0.035), Palette.CREAM.darkened(0.08), 0.01)
	for i in 3:
		Shapes.cylinder(self, 0.013, 1.2, Vector3(-0.12 - i * 0.045, top + 0.59, size.z / 2.0 - 0.02), [Palette.DARK, Palette.RED, Palette.DEEP_BLUE][i])


func _update_look() -> void:
	for i in _lamps.size():
		var color := ON if i < count else OFF
		_lamps[i].material_override.albedo_color = color
		_lamps[i].material_override.emission = color


func _process(delta: float) -> void:
	for i in _levers.size():
		_levers[i].rotation.x = lerp_angle(_levers[i].rotation.x, -UP if i < count else -DOWN, minf(1.0, 16.0 * delta))

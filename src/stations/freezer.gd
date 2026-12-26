extends "res://src/stations/stock_station.gd"
## A chest freezer with a big frost star. The lid lifts on bags of
## fries and vegetables in clear boxes.

const Steam = preload("res://src/stations/steam.gd")
const WALL := 0.06
const DEEP := 0.3
const BOX := Vector3(0.33, 0.17, 0.33)

var _hinge: Node3D
var _cold: CPUParticles3D
var _boxes: BoxShelves
var _filled_with: Array = []


func _init() -> void:
	holds = Food.FROZEN.keys()
	has_door = true


func _build() -> void:
	Shapes.frame(self, Vector2(size.x, size.z), -top, WALL, size.y, Palette.SAGE)
	Shapes.rbox(self, Vector3(size.x - WALL, 0.02, size.z - WALL), Vector3(0, top - DEEP, 0), Color(0.93, 0.98, 1.0), 0.004)
	for side: float in [-1.0, 1.0]:  # white inside
		Shapes.rbox(self, Vector3(size.x - WALL * 2.0, DEEP, 0.01), Vector3(0, top - DEEP / 2.0 - 0.01, side * (size.z / 2.0 - WALL - 0.004)), Palette.CHINA, 0.004)
		Shapes.rbox(self, Vector3(0.01, DEEP, size.z - WALL * 2.0), Vector3(side * (size.x / 2.0 - WALL - 0.004), top - DEEP / 2.0 - 0.01, 0), Palette.CHINA, 0.004)
	Shapes.frame(self, Vector2(size.x, size.z), top - 0.01, 0.05, 0.03, SEAM)
	var spots := []
	for x: float in [0.355, 0.0, -0.355]:
		for z: float in [0.17, -0.18]:
			spots.append(Vector3(x, top - DEEP + 0.012, z))
	_boxes = BoxShelves.new(spots, BOX, false)
	places = spots.size()
	_boxes.visible = false
	add_child(_boxes)
	_cold = Steam.new(Vector2(size.x - 0.3, size.z - 0.3), 10)
	_cold.one_shot = true
	_cold.explosiveness = 0.6
	_cold.position.y = top + 0.05
	add_child(_cold)
	# The lid, hinged at the back.
	_hinge = Shapes.pivot(self, Vector3(0, top + 0.05, -front))
	Shapes.rbox(_hinge, Vector3(size.x + 0.03, 0.07, size.z + 0.03), Vector3(0, 0.02, front), Palette.SAGE.lightened(0.3), 0.034, "enamel")
	Shapes.rbox(_hinge, Vector3(size.x - 0.16, 0.02, size.z - 0.16), Vector3(0, 0.055, front), Palette.SAGE.darkened(0.03), 0.008)
	Fittings.handle(_hinge, Vector3(0, 0.02, front * 2.0 - 0.01), 0.5, false, Palette.CREAM.lightened(0.3), 0.02)
	for x: float in [-0.35, 0.35]:
		Shapes.rbox(self, Vector3(0.12, 0.06, 0.05), Vector3(x, top, -front), Palette.STEEL_DARK, 0.012)
	var display := Shapes.rbox(self, Vector3(0.16, 0.07, 0.01), Vector3(0.35, top - 0.2, front - 0.006), Palette.BLUE, 0.004)
	display.material_override = Materials.glowing(Color(0.55, 0.85, 0.8), Color(0.35, 0.65, 0.6))
	_vent(Vector3(0.3, -0.38, front - 0.006), 0.36, 5, Palette.SAGE)
	_build_snowflake(Vector3(-0.28, -0.03, front - 0.004))
	_plinth()
	Fittings.side_panels(self, size, -0.34, top - 0.06, Palette.SAGE)
	for side: float in [-1.0, 1.0]:
		Fittings.foot(self, Vector3(side * (size.x / 2.0 - 0.09), -top, front - 0.03))


## A white snowflake with little branches, on a round plate.
func _build_snowflake(at: Vector3) -> void:
	const WHITE := Color(0.96, 0.98, 0.96)
	Shapes.cylinder(self, 0.16, 0.014, at, Palette.SAGE.darkened(0.18), "enamel").rotation.x = PI / 2.0
	for i in 6:
		var arm := Shapes.pivot(self, at + Vector3(0, 0, -0.01))
		arm.rotation.z = i * PI / 3.0
		Shapes.rbox(arm, Vector3(0.024, 0.125, 0.012), Vector3(0, 0.0625, 0), WHITE, 0.003)
		for side: float in [-1.0, 1.0]:
			Shapes.rbox(arm, Vector3(0.018, 0.045, 0.012), Vector3(side * 0.016, 0.09, 0), WHITE, 0.003).rotation.z = -side * 0.8


func _update_look() -> void:
	if _filled_with != on_shelves():
		_filled_with = on_shelves()
		_boxes.fill(_filled_with)
	for good: String in _filled_with:
		_boxes.show_left(good, Menu.units(good, stock(good)))
	_show_sign(Vector3(0, top + 0.36, -front + 0.06))  # behind the lid


func _box_shelves() -> BoxShelves:
	return _boxes


func _show_door(share: float) -> void:
	if not _boxes.visible:
		_cold.restart()
	_boxes.visible = share > 0.0
	_hinge.rotation.x = 1.2 * share


func rim() -> float:
	return top + 0.16


## The bar of its lid.
func _door_hands(now: Job) -> Array:
	return now.right(_hinge.to_global(Vector3(-0.1, 0.02, front * 2.0 - 0.066)), global_basis.x)

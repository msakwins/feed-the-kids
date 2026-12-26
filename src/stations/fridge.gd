extends "res://src/stations/stock_station.gd"
## A tall fridge. Its big door opens on shelves with today's fresh food.

const ROOM := 0.15  # around the door, for who stands there
const DOOR_BOTTOM := -0.72
const DOOR_TOP := 0.96
const WALL := 0.06
const BOX := Vector3(0.48, 0.2, 0.46)

var _hinge: Node3D
var _shelves: BoxShelves
var _filled_with: Array = []


func _init() -> void:
	holds = ["raw_steak", "raw_fish", "raw_chicken", "carbo", "cream", "cheese", "raw_cucumbers", "salad", "tomatoes", "eggs", "raw_sausage", "raw_merguez", "pastry", "frangipane", "batter", "dough"]
	has_door = true


func _build() -> void:
	_build_inside()
	_build_door()
	_vent(Vector3(0, -0.86, front - 0.008), size.x - 0.3, 4, Palette.SAGE)
	_plinth()
	Fittings.side_panels(self, size, -0.8, 0.9, Palette.SAGE)
	Shapes.rbox(self, Vector3(size.x + 0.024, 0.05, size.z + 0.024), Vector3(0, top - 0.012, 0), Palette.SAGE.lightened(0.14), 0.024, "enamel")
	for side: float in [-1.0, 1.0]:
		Fittings.foot(self, Vector3(side * (size.x / 2.0 - 0.09), -top, front - 0.03))


## A hollow body with pale shelves, only seen when the door is open.
func _build_inside() -> void:
	var back := size.z / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(WALL, size.y, size.z), Vector3(side * (size.x - WALL) / 2.0, 0, 0), Palette.SAGE, 0.025, "enamel")
	Shapes.rbox(self, Vector3(size.x - 0.02, size.y, WALL), Vector3(0, 0, back - WALL / 2.0), Palette.SAGE, 0.025, "enamel")
	Shapes.rbox(self, Vector3(size.x, 0.07, size.z), Vector3(0, top - 0.035, 0), Palette.SAGE, 0.03, "enamel")
	Shapes.rbox(self, Vector3(size.x, 0.28, size.z), Vector3(0, -top + 0.14, 0), Palette.SAGE, 0.03, "enamel")
	var light := Shapes.rbox(self, Vector3(size.x - WALL * 2.0, 1.66, 0.01), Vector3(0, 0.11, back - WALL - 0.006), Color.WHITE, 0.004)
	light.material_override = Materials.glowing(Color(0.86, 0.93, 0.96), Color(0.3, 0.38, 0.42), 0.4)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.01, 1.66, size.z - WALL - 0.03), Vector3(side * (size.x / 2.0 - WALL - 0.004), 0.11, -0.01), Palette.CHINA, 0.004)
	var spots := []
	for row in 4:
		Shapes.rbox(self, Vector3(size.x - WALL * 2.0, 0.02, 0.6), Vector3(0, _shelf_y(row), 0.02), Palette.CHINA, 0.005)
		for side: float in [1.0, -1.0]:
			spots.append(Vector3(side * 0.26, _shelf_y(row) + 0.01, -0.02))
	_shelves = BoxShelves.new(spots, BOX)
	places = spots.size()
	_shelves.visible = false
	add_child(_shelves)


## From the top one down, where it is seen first.
func _shelf_y(row: int) -> float:
	return 0.55 - row * 0.4


func _build_door() -> void:
	var height := DOOR_TOP - DOOR_BOTTOM
	_hinge = Shapes.pivot(self, Vector3(-size.x / 2.0, 0, front - 0.035))
	var door := Shapes.pivot(_hinge, Vector3(size.x / 2.0, 0, 0.0))
	# Two doors that swing as one, on a dark seal.
	const SPLIT := 0.3
	Shapes.rbox(door, Vector3(size.x - 0.03, height - 0.02, 0.03), Vector3(0, (DOOR_TOP + DOOR_BOTTOM) / 2.0, 0.012), Palette.CHINA, 0.01)
	for part: Vector2 in [Vector2(DOOR_BOTTOM, SPLIT - 0.008), Vector2(SPLIT + 0.008, DOOR_TOP)]:
		Shapes.rbox(door, Vector3(size.x, part.y - part.x, 0.11), Vector3(0, (part.x + part.y) / 2.0, -0.035), Palette.SAGE, 0.053, "enamel")
	for y: float in [SPLIT]:  # hinge
		Shapes.cylinder(door, 0.018, 0.07, Vector3(-size.x / 2.0 + 0.012, y, -0.045), Palette.STEEL.lightened(0.2), "steel")
	Fittings.badge(door, Vector3(0.0, 0.84, -0.092), Palette.TERRACOTTA)
	var face := -0.092
	for bar: Vector2 in [Vector2(0.68, 0.5), Vector2(-0.05, 0.4)]:  # height and length of the handles
		Fittings.handle(door, Vector3(size.x / 2.0 - 0.11, bar.x, face - 0.004), bar.y, true, Palette.CREAM.lightened(0.3), 0.022)
	# A drawing, held by a magnet.
	Shapes.rbox(door, Vector3(0.24, 0.2, 0.005), Vector3(-0.34, -0.3, face), Color.WHITE, 0.002).rotation.z = 0.08
	Fittings.picture(door, "kid", Vector3(-0.34, -0.31, face - 0.005), 0.15)
	for magnet: Array in [[Vector2(-0.35, -0.2), Palette.BLUE]]:
		Shapes.sphere(door, 0.028, 0.03, Vector3(magnet[0].x, magnet[0].y, face - 0.006), magnet[1])


func _update_look() -> void:
	if _filled_with != on_shelves():
		_filled_with = on_shelves()
		_shelves.fill(_filled_with)
	for good: String in _filled_with:
		_shelves.show_left(good, Menu.units(good, stock(good)))
	_show_sign(Vector3(0, top + 0.24, front + 0.08))


func _box_shelves() -> BoxShelves:
	return _shelves


func _show_door(share: float) -> void:
	_shelves.visible = share > 0.0
	_hinge.rotation.y = 1.9 * share


## Does a cook stand where the door swings? Then it waits, open.
func _is_in_the_way() -> bool:
	return _opened > 0.0 and game.network.players.values().any(func(cook: Node3D):
		var at := to_local(cook.global_position)
		return absf(at.x) < size.x / 2.0 + ROOM and at.z < front and at.z > front - size.x - ROOM)


## As far as its shelves.
func lets_heads_in() -> float:
	return 0.13 if _opened > 0.9 else 0.0


func sticks_out(x: float) -> float:
	return swept(size.x, _hinge.rotation.y, x + size.x / 2.0)


## The left hand, on the side that opens.
func _door_hands(_now: Job) -> Array:
	return [[_hinge.to_global(Vector3(size.x - 0.11, 0.55, -0.152)), Vector3.UP, false], null]


func _spot(_now: Job) -> Vector3:
	return to_global(Vector3(0, 0.3, front + 0.1))

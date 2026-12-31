extends "res://src/stations/stock_station.gd"
## A tall fridge. Its two doors open on five shelves with today's fresh food.

const ROOM := 0.15  # around the doors, for who stands there
const OPEN := 1.7  # how far the doors turn
const WALL := 0.06
const BOX := Vector3(0.384, 0.18, 0.46)
const SHELVES := 5
const ACROSS := 4  # places on a shelf
const GAP := 0.006  # from a door to the middle

var _hinge: Node3D  # of the door on the right…
var _other_hinge: Node3D  # …and on the left, seen from inside
var _shelves: BoxShelves
var _filled_with: Array = []


func _init() -> void:
	holds = ["raw_steak", "fillets", "raw_chicken", "raw_beef", "raw_sausage", "raw_merguez", "prawns", "bacon", "ham", "eggs", "milk", "cream", "butter", "cheese", "mayo", "pastry"]
	has_door = true


func _build() -> void:
	_build_inside()
	_build_doors()
	_vent(Vector3(0, -top + 0.12, front - 0.008), size.x - 0.3, 4, Palette.SAGE)
	_plinth()
	Fittings.side_panels(self, size, -top + 0.16, top - 0.1, Palette.SAGE)
	Shapes.rbox(self, Vector3(size.x + 0.024, 0.05, size.z + 0.024), Vector3(0, top - 0.012, 0), Palette.SAGE.lightened(0.14), 0.024, "enamel")
	for side: float in [-1.0, 1.0]:
		Fittings.foot(self, Vector3(side * (size.x / 2.0 - 0.09), -top, front - 0.03))


## A hollow body with pale shelves, only seen when the doors are open.
func _build_inside() -> void:
	var back := size.z / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(WALL, size.y, size.z), Vector3(side * (size.x - WALL) / 2.0, 0, 0), Palette.SAGE, 0.025, "enamel")
	Shapes.rbox(self, Vector3(size.x - 0.02, size.y, WALL), Vector3(0, 0, back - WALL / 2.0), Palette.SAGE, 0.025, "enamel")
	Shapes.rbox(self, Vector3(size.x, 0.07, size.z), Vector3(0, top - 0.035, 0), Palette.SAGE, 0.03, "enamel")
	Shapes.rbox(self, Vector3(size.x, 0.28, size.z), Vector3(0, -top + 0.14, 0), Palette.SAGE, 0.03, "enamel")
	var high := size.y - 0.32
	var light := Shapes.rbox(self, Vector3(size.x - WALL * 2.0, high, 0.01), Vector3(0, 0.09, back - WALL - 0.006), Color.WHITE, 0.004)
	light.material_override = Materials.glowing(Color(0.86, 0.93, 0.96), Color(0.3, 0.38, 0.42), 0.4)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.01, high, size.z - WALL - 0.03), Vector3(side * (size.x / 2.0 - WALL - 0.004), 0.09, -0.01), Palette.CHINA, 0.004)
	var spots := []
	for row in SHELVES:  # from the top one down, where it is seen first
		var y := top - 0.38 - row * (high - 0.37) / (SHELVES - 1.0)
		Shapes.rbox(self, Vector3(size.x - WALL * 2.0, 0.02, 0.6), Vector3(0, y, 0.02), Palette.CHINA, 0.005)
		for i in ACROSS:
			spots.append(Vector3((0.5 - (i + 0.5) / ACROSS) * (size.x - 0.16), y + 0.01, -0.02))
	_shelves = BoxShelves.new(spots, BOX, true, true)
	places = spots.size()
	_shelves.visible = false
	add_child(_shelves)


## Each food has its places side by side, and every shelf has some: food is spread over all of them.
static func _spread(n: int) -> Array:
	var out := []
	for row in SHELVES:
		var here := int(n / float(SHELVES)) + (1 if row < n % SHELVES else 0)
		var each := int(ACROSS / float(maxi(1, here)))
		for i in here:
			out.append(range(row * ACROSS + i * each, row * ACROSS + (i + 1) * each))
	return out


func _build_doors() -> void:
	var low := -top + 0.24
	var up := top - 0.04
	var height := up - low
	var middle := (up + low) / 2.0
	var wide := size.x / 2.0 - GAP
	for side: float in [1.0, -1.0]:
		var hinge := Shapes.pivot(self, Vector3(side * size.x / 2.0, 0, front - 0.035))
		var door := Shapes.pivot(hinge, Vector3(-side * size.x / 2.0, 0, 0))
		var x := side * (GAP + wide / 2.0)
		Shapes.rbox(door, Vector3(wide - 0.03, height - 0.02, 0.03), Vector3(x, middle, 0.012), Palette.CHINA, 0.01)
		Shapes.rbox(door, Vector3(wide, height, 0.11), Vector3(x, middle, -0.035), Palette.SAGE, 0.053, "enamel")
		Fittings.handle(door, Vector3(side * 0.12, 0.1, -0.096), 0.56, true, Palette.CREAM.lightened(0.3), 0.022)
		if side < 0.0:
			_other_hinge = hinge
			Shapes.rbox(door, Vector3(0.05, height - 0.06, 0.012), Vector3(0, middle, 0.016), Palette.CHINA, 0.005)  # closes the gap, and goes with this door
			Fittings.badge(door, Vector3(x, up - 0.16, -0.092), Palette.TERRACOTTA)
		else:  # a drawing, held by a magnet
			_hinge = hinge
			Shapes.rbox(door, Vector3(0.24, 0.2, 0.005), Vector3(x + 0.08, -0.26, -0.092), Color.WHITE, 0.002).rotation.z = 0.08
			Fittings.picture(door, "kid", Vector3(x + 0.08, -0.27, -0.097), 0.15)
			Shapes.sphere(door, 0.028, 0.03, Vector3(x + 0.07, -0.16, -0.098), Palette.BLUE)


func _update_look() -> void:
	if _filled_with != on_shelves():
		_filled_with = on_shelves()
		_shelves.fill(_filled_with, _spread(_filled_with.size()))
	for good: String in _filled_with:
		_shelves.show_left(good, Menu.units(good, stock(good)))


func _box_shelves() -> BoxShelves:
	return _shelves


func _show_door(share: float) -> void:
	_shelves.visible = share > 0.0
	_hinge.rotation.y = -OPEN * share
	_other_hinge.rotation.y = OPEN * share


## Does a cook stand where the doors swing? Then they wait, open.
func _is_in_the_way() -> bool:
	return game.network.players.values().any(func(cook: Node3D):
		var at := to_local(cook.global_position)
		return absf(at.x) < size.x / 2.0 + ROOM and at.z < front and at.z > front - size.x / 2.0 - ROOM)


## As far as its shelves.
func lets_heads_in() -> float:
	return 0.13 if _opened > 0.9 else 0.0


func sticks_out(x: float) -> float:
	var turned := _other_hinge.rotation.y
	return maxf(swept(size.x / 2.0, turned, size.x / 2.0 - x), swept(size.x / 2.0, turned, size.x / 2.0 + x))

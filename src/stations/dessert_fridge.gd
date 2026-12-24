extends "res://src/stations/stock_station.gd"
## The big glass fridge of the stock room, for ready-made desserts. They are
## loaded on the trolley, never carried by hand.

const Crate = preload("res://src/art/crate.gd")

const ROWS := 4
const BOX := Vector3(0.64, 0.19, 0.5)
const CRATE := Vector3(0.6, 0.13, 0.46)  # of apples, two on each shelf
const IN_A_CRATE := 12

var _shelves: Node3D
var _boxes: BoxShelves
var _card: Label3D  # on the first crate
var _filled_with: Array = []
var _doors: Array[Node3D] = []
var _crates: Array[Node3D] = []


func _init() -> void:
	holds = ["yogurt", "apples"]
	takes = ["cart"]


func prompt(hand) -> String:
	if Items.is_type(hand, "crate") or Items.is_type(hand, "dolly"):
		return _prompt_to_store(hand)
	var n := _to_load() if Items.is_type(hand, "cart") else 0
	return "E : charger " + Menu.words(today()[0], n) if n > 0 else ""


func _use(peer: int, hand) -> void:
	if _store(peer, hand):
		return
	var n := _to_load()
	if Items.is_type(hand, "cart") and n > 0:
		game.service.stock[today()[0]] -= n
		game.stations.cart.add(today()[0], n)
		_uses += 1


func on_shelves() -> Array:
	return today()


func _to_load() -> int:
	if today().is_empty():  # a dessert made in the kitchen
		return 0
	return mini(stock(today()[0]), Config.DISH_MAX - game.stations.cart.carried.get(today()[0], 0))


## An open cream box with lit shelves, behind two glass doors.
func _build() -> void:
	var deep := size.z - 0.06
	Shapes.rbox(self, Vector3(size.x, size.y, 0.05), Vector3(0, 0, size.z / 2.0 - 0.025), Palette.SAGE, 0.015, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.06, size.y, size.z), Vector3(side * (size.x / 2.0 - 0.03), 0, 0), Palette.SAGE, 0.02, "enamel")
	Shapes.rbox(self, Vector3(size.x + 0.02, 0.24, size.z + 0.02), Vector3(0, top - 0.11, 0), Palette.SAGE.darkened(0.12), 0.03, "enamel")
	Shapes.rbox(self, Vector3(size.x + 0.01, 0.26, size.z + 0.01), Vector3(0, -top + 0.13, 0), Palette.SAGE, 0.02, "enamel")
	_vent(Vector3(0, -top + 0.12, front - 0.006), size.x - 0.4, 4, Palette.SAGE)
	var back := Shapes.rbox(self, Vector3(size.x - 0.12, 1.5, 0.01), Vector3(0, 0.01, size.z / 2.0 - 0.055), Color.WHITE, 0.004)
	back.material_override = Materials.glowing(Color(0.8, 0.9, 0.95), Color(0.35, 0.45, 0.5), 0.5)
	for row in ROWS:
		Shapes.rbox(self, Vector3(size.x - 0.12, 0.02, deep - 0.08), Vector3(0, _shelf_y(row), 0.0), Palette.STEEL.lightened(0.3), 0.006)
	_shelves = Shapes.pivot(self)
	var spots := []
	for row in ROWS:
		for side: float in [0.335, -0.335]:
			spots.append(Vector3(side, _shelf_y(ROWS - 1 - row) + 0.01, -0.03))
	_boxes = BoxShelves.new(spots, BOX)
	add_child(_boxes)
	for side: float in [-1.0, 1.0]:
		var hinge := Shapes.pivot(self, Vector3(side * (size.x / 2.0 - 0.02), 0.01, front - 0.01))
		var wide := size.x / 2.0 - 0.03
		var door := Shapes.pivot(hinge, Vector3(-side * wide / 2.0, 0, 0))
		Shapes.rbox(door, Vector3(wide, 1.5, 0.012), Vector3.ZERO, Color(0.82, 0.94, 1.0, 0.16), 0.004)
		for y: float in [-0.74, 0.74]:
			Shapes.rbox(door, Vector3(wide, 0.045, 0.03), Vector3(0, y, 0), Palette.CREAM, 0.01, "enamel")
		for x: float in [-1.0, 1.0]:
			Shapes.rbox(door, Vector3(0.045, 1.5, 0.03), Vector3(x * (wide / 2.0 - 0.02), 0, 0), Palette.CREAM, 0.01, "enamel")
		Fittings.handle(door, Vector3(-side * (wide / 2.0 - 0.02), 0, -0.015), 0.42, true, Palette.CREAM.lightened(0.3), 0.017)
		_doors.append(hinge)
	_plinth()
	Fittings.side_panels(self, size, -top + 0.3, top - 0.27, Palette.SAGE)
	# A sign on the top band, between two steel trims.
	for y: float in [-0.02, -0.2]:
		Shapes.rbox(self, Vector3(size.x + 0.03, 0.014, size.z + 0.03), Vector3(0, top + y, 0), Palette.STEEL.lightened(0.3), 0.006, "steel")
	Shapes.rbox(self, Vector3(0.62, 0.15, 0.02), Vector3(0, top - 0.11, front - 0.014), Palette.CREAM.lightened(0.3), 0.009, "enamel")
	for i in 3:
		Fittings.picture(self, ["apples", "yogurt", "apples"][i], Vector3((i - 1) * 0.17, top - 0.11, front - 0.027), 0.125)
	Fittings.gauge(self, Vector3(-size.x / 2.0 + 0.16, top - 0.11, front - 0.01), 0.05, Palette.BLUE, 1.0)
	for side: float in [-1.0, 1.0]:
		Fittings.foot(self, Vector3(side * (size.x / 2.0 - 0.09), -top, front - 0.03))


func _shelf_y(row: int) -> float:
	return -0.7 + row * 0.37


func _update_look() -> void:
	if _filled_with != today():
		_filled_with = today()
		units.clear()
		_crates.clear()
		for piece in _shelves.get_children():
			piece.queue_free()
		_boxes.fill(today().filter(func(good): return good != "apples"))
		if "apples" in today():
			_fill_crates()
	if today().is_empty():
		return
	var left := stock(today()[0])
	if _crates.is_empty():
		_boxes.show_left(today()[0], left)
		return
	show_units(left)
	for i in _crates.size():
		_crates[i].visible = i == 0 or left > i * IN_A_CRATE
	_card.text = "x%d" % left


## Apples stay in the wooden crates they came in.
func _fill_crates() -> void:
	for i in ROWS * 2:
		var crate := Shapes.pivot(_shelves, Vector3(0.33 - (i % 2) * 0.66, _shelf_y(ROWS - 1 - int(i / 2.0)) + 0.012, -0.06))
		Crate.wood(crate, CRATE, 0.03)
		_crates.append(crate)
		for k in IN_A_CRATE:
			var at := Vector3(-0.21 + (k % 4) * 0.14, 0.1 + 0.012 * sin(k * 2.1), -0.14 + int(k / 4.0) * 0.135)
			var apple := Food.apple(crate, at, 0.064)
			apple.rotation = Vector3(0.25 * sin(k * 1.7), k * 1.9, 0.25 * cos(k * 2.3))
			units.append(apple)
	_card = Fittings.count_card(_crates[0], Vector3(0, CRATE.y / 2.0, -CRATE.z / 2.0 - 0.012), Vector2(0.17, 0.085))


func _on_used() -> void:
	_swing_open(_doors[0], "y", 1.5)
	_swing_open(_doors[1], "y", -1.5)

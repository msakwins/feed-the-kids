extends "res://src/stations/stock_station.gd"
## The wooden shelves of the stock room, for what keeps without a fridge.
## Potatoes and carrots stay in wooden crates (open_crate.gd). Desserts leave on the trolley, never in hands.

const Woodwork = preload("res://src/art/woodwork.gd")
const STYLES := Woodwork.STYLES
const Crate = preload("res://src/art/crate.gd")

const DESSERTS := ["yogurt", "apples"]
const ROWS := 3
const IN_A_ROW := 4
const BOX := Vector3(0.48, 0.21, 0.42)

var _wood: Node3D
var _boxes: BoxShelves
var _filled_with: Array = []


func _init() -> void:
	takes = ["cart"]
	holds = ["flour", "sauce", "raw_pasta", "sheets", "ragu", "raw_lentils", "semolina", "red_beans", "raw_rice", "curry_sauce", "baguettes", "buns", "yogurt", "apples", "raw_potatoes", "raw_carrots"]  # vegetables last: on the lowest shelves, seen from above


func prompt(hand) -> String:
	if Items.is_type(hand, "cart"):
		var n := _to_load()
		return "E : charger " + Menu.words(_dessert(), n) if n > 0 else ""
	if aimed in DESSERTS and can_browse(hand):
		return Menu.GOODS[aimed].name + " · x%d" % stock(aimed)
	return super(hand)


func _use(peer: int, hand) -> void:
	if not Items.is_type(hand, "cart"):
		super(peer, hand)
	elif _to_load() > 0:
		game.service.stock[_dessert()] -= game.stations.cart.add(_dessert(), _to_load())


func _choice(hand, good: String) -> String:
	var next := super(hand, good)
	return "" if next in DESSERTS else next


## Today's, when it is not made in the kitchen.
func _dessert() -> String:
	var here := today().filter(func(good): return good in DESSERTS)
	return "" if here.is_empty() else here[0]


func _to_load() -> int:
	return 0 if _dessert() == "" else mini(stock(_dessert()), Config.DISH_MAX - game.stations.cart.carried.get(_dessert(), 0))


func _build() -> void:
	set_style(0)
	for i in 3:  # empty crates on the top
		var crate := Shapes.pivot(self, Vector3(-0.62 + i * 0.6, _shelf_y(ROWS) + 0.02, 0.02))
		crate.rotation.y = (i - 1) * 0.08
		Crate.wood(crate, Vector3(0.44, 0.2, 0.34))
		Shapes.merge(crate)
	var spots := []
	for row in ROWS:
		for i in IN_A_ROW:
			spots.append(Vector3(0.765 - i * 0.51, _shelf_y(ROWS - 1 - row) + 0.02, -0.01))
	_boxes = BoxShelves.new(spots, BOX)
	places = spots.size()
	add_child(_boxes)


## One of those in woodwork.gd.
func set_style(style: int) -> void:
	if _wood != null:
		_wood.free()
	_wood = Shapes.pivot(self)
	Woodwork.shelves(_wood, style, size, range(ROWS + 1).map(_shelf_y))


func _shelf_y(row: int) -> float:
	return -0.72 + row * 0.47


func _update_look() -> void:
	if _filled_with != on_shelves():
		_filled_with = on_shelves()
		_boxes.fill(_filled_with)
	for good: String in _filled_with:
		_boxes.show_left(good, Menu.units(good, stock(good)))


func _box_shelves() -> BoxShelves:
	return _boxes

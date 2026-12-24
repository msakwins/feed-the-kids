extends "res://src/stations/stock_station.gd"
## The wooden shelves of the stock room, for what keeps without a fridge.
## Potatoes and carrots stay in wooden crates (open_crate.gd).

const Woodwork = preload("res://src/art/woodwork.gd")
const STYLES := Woodwork.STYLES
const Crate = preload("res://src/art/crate.gd")

const ROWS := 3
const IN_A_ROW := 4
const BOX := Vector3(0.48, 0.21, 0.42)

var _wood: Node3D
var _boxes: BoxShelves
var _filled_with: Array = []


func _init() -> void:
	holds = ["flour", "sauce", "raw_pasta", "sheets", "ragu", "raw_lentils", "semolina", "red_beans", "raw_rice", "curry_sauce", "baguettes", "buns", "raw_potatoes", "raw_carrots"]  # vegetables last: on the lowest shelves, seen from above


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

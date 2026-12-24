extends Node3D
## The right side of the kitchen: its wall, with the way to the electrical room. It stands closer while
## there are few machines (Config.KITCHENS), and the stock room comes closer with it. That one stops at the end
## of the serving counter: in the smallest kitchen, a few steps along the front wall lead to it.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")
const StockRoom = preload("res://src/world/stock_room.gd")
const ElectricalRoom = preload("res://src/world/electrical_room.gd")

const FULL := 7.0  # x of the wall once the kitchen has its full size
const PASSAGE: float = StockRoom.DOORWAY.x + StockRoom.DOORWAY.y / 2.0  # z of its back wall
const COUNTER_END := 4.15  # the stock room can't come closer
const FRONT := -2.85
const BACK := 5.95
const HIGH := 3.0

var right := 0.0  # x of the wall
var stock := FULL  # x of the wall with the doorway of the stock room


func build(to: float) -> void:
	right = to
	stock = maxf(right, COUNTER_END)
	var door := StockRoom.DOORWAY.x - StockRoom.DOORWAY.y / 2.0
	_wall(stock, -3.0, door)
	_wall(stock, door, PASSAGE, StockRoom.DOOR_HEIGHT)
	var power := Vector2(ElectricalRoom.DOORWAY.x - ElectricalRoom.DOORWAY.y / 2.0, ElectricalRoom.DOORWAY.x + ElectricalRoom.DOORWAY.y / 2.0)
	_wall(right, PASSAGE, power.x)
	_wall(right, power.x, power.y, ElectricalRoom.DOOR_HEIGHT)
	_wall(right, power.y, 6.3)
	var has_passage := stock > right
	_shade_side(right, PASSAGE if has_passage else FRONT, BACK)
	if right < FULL:
		Blocks.look(self, Vector3(3.0, HIGH, 0.02), Vector3(right + 1.8, HIGH / 2.0, 5.935), ElectricalRoom.WALL)
	if not has_passage:
		return
	_shade_side(stock, FRONT, PASSAGE)
	var long := stock - right
	Blocks.solid(self, Vector3(long, HIGH, 0.3), Vector3(right + long / 2.0, HIGH / 2.0, PASSAGE + 0.15), Palette.KITCHEN_WALL)
	Shapes.shadow(self, Vector2(long, 0.1), Vector3(right + long / 2.0, Blocks.KITCHEN_FLOOR, PASSAGE - 0.05), 0.4, 0.3)
	# Behind the walls: the stock room needs its own, and the electrical room the one it leans on.
	_wall(stock, PASSAGE, ElectricalRoom.FRONT)
	Blocks.solid(self, Vector3(long, HIGH, 0.3), Vector3(right + long / 2.0, HIGH / 2.0, ElectricalRoom.FRONT - 0.15), Palette.KITCHEN_WALL)


## From one z to another, over a doorway when `above` is its height.
func _wall(x: float, from: float, to: float, above := 0.0) -> void:
	Blocks.solid(self, Vector3(0.3, HIGH - above, to - from), Vector3(x + 0.15, (HIGH + above) / 2.0, (from + to) / 2.0), Palette.KITCHEN_WALL)


func _shade_side(x: float, from: float, to: float) -> void:
	Shapes.shadow(self, Vector2(0.1, to - from), Vector3(x - 0.05, Blocks.KITCHEN_FLOOR, (from + to) / 2.0), 0.5, 0.3)
	Shapes.shadow(self, Vector2(0.1, to - from), Vector3(x - 0.01, 2.98, (from + to) / 2.0), 0.45, 0.22).rotation.z = PI / 2.0

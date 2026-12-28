extends Node3D
## The walls of the kitchen that move, while there are few machines (Config.KITCHENS): the right one, with the way to the
## stock room; the back one; and what closes the front one after the serving counter.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const StockRoom = preload("res://src/world/stock_room.gd")
const ServingLine = preload("res://src/world/serving_line.gd")

const FULL := 7.0  # x of the right wall once the kitchen has its full size
const DEEP := 5.95  # z of the back wall then
const LEFT := -7.0
const FRONT := -2.85
const FRONT_WALL := 4.0  # x: from here on, the front wall is in canteen.gd
const HIGH := 3.0

var right := 0.0  # x of the right wall
var back := 0.0  # z of the back one


func build(to: float, deep: float) -> void:
	right = to
	back = deep
	var stock := Vector2(StockRoom.DOORWAY.x - StockRoom.DOORWAY.y / 2.0, StockRoom.DOORWAY.x + StockRoom.DOORWAY.y / 2.0)
	_side(-3.0, stock.x)
	_side(stock.x, stock.y, StockRoom.DOOR_HEIGHT)
	_shade_side(right, FRONT, back)
	var from := minf(right, ServingLine.TO)  # where the counter stops
	var x := (from + FRONT_WALL) / 2.0
	Blocks.solid(self, Vector3(FRONT_WALL - from, HIGH, 0.3), Vector3(x, HIGH / 2.0, -3), Palette.KITCHEN_WALL)
	Blocks.look(self, Vector3(FRONT_WALL - from, HIGH, 0.02), Vector3(x, HIGH / 2.0, -3.155), Palette.HALL_WALL)
	_side(stock.y, back + 0.35)
	_behind()


func is_deep() -> bool:
	return back >= DEEP


## Part of the right wall, from one z to another, over a doorway when `above` is its height.
func _side(from: float, to: float, above := 0.0) -> void:
	Blocks.solid(self, Vector3(0.3, HIGH - above, to - from), Vector3(right + 0.15, (HIGH + above) / 2.0, (from + to) / 2.0), Palette.KITCHEN_WALL)


## The back wall, with its tiles.
func _behind() -> void:
	var wide := right - LEFT
	var x := (LEFT + right) / 2.0
	var z := maxf(back, 6.0) if is_deep() else back
	Blocks.solid(self, Vector3(wide + 0.3, HIGH, 0.3), Vector3(x + 0.15, HIGH / 2.0, z + 0.15), Palette.KITCHEN_WALL)
	var tiles := Blocks.look(self, Vector3(wide, 1.8, 0.05), Vector3(x, 0.9, z - 0.02), Color.WHITE)
	tiles.material_override = Materials.tiles("wall", 3.0)
	Shapes.rbox(self, Vector3(wide, 0.1, 0.03), Vector3(x, 0.05, z - 0.04), Palette.STEEL_DARK, 0.01)  # baseboard
	Shapes.shadow(self, Vector2(wide, 0.1), Vector3(x, Blocks.KITCHEN_FLOOR, z - 0.05), 0.5, 0.3)
	Shapes.wall_shadow(self, Vector2(wide, 0.1), Vector3(x, 2.98, z - 0.01), 0.45, 0.22)


func _shade_side(x: float, from: float, to: float) -> void:
	Shapes.shadow(self, Vector2(0.1, to - from), Vector3(x - 0.05, Blocks.KITCHEN_FLOOR, (from + to) / 2.0), 0.5, 0.3)
	Shapes.shadow(self, Vector2(0.1, to - from), Vector3(x - 0.01, 2.98, (from + to) / 2.0), 0.45, 0.22).rotation.z = PI / 2.0

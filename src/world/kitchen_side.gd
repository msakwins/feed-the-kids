extends Node3D
## The walls of the kitchen that move, while there are few machines (Config.KITCHENS): the right one, with the way to the
## stock room; the back one; and what closes the front one after the serving counter. The electrical room is behind the
## right wall of a deep kitchen, and behind the back wall of a small one.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const StockRoom = preload("res://src/world/stock_room.gd")
const ElectricalRoom = preload("res://src/world/electrical_room.gd")

const FULL := 7.0  # x of the right wall once the kitchen has its full size
const DEEP := 5.95  # z of the back wall then
const LEFT := -7.0
const FRONT := -2.85
const FRONT_WALL := 4.0  # x: from here on, the front wall is in canteen.gd
const HIGH := 3.0
const TO_POWER := 0.8  # from the right wall to the middle of a doorway in the back wall

var right := 0.0  # x of the right wall
var back := 0.0  # z of the back one


func build(to: float, deep: float) -> void:
	right = to
	back = deep
	var stock := Vector2(StockRoom.DOORWAY.x - StockRoom.DOORWAY.y / 2.0, StockRoom.DOORWAY.x + StockRoom.DOORWAY.y / 2.0)
	_side(-3.0, stock.x)
	_side(stock.x, stock.y, StockRoom.DOOR_HEIGHT)
	_shade_side(right, FRONT, back)
	if right < FRONT_WALL:
		var x := (right + FRONT_WALL) / 2.0
		Blocks.solid(self, Vector3(FRONT_WALL - right, HIGH, 0.3), Vector3(x, HIGH / 2.0, -3), Palette.KITCHEN_WALL)
		Blocks.look(self, Vector3(FRONT_WALL - right, HIGH, 0.02), Vector3(x, HIGH / 2.0, -3.155), Palette.HALL_WALL)
	var half := ElectricalRoom.DOORWAY.y / 2.0
	if is_deep():
		_side(stock.y, ElectricalRoom.DOORWAY.x - half)
		_side(ElectricalRoom.DOORWAY.x - half, ElectricalRoom.DOORWAY.x + half, ElectricalRoom.DOOR_HEIGHT)
		_side(ElectricalRoom.DOORWAY.x + half, 6.3)
		_behind(LEFT, FULL)
		if right < FULL:
			Blocks.look(self, Vector3(3.0, HIGH, 0.02), Vector3(right + 1.8, HIGH / 2.0, 5.935), ElectricalRoom.WALL)
		return
	_side(stock.y, back + 0.3)
	var door := right - TO_POWER
	_behind(LEFT, door - half)
	_behind(door - half, door + half, ElectricalRoom.DOOR_HEIGHT)
	_behind(door + half, right + 1.3)
	Blocks.solid(self, Vector3(0.3, HIGH, 3.3), Vector3(right + 1.15, HIGH / 2.0, back + 1.65), ElectricalRoom.WALL)  # one the electrical room leans on


func is_deep() -> bool:
	return back >= DEEP


## Where the electrical room goes: it is built for the full kitchen.
func power_room() -> Transform3D:
	if is_deep():
		return Transform3D(Basis.IDENTITY, Vector3(right - FULL, 0.0 if right >= FULL else 0.003, 0))  # just over the floor that is under it
	return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(right - TO_POWER + ElectricalRoom.DOORWAY.x, 0.003, back - ElectricalRoom.LEFT))


## Part of the right wall, from one z to another, over a doorway when `above` is its height.
func _side(from: float, to: float, above := 0.0) -> void:
	Blocks.solid(self, Vector3(0.3, HIGH - above, to - from), Vector3(right + 0.15, (HIGH + above) / 2.0, (from + to) / 2.0), Palette.KITCHEN_WALL)


## Part of the back wall, from one x to another, with its tiles.
func _behind(from: float, to: float, above := 0.0) -> void:
	var wide := to - from
	var x := (from + to) / 2.0
	var z := maxf(back, 6.0) if is_deep() else back
	Blocks.solid(self, Vector3(wide, HIGH - above, 0.3), Vector3(x, (HIGH + above) / 2.0, z + 0.15), Palette.KITCHEN_WALL)
	var end := minf(to, right)
	if above == 0.0 and end - from > 0.05:
		var tiles := Blocks.look(self, Vector3(end - from, 1.8, 0.05), Vector3((from + end) / 2.0, 0.9, z - 0.02), Color.WHITE)
		tiles.material_override = Materials.tiles("wall", 3.0)
		Shapes.rbox(self, Vector3(end - from, 0.1, 0.03), Vector3((from + end) / 2.0, 0.05, z - 0.04), Palette.STEEL_DARK, 0.01)  # baseboard
		Shapes.shadow(self, Vector2(end - from, 0.1), Vector3((from + end) / 2.0, Blocks.KITCHEN_FLOOR, z - 0.05), 0.5, 0.3)
	Shapes.wall_shadow(self, Vector2(wide, 0.1), Vector3(x, 2.98, z - 0.01), 0.45, 0.22)


func _shade_side(x: float, from: float, to: float) -> void:
	Shapes.shadow(self, Vector2(0.1, to - from), Vector3(x - 0.05, Blocks.KITCHEN_FLOOR, (from + to) / 2.0), 0.5, 0.3)
	Shapes.shadow(self, Vector2(0.1, to - from), Vector3(x - 0.01, 2.98, (from + to) / 2.0), 0.45, 0.22).rotation.z = PI / 2.0

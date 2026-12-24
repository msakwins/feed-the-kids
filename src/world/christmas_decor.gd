extends Node3D
## Christmas in the canteen: garlands along the walls, two trees, gifts, wreaths and paper snowflakes.
## Each player chooses whether to see it (options); until then it is there in December.

const Shapes = preload("res://src/art/shapes.gd")
const Christmas = preload("res://src/art/christmas.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Settings = preload("res://src/game/settings.gd")

const HIGH := 2.72  # of the garlands
const CEILING := 2.98
const LEFT := -6.92
const HALL_BACK := -11.82
const HALL_FRONT := -3.4
const KITCHEN_BACK := 5.85
const TREE := Vector3(5.7, 0.0, -10.9)
const TREE_IN_SMALL_HALL := Vector3(4.12, 0.0, -11.12)
const GIFTS_IN_SMALL_HALL := [Vector3(3.2, 0, -11.35), Vector3(3.3, 0, -10.85), Vector3(4.4, 0, -10.05), Vector3(4.1, 0, -10.2)]
const TREE_HIGH := 2.3
const SMALL_TREE := Vector3(0.12, 0.46, -1.44)  # on the counter by the right wall, between two places to put things
const SMALL_TREE_HIGH := 0.45
const GIFTS := [  # where, size, colour, ribbon, turned
	[Vector3(4.6, 0, -10.8), Vector3(0.36, 0.26, 0.3), Christmas.RED, Christmas.IVORY, 0.3],
	[Vector3(5.0, 0, -10.2), Vector3(0.26, 0.18, 0.26), Christmas.IVORY, Christmas.FIR, -0.4],
	[Vector3(5.6, 0, -9.95), Vector3(0.3, 0.34, 0.3), Christmas.BLUE, Christmas.GOLD, 0.2],
	[Vector3(4.2, 0, -10.5), Vector3(0.22, 0.16, 0.22), Christmas.GOLD, Christmas.RED, 0.9],
]
const FLAKES := [Vector3(0.0, 0.5, 0.15), Vector3(0.55, 0.32, 0.11), Vector3(-0.5, 0.4, 0.12)]  # aside, how low, how big

var game: Node
var _walls := []  # x of the right walls it was built for
var _small_tree: Node3D  # goes with its counter
var _rooms := {}  # "hall", "kitchen" -> what hangs there


func _ready() -> void:
	refresh()


## After a wall moved, or the choice changed.
func refresh() -> void:
	visible = Settings.christmas
	if _small_tree != null:
		_small_tree.visible = visible
	if not visible or game.canteen.hall == null:
		return
	var walls := [game.layout.hall_right(), game.layout.kitchen_right()]
	if walls == _walls:
		return
	if _walls.is_empty() or walls[0] != _walls[0]:
		_show("hall", _hall.bind(walls[0]))
	if _walls.is_empty() or walls[1] != _walls[1]:
		_show("kitchen", _kitchen.bind(walls[1]))
	_walls = walls
	if _small_tree == null:
		_small_tree = Shapes.pivot(game.canteen.counter("counter_right"), SMALL_TREE)
		Christmas.tree(_small_tree, SMALL_TREE_HIGH)
		Shapes.merge(_small_tree)
		Christmas.show_halos(_small_tree)


func _show(room: String, build: Callable) -> void:
	if _rooms.has(room):
		_rooms[room].queue_free()
	var all := Shapes.pivot(self)
	_rooms[room] = all
	build.call(all)
	Shapes.merge(all)
	for piece: GeometryInstance3D in all.find_children("*", "GeometryInstance3D", true, false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # close to the ceiling lights, they would cover the walls
	if room == "hall":
		Shapes.shadow(all, Vector2(1.3, 1.3), _tree_at() + Vector3(0, Blocks.HALL_FLOOR, 0), 0.6, 0.35)
	Christmas.show_halos(all)


func _tree_at() -> Vector3:
	return TREE_IN_SMALL_HALL if game.layout.school == 0 else TREE


func _hall(to: Node3D, right: float) -> void:
	Christmas.garland(to, Vector3(LEFT, HIGH, HALL_BACK), Vector3(right - 0.1, HIGH, HALL_BACK), Vector3.BACK)
	Christmas.garland(to, Vector3(LEFT, HIGH, HALL_BACK), Vector3(LEFT, HIGH, HALL_FRONT), Vector3.RIGHT)
	Christmas.garland(to, Vector3(right - 0.08, HIGH, HALL_BACK), Vector3(right - 0.08, HIGH, HALL_FRONT), Vector3.LEFT)
	_wreath(to, Vector3(-2.2, 2.0, -11.93), 0.0, 0.25)
	_tree(to, _tree_at(), TREE_HIGH)
	for i in GIFTS.size():
		var gift: Array = GIFTS[i]
		var it := Shapes.pivot(to, GIFTS_IN_SMALL_HALL[i] if game.layout.school == 0 else gift[0])
		it.rotation.y = gift[4]
		Christmas.gift(it, gift[1], gift[2], gift[3])
	for x: float in [-4.5, -1.0, 2.5]:
		for flake: Vector3 in FLAKES:
			Christmas.snowflake(to, Vector3(x + flake.x, 2.95 - flake.y, -8.3 + flake.x), flake.z, CEILING)


func _kitchen(to: Node3D, right: float) -> void:
	Christmas.garland(to, Vector3(LEFT, HIGH, KITCHEN_BACK), Vector3(right - 0.1, HIGH, KITCHEN_BACK), Vector3.FORWARD)
	Christmas.garland(to, Vector3(LEFT, HIGH, KITCHEN_BACK), Vector3(LEFT, HIGH, -2.7), Vector3.RIGHT)
	Christmas.garland(to, Vector3(right - 0.08, HIGH, KITCHEN_BACK), Vector3(right - 0.08, HIGH, -0.9), Vector3.LEFT)
	Christmas.garland(to, Vector3(-3.9, 2.2, 4.86), Vector3(1.8, 2.2, 4.86), Vector3.FORWARD, 0.12)  # under the hood
	_wreath(to, Vector3(right - 0.06, 1.95, 4.15), -PI / 2.0, 0.2)


func _wreath(to: Node3D, at: Vector3, yaw: float, r: float) -> void:
	var wreath := Shapes.pivot(to, at)
	wreath.rotation.y = yaw
	Christmas.wreath(wreath, r)


func _tree(to: Node3D, at: Vector3, high: float) -> void:
	var tree := Shapes.pivot(to, at)
	Christmas.tree(tree, high)
	to.set_meta("halos", to.get_meta("halos", []) + tree.get_meta("halos").map(func(light): return [light[0] + at, light[1], light[2]]))

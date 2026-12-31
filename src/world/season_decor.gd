extends Node3D
## What the season brings to the canteen: a garland of paper flowers, lanterns or leaves in the hall, things that
## hang from its ceiling, and a cupboard with more. In winter it is Christmas, in the kitchen too, unless
## the player does not want it (options).

const Shapes = preload("res://src/art/shapes.gd")
const Config = preload("res://src/game/config.gd")
const Palette = preload("res://src/art/palette.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Christmas = preload("res://src/art/christmas.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Settings = preload("res://src/game/settings.gd")
const Lighting = preload("res://src/world/lighting.gd")

const HIGH := 2.72  # of the garlands
const CEILING := 2.98
const LEFT := -6.92
const HALL_BACK := -11.82
const HALL_FRONT := -3.4
const SMALL_HALL := 4.9  # x of its right wall, for the cupboard
const TREE_HIGH := 2.3
const SMALL_TREE := Vector3(0.45, 0.97, 0.05)  # on the fridge
const SMALL_TREE_HIGH := 0.45
const GIFTS := [  # where, from the foot of the tree, size, colour, ribbon, turned
	[Vector3(-0.52, 0, 0.42), Vector3(0.34, 0.26, 0.28), Christmas.RED, Christmas.IVORY, 0.3],
	[Vector3(0.0, 0, 0.58), Vector3(0.26, 0.18, 0.26), Christmas.IVORY, Christmas.FIR, -0.2],
	[Vector3(0.5, 0, 0.46), Vector3(0.28, 0.32, 0.28), Christmas.BLUE, Christmas.GOLD, 0.2],
	[Vector3(-0.6, 0, -0.02), Vector3(0.2, 0.16, 0.2), Christmas.GOLD, Christmas.RED, 0.4],
]
const CUPBOARD := Vector3(4.5, 0, -11.72)
const CUPBOARD_IN_SMALL_HALL := Vector3(3.98, 0, -11.72)
const CUPBOARD_TOP := 0.715
const HANGS_EVERY := 0.42  # metres between two flowers of the garland…
const BOW := 1.7  # …and between two nails
const SAG := 0.2
const STRAW := Color(0.93, 0.8, 0.55)
const HANGING := [Vector2(0.0, 0.5), Vector2(0.55, 0.32), Vector2(-0.5, 0.4)]  # aside, how low

var game: Node
var _walls := []  # x of the right walls it was built for
var _shows := []  # the season, and whether it is Christmas
var _small_tree: Node3D  # goes with the fridge
var _rooms := {}  # "hall", "kitchen" -> what hangs there
var _wreaths := []  # still to hang: place, turn, radius


func _ready() -> void:
	add_to_group(Seasons.SHOWS_SEASONS)
	refresh()


func show_season(_season: int) -> void:
	refresh()


## After a wall moved, the choice changed, or a season began.
func refresh() -> void:
	if game.canteen.hall == null:
		return
	var is_christmas := Calendar.is_christmas() and Settings.christmas
	if _small_tree != null:
		_small_tree.visible = is_christmas
	var shows := [Seasons.now, is_christmas]
	if shows != _shows:
		_shows = shows
		_show_tree(is_christmas)
		_walls = []
		if _rooms.has("kitchen"):
			_rooms.kitchen.visible = is_christmas
	if not is_christmas:
		var right: float = game.layout.hall_right()
		if _walls != [right]:
			_walls = [right]
			_show("hall", _seasonal_hall.bind(right))
		return
	var walls := [game.layout.hall_right(), Vector2(game.layout.kitchen_right(), game.layout.kitchen_back())]
	if walls == _walls:
		return
	if _walls.is_empty() or walls[0] != _walls[0]:
		_show("hall", _hall.bind(walls[0]))
	if _walls.is_empty() or walls[1] != _walls[1]:
		_show("kitchen", _kitchen.bind(walls[1]))
	_walls = walls
	if _small_tree == null:
		_small_tree = Shapes.pivot(game.stations.fridge, SMALL_TREE)
		Christmas.tree(_small_tree, SMALL_TREE_HIGH)
		Shapes.merge(_small_tree)
		for piece in _small_tree.find_children("*", "MeshInstance3D", true, false):
			piece.set_meta("line", true)  # the crosshair draws none around it
		Christmas.show_halos(_small_tree)


func _show(room: String, build: Callable) -> void:
	if _rooms.has(room):
		_rooms[room].free()
	var all := Shapes.pivot(self)
	_rooms[room] = all
	_wreaths.clear()
	build.call(all)
	Shapes.merge(all)
	for wreath: Array in _wreaths:  # each on its own: it goes away when something hangs there
		_hang_wreath(all, wreath)
	for piece: GeometryInstance3D in all.find_children("*", "GeometryInstance3D", true, false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # close to the ceiling lights, they would cover the walls
	if room == "hall":
		Lighting.belongs_to_hall(all)
	if game.decor != null:
		game.decor.hide_covered()


## Its right wall moves too.
func _in_small_hall(at: Vector3) -> Vector3:
	return at + Vector3(game.layout.hall_right() - SMALL_HALL, 0, 0)


func _hall(to: Node3D, right: float) -> void:
	Christmas.garland(to, Vector3(LEFT, HIGH, HALL_BACK), Vector3(right - 0.1, HIGH, HALL_BACK), Vector3.BACK)
	Christmas.garland(to, Vector3(LEFT, HIGH, HALL_BACK), Vector3(LEFT, HIGH, HALL_FRONT), Vector3.RIGHT)
	Christmas.garland(to, Vector3(right - 0.08, HIGH, HALL_BACK), Vector3(right - 0.08, HIGH, HALL_FRONT), Vector3.LEFT)
	_wreaths.append([Vector3(-2.2, 2.0, -11.93), 0.0, 0.25])


## `walls`: x of the right one and z of the back one. A small kitchen only gets a garland.
func _kitchen(to: Node3D, walls: Vector2) -> void:
	var right := walls.x
	var back := walls.y - 0.1
	if back < 4.0:
		Christmas.garland(to, Vector3(LEFT, HIGH, back), Vector3(right - 0.1, HIGH, back), Vector3.FORWARD)
		return
	Christmas.garland(to, Vector3(LEFT, HIGH, back), Vector3(right - 0.1, HIGH, back), Vector3.FORWARD)
	Christmas.garland(to, Vector3(LEFT, HIGH, back), Vector3(LEFT, HIGH, -2.7), Vector3.RIGHT)
	Christmas.garland(to, Vector3(right - 0.08, HIGH, back), Vector3(right - 0.08, HIGH, -0.9), Vector3.LEFT)
	_wreaths.append([Vector3(right - 0.06, 1.95, 4.15), -PI / 2.0, 0.2])


func _hang_wreath(to: Node3D, it: Array) -> void:
	var wreath := Shapes.pivot(to, it[0])
	wreath.rotation.y = it[1]
	Christmas.wreath(wreath, it[2])
	Shapes.merge(wreath)
	wreath.set_meta("covers", Vector2(it[2], it[2]) * 2.6)  # with its bow
	wreath.add_to_group("gives_way")


## With its gifts around it. Cooks move it like the rest of the decor (decor.gd), and kids walk around it.
func _show_tree(is_there: bool) -> void:
	var tree: Node3D = game.decor.fixture("tree")
	if is_there and tree.get_child_count() == 0:
		Christmas.tree(tree, TREE_HIGH)
		for gift: Array in GIFTS:
			var it := Shapes.pivot(tree, gift[0])
			it.rotation.y = gift[4]
			Christmas.gift(it, gift[1], gift[2], gift[3])
		Shapes.merge(tree)
		for piece: GeometryInstance3D in tree.find_children("*", "GeometryInstance3D", true, false):
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Shapes.shadow(tree, Vector2(1.3, 1.3), Vector3.ZERO, 0.6, 0.35)
		Christmas.show_halos(tree)
	tree.visible = is_there
	game.decor.show_fixtures()
	game.decor.light("tree")
	game.layout.forget_walk()


# --- The other seasons, or winter without Christmas ---

func _seasonal_hall(to: Node3D, right: float) -> void:
	_string(to, Vector3(LEFT, HIGH, HALL_BACK), Vector3(right - 0.1, HIGH, HALL_BACK), Vector3.BACK)
	_string(to, Vector3(LEFT, HIGH, HALL_BACK), Vector3(LEFT, HIGH, HALL_FRONT), Vector3.RIGHT)
	_string(to, Vector3(right - 0.08, HIGH, HALL_BACK), Vector3(right - 0.08, HIGH, HALL_FRONT), Vector3.LEFT)
	var i := 0
	for x: float in [-4.5, -1.0, 2.5].filter(func(at): return at < right - 1.0):
		for one: Vector2 in HANGING:
			_hanging(to, Vector3(x + one.x, 2.95 - one.y, -8.3 + one.x), i)
			i += 1
	_cupboard(Shapes.pivot(to, _in_small_hall(CUPBOARD_IN_SMALL_HALL) if not Config.is_big(game.layout.school) else CUPBOARD))


## From one point to the other, sagging between its nails.
func _string(to: Node3D, a: Vector3, b: Vector3, into: Vector3) -> void:
	if Seasons.now == Seasons.WINTER:
		return
	var bows := maxi(1, roundi(a.distance_to(b) / BOW))
	var n := roundi(a.distance_to(b) / HANGS_EVERY) * 2
	var yaw := atan2(into.x, into.z)
	var before := a
	for i in n + 1:
		var share := i / float(n)
		var at := a.lerp(b, share) - Vector3(0, SAG * absf(sin(share * PI * bows)), 0)
		if i > 0:
			Shapes.rod(to, before, at, 0.007, Palette.WOOD.darkened(0.25))
		if i % 2 == 1:
			_flower_of_season(Shapes.pivot(to, at + into * 0.03), yaw, i / 2)
		before = at


func _flower_of_season(to: Node3D, yaw: float, i: int) -> void:
	to.rotation.y = yaw
	match Seasons.now:
		Seasons.SPRING:
			Seasons.flower(to, 0.105, 5, Vector3(0, -0.06, 0), [Seasons.PINK, Seasons.IVORY, Seasons.YELLOW][i % 3], [Seasons.YELLOW, Seasons.YELLOW, Seasons.IVORY][i % 3])
		Seasons.SUMMER:
			Shapes.part(to, Shapes.lathe(PackedVector2Array([Vector2(0, 0.09), Vector2(0.045, 0.088), Vector2(0.085, 0.05), Vector2(0.098, 0), Vector2(0.085, -0.05), Vector2(0.045, -0.088), Vector2(0, -0.09)]), 72, 12, 0.05),
				Vector3(0, -0.12, 0.05), [Seasons.YELLOW, Palette.RED, Seasons.BLUE.lightened(0.25)][i % 3], "smooth")
		Seasons.AUTUMN:
			Seasons.big_leaf(to, 0.115, Vector3(0, -0.1, 0), Seasons.LEAVES[i % 3], 0.35 * (i % 3 - 1))


## Of paper, on a thread from the ceiling: butterflies, suns or leaves. Nothing in winter.
func _hanging(to: Node3D, at: Vector3, i: int) -> void:
	if Seasons.now == Seasons.WINTER:
		return
	Shapes.rod(to, at, Vector3(at.x, CEILING, at.z), 0.003, Seasons.IVORY)
	var it := Shapes.pivot(to, at)
	it.rotation.y = 0.5 * (i % 3 - 1)
	match Seasons.now:
		Seasons.SPRING:
			var color: Color = [Palette.BLUE, Seasons.YELLOW, Seasons.PINK, Seasons.IVORY][i % 4]
			for x: float in [-1.0, 1.0]:
				var wing := Shapes.pivot(it)
				wing.rotation.y = -x * 0.5
				Shapes.cylinder(wing, 0.085, 0.01, Vector3(x * 0.08, 0.05, 0), color, "smooth").rotation.x = PI / 2.0
				Shapes.cylinder(wing, 0.06, 0.01, Vector3(x * 0.06, -0.06, 0), color.darkened(0.07), "smooth").rotation.x = PI / 2.0
			Seasons.ball(it, 0.012, 0.2, Vector3.ZERO, Palette.DARK)
		Seasons.SUMMER:
			Seasons.flower(it, 0.15, 12, Vector3.ZERO, Seasons.YELLOW, Palette.ORANGE.darkened(0.05))
		Seasons.AUTUMN:
			Seasons.big_leaf(it, 0.16, Vector3.ZERO, Seasons.LEAVES[i % 3], 0.4 - 0.25 * (i % 4))


## A low cupboard against the far wall, and what stands on it.
func _cupboard(to: Node3D) -> void:
	Shapes.rbox(to, Vector3(1.7, 0.62, 0.42), Vector3(0, 0.36, 0), Palette.WOOD, 0.03, "wood")
	Shapes.rbox(to, Vector3(1.8, 0.05, 0.48), Vector3(0, 0.69, 0.01), Palette.WOOD.lightened(0.1), 0.02, "wood")
	for x: float in [-0.42, 0.42]:
		Shapes.rbox(to, Vector3(0.79, 0.5, 0.03), Vector3(x, 0.36, 0.215), Palette.WOOD.lightened(0.05), 0.014, "wood")
		Shapes.sphere(to, 0.024, 0.048, Vector3(x * 0.2, 0.42, 0.245), Palette.DARK, "smooth")
	var on := Shapes.pivot(to, Vector3(0, CUPBOARD_TOP, 0.02))
	match Seasons.now:
		Seasons.SPRING:
			Seasons.pot(on, Vector3(-0.6, 0, 0), Seasons.SPRING, 0.72)
			Seasons.pot(on, Vector3(-0.25, 0, 0), Seasons.SPRING, 0.6)
			Seasons.basket(on, Vector3(0.45, 0, 0), [Color(0.45, 0.29, 0.2), Seasons.PINK, Seasons.YELLOW, Palette.BLUE], 0.05)
		Seasons.SUMMER:
			Shapes.part(on, Shapes.lathe(PackedVector2Array([Vector2(0, 0.2), Vector2(0.075, 0.25), Vector2(0.09, 0.25), Vector2(0.08, 0.2), Vector2(0.11, 0.08), Vector2(0.08, 0), Vector2(0, 0)])), Vector3(-0.45, 0, 0), Seasons.BLUE, "smooth")
			for i in 3:
				var head := Vector3(-0.45 + (i - 1) * 0.15, 0.46 + 0.07 * (i % 2), 0.04)
				Shapes.rod(on, Vector3(-0.45, 0.2, 0), head - Vector3(0, 0, 0.02), 0.01, Palette.GREEN.darkened(0.2))
				Seasons.flower(on, 0.11, 12, head, Seasons.YELLOW, Color(0.42, 0.28, 0.2)).rotation = Vector3(-0.15, 0.2 * (i - 1), 0)
			Shapes.cylinder(on, 0.21, 0.02, Vector3(0.42, 0.012, 0), STRAW, "fabric")  # a hat
			Shapes.sphere(on, 0.12, 0.2, Vector3(0.42, 0.05, 0), STRAW, "fabric")
			Shapes.cylinder(on, 0.121, 0.035, Vector3(0.42, 0.045, 0), Palette.RED, "fabric")
		Seasons.AUTUMN:
			Seasons.pumpkin(on, Vector3(-0.55, 0, 0), 0.17, Seasons.LEAVES[0])
			Seasons.pumpkin(on, Vector3(-0.22, 0, 0.04), 0.11, Seasons.LEAVES[2])
			Seasons.basket(on, Vector3(0.45, 0, 0), [Color(0.5, 0.28, 0.18), Color(0.54, 0.32, 0.22)], 0.042)
		Seasons.WINTER:
			Seasons.pot(on, Vector3(-0.5, 0, 0), Seasons.WINTER, 0.7)
			Seasons.pot(on, Vector3(0.5, 0, 0), Seasons.WINTER, 0.6)

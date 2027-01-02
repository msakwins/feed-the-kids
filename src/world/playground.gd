extends Node3D
## The playground behind the glass doors of the dining hall: the court, its fence, the big tree with a
## bench around it, the hopscotch and the goal. What cooks play on is in src/playground/. Only the sky,
## the hills and the ground are drawn when the cook is too far to see the rest. It grows with the school (SIZES).

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Trees = preload("res://src/art/trees.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Snowfall = preload("res://src/art/snowfall.gd")
const Surroundings = preload("res://src/art/surroundings.gd")
const Lighting = preload("res://src/world/lighting.gd")
const Settle = preload("res://src/art/settle.gd")
const SchoolRoof = preload("res://src/art/school_roof.gd")
const Config = preload("res://src/game/config.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const SchoolDoor = preload("res://src/world/school_door.gd")
const KitchenSide = preload("res://src/world/kitchen_side.gd")
const ServingLine = preload("res://src/world/serving_line.gd")

const WALL := -12.3  # z of the canteen, seen from outside
const OUT := 0.71  # how far the kids' toilets come out of it
const AREA := Rect2(-7.6, -30.4, 22.4, 18.1)  # where cooks can go in the biggest one: x and z
const MIDDLE := Vector3(3.6, 0, -21.35)
const DOOR := [Config.ENTRANCE.x - Config.ENTRANCE_SIZE.x / 2.0, Config.ENTRANCE.x + Config.ENTRANCE_SIZE.x / 2.0, Config.ENTRANCE_SIZE.y]  # of the canteen: from, to, height
const SCHOOL_DOOR := Vector2(-16.35, -14.65)  # z: kids come out of there
const LOG := Color(0.72, 0.52, 0.34)
const SAND := Color(0.74, 0.62, 0.45)
const PAINT := Color(0.95, 0.93, 0.87)
const TREE := Vector3(-3.9, 0, -19.0)
const NET := Vector3(-3.7, 0, -26.0)
const TOWER := Vector3(2.6, 0, -27.4)
const SWINGS := Vector3(10.2, 0, -26.4)
const GOAL := Vector3(13.0, 0, -18.6)
const BENCH := Vector3(6.4, 0, -29.3)
const GOAL_SIZE := Vector3(0.9, 1.4, 2.0)
const HOPSCOTCH := Vector3(-0.6, 0.0, -13.6)
const ROUNDABOUT := Vector3(4.8, 0.0, -19.6)
## What cooks can move while they build: where it is at first, the middle of the ground it takes and how much, and what is played on there.
const GAMES := {
	"hopscotch": [HOPSCOTCH, Vector2(0, -1.7), Vector3(1.3, 0.02, 4.4), []],
	"tree": [TREE, Vector2.ZERO, Vector3(3.1, 1.0, 3.1), []],
	"roundabout": [ROUNDABOUT, Vector2.ZERO, Vector3(3.0, 1.0, 3.0), ["roundabout"]],
	"slide": [TOWER, Vector2(0, 1.4), Vector3(3.8, 2.6, 4.6), ["slide"]],
	"spider_net": [NET, Vector2.ZERO, Vector3(4.6, 3.0, 4.6), ["spider_net"]],
	"swings": [SWINGS, Vector2.ZERO, Vector3(3.8, 2.3, 3.4), ["swing_1", "swing_2"]],
	"goal": [GOAL, Vector2(0.45, 0), Vector3(1.1, 1.4, 2.2), []],
	"bench": [BENCH, Vector2(0, -0.05), Vector3(1.7, 0.9, 0.7), []],
}
## One for each of Config.KITCHENS. `area`: up to its fence; `games`: what there is of GAMES, `homes`: those that are elsewhere at first; `toys`: what rolls.
const SIZES := [
	{"area": Rect2(-7.6, -22.6, 10.2, 10.3), "games": ["hopscotch", "tree"], "homes": {}, "toys": [], "snowman": Vector3(1.4, 0, -21.4)},
	{"area": Rect2(-7.6, -26.0, 17.0, 13.7), "games": ["hopscotch", "tree", "swings", "roundabout", "bench"],
		"homes": {"swings": Vector3(0.8, 0, -23.4), "bench": Vector3(4.8, 0, -24.9)}, "toys": ["scooter_1", "scooter_2"], "snowman": Vector3(8.2, 0, -14.4)},
	{"area": AREA, "games": ["hopscotch", "tree", "swings", "roundabout", "bench", "slide", "spider_net", "goal"], "homes": {},
		"toys": ["scooter_1", "scooter_2", "scooter_3", "ball"], "snowman": Vector3(12.4, 0, -14.4)},
]
const TOYS_START := Rect2(1.5, -13.6, 3.5, 1.3)  # where scooters are at first, and the ball sometimes
const BALL_WAITS := Vector3(4.4, 0.0, -12.95)  # next to the scooters, when it can't be in front of the goal
const SQUARE := 0.52
const ROWS := [[1], [2], [3], [4, 5], [6], [7, 8]]
const LIT := 0.7  # seconds a square stays pale once a foot has been on it
const DRAWN_FROM := -3.3  # z: a cook closer than this may see the games through the doors
const OUTSIDE := 8  # the layer its own lamps light
const HOUSES := [[21.8, -16.0], [22.4, -22.6], [21.8, -29.4], [-5.0, -37.0], [2.6, -38.0], [10.2, -37.0], [18.0, -37.4]]  # x and z
const LIGHT := [Color(1, 0.98, 0.95), Color(1, 0.96, 0.88), Color(1, 0.9, 0.76), Color(0.95, 0.97, 1)]

var game: Node
var ground := FloorLook.new(FloorLook.PLAYGROUND)
var _season := -1
var _size := SIZES.size() - 1
var _right: float = Config.SCHOOLS[-1].right
var _edges: Node3D  # its ground and what nobody walks through
var _far: Node3D  # always there
var _near: Node3D  # only when it can be seen
var _games := {}  # like GAMES -> where it stands, with what is solid
var _looks := {}  # those that are there -> what is seen of it
var _door: SchoolDoor
var _lamps: Array[OmniLight3D] = []
var _squares := {}  # number -> its coloured part
var _step := 0  # rows done, one after the other
var _lit := {}  # number -> seconds left


## See dining_hall.gd.
func parts() -> Array[Callable]:
	return [_lay_ground, _build_edges, _build_games, _add_lamps, _add_door]


func _lay_ground() -> void:
	add_child(ground)
	game.layout.add_styled("floor_playground", ground)
	for what: String in GAMES:
		_games[what] = Shapes.pivot(self, GAMES[what][0])


func _add_lamps() -> void:
	for x: float in [-3.2, 10.2]:
		_lamps.append(_lamp(Vector3(x, 6.5, MIDDLE.z), 25.0, 0.36, OUTSIDE))
	_lamps.append(_lamp(MIDDLE + Vector3(0, 6.5, 0), 18.0, 0.4, Lighting.KITCHEN + Lighting.EVEN + Lighting.HANDS + Lighting.HELD))  # for the cooks, what they hold and the kids


func _add_door() -> void:
	_door = SchoolDoor.new()
	_door.game = game
	_door.position = Vector3(AREA.position.x, 0, (SCHOOL_DOOR.x + SCHOOL_DOOR.y) / 2.0)
	add_child(_door)
	_door.build(SCHOOL_DOOR.y - SCHOOL_DOOR.x)
	add_to_group(Seasons.SHOWS_SEASONS)
	show_season(Seasons.now)


## Where cooks can go: x and z.
func area() -> Rect2:
	return SIZES[_size].area


## Is it there yet?
func has_game(what: String) -> bool:
	return what in SIZES[_size].games


## The same for what cooks play on, by its kind.
func has_toy(kind: String) -> bool:
	return kind in SIZES[_size].toys or SIZES[_size].games.any(func(what): return kind in GAMES[what][3])


## Where a game is at first: what goes in Layout.set_home.
func home_of(what: String) -> Array:
	var at: Vector3 = SIZES[_size].homes.get(what, GAMES[what][0])
	return [at.x + GAMES[what][1].x, at.z + GAMES[what][1].y, 0]


## Where nothing can be put: the way of the kids, where toys start, and the snowman.
func keep_free() -> Array:
	var snowman: Vector3 = SIZES[_size].snowman
	var out := [Rect2(-7.6, -16.7, 2.7, 4.4), Rect2(snowman.x - 0.6, snowman.z - 0.6, 1.2, 1.2)]
	return out if SIZES[_size].toys.is_empty() else out + [TOYS_START]


func resize(size: int) -> void:
	if size == _size:
		return
	_size = size
	_build_again()


func _build_again() -> void:
	_build_edges()
	for toy: Node in get_tree().get_nodes_in_group("toys"):
		toy.refresh()
	var season := _season
	_season = -1
	show_season(season)


## The kids' toilets come out of the wall, from x to x.
func toilets_out() -> Vector2:
	return Vector2(_right, _right + 6.5)


## `right`: x of the wall of the hall they are behind.
func toilets_at(right: float) -> void:
	if right != _right:
		_right = right
		_build_again()


## The floor, and what nobody walks through.
func _build_edges() -> void:
	if _edges != null:
		_edges.free()
	_edges = Shapes.pivot(self)
	var there := area()
	var at := there.get_center()
	Blocks.barrier(_edges, Vector3(there.size.x + 4.0, 0.2, there.size.y + 0.85), Vector3(at.x - 1.0, -0.1, at.y - 0.075)).set_meta(FloorLook.PIECE, "floor_playground")
	Blocks.barrier(_edges, Vector3(there.size.x + 1.0, 5, 0.3), Vector3(at.x, 2.5, there.position.y - 0.15))
	Blocks.barrier(_edges, Vector3(0.3, 5, there.size.y + 1.0), Vector3(there.position.x - 0.15, 2.5, at.y))
	var out := toilets_out()
	var until := WALL - OUT + 0.1 if there.end.x > out.x and there.end.x < out.y else WALL + 0.5
	var from := there.position.y - 0.5
	Blocks.barrier(_edges, Vector3(0.3, 5, until - from), Vector3(there.end.x + 0.15, 2.5, (from + until) / 2.0))
	if there.end.x > out.x:  # they come out: their back, and their side
		Blocks.barrier(_edges, Vector3(there.end.x - out.x + 0.06, 5, 0.25), Vector3((there.end.x + out.x - 0.06) / 2.0, 2.5, WALL - OUT + 0.125))
		Blocks.barrier(_edges, Vector3(0.2, 5, OUT), Vector3(out.x + 0.04, 2.5, WALL - OUT / 2.0))
	if there.end.x > out.y:  # past them, the canteen has no solid wall
		Blocks.barrier(_edges, Vector3(there.end.x - out.y, 5, 0.3), Vector3((there.end.x + out.y) / 2.0, 2.5, WALL + 0.15))
	ground.show_area(there, has_game("roundabout"), has_game("goal"))


func _build_games() -> void:
	Blocks.barrier(self, Vector3(14.6, 2.0, 0.3), Vector3(0, 4.0, WALL + 0.15))  # nobody jumps on the roof
	_box_at("hopscotch", GAMES.hopscotch[2], Vector3(0, 0.01, GAMES.hopscotch[1].y)).collision_layer = 0
	_box_at("tree", Vector3(0.6, 3, 0.6), Vector3(0, 1.5, 0))
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		_box_at("tree", Vector3(0.98, 0.47, 0.34), Vector3(cos(a) * 1.2, 0.235, sin(a) * 1.2), -a + PI / 2.0)
	for x: float in [-1.6, 1.6]:
		_box_at("swings", Vector3(0.2, 2.3, 1.5), Vector3(x, 1.15, 0))
	_box_at("bench", Vector3(1.6, 0.47, 0.42), Vector3(0, 0.235, 0))
	var half := GOAL_SIZE.z / 2.0
	for z: float in [-half, half]:
		_box_at("goal", Vector3(GOAL_SIZE.x, GOAL_SIZE.y, 0.08), Vector3(GOAL_SIZE.x / 2.0, GOAL_SIZE.y / 2.0, z))
	_box_at("goal", Vector3(0.08, GOAL_SIZE.y, GOAL_SIZE.z), Vector3(GOAL_SIZE.x, GOAL_SIZE.y / 2.0, 0))
	_box_at("goal", Vector3(GOAL_SIZE.x, 0.08, GOAL_SIZE.z), Vector3(GOAL_SIZE.x / 2.0, GOAL_SIZE.y, 0))


func _box_at(what: String, size: Vector3, at: Vector3, turn := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation.y = turn
	Blocks.shape(body, size)
	_games[what].add_child(body)
	return body


## Does the ball count there?
func is_goal(place: Vector3) -> bool:
	return AABB(Vector3(0.15, 0, -GOAL_SIZE.z / 2.0), GOAL_SIZE).has_point(_games.goal.global_transform.affine_inverse() * place)


## Once everything is built.
func can_move() -> void:
	for what: String in GAMES:
		var it: Array = GAMES[what]
		var middle: Vector3 = it[0] + Vector3(it[1].x, 0, it[1].y)
		game.layout.add(what, it[2], middle, 0.0, [_games[what]] + it[3].map(func(kind): return game.stations[kind]))


## Nothing that rolls stays under a game that was put there. `taken`: the ground under each one.
func arranged(taken: Array, is_goal_home: bool) -> void:
	if taken.is_empty():
		return
	var ball: Node3D = game.stations.ball
	var covers := func(at: Vector3, around: float) -> bool: return taken.any(func(area): return area.grow(around).has_point(Vector2(at.x, at.z)))
	ball.waits_at(null if is_goal_home and not covers.call(ball.first, ball.R) else BALL_WAITS)
	if game.network.is_host():
		for kind: String in ["ball", "scooter_1", "scooter_2", "scooter_3"]:
			var toy: Node3D = game.stations[kind]
			if toy.riders.is_empty() and covers.call(toy.position, 0.15):
				toy.reset()


static func holds(place: Vector3) -> bool:
	return place.z < WALL


func _lamp(at: Vector3, reaches: float, energy: float, lights: int) -> OmniLight3D:
	var it := OmniLight3D.new()
	it.position = at
	it.omni_range = reaches
	it.omni_attenuation = 0.5
	it.light_energy = energy
	it.light_cull_mask = lights
	add_child(it)
	return it


# --- Its look ---

func show_season(season: int) -> void:
	if season == _season:
		return
	_season = season
	for old: Node3D in [_far, _near] + _looks.values():
		if old != null:
			old.free()  # now, or its pieces would settle with the new ones
	_looks.clear()
	for what: String in SIZES[_size].games:
		_looks[what] = Shapes.pivot(_games[what])
	_far = Shapes.pivot(self)
	_near = Shapes.pivot(self)
	for lamp in _lamps:
		lamp.light_color = LIGHT[season]
	_landscape(season)
	_buildings(season)
	_village(season)
	_fence(season)
	_big_tree(season)
	_hopscotch()
	if has_game("swings"):
		_swing_frame()
	if has_game("goal"):
		_goal()
	if has_game("bench"):
		_bench()
	if season == Seasons.WINTER:
		_near.add_child(Snowfall.new(Rect2(AREA.position, AREA.size - Vector2(0, OUT + 0.2))))  # not in the toilets
		_snowman(Shapes.pivot(_near, SIZES[_size].snowman))
	else:
		var there := area()
		Seasons.fallen(_near, Rect2(there.position + Vector2(0.4, 0.6), there.size - Vector2(0.8, 1.6)), roundi(180.0 * there.get_area() / AREA.get_area()), season, 0.03)
	Settle.still(self)
	draw_outside(self)


## Lit by its own lamps again, after the rooms have been sorted.
func light_again() -> void:
	draw_outside(self)


## Everything of the playground is lit by its own lamps.
static func draw_outside(node: Node) -> void:
	for piece: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		if piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:  # a twin made for the lamps that cast shadows: none here
			piece.visible = false
			continue
		piece.layers = OUTSIDE
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Too big to be round.
func _slab(on: Node3D, size: Vector3, at: Vector3, color: Color, surface := "smooth") -> MeshInstance3D:
	var flat := BoxMesh.new()
	flat.size = size
	return Shapes.part(on, flat, at, color, surface)


func _landscape(season: int) -> void:
	var snowy := season == Seasons.WINTER
	var there := area()
	_slab(_far, Vector3(80, 0.1, 40), Vector3(MIDDLE.x, -0.08, WALL - 20.0), Seasons.GRASS[season])
	_slab(_far, Vector3(there.size.x, 0.06, there.size.y), Vector3(there.get_center().x, -0.03, there.get_center().y), Color.WHITE).material_override = ground.material
	ground.show_snow(snowy)
	for wall: Array in [[Vector3(90, 44, 0.1), Vector3(MIDDLE.x, 10, -46)], [Vector3(0.1, 44, 90), Vector3(-34, 10, -20)], [Vector3(0.1, 44, 90), Vector3(38, 10, -20)], [Vector3(90, 44, 0.1), Vector3(MIDDLE.x, 28, 6)], [Vector3(43, 2.8, 0.1), Vector3(16.5, 4.7, 6.02)], [Vector3(90, 0.1, 90), Vector3(MIDDLE.x, 31, -20)]]:
		_slab(_far, wall[0], wall[1], Color.WHITE).material_override = Surroundings.sky_look(season)
	for i in 8:
		var hill := Seasons.ball(_far, 0.5, 1.0, Vector3(-24.0 + i * 7.6, 0, -39.0 - 2.0 * (i % 2)), Seasons.FAR[season].darkened(0.06 * (i % 2)))
		hill.scale = Vector3(13, 6.2 + 1.4 * (i % 2), 5)
	for i in 4:
		var hill := Seasons.ball(_far, 0.5, 1.0, Vector3(29.0 + 1.5 * (i % 2), 0, -36.0 + i * 7.4), Seasons.FAR[season].darkened(0.05 * (i % 2)))
		hill.scale = Vector3(5, 5.4 + i % 2, 12)
	for i in 6:
		var at := Vector3(-8.6 + i * 5.1, -0.05, there.position.y - 2.7 - 0.9 * (i % 2))
		if snowy and i % 2 == 1:
			Seasons.fir(_far, at, 3.8, season)
		else:
			Trees.tree(_far, at, 4.2 + 0.5 * (i % 2), season, i)
	for i in 4:
		Trees.tree(_far, Vector3(there.end.x + 2.8 + 0.6 * (i % 2), -0.05, -28.4 + i * 4.0), 4.0 + 0.4 * (i % 2), season, i + 2)
	if not snowy and has_game("slide"):
		Shapes.cylinder(_looks.spider_net, 2.3, 0.03, Vector3(0, 0.004, 0), SAND, "smooth")
		Shapes.cylinder(_looks.slide, 1.9, 0.03, Vector3(0, 0.004, 1.3), SAND, "smooth")


## Houses behind the fence.
func _village(season: int) -> void:
	_slab(_far, Vector3(110, 0.08, 90), Vector3(4, -0.14, -36), Seasons.GRASS[season])
	Surroundings.sky(_far, Vector3(30, 30, 0.1), Vector3(34.4, 14.5, WALL + 0.1), season)  # between the wall and the back of the toilets
	for i in HOUSES.size():
		var at: Array = HOUSES[i]
		Surroundings.house(_far, Vector3(at[0], 0, at[1]), -PI / 2.0 if at[0] > AREA.end.x + 5.0 else 0.0, Vector3(5.4, 4.8 if i % 2 == 0 else 3.4, 4.4), i, season)


## The canteen from outside, and the school on the left, where kids come from.
func _buildings(season: int) -> void:
	var snowy := season == Seasons.WINTER
	var out := toilets_out()
	for part: Array in [[-9.0, DOOR[0], 0.0], [DOOR[1], out.x, 0.0], [out.y, maxf(out.y + 0.1, AREA.end.x + 3.1), 0.0], [DOOR[0], DOOR[1], DOOR[2]]]:  # along x, and from which height
		_slab(_near, Vector3(part[1] - part[0], 3.4 - part[2], 0.06), Vector3((part[0] + part[1]) / 2.0, (3.4 + part[2]) / 2.0, WALL - 0.03), Palette.HALL_WALL, "plaster")
		if part[2] == 0.0:
			_slab(_near, Vector3(part[1] - part[0], 0.7, 0.05), Vector3((part[0] + part[1]) / 2.0, 0.35, WALL - 0.075), Palette.BRICK)
	var end := maxf(out.y + 0.3, AREA.end.x + 3.1)
	SchoolRoof.side(_near, Vector3(-9.5, 3.5, WALL - 0.45), 0.0, end + 9.5, 4.2, 2.5, season)
	SchoolRoof.tower(_near, Vector3(-0.6, 5.3, WALL + 2.2), season)
	var middle_out := (out.x + out.y) / 2.0
	var front := WALL - OUT
	_slab(_near, Vector3(out.y - out.x + 0.1, 3.4, 0.06), Vector3(middle_out, 1.7, front + 0.03), Palette.HALL_WALL, "plaster")
	_slab(_near, Vector3(out.y - out.x + 0.14, 0.7, 0.05), Vector3(middle_out, 0.35, front - 0.015), Palette.BRICK)
	for x: float in [out.x - 0.03, out.y + 0.03]:
		_slab(_near, Vector3(0.06, 3.4, OUT - 0.06), Vector3(x, 1.7, WALL - OUT / 2.0 + 0.03), Palette.HALL_WALL, "plaster")
		_slab(_near, Vector3(0.12, 0.7, OUT), Vector3(x, 0.35, WALL - OUT / 2.0), Palette.BRICK)
	SchoolRoof.gable(_near, Vector3(middle_out, 3.38, front - 0.02), out.y - out.x + 0.5, 1.9, OUT + 2.0, season)
	for side: float in [DOOR[0], DOOR[1]]:
		Shapes.rbox(_near, Vector3(0.12, DOOR[2], 0.1), Vector3(side, DOOR[2] / 2.0, WALL - 0.08), Palette.HALL_BAND, 0.02, "enamel")
	Shapes.rbox(_near, Vector3(Config.ENTRANCE_SIZE.x + 0.24, 0.12, 0.1), Vector3(Config.ENTRANCE.x, DOOR[2] + 0.04, WALL - 0.08), Palette.HALL_BAND, 0.02, "enamel")
	for x: float in [-1.8, 1.6, 5.0, 8.4, 11.4].filter(func(x): return x < out.x - 0.9):
		_window(Vector3(x, 1.85, WALL - 0.07), 0.0, snowy)
	for x: float in [out.x + 1.35, out.x + 4.35]:
		_window(Vector3(x, 1.85, front - 0.01), 0.0, snowy)
	var left := AREA.position.x
	for part: Array in [[AREA.position.y - 0.4, SCHOOL_DOOR.x, 0.0], [SCHOOL_DOOR.y, WALL, 0.0], [SCHOOL_DOOR.x, SCHOOL_DOOR.y, 2.35]]:  # along z
		_slab(_near, Vector3(0.1, 4.2 - part[2], part[1] - part[0]), Vector3(left - 0.05, (4.2 + part[2]) / 2.0, (part[0] + part[1]) / 2.0), Palette.HALL_WALL.lightened(0.18), "plaster")
		if part[2] == 0.0:
			_slab(_near, Vector3(0.06, 0.7, part[1] - part[0]), Vector3(left + 0.03, 0.35, (part[0] + part[1]) / 2.0), Palette.BRICK)
	SchoolRoof.side(_near, Vector3(left + 0.25, 4.26, AREA.position.y - 0.5), -PI / 2.0, AREA.size.y + 0.8, 3.6, 2.3, season)
	var door := SCHOOL_DOOR.y - SCHOOL_DOOR.x
	var middle := (SCHOOL_DOOR.x + SCHOOL_DOOR.y) / 2.0
	_slab(_near, Vector3(0.05, 2.4, door + 1.0), Vector3(left - 1.7, 1.2, middle), Palette.HALL_WALL)  # a corridor
	_slab(_near, Vector3(0.02, 0.9, door + 0.1), Vector3(left - 1.665, 0.45, middle), Palette.HALL_BAND)
	_slab(_near, Vector3(1.8, 0.05, door + 0.1), Vector3(left - 0.95, 2.41, middle), Palette.CEILING)
	_slab(_near, Vector3(1.75, 0.02, door), Vector3(left - 0.88, 0.0, middle), Palette.HALL_FLOOR)
	for z: float in [SCHOOL_DOOR.x, SCHOOL_DOOR.y]:
		_slab(_near, Vector3(1.6, 2.4, 0.05), Vector3(left - 0.9, 1.2, z), Palette.HALL_WALL)
		_slab(_near, Vector3(1.6, 0.9, 0.07), Vector3(left - 0.9, 0.45, z), Palette.HALL_BAND)
		Shapes.rbox(_near, Vector3(0.14, 2.35, 0.12), Vector3(left + 0.02, 1.175, z), Palette.WOOD, 0.02, "wood")
	Shapes.rbox(_near, Vector3(0.14, 0.12, door + 0.1), Vector3(left + 0.02, 2.38, middle), Palette.WOOD, 0.02, "wood")
	for z: float in [-29.0, -26.4, -23.8, -21.0, -18.2]:
		_window(Vector3(left + 0.03, 2.1, z), PI / 2.0, snowy)


func _window(at: Vector3, turn: float, snowy: bool) -> void:
	var it := Shapes.pivot(_near, at)
	it.rotation.y = turn
	Shapes.rbox(it, Vector3(1.5, 1.15, 0.07), Vector3.ZERO, PAINT, 0.03, "smooth")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(it, Vector3(0.63, 0.97, 0.02), Vector3(side * 0.35, 0, -0.035 if turn == 0.0 else 0.035), Color(0.42, 0.56, 0.64), 0.01, "smooth")
	Shapes.rbox(it, Vector3(1.66, 0.09, 0.2), Vector3(0, -0.6, 0), Seasons.SNOW if snowy else PAINT, 0.03, "smooth")


func _fence(season: int) -> void:
	var there := area()
	var corner := Vector3(there.position.x, 0, there.position.y)
	var other := Vector3(there.end.x, 0, there.position.y)
	for side: Array in [[corner, other], [other, Vector3(there.end.x, 0, WALL - (OUT + 0.03 if there.end.x > toilets_out().x and there.end.x < toilets_out().y else 0.0))]]:
		var from: Vector3 = side[0]
		var long: float = from.distance_to(side[1])
		var way: Vector3 = (side[1] - from) / long
		var it := Shapes.pivot(_near, from)
		it.rotation.y = -atan2(way.z, way.x)
		for y: float in [0.28, 0.66]:
			Shapes.rbox(it, Vector3(long, 0.07, 0.04), Vector3(long / 2.0, y, 0.04), LOG.darkened(0.12), 0.015, "wood")
		var n := int(long / 0.3)
		for i in n + 1:
			var high := 0.9 + 0.05 * (i % 2)
			Shapes.rbox(it, Vector3(0.14, high, 0.045), Vector3(i * long / n, high / 2.0, 0), LOG.lightened(0.05 * (i % 3)), 0.04, "wood")
			if season == Seasons.WINTER:
				Shapes.rbox(it, Vector3(0.15, 0.05, 0.07), Vector3(i * long / n, high + 0.01, 0), Seasons.SNOW, 0.02, "smooth")


func _big_tree(season: int) -> void:
	var it: Node3D = _looks.tree
	Shapes.shadow(it, Vector2(2.6, 2.6), Vector3(0, 0.02, 0), 0.5, 0.4, true)
	Shapes.cylinder(it, 0.95, 0.05, Vector3.ZERO, Color(0.45, 0.34, 0.26), "smooth")
	Trees.tree(it, Vector3.ZERO, 5.4, season, 2, true)
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var seat := Shapes.pivot(it, Vector3(cos(a) * 1.2, 0, sin(a) * 1.2))
		seat.rotation.y = -a + PI / 2.0
		Shapes.rbox(seat, Vector3(0.98, 0.06, 0.34), Vector3(0, 0.44, 0), Palette.WOOD.darkened(0.05 * (i % 2)), 0.025, "wood")
		Shapes.rbox(seat, Vector3(0.09, 0.42, 0.26), Vector3(0.44, 0.21, 0), LOG.darkened(0.15), 0.02, "wood")
		if season == Seasons.WINTER:
			Shapes.rbox(seat, Vector3(0.94, 0.05, 0.3), Vector3(0, 0.485, 0), Seasons.SNOW, 0.024, "smooth")


func _swing_frame() -> void:
	var it: Node3D = _looks.swings
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.75, 0.75]:
			Shapes.rod(it, Vector3(x * 1.06, 0, z), Vector3(x, 2.3, 0), 0.075, LOG)
		Shapes.rod(it, Vector3(x * 1.03, 1.1, -0.39), Vector3(x * 1.03, 1.1, 0.39), 0.052, LOG)
	Shapes.rod(it, Vector3(-1.62, 2.3, 0), Vector3(1.62, 2.3, 0), 0.082, LOG)


## Posts and a net, open toward -x.
func _goal() -> void:
	var it: Node3D = _looks.goal
	var half := GOAL_SIZE.z / 2.0
	var high := GOAL_SIZE.y
	var deep := GOAL_SIZE.x
	for z: float in [-half, half]:
		Shapes.rod(it, Vector3(0, 0, z), Vector3(0, high, z), 0.05, PAINT)
		Shapes.sphere(it, 0.05, 0.1, Vector3(0, high, z), PAINT, "smooth")
		Shapes.rod(it, Vector3(0, high, z), Vector3(deep, 0, z), 0.026, PAINT)
		for i in 4:
			var x := deep * (i + 1) / 5.0
			Shapes.rod(it, Vector3(x, 0, z), Vector3(x, high * (1.0 - x / deep), z), 0.007, PAINT)
			Shapes.rod(it, Vector3(0, high * (i + 1) / 5.0, z), Vector3(deep * (1.0 - (i + 1) / 5.0), high * (i + 1) / 5.0, z), 0.007, PAINT)
	Shapes.rod(it, Vector3(0, high, -half), Vector3(0, high, half), 0.05, PAINT)
	Shapes.rod(it, Vector3(deep, 0.03, -half), Vector3(deep, 0.03, half), 0.026, PAINT)
	for i in 9:
		var z := lerpf(-half, half, (i + 1) / 10.0)
		Shapes.rod(it, Vector3(0, high, z), Vector3(deep, 0, z), 0.007, PAINT)
	for i in 6:
		var down := (i + 1) / 7.0
		Shapes.rod(it, Vector3(deep * down, high * (1.0 - down), -half), Vector3(deep * down, high * (1.0 - down), half), 0.007, PAINT)


func _bench() -> void:
	var it: Node3D = _looks.bench
	Shapes.shadow(it, Vector2(1.5, 0.4), Vector3(0, 0.02, 0), 0.12)
	for i in 2:
		Shapes.rbox(it, Vector3(1.6, 0.06, 0.19), Vector3(0, 0.45, -0.105 + i * 0.21), Palette.WOOD, 0.025, "wood")
		Shapes.rbox(it, Vector3(1.6, 0.15, 0.05), Vector3(0, 0.68 + i * 0.2, -0.24 - i * 0.03), Palette.WOOD, 0.025, "wood")
	for x: float in [-0.6, 0.6]:
		Shapes.rbox(it, Vector3(0.07, 0.44, 0.38), Vector3(x, 0.22, 0), Palette.HALL_BAND.darkened(0.4), 0.02, "smooth")
		Shapes.rbox(it, Vector3(0.07, 0.6, 0.05), Vector3(x, 0.66, -0.29), Palette.HALL_BAND.darkened(0.4), 0.02, "smooth")


func _snowman(man: Node3D) -> void:
	for ball: Vector2 in [Vector2(0.42, 0.36), Vector2(0.31, 0.9), Vector2(0.23, 1.32)]:  # how big, how high
		Seasons.ball(man, ball.x, ball.x * 1.9, Vector3(0, ball.y, 0), Seasons.SNOW.lightened(0.3))
	Shapes.cylinder(man, 0.19, 0.08, Vector3(0, 1.14, 0), Palette.RED, "fabric")
	Shapes.cylinder(man, 0.17, 0.18, Vector3(0, 1.59, 0), Seasons.BLUE, "fabric")
	Shapes.rod(man, Vector3(0, 1.32, -0.18), Vector3(0, 1.29, -0.38), 0.032, Palette.ORANGE)
	for x: float in [-0.08, 0.08]:
		Seasons.ball(man, 0.022, 0.044, Vector3(x, 1.39, -0.2), Palette.DARK)


# --- The hopscotch ---

## From the canteen's side: TERRE, the squares, then CIEL.
func _hopscotch() -> void:
	var it := Shapes.pivot(_looks.hopscotch, Vector3(0, 0.006, 0))
	_mark(it, Vector3.ZERO, Vector2(1.04, 0.5), PAINT, "TERRE")
	_squares.clear()
	for row in ROWS.size():
		for number: int in ROWS[row]:
			var x: float = 0.0 if ROWS[row].size() == 1 else (-0.5 if number == ROWS[row][0] else 0.5)
			_squares[number] = _mark(it, Vector3(x * SQUARE, 0, -(row + 1) * SQUARE), Vector2(SQUARE, SQUARE), _color_of(number), str(number))
			_squares[number].set_meta(Settle.APART, true)
	var sky := Vector3(0, -0.003, -(ROWS.size() + 0.5) * SQUARE)
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0, 0.008), Vector2(0.5, 0.008), Vector2(0.52, 0.0), Vector2(0, 0.0)])), sky, Palette.BLUE, "smooth")
	_write(it, "CIEL", sky + Vector3(0, 0.018, -0.25), 75, Color(0.98, 0.97, 0.93))


static func _color_of(number: int) -> Color:
	return [Palette.YELLOW, Palette.BLUE, Palette.RED][(number - 1) % 3]


func _mark(on: Node3D, at: Vector3, size: Vector2, color: Color, text: String) -> MeshInstance3D:
	Shapes.rbox(on, Vector3(size.x, 0.012, size.y), at, PAINT, 0.004, "smooth")
	var it := Shapes.rbox(on, Vector3(size.x - 0.07, 0.014, size.y - 0.07), at + Vector3(0, 0.003, 0), color, 0.004, "smooth")
	_write(on, text, at + Vector3(0, 0.02, 0), 60 if text == "TERRE" else 120, Color(0.3, 0.4, 0.5) if text == "TERRE" else Color(0.98, 0.97, 0.93))
	return it


func _write(on: Node3D, text: String, at: Vector3, big: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://assets/fonts/title.tres")
	label.font_size = big
	label.pixel_size = 0.0028
	label.outline_size = 0
	label.modulate = color
	label.rotation = Vector3(-PI / 2.0, 0, 0)
	label.position = at
	on.add_child(label)


## Over the serving counter, or through the way beside it, and then through the glass doors?
func _is_seen_from_kitchen(camera: Camera3D) -> bool:
	var eye := camera.global_position
	if eye.x < KitchenSide.LEFT or eye.x > KitchenSide.FULL:
		return false
	var there := Config.ENTRANCE
	return [-0.5, 0.0, 0.5].any(func(side):
		var to := Vector3(there.x + side * Config.ENTRANCE_SIZE.x, 1.4, WALL)
		var x := lerpf(eye.x, to.x, (eye.z - KitchenSide.FRONT) / (eye.z - to.z))
		return x < ServingLine.TO and camera.is_position_in_frustum(to))


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var seen := camera != null and (camera.global_position.z < DRAWN_FROM or _is_seen_from_kitchen(camera))
	if _near.visible != seen:
		_near.visible = seen
		for what: String in _looks:
			_looks[what].visible = seen
		_door.visible = seen
		for toy: Node in get_tree().get_nodes_in_group("toys"):
			toy.look.visible = seen or toy.global_position.z > WALL
	if game != null:
		_games.hopscotch.get_child(0).collision_layer = 1 if game.layout.editing else 0  # flat on the ground: only for the crosshair
	for number: int in _lit.keys():
		_lit[number] -= delta
		if _lit[number] <= 0.0:
			_lit.erase(number)
			_paint(number, 0.0)
	if seen and game != null and game.network.local_player != null:
		_watch_feet(game.network.local_player)


func _paint(number: int, pale: float) -> void:
	_squares[number].material_override = Shapes.Materials.of(_color_of(number).lightened(pale), "smooth")


## One row after the other up to the sky: a note each time, higher and higher. Beside them, it starts again.
func _watch_feet(cook: Node3D) -> void:
	var at: Vector3 = _games.hopscotch.to_local(cook.global_position)
	if not cook.is_on_floor() or cook.position.y > 0.2:
		return
	var row := roundi(-at.z / SQUARE)
	if absf(at.x) > SQUARE * 1.15 or row < 0 or row > ROWS.size() + 2:
		_step = 0
	elif row == 0:
		_step = 0
	elif row == _step + 1:
		_step = row
		if row > ROWS.size():
			game.sounds.play("coin", 0.8)
			_step = 100  # until they leave
			return
		game.sounds.play("small_coin", 0.8, pow(2.0, [0, 2, 4, 5, 7, 9][row - 1] / 12.0))
		for number: int in ROWS[row - 1]:
			_lit[number] = LIT
			_paint(number, 0.45)

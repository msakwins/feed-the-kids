extends Node3D
## The dining hall: tables, windows, the menu board and kids' drawings.

const Shapes = preload("res://src/art/shapes.gd")
const Decor = preload("res://src/art/decor.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const HallTable = preload("res://src/world/hall_table.gd")
const Menu = preload("res://src/game/menu.gd")
const Config = preload("res://src/game/config.gd")
const Settle = preload("res://src/art/settle.gd")
const Blocks = preload("res://src/world/blocks.gd")
const SecretRoom = preload("res://src/world/secret_room.gd")
const HallSide = preload("res://src/world/hall_side.gd")
const Props = preload("res://src/world/props.gd")
const Playground = preload("res://src/world/playground.gd")
const PlaygroundDoor = preload("res://src/world/playground_door.gd")
const SeasonWindow = preload("res://src/world/season_window.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Flags = preload("res://src/art/flags.gd")
const Toilets = preload("res://src/world/toilets.gd")
const Lighting = preload("res://src/world/lighting.gd")

const PAPERS := [Color(1, 0.98, 0.9), Color(0.95, 0.97, 1), Color(1, 0.95, 0.95)]
const INKS := [Color(0.95, 0.45, 0.35), Color(0.35, 0.6, 0.9), Color(0.45, 0.75, 0.4), Color(0.95, 0.75, 0.2)]
const FAR_WALL := -11.95
const BOARD := 2.45  # x of the notice board

const GARLANDS := [-5.1, -8.2, -10.9]  # z of each one
const HUNG := Vector2(6.85, 2.95)  # how far left, and how high; the right end follows the wall
const FLAG_EVERY := 0.4
const SAG := 0.34

var game: Node
var tables: Array[HallTable] = []
var playground: Playground
var toilets: Toilets
var _side: HallSide
var _day := {}
var _menu: Label3D
var _board: Node3D  # it is written on
var _clock: Node3D
var _notices: Node3D
var _garlands: Node3D
var _feast: Label3D  # over the menu: why there are garlands


## What to do one after the other once it is in the canteen, so that the loading screen keeps moving.
func parts() -> Array[Callable]:
	playground = Playground.new()
	playground.game = game
	toilets = Toilets.new()
	toilets.game = game
	var out: Array[Callable] = [_build_walls]
	for i in Config.TABLES.size():
		out.append(_add_table)
	out.append(_add_doors)
	out.append(add_child.bind(playground))
	out.append_array(playground.parts())
	out.append(add_child.bind(toilets))
	out.append_array(toilets.parts())
	out.append(func(): grow(Config.SCHOOLS[0].right))
	return out


func _build_walls() -> void:
	_menu_board()
	_notice_board()
	_drawings_on(self, -6.97, -1.0, [-8.0])
	_clock = Shapes.pivot(self, Vector3(-3.0, 2.08, FAR_WALL))
	Props.clock(_clock, Vector3.ZERO, 0.0)
	for it: Array in [["menu", _board], ["notices", _notices], ["clock_hall", _clock]]:
		game.decor.add_fixture(it[0], it[1], false)
	var tree := Node3D.new()  # season_decor.gd brings it at Christmas
	tree.visible = false
	tree.transform = game.decor.first_place("tree")
	add_child(tree)
	game.decor.add_fixture("tree", tree, false)
	for kind: String in ["window_1", "window_2", "window_3"]:
		var window := SeasonWindow.new()
		window.name = kind
		window.transform = game.decor.first_place(kind)
		add_child(window)
		game.decor.add_fixture(kind, window, false)


func _add_table() -> void:
	var table := HallTable.new()
	add_child(table)
	table.build()
	tables.append(table)


func _add_doors() -> void:
	var doors := PlaygroundDoor.new()
	doors.game = game
	doors.walls = game.canteen.hall_walls
	game.canteen.hall_walls.face(self, Vector3(0.03, HallSide.SKIRT, 8.7), Vector3(-6.99, HallSide.SKIRT / 2.0, -7.65))
	add_child(doors)


## Moves the right wall, and what is on it.
func grow(right: float) -> void:
	if _side != null:
		if _side.right == right:
			return
		_side.free()
	_side = HallSide.new()
	_side.ground = game.canteen.floor_look
	_side.walls = game.canteen.hall_walls
	add_child(_side)
	_side.build(right)
	_notices.visible = right > BOARD + 0.65
	get_node("window_3").visible = right > HallSide.FIRST
	place_rooms()
	_drawings_on(_side, right - 0.03, 1.0, [-10.7])
	Settle.still(_side)
	Lighting.sort_rooms(_side)
	_hang_garlands()


## Behind the right wall: the starry room and the toilets.
func place_rooms() -> void:
	toilets.place(_side.right)
	playground.toilets_at(_side.right)
	var secret: SecretRoom = game.canteen.secret_room
	var inside: Array = [game.network.local_player, game.stations.get("dolly")].filter(func(it): return it != null and SecretRoom.holds(it.position))
	var before := secret.position
	secret.place(_side.right, game.layout.school, game.stations.get("hats"))
	for it: Node3D in inside:  # they go with it
		if it.has_method("move_to"):
			it.move_to(it.position + secret.position - before)
		else:
			it.position += secret.position - before


func _menu_board() -> void:
	_board = Shapes.pivot(self, Vector3(0, 1.9, FAR_WALL))
	Shapes.wall_shadow(_board, Vector2(3.2, 1.3), Vector3(0, -0.04, -0.035), 0.12, 0.4)
	Shapes.rbox(_board, Vector3(3.2, 1.3, 0.06), Vector3.ZERO, Color(0.15, 0.3, 0.22))
	_menu = Label3D.new()
	_menu.font_size = 144
	_menu.pixel_size = 0.00108
	_menu.width = 3.0 / _menu.pixel_size
	_menu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu.modulate = Color(0.97, 0.97, 0.9)
	_menu.position = Vector3(0, 0, 0.05)
	_board.add_child(_menu)
	_feast = Label3D.new()
	_feast.font_size = 120
	_feast.pixel_size = 0.00108
	_feast.modulate = Color(0.98, 0.82, 0.42)
	_feast.position = Vector3(0, 0.515, 0.05)
	_board.add_child(_feast)


## Writes today's menu on the board.
func show_menu(day: Dictionary) -> void:
	var special := Calendar.feast(day)
	_menu.text = "MENU DU %s\n%s" % [day.day.to_upper(), "\n".join(Menu.lines(day))]
	_feast.text = special.to_upper()
	_feast.visible = special != ""
	_menu.position.y = -0.1 if special != "" else 0.0
	_menu.scale = Vector3.ONE * (0.9 if special != "" else 1.0)
	_day = day
	_hang_garlands()


func _hang_garlands() -> void:
	if _garlands != null:
		_garlands.free()
	_garlands = Shapes.pivot(self)
	for z: float in GARLANDS if _day.has("flags") else []:
		_garland(z, _day.flags)


## Flags of a country, or paper pennants of these colours, on a string from wall to wall.
func _garland(z: float, flags: Variant) -> void:
	var row := Shapes.pivot(_garlands)
	var half := (HUNG.x + _side.right - 0.15) / 2.0
	var n := roundi(half * 2.0 / FLAG_EVERY)
	var before := Vector3.ZERO
	for i in n + 1:
		var x := (i / float(n) * 2.0 - 1.0) * half
		var sway := absf(sin(x / half * PI))  # hangs from both walls and the middle
		var at := Vector3(x + half - HUNG.x, HUNG.y - SAG * sway, z)
		if i > 0:
			var string := Shapes.cylinder(row, 0.006, before.distance_to(at), (before + at) / 2.0, Palette.PAPER)
			string.rotation.z = PI / 2.0 + atan2(at.y - before.y, at.x - before.x)
			var middle := (before + at) / 2.0
			var flag := Flags.build(row, flags, middle) if flags is String else Shapes.part(row, _pennant(), middle, flags[i % flags.size()], "fabric")
			flag.rotation = Vector3(0.12 * sin(i * 2.3), 0.14 * sin(i * 1.7), atan2(at.y - before.y, at.x - before.x))
		before = at
	Shapes.merge(row)
	for piece in row.find_children("*", "GeometryInstance3D", true, false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # close to the lights: the string would draw a line along the walls


## Three corners, seen from both sides.
static func _pennant() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), Vector3(0, -0.36, 0)]
	for side: float in [1.0, -1.0]:
		for k in 3:
			st.set_normal(Vector3(0, 0, side))
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(corners[k].x, corners[k].y))
			st.add_vertex(corners[k if side > 0.0 else 2 - k] + Vector3(0, 0, side * 0.002))
	return st.commit()


func _notice_board() -> void:
	_notices = Shapes.pivot(self, Vector3(BOARD, 1.6, FAR_WALL))
	Shapes.wall_shadow(_notices, Vector2(1.2, 0.8), Vector3(0, -0.03, -0.035), 0.1, 0.4)
	Shapes.rbox(_notices, Vector3(1.2, 0.8, 0.03), Vector3.ZERO, Color(0.75, 0.58, 0.4), 0.01)
	for i in 5:
		var at := Vector3((i % 3) * 0.38 - 0.4, 0.15 - int(i / 3.0) * 0.35, 0.02)
		Shapes.rbox(_notices, Vector3(0.22, 0.28, 0.01), at, PAPERS[i % 3], 0.003)
		Shapes.sphere(_notices, 0.015, 0.015, at + Vector3(0, 0.12, 0.01), INKS[i % 4])


## Drawings by kids, taped to a side wall.
func _drawings_on(parent: Node, x: float, side: float, places: Array) -> void:
	var n := 0 if side < 0.0 else 1
	for z: float in places:  # between the windows
		var sheet := Shapes.pivot(parent, Vector3(x, 1.45, z))
		sheet.rotation.y = -side * PI / 2.0
		Decor.taped(sheet, n)
		sheet.set_meta("covers", Vector2(0.4, 0.5))
		sheet.add_to_group("gives_way")  # to what is hung over it
		n += 2

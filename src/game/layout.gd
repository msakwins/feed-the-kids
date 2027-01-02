extends Node3D
## Where the machines and the counters stand (worktop.gd: what is on the counters). Between two services every cook can
## move them (`begin`): aim, E to pick one up, R to turn it, E to put it down,
## and C for another colour: of the piece the crosshair is on, or of the whole kitchen.
## Wooden furniture and utensils get another style instead (woodwork.gd, kitchenware.gd).
## What stands nowhere is in the inventory (ui/inventory.gd): decor, and what is in `stored`: tables, counters, and new machines,
## which cooks can also place during the day.
## A table or a counter from the shop comes held (`bring_table`, `bring_counter`): E puts it down and pays, Enter gives up.
## Decor is moved the same way, but takes no colour: C puts it away (decor.gd).
## How big the school is also belongs here: the dining hall grows with it.
## Each game moves pieces by itself, then asks the host (`ask`), who has the kitchen, its money and its save, and shows
## the result to all. The kitchen is remembered on the host's computer.

const BuildingScreen = preload("res://src/ui/building_screen.gd")
const GRID := 0.05
const TO_WALL := 0.3  # what is put down closer than that to a wall stands against it
const NEXT_TO := 1.5  # what is put down can be in line with what is closer than this…
const BESIDE := 0.005  # …or stand that close to it
const REACH := Vector2(1.3, 3.6)  # how close and how far a held piece can be
const ROOM := Rect2(-7.0, -2.83, 14.0, 8.78)  # x and z, what the places in canteen.gd were made for: the walls are in Config.KITCHENS
## The same for the tables of the dining hall. There, kids need their line, the fountain, the door and the trolleys.
const HALL := Rect2(-7.0, -12.0, 14.0, 7.3)  # with its right wall at HALL_RIGHT
const HALL_RIGHT := 7.0
const LINE_ENDS := 2.3  # x, in the big school: kids wait and walk along the serving counter, not along the wall after it
const HALL_LINE := Rect2(-7.0, -4.54, 14.0, 1.36)  # two squares along the serving counter: only for kids
const HALL_REACH := 12.0  # tables can be placed from the kitchen
const HALL_FREE := [Rect2(-7.0, -4.54, 7.0, 1.64), Rect2(-7.0, -12.0, 2.2, 2.3), Rect2(-5.1, -11.6, 2.6, 1.85)]
# In front of the toilets and of the painting (its middle is at z = 0 here): x is from the right wall.
const BY_TOILETS := Rect2(-1.4, -10.1, 1.4, 1.5)
const BY_PAINTING := Rect2(-1.0, -0.7, 1.0, 1.4)
const RIGHT_BEFORE := [1.0, 2.8, 5.3]  # the right walls of the kitchens, up to version .62…
const HALL_BEFORE := [3.3, 4.9, 12.6]  # …and of the halls
const BACK_BEFORE := [2.8, 4.55, 5.95]  # where the back wall of each kitchen was, up to version .56
const NEW_ONES := ["fryer", "cutter", "peeler", "oven", "dishwasher"] + Config.MORE_MACHINES  # machines that come later: cooks choose where they go
const HALL_THINGS := ["water", "cold_1"]  # besides its tables
const COVERED := 0.6  # seconds for the page to be on the screens of all friends before the school changes
const TALL := 1.2  # taller than this, a machine would hide what cooks use on a wall
## What each piece is called on screen.
const NAMES := {
	"fridge": "réfrigérateur", "grill": "plaque", "grill_2": "plaque", "grill_3": "plaque", "pot": "marmite", "pot_2": "marmite", "oven": "four", "fryer": "friteuse",
	"bin": "poubelle", "dishwasher": "lave-vaisselle", "dishwasher_2": "lave-vaisselle",
	"pantry": "étagères", "pantry_2": "étagères", "pantry_3": "étagères", "pantry_4": "étagères",
	"sink": "évier", "water": "fontaine à eau", "cold_1": "desserts",
	"hopscotch": "marelle", "tree": "arbre", "swings": "balançoires", "slide": "toboggan", "spider_net": "araignée", "roundabout": "tourniquet", "goal": "but", "bench": "banc",
}
## Places that must stay free, in the full kitchen: the ways to the hall, the electrical room and the delivery bay.
const KEEP_FREE := [Rect2(-7.0, -2.83, 9.1, 0.38), Rect2(-7.0, -2.45, 2.4, 0.75), Rect2(-7.0, -2.45, 1.0, 0.89), Rect2(-7.0, 1.0, 1.0, 1.5)]
## The same by the right wall, which moves: x is from the wall.
const PASSAGE := Rect2(-1.1, -2.83, 1.1, 2.18)  # to the stock room
## The stock room, and what stays free in it: its door and the cart. x is from the right wall of the kitchen.
const STOCK := Rect2(0.33, -2.84, 3.75, 5.68)
const STOCK_FREE := [Rect2(0.33, -2.6, 0.85, 1.9), Rect2(0.55, -0.05, 0.6, 0.9)]
## The counters and tables of the first versions, for the kitchens saved then: where they stood in each kitchen, and how far
## from their middle today's counters go, along x or along z.
const BAY_FREE := [Rect2(-10.6, 1.4, 1.0, 2.4), Rect2(-8.0, 0.9, 1.0, 1.9), Rect2(-8.8, 0.9, 1.5, 0.9)]  # the doors of the delivery bay
const PAIR := [Vector3(-0.35, 0, 0), Vector3(0.35, 0, 0)]
const OLD_COUNTERS := {
	"table": [[[-2.2, 0.45, 0], [-0.72, 1.95, 0], [-0.72, 2.2, 0]], PAIR],
	"board": [[[-0.8, 0.45, 0], [0.68, 1.95, 0], [0.68, 2.2, 0]], PAIR],
	"counter_middle": [[[1.47, 1.25, 1], [0.0, 0.0, 0]], [Vector3(-0.7, 0, 0), Vector3.ZERO, Vector3(0.7, 0, 0)]],
	"extra_1": [[[0.0, 1.05, 0]], PAIR], "extra_2": [[[-4.6, 1.2, 0]], PAIR],
	"counter_right": [[[4.98, 1.8, 0]], [Vector3(0, 0, -1.4), Vector3(0, 0, -0.7), Vector3.ZERO, Vector3(0, 0, 0.7), Vector3(0, 0, 1.4)]],
	"counter_left": [[[-6.68, 4.72, 0]], [Vector3(0, 0, -0.7), Vector3.ZERO, Vector3(0, 0, 0.7)]],
}
const OLD_WORKTOP := {"prep_board": ["counter_3", 0], "cutter": ["counter_4", 0], "peeler": ["counter_5", 0]}  # what is on those
const FREE := Color(0.4, 0.85, 0.5, 0.45)
const TAKEN := Color(0.95, 0.35, 0.3, 0.5)
const Config = preload("res://src/game/config.gd")
const Pantry = preload("res://src/stations/pantry.gd")
const FloorGrid = preload("res://src/game/floor_grid.gd")
const Progress = preload("res://src/game/progress.gd")
const Hands = preload("res://src/game/hands.gd")
const Items = preload("res://src/game/items.gd")
const Seats = preload("res://src/game/seats.gd")
const Woodwork = preload("res://src/art/woodwork.gd")
const Gifts = preload("res://src/game/gifts.gd")
const Ways = preload("res://src/game/ways.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const Playground = preload("res://src/world/playground.gd")
const HallTable = preload("res://src/world/hall_table.gd")
const SecretRoom = preload("res://src/world/secret_room.gd")
const Materials = preload("res://src/art/materials.gd")
const Themes = preload("res://src/art/themes.gd")

var _building: CanvasLayer  # the page over everything while the school changes
var game: Node
var editing := false

var _pieces := {}  # name -> {"size", "home", "place", "nodes", "at_home"}; a place is [x, z, quarter turns]
const SERVING := "serving"  # the counter of the kids: it stays there, but has a colour

var _paints := {}  # name -> its own colour, a number in themes.gd
var _styled := {}  # name -> what has `set_style` and STYLES: the hall's tables, the counters, the shelves, the utensils
var _styles := {}  # name -> its style, a number in its STYLES
var upgrades := {}  # machine -> how many times it was improved, see Config.UPGRADES
var wares := {}  # what was bought of Config.WARES -> how many times
var tables := Config.TABLES_OWNED  # how many the hall has
var stored: Array = []  # the tables, the counters and the new machines that stand nowhere
var _hall_tables: Array[HallTable] = []
var school := 0:  # how big, a number in Config.SCHOOLS
	set(value):
		school = clampi(value, 0, Config.SCHOOLS.size() - 1)
		_move_hall()
		game.service.make_rules()
## How big the kitchen is, a number in Config.KITCHENS: the one of the school, but in the tests, where it has all the machines.
var kitchen := Config.KITCHENS.size() - 1:
	set(value):
		if value != kitchen or _built_for != value:
			_built_for = value
			var from := Vector2(kitchen_right(), kitchen_back())
			var hall_from := hall_right()
			kitchen = value
			_move_yard()
			_move_walls(from)
			if hall_right() != hall_from:
				_move_hall()
				game.decor.move_wall(hall_from, hall_right())
			tables = clampi(tables, tables_owned(), tables_max())
var _built_for := -1  # the size the walls are at: none yet
var _stock_at := 0.0  # how far the stock room is from where it was built
var first_tables := -1  # the style chosen before the first day; -1: never asked
var _host_locked := []  # for friends
var _buying := false  # the held table or counter is not paid yet
var _tried := []  # the last place tried for a hall table, and whether kids can walk around it
var _held := ""
var _held_from := []
var _mark: MeshInstance3D  # the green or red area under a held piece
var _began := 0
var _host_savings := 0  # for friends
var _is_read := false  # what was saved: nothing is written over it before
var _host_stars := 0
var _host_coming := ""
var _host_day := 0


func _ready() -> void:
	_mark = MeshInstance3D.new()
	_mark.mesh = BoxMesh.new()
	_mark.visible = false
	add_child(_mark)
	var grid := FloorGrid.new()
	grid.layout = self
	add_child(grid)
	multiplayer.peer_connected.connect(func(id: int):
		if game.network.is_host():
			_receive.rpc_id(id, _all()))


## A piece that can be moved. `nodes` move together; `at_home`: decor that only
## makes sense at its first place, like its shadow on the wall.
func add(piece: String, size: Vector3, pos: Vector3, yaw: float, nodes: Array, at_home: Array = []) -> void:
	var home := [pos.x, pos.z, roundi(yaw / (PI / 2.0))]
	var from := _transform_at(home).affine_inverse()
	_pieces[piece] = {"size": size, "first": home, "home": home, "place": home, "at_home": at_home,
		"nodes": nodes.map(func(node: Node3D): return [node, from * node.global_transform])}
	nodes[0].visibility_changed.connect(_show_decor.bind(piece))


func has(piece: String) -> bool:
	return _pieces.has(piece)


## Its first place is elsewhere in a school of another size. It follows, unless it was moved.
func set_home(piece: String, home: Array) -> void:
	var it: Dictionary = _pieces[piece]
	var was_home: bool = _rests_at(piece) == it.home
	it.first = home
	it.home = home
	if not was_home:
		return
	if piece == _held:
		_held_from = home
	else:
		_place(piece, home)
		_make_way(piece)


## In front of a piece: how far aside, and how far from its middle.
func in_front(piece: String, at: Vector2) -> Vector3:
	return _transform_at(_rests_at(piece)) * Vector3(at.x, 0, -at.y)


## The same where it is held now.
func in_place(piece: String, at: Vector2) -> Vector3:
	return _transform_at(_pieces[piece].place) * Vector3(at.x, 0, -at.y)


## Where kids choose a dessert.
func buffet_stop(aside := 0.0) -> Vector3:
	return in_front("cold_1", Vector2(aside, Config.BUFFET_STOP))


## The tables of the dining hall: "hall_0", "hall_1"… Those not bought yet are hidden.
func add_hall_tables(all: Array[HallTable]) -> void:
	_hall_tables = all
	for i in all.size():
		all[i].position = Config.TABLES[i]
		add("hall_%d" % i, HallTable.SIZE, Config.TABLES[i], 0.0, [all[i]])
		_styled["hall_%d" % i] = all[i]


func hall_tables() -> Array[HallTable]:
	return _hall_tables


## What stays where it is, but has styles too.
func add_styled(piece: String, it: Node3D) -> void:
	_styled[piece] = it


## Puts everything where it was last time.
func restore() -> void:
	var file := ConfigFile.new()
	var is_there := file.load(_path()) == OK
	_is_read = true
	if is_there:
		var had: int = clampi(file.get_value("kitchen", "tables", 0), 0, Config.TABLES.size())
		first_tables = file.get_value("kitchen", "first_tables", -1)
		school = _size_before(file) if _was_emptied(file) else file.get_value("kitchen", "size", _size_before(file))
		kitchen = school
		tables = clampi(had, tables_owned(), tables_max())
		if had > tables:  # bought when this school had room for more
			game.progress.refund(range(maxi(tables, Config.TABLES_OWNED), had).reduce(func(sum, i): return sum + Config.TABLE_PRICES[i - Config.TABLES_OWNED], 0))
			save.call_deferred()
		stored = file.get_value("kitchen", "stored", []).filter(func(piece): return piece in NEW_ONES or _is_counter(piece) or _is_table(piece) and int(piece) < tables)
		game.robots.places = file.get_value("kitchen", "robot_places", {})
		game.robots.owned = file.get_value("kitchen", "robots", [])
		for kind: String in file.get_value("kitchen", "robots", []):
			if Config.ROBOTS_SET_ASIDE.has(kind):
				game.progress.refund(Config.ROBOTS_SET_ASIDE[kind])
				save.call_deferred()
		Materials.repaint(file.get_value("kitchen", "colors", 0))
		_paint_all(file.get_value("kitchen", "paints", {}))
		_style_all(file.get_value("kitchen", "styles", {}))
		_equip(_with_washer(file.get_value("kitchen", "upgrades", {})), file.get_value("kitchen", "wares", {} if game.progress.is_empty() else Config.WARES_BEFORE))
		game.decor.show_all(file.get_value("kitchen", "decor", []) + ([] if file.has_section_key("kitchen", "lamps") else game.decor.first_lamps()))
		game.decor.fit(kitchen_right(), false)
		var back_was: float = file.get_value("kitchen", "back", BACK_BEFORE[kitchen])
		var rights_were := [file.get_value("kitchen", "right", RIGHT_BEFORE[kitchen]), file.get_value("kitchen", "hall_right", HALL_BEFORE[school])]
		game.decor.move_back(back_was, kitchen_back())
		game.decor.move_wall(rights_were[0] - 0.01, kitchen_right() - 0.01, false)
		game.decor.move_wall(rights_were[1] - 0.01, hall_right() - 0.01)
		game.decor.fit_back(kitchen_back())
		game.decor.fit(hall_right(), true)
		game.decor.lie_flat()
		var places: Dictionary = file.get_value("kitchen", "places", {})
		var is_old := not file.has_section_key("kitchen", "worktop")
		if is_old:
			places = _with_small_counters(places)
		_apply(_along_the_right(_along_the_back(places, back_was), rights_were))
		game.worktop.show_all(OLD_WORKTOP if is_old else file.get_value("kitchen", "worktop"))
		for piece: String in _pieces:
			if _in_the_way(piece) or not _room_of(piece).grow(0.2).encloses(_footprint(piece)):  # saved before this way or this wall existed
				_place(piece, _pieces[piece].home)
				if owns(piece) and not piece in stored and not _is_table(piece):  # a table has its place in the hall
					stored.append(piece)
		_bring_counter(game.progress.owned)
		_onto_squares()
		_untangle_counters()
		_untangle_tables()
		_arranged()
		if not file.has_section_key("kitchen", "size"):
			save()
	else:
		_start_over()


## What stood against the back wall when it was at `before` still does.
func _along_the_back(places: Dictionary, before: float) -> Dictionary:
	var out := places.duplicate(true)
	var moved := kitchen_back() - before
	for piece: String in out:
		if not is_zero_approx(moved) and _pieces.has(piece) and _in_kitchen(piece) and out[piece][2] == 0 and absf(out[piece][1] + _pieces[piece].size.z / 2.0 - before) < 0.15:
			out[piece][1] += moved
	return out


## The same by the right walls. `before`: of the kitchen, of the hall.
func _along_the_right(places: Dictionary, before: Array) -> Dictionary:
	var out := places.duplicate(true)
	for piece: String in out:
		if not _pieces.has(piece) or not (_in_kitchen(piece) or _in_hall(piece)):
			continue
		var was: float = before[1 if _in_hall(piece) else 0]
		if absf(_floor_at(piece, out[piece]).end.x - was) < 0.15:
			out[piece][0] += (hall_right() if _in_hall(piece) else kitchen_right()) - was
	return out


## Counters used to be long, and of several kinds: today's stand in their place. Returns where everything is.
func _with_small_counters(places: Dictionary) -> Dictionary:
	var out := places.duplicate()
	var n := 0
	for old: String in OLD_COUNTERS:
		if old.begins_with("extra_") and int(old) > wares.get("counters", 0) or old in ["counter_left", "counter_right"] and kitchen < Config.KITCHENS.size() - 1:
			continue
		var homes: Array = OLD_COUNTERS[old][0]
		var place: Array = places.get(old, homes[mini(kitchen, homes.size() - 1)])
		for from_middle: Vector3 in OLD_COUNTERS[old][1]:
			n += 1
			var at := _transform_at(place) * from_middle
			var turns: int = (place[2] + (1 if old in ["counter_left", "counter_right"] else 0)) % 4
			var half := _floor_at("counter_1", [0, 0, turns]).size / 2.0
			var spot := Vector2(at.x, at.z).clamp(room(false).position + half, room(false).end - half)
			out["counter_%d" % n] = [spot.x, spot.y, turns]
	_equip(upgrades, wares.merged({"counters": n - Config.WARES.counters.count}, true))
	return out


## Counters that ended up in something else find another place.
func _untangle_counters() -> void:
	for piece: String in _counters_there():
		if not _has_place(piece):
			_find_place(piece)


## The size of a school saved before it was written down: only what was paid for, or what its machines need. Days played never make it grow.
func _size_before(file: ConfigFile) -> int:
	return clampi(maxi(file.get_value("kitchen", "school", 0), Config.school_for(game.service.owned.size())), 0, Config.SCHOOLS.size() - 1)


## Old versions could lose a kitchen, and wrote an empty one instead, in a bigger school that nobody had paid for.
func _was_emptied(file: ConfigFile) -> bool:
	return not file.has_section_key("kitchen", "worktop") and ["places", "wares", "decor", "robots"].all(func(key): return file.has_section_key("kitchen", key) and file.get_value("kitchen", key).is_empty())


## The hall was arranged another way when this was saved: tables that ended up in one another all go home, and decor makes room.
func _untangle_tables() -> void:
	var there := _tables_there()
	if there.any(func(piece): return there.any(func(other): return piece < other and _footprint(piece).grow(-0.02).intersects(_footprint(other)))):
		for piece: String in there:
			_place(piece, _pieces[piece].home)
	game.decor.make_room(there.map(func(piece): return _footprint(piece).grow(-0.02)) + HALL_THINGS.map(_footprint))


func _path() -> String:
	return Progress.path("kitchen", game.progress.slot)


## The first kitchen: the small school, nothing bought, nothing moved.
func _start_over() -> void:
	first_tables = -1
	school = Config.school_for(game.progress.next_owned().size())  # never more by itself, however many days were played
	kitchen = school
	tables = tables_owned()
	stored = []
	game.robots.places = {}
	game.robots.owned = []
	_equip({"dishwasher": 0}, {})
	game.decor.show_all(game.decor.first_lamps())
	Materials.repaint(0)
	_paint_all({})
	_style_all({})
	_apply({})
	game.worktop.show_all({})
	_arranged()


# --- Moving things ---

func begin() -> void:
	editing = true
	game.decor.refresh()
	_began = Time.get_ticks_msec()
	if game.network.is_host() and not game.service.started:
		game.hands.reset()


func end() -> void:
	_put_back()
	game.worktop.put_back()
	game.decor.put_back()
	game.robots.put_back()
	_mark.visible = false
	editing = false
	game.decor.refresh()
	_arranged()
	game.robots.look_again()
	if game.network.is_host():
		save()


## Is there a piece in the hands of this cook?
func is_carrying() -> bool:
	return _held != "" or game.decor.is_holding() or game.worktop.is_holding() or game.robots.is_holding()


## Keys while editing. Returns true when done.
func keys(target: Node) -> bool:
	if Time.get_ticks_msec() - _began < 300 or game.hud.inventory.is_open:  # the Enter that opened this mode; or its keys are for the inventory
		return false
	if game.decor.is_holding():
		if Input.is_action_just_pressed("restart"):
			game.decor.turn()
		elif Input.is_action_just_pressed("throw"):
			game.decor.put_away()
	elif game.worktop.is_holding():
		if Input.is_action_just_pressed("restart"):
			game.worktop.turn()
		elif Input.is_action_just_pressed("throw") and can_store():
			var kind: String = game.worktop.held()
			game.worktop.put_back()
			if not kind in stored:
				ask(["store", kind])
	elif game.robots.is_holding():
		if Input.is_action_just_pressed("restart"):
			game.robots.turn()
	elif Input.is_action_just_pressed("throw"):
		if _held != "" and can_store():
			_store()
	elif Input.is_action_just_pressed("inventory") and _held == "":
		game.hud.inventory.open(true)
	elif Input.is_action_just_pressed("restart") and _held != "":
		var place: Array = _pieces[_held].place
		_place(_held, [place[0], place[1], (place[2] + 1) % 4])
	elif Input.is_action_just_pressed("reset_kitchen") and _held == "":
		ask(["reset"])
	elif Input.is_action_just_pressed("colors") and _held == "" and game.decor.colored_at(target) >= 0:
		game.decor.next_look(game.decor.colored_at(target))
	elif Input.is_action_just_pressed("colors") and (game.decor.at(target) < 0 or has_styles(aimed(target))):
		_next_color(target)
	return Input.is_action_just_pressed("start")


## E: picks up the piece the crosshair is on, or puts down the held one.
func act(target: Node) -> void:
	if game.decor.is_holding():
		game.decor.put_down()
	elif game.worktop.is_holding():
		game.worktop.put_down()
	elif game.robots.is_holding():
		game.robots.put_down()
		_mark.visible = game.robots.is_holding()
	elif _held == "" and game.robots.at(target) != "":
		game.robots.pick_up(target)
	elif _held == "" and game.worktop.at(target) != "":
		game.worktop.pick_up(target)
	elif _held == "" and game.decor.finds(target):
		game.decor.pick_up(target)
	elif _held == "":
		_held = _piece_of(target)
		if _held != "":
			_held_from = _pieces[_held].place
			_set_solid(_held, false)
	elif _fits(_held):
		var change := ["piece" if not _buying else "table" if _is_table(_held) else "counter", _held, _pieces[_held].place]
		if _buying:  # it is there once the host agrees
			_put_back()
		else:
			var from := _held_from
			var piece := _held
			_let_go()
			if game.network.is_host():  # it leaves from there again, with what lies on it
				_place(piece, from)
		ask(change)


func prompt(target: Node) -> String:
	if game.worktop.is_holding() or _held == "" and not game.decor.is_holding() and game.worktop.at(target) != "":
		return game.worktop.prompt(target)
	if game.decor.is_holding() or _held == "" and game.decor.finds(target):
		return game.decor.prompt(target)
	if game.robots.is_holding() or _held == "" and game.robots.at(target) != "":
		return game.robots.prompt(target)
	if _held == "":
		var piece := _piece_of(target)
		return "E : déplacer : " + _name(piece) if piece != "" else ""
	if not _fits(_held):
		return _name(_held)
	if _buying:
		return "E : poser : %s · %d %s" % [_name(_held), table_price() if _is_table(_held) else counter_price(), Config.COIN]
	return "E : poser : " + _name(_held)


## Keeps the held piece in front of the cook who looks from `eye`.
func follow(eye: Transform3D) -> void:
	if game.decor.is_holding():
		game.decor.follow(eye)
	game.worktop.follow(eye)
	if game.robots.is_holding():
		game.robots.hold_at(floor_spot(eye, REACH.y))
		_show_mark(game.robots.held_floor(), game.robots.fits())
	if _held == "":
		return
	var spot := floor_spot(eye, REACH.y if _in_kitchen(_held) or _in_stock(_held) else HALL_REACH)
	var turns: int = _pieces[_held].place[2]
	var half := _footprint(_held).size / 2.0
	var inside := _room_of(_held)
	spot = spot.clamp(inside.position + half, inside.end - half)
	_place(_held, _snapped(_held, [spot.x, spot.y, turns]))
	_show_mark(_footprint(_held), _fits(_held))


func _show_mark(area: Rect2, is_free_there: bool) -> void:
	var spot := area.get_center()
	(_mark.mesh as BoxMesh).size = Vector3(area.size.x + 0.08, 0.02, area.size.y + 0.08)
	_mark.position = Vector3(spot.x, 0.035, spot.y)
	_mark.material_override = mark_look(is_free_there)
	_mark.visible = true


## Counters fill the squares of the floor (floor_grid.gd), and the rest stands straight on them (lined_up).
func _snapped(piece: String, place: Array) -> Array:
	if _in_yard(piece):
		return place
	var inside := room(false)
	var area := _floor_at(piece, place)
	var by := Vector2.ZERO
	if _is_counter(piece):
		var from := FloorGrid.corner(inside)
		var last := (FloorGrid.squares(inside) - Vector2i.ONE).max(Vector2i.ZERO)
		var at := area.get_center()
		var square := Vector2i(((at - from) / FloorGrid.CELL).floor()).clamp(Vector2i.ZERO, last)
		var to := from + (Vector2(square) + Vector2.ONE / 2.0) * FloorGrid.CELL
		for i in 2:
			for other: float in _along_wall(piece, at, i, inside):
				if absf(other - at[i]) < absf(to[i] - at[i]):
					to[i] = other
		by = to - at
	elif piece == "bin" and place[2] == _pieces[piece].first[2] and Vector2(place[0] - _pieces[piece].first[0], place[1] - _pieces[piece].first[1]).length() < TO_WALL:  # between the way and the sink, which are not on the squares
		by = Vector2(inside.position.x - area.position.x, _pieces[piece].first[1] - place[1])
	else:
		by = lined_up(area, _room_of(piece), stands_in(_in_hall(piece)) + game.decor.floor_taken() if piece == _held and not _in_stock(piece) else [], _in_kitchen(piece))
	return [place[0] + by.x, place[1] + by.y, place[2]]


## A counter can stand right against the wall on the right (0) and at the front (1), and others in a row with it.
func _along_wall(piece: String, at: Vector2, axis: int, inside: Rect2) -> Array:
	const CELL := FloorGrid.CELL
	var near := 1.0 if axis == 0 else -1.0
	var out := [(inside.end[axis] if axis == 0 else inside.position[axis]) - near * CELL / 2.0]
	var row := _counters_there().filter(func(other): return other != piece).map(func(other): return _footprint(other).get_center()).filter(func(other): return absf(other[1 - axis] - at[1 - axis]) < CELL * 0.6)
	while row.any(func(other): return absf(other[axis] - out[-1]) < 0.03):
		out.append(out[-1] - near * CELL)
	return out


## How far `area` has to move to the closest place where it is straight: flat against a wall, a side on the line of a square or its middle in the middle of some,
## in line with one of the `others` or right beside it. `is_machine`: a wall that is close always comes first. For the rest too, but where its middle is right in the middle of squares.
func lined_up(area: Rect2, inside: Rect2, others: Array, is_machine := false) -> Vector2:
	var middle := FloorGrid.onto(inside, area)
	var by := middle
	for i in 2:
		var walls := [inside.position[i] - area.position[i], inside.end[i] - area.end[i]]
		var ways := FloorGrid.lines(inside, area, i)
		for other: Rect2 in others:
			var apart := maxf(other.position[1 - i] - area.end[1 - i], area.position[1 - i] - other.end[1 - i])
			if apart < 0.0:
				ways.append_array([other.end[i] + BESIDE - area.position[i], other.position[i] - BESIDE - area.end[i]])
			elif apart < NEXT_TO:
				ways.append_array([other.get_center()[i] - area.get_center()[i], other.position[i] - area.position[i], other.end[i] - area.end[i]])
		ways = ways.filter(func(way): return way > walls[0] - 0.001 and way < walls[1] + 0.001)  # not into a wall
		for way: float in ways:
			if absf(way) < absf(by[i]):
				by[i] = way
		for wall: float in walls:
			if absf(wall) < TO_WALL if is_machine else absf(wall) < TO_WALL and absf(wall) * 0.25 < absf(middle[i]):
				by[i] = wall
	return by


## What stands in a room, besides what is held.
func stands_in(in_hall: bool) -> Array:
	return _pieces.keys().filter(func(piece): return piece != _held and _in_hall(piece) == in_hall and (in_hall or _in_kitchen(piece)) and _pieces[piece].nodes[0][0].visible).map(_footprint)


## What was put down between the squares, before there were any, moves to them, if there is room: machines one by one, counters with all those of their row.
func _onto_squares() -> void:
	for piece: String in _pieces:
		if _in_kitchen(piece) and not _is_counter(piece) and _pieces[piece].nodes[0][0].visible:
			var was: Array = _pieces[piece].place
			_place(piece, _snapped(piece, was))
			if not _has_place(piece):
				_place(piece, was)
	var rows := {}
	for piece: String in _counters_there():
		var place: Array = _pieces[piece].place
		var to := _snapped(piece, place)
		var by := Vector2(to[0] - place[0], to[1] - place[1]).snappedf(0.01)
		if by != Vector2.ZERO:
			rows[by] = rows.get(by, []) + [piece]
	for by: Vector2 in rows:
		var before: Array = rows[by].map(func(piece): return _pieces[piece].place)
		for piece: String in rows[by]:
			_place(piece, _snapped(piece, _pieces[piece].place))
		if not rows[by].all(_has_place):
			for i in before.size():
				_place(rows[by][i], before[i])


## The floor a cook looks at, no farther than `reach`.
func floor_spot(eye: Transform3D, reach: float) -> Vector2:
	var look := -eye.basis.z
	var flat := Vector2(look.x, look.z)
	var far := reach
	if look.y < -0.01:
		far = clampf(-eye.origin.y / look.y * flat.length(), REACH.x, reach)
	return (Vector2(eye.origin.x, eye.origin.z) + flat.normalized() * far).snappedf(GRID)


## The ground of the playground.
func _yard() -> Rect2:
	return game.canteen.hall.playground.area().grow_individual(-0.1, -0.2, -0.1, -0.1)


## The floor of the hall or of the kitchen.
func room(in_hall: bool) -> Rect2:
	return HALL.grow_side(SIDE_RIGHT, hall_right() - HALL_RIGHT) if in_hall else Rect2(ROOM.position, Vector2(kitchen_right(), kitchen_back()) - ROOM.position)


## x of its right wall.
func kitchen_right() -> float:
	return Config.KITCHENS[kitchen].right


## z of the wall behind it.
func kitchen_back() -> float:
	return Config.KITCHENS[kitchen].back


## `piece`: what is put there. Kids need the place in front of the others.
func _keep_free(in_hall: bool, piece := "") -> Array:
	if in_hall:
		return HALL_FREE + _by_right_wall() + HALL_THINGS.filter(func(it): return it != piece and it != _held).map(_front)
	return KEEP_FREE + [Rect2(PASSAGE.position + Vector2(kitchen_right(), 0), PASSAGE.size)]


func is_kept_free(area: Rect2, in_hall: bool) -> bool:
	return _pieces.has_all(HALL_THINGS) and _keep_free(in_hall).any(area.intersects)  # not while the hall is being built


func _by_right_wall() -> Array:
	var painting := Vector2(hall_right(), SecretRoom.PAINTING_Z[1 if Config.is_big(school) else 0])
	return [Rect2(BY_PAINTING.position + painting, BY_PAINTING.size), Rect2(BY_TOILETS.position + Vector2(hall_right(), 0), BY_TOILETS.size)]


## Where kids stand for it.
func _front(piece: String) -> Rect2:
	var it: Dictionary = _pieces[piece]
	var at := _transform_at(it.place)
	var half: float = it.size.x / 2.0
	var from := at * Vector3(-half, 0, -it.size.z / 2.0)
	var to := at * Vector3(half, 0, -it.size.z / 2.0 - 0.6)
	return Rect2(from.x, from.z, to.x - from.x, to.z - from.z).abs()


func mark_look(is_free_there: bool) -> Material:
	return Materials.of(FREE if is_free_there else TAKEN)


# --- Tables of the dining hall ---

func _in_hall(piece: String) -> bool:
	return _is_table(piece) or piece in HALL_THINGS


func _is_table(piece: String) -> bool:
	return piece.begins_with("hall_")


func _is_counter(piece: String) -> bool:
	return piece.begins_with("counter_")


func _in_yard(piece: String) -> bool:
	return piece in Playground.GAMES


func _in_kitchen(piece: String) -> bool:
	return not _in_hall(piece) and not _in_yard(piece) and not _in_stock(piece)


func _in_stock(piece: String) -> bool:
	return piece in Pantry.SHELVES


func _stock_room() -> Rect2:
	return Rect2(STOCK.position + Vector2(kitchen_right(), 0), STOCK.size)


## In the stock room, or in its door.
func is_by_stock(at: Vector3) -> bool:
	var here := Vector2(at.x, at.z)
	return _stock_room().has_point(here) or here.x < _stock_room().position.x and here.y > PASSAGE.position.y and here.y < PASSAGE.end.y


## Where cooks come through a door.
func is_passage(at: Vector3) -> bool:
	return at.x > kitchen_right() - 0.1 or (KEEP_FREE + [Rect2(PASSAGE.position + Vector2(kitchen_right(), 0), PASSAGE.size)] + BAY_FREE).any(func(area): return area.has_point(Vector2(at.x, at.z)))


func _stock_free() -> Array:
	return STOCK_FREE.map(func(area): return Rect2(area.position + Vector2(kitchen_right(), 0), area.size))


func _room_of(piece: String) -> Rect2:
	return _yard() if _in_yard(piece) else _stock_room() if _in_stock(piece) else waiting_room(_in_hall(piece))


## The part of it that is only for kids.
func _kids_line() -> Rect2:
	var all := _line()
	return all.grow_side(SIDE_RIGHT, LINE_ENDS - all.end.x) if Config.is_big(school) else all


## Where no furniture can stand in the hall, besides what `_keep_free` says.
func _for_kids() -> Array:
	return [_kids_line()] + ([Config.buffet(school, hall_right()).robots] if Config.is_big(school) else [])


## Along the serving counter. No table there, but the desserts can stand beside where kids wait.
func _line() -> Rect2:
	return HALL_LINE.grow_side(SIDE_RIGHT, hall_right() - HALL_RIGHT)


func _name(piece: String) -> String:
	return "table" if _is_table(piece) else "plan de travail" if _is_counter(piece) else NAMES[piece]


## x of its right wall.
func hall_right() -> float:
	return Config.KITCHENS[kitchen].hall if school == 0 else Config.SCHOOLS[school].right


func tables_max() -> int:
	return Config.KITCHENS[kitchen].tables if school == 0 else Config.SCHOOLS[school].tables


## Those that came for free.
func tables_owned() -> int:
	return mini(Config.TABLES_OWNED, tables_max())


## Of the next one; 0 when the school has no room for it.
func table_price() -> int:
	return Config.TABLE_PRICES[tables - Config.TABLES_OWNED] if tables < tables_max() else 0


## Of one more counter; 0 when there are as many as can be.
func counter_price() -> int:
	return next_of(Config.WARES, wares, "counters").get("price", 0)


func buy_school() -> void:
	ask(["school"])


func buy_robot(kind: String) -> void:
	ask(["robot", kind])


## What the shop can take from: the host's.
func savings() -> int:
	return game.progress.savings if game.network.is_host() else _host_savings


## What the shop opens with.
func stars() -> int:
	return game.progress.stars() if game.network.is_host() else _host_stars


## Does the shop sell it yet? `kind`: see Config.SHOP_DAYS.
func is_for_sale(kind: String) -> bool:
	var today: int = game.progress.next_day() if game.network.is_host() else _host_day
	if lacks_first(kind):
		return false
	return game.service.all_machines or today + 1 >= Config.SHOP_DAYS.get(kind, 0) or game.robots.has(kind)


## A second one of a machine they have not unlocked yet?
func lacks_first(kind: String) -> bool:
	if kind == "dishwasher_2" and not has_washer():
		return true
	return Config.MORE.has(kind) and Config.MACHINES.has(Config.model(kind)) and not Config.model(kind) in game.service.owned


## The machine that was unlocked, until the end of the day it comes on.
func coming() -> String:
	return game.progress.coming if game.network.is_host() else _host_coming


## Does the school have room for it, with the machines that are there?
func has_room_for(kind: String, owned: Array) -> bool:
	return kind == "dishwasher" or school >= Config.school_for(owned.size() + 1)


## Host: a machine for some of the stars. The dishwasher is there at once.
func unlock(kind: String) -> bool:
	if not has_room_for(kind, game.progress.next_owned()) or not game.progress.unlock(kind):
		return false
	if kind == "dishwasher":
		_equip(upgrades.merged({kind: 1}, true), wares)
		put_away(kind)
		save()
	return true


func buy_upgrade(kind: String) -> void:
	ask(["upgrade", kind])


func buy_ware(kind: String) -> void:
	ask(["ware", kind])


## The next one that can be bought for a machine, or of the tableware; {} once they all are.
func next_of(list: Dictionary, bought: Dictionary, kind: String) -> Dictionary:
	var done: int = bought.get(kind, 0)
	return list[kind].levels[done] if done < list[kind].levels.size() else {}


## How many plates, trays… the canteen owns.
func how_many(ware: String) -> int:
	return Config.WARES[ware].count + Config.WARES[ware].more * wares.get(ware, 0)


## Is this one more of a machine, that was bought?
func owns(kind: String) -> bool:
	return Config.MORE.keys().any(func(ware): return Config.MORE[ware].find(kind) in range(wares.get(ware, 0)))


## Was the dishwasher unlocked?
func has_washer() -> bool:
	return game.service.all_machines or upgrades.get("dishwasher", 0) > 0


## The dishwashers that stand somewhere.
func washers() -> Array:
	return ["dishwasher", "dishwasher_2"].filter(func(kind): return (has_washer() if kind == "dishwasher" else owns(kind)) and not is_away(kind))


## Where plates are washed: by hand, until there is a machine. The one that has room comes first.
func washer() -> String:
	var there := washers()
	var free := there.filter(func(kind): return game.stations[kind].room() > 0)
	return free[0] if not free.is_empty() else there[0] if not there.is_empty() else "sink"


## `saved`: what was bought. The canteens that opened when the dishwasher was there from the start keep it.
func _with_washer(saved: Dictionary) -> Dictionary:
	return saved.merged({"dishwasher": 0 if game.progress.is_empty() else 1})


func _equip(with_upgrades: Dictionary, with_wares: Dictionary) -> void:
	upgrades = with_upgrades.duplicate()
	wares = with_wares.duplicate()
	if game.network.is_host():
		game.progress.has_dishwasher = upgrades.get("dishwasher", 0) > 0
	for station in game.stations.values():
		station.equip()
	_show_counters()
	for shelf: String in Pantry.BOUGHT.keys().filter(func(one): return wares.get("pantry_2", 0) >= Pantry.BOUGHT[one]):
		_make_way(shelf)


# --- What a cook wants, and the host does ---

func ask(change: Array) -> void:
	if game.network.is_host() and change == ["school"] and has_friends():
		_build_school()
	elif game.network.is_host():
		_do(change)
		save()
	else:
		_ask.rpc_id(1, change)


@rpc("any_peer", "reliable")
func _ask(change: Array) -> void:
	if change == ["school"] and has_friends():
		_build_school()
		return
	var is_before_a_day: bool = game.service.preparing or not game.service.started
	if not change.is_empty() and (is_before_a_day or change[0] in ["piece", "worktop"] and change[1] in stored):
		_do(change)
	save()  # when it could not be done, that game sees it


func has_friends() -> bool:
	return game.network.online and game.network.players.size() > 1


## With friends, a page covers every screen first: it changes behind it, for all of them (host).
func _build_school() -> void:
	if is_building():
		return
	if not _can_build_school():
		save()
		return
	_show_building.rpc()
	await get_tree().create_timer(COVERED).timeout
	if _can_build_school() and game.network.is_host():
		_do(["school"])
		save()
	_building_is_over.rpc()


func _can_build_school() -> bool:
	return (game.service.preparing or not game.service.started) and school + 1 < Config.SCHOOLS.size() and is_for_sale("school_%d" % (school + 2)) and savings() >= Config.SCHOOLS[school + 1].price


func is_building() -> bool:
	return is_instance_valid(_building)


@rpc("authority", "call_local", "reliable")
func _show_building() -> void:
	if not is_building():
		_building = BuildingScreen.new()
		game.add_child(_building)


## After what changed: news come in the order they were sent.
@rpc("authority", "call_local", "reliable")
func _building_is_over() -> void:
	if is_building():
		_building.finish()


func _do(change: Array) -> void:
	var before := {}
	for piece: String in _pieces:
		before[piece] = _rests_at(piece)
	_make(change)
	for piece: String in _pieces:
		var place := _rests_at(piece)
		if place != before[piece] and _in_kitchen(piece) and not place.is_empty() and not before[piece].is_empty():
			game.hands.move_drops(_floor_at(piece, before[piece]), _transform_at(before[piece]), _transform_at(place))


## Where it stands for everyone: a held piece has not moved yet, and what is stored is nowhere.
func _rests_at(piece: String) -> Array:
	return [] if piece in stored else _held_from if piece == _held else _pieces[piece].place


## Where what lies at `point` is seen, while this cook moves what is under it.
func carried(point: Vector3) -> Vector3:
	if _held == "" or _held in stored or not _in_kitchen(_held) or not Hands.lies_on(point, _floor_at(_held, _held_from)):
		return point
	return _transform_at(_pieces[_held].place) * (_transform_at(_held_from).affine_inverse() * point)


func _make(change: Array) -> void:
	_tried.clear()
	match change:
		["piece", var piece, var place]:
			if _pieces.has(piece) and piece != _held:
				var before: Array = _pieces[piece].place
				_place(piece, place)
				if not _has_place(piece) or not _room_of(piece).grow(0.2).encloses(_footprint(piece)):
					_place(piece, before)
				elif piece in stored:
					stored.erase(piece)
					_show_counters()
					_show_machines()
		["store", var piece]:
			if (_pieces.has(piece) and piece != _held or game.worktop.has(piece) and not game.worktop.holds(piece)) and _may_store(piece):
				stored.append(piece)
				_show_counters()
				_show_machines()
		["table", _, var place]:
			var price := table_price()
			if price > 0 and savings() >= price and is_for_sale("table"):
				if _buying:  # the host was carrying this one
					_put_back()
				var piece := "hall_%d" % tables
				_set_style(piece, style_of("hall_0"))
				_place(piece, place)
				if _has_place(piece) and game.progress.spend(price):
					tables += 1
				else:
					_place(piece, _pieces[piece].home)
		["counter", _, var place]:
			var price := counter_price()
			if price > 0 and savings() >= price and is_for_sale("counters"):
				if _buying:
					_put_back()
				var piece := "counter_%d" % (how_many("counters") + 1)
				_place(piece, place)
				if _has_place(piece) and room(false).grow(0.01).encloses(_footprint(piece)) and game.progress.spend(price):
					_equip(upgrades, wares.merged({"counters": wares.get("counters", 0) + 1}, true))
				else:
					_place(piece, _pieces[piece].home)
		["worktop", var kind, var place]:
			if game.worktop.move(kind, place) and kind in stored:
				stored.erase(kind)
				_show_machines()
		["school"]:
			if school + 1 < Config.SCHOOLS.size() and is_for_sale("school_%d" % (school + 2)) and game.progress.spend(Config.SCHOOLS[school + 1].price):
				var wall := hall_right()
				var lamps: Dictionary = game.decor.lamp_homes()
				school += 1
				tables = maxi(tables, tables_owned())
				game.decor.move_wall(wall, hall_right())
				for i in tables:
					if _in_the_way("hall_%d" % i):
						_place("hall_%d" % i, _pieces["hall_%d" % i].home)
				_untangle_tables()
				if not game.service.all_machines:
					kitchen = school
				game.decor.light_up(lamps)
		["robot", var kind]:
			var one: String = game.robots.next_of(kind)
			if Config.ROBOTS.has(kind) and one != "" and is_for_sale(kind) and game.progress.spend(Config.ROBOTS[kind].price):
				game.robots.owned = game.robots.owned + [one]
		["robot_place", var kind, var place]:
			game.robots.place(kind, place)
		["upgrade", var kind]:
			if Config.ROBOT_UPGRADES.has(kind):
				var better := next_of(Config.ROBOT_UPGRADES, upgrades, kind) if game.robots.has(kind) else {}
				if not better.is_empty() and game.progress.spend(better.price):
					_equip(upgrades.merged({kind: upgrades.get(kind, 0) + 1}, true), wares)
				return
			var next := next_of(Config.UPGRADES, upgrades, kind) if Config.UPGRADES.has(kind) and kind in Config.FIRST_MACHINES + game.service.owned else {}
			if not next.is_empty() and is_for_sale(kind) and game.progress.spend(next.price):
				_equip(upgrades.merged({kind: upgrades.get(kind, 0) + 1}, true), wares)
		["ware", var kind]:
			var next := next_of(Config.WARES, wares, kind) if Config.WARES.has(kind) else {}
			if not next.is_empty() and is_for_sale(kind) and stars() >= next.stars and game.progress.spend(next.price):
				_equip(upgrades, wares.merged({kind: wares.get(kind, 0) + 1}, true))
				if Config.MORE.has(kind):
					put_away(Config.MORE[kind][wares[kind] - 1])
				if kind == "counters":
					_untangle_counters()
		["new_decor", var kind, var place]:
			game.decor.buy(kind, place)
		["decor", var i, var kind, var place]:
			game.decor.move(i, kind, place)
		["decor_look", var i, var kind, var look]:
			if i >= 0 and i < game.decor.all.size() and game.decor.all[i].kind == kind:
				game.decor.paint(i, look)
		["colors", var piece, var number]:
			_color(piece, number)
		["reset"]:
			_paint_all({})
			_style_all({})
			game.robots.places = {}
			game.robots.look_again()
			_send_home()
			game.decor.make_room(_furniture_floor())
			game.decor.send_home()


## Everything at its first place. Counters that were bought go where there is room; if there is none, nothing moves.
func _send_home() -> void:
	var before := _places()
	var on_top: Dictionary = game.worktop.saved()
	_apply({})
	for kind: String in Config.MORE_MACHINES.filter(owns):  # those have no first place but the inventory
		if not kind in stored and game.stations[kind].state == "idle":
			stored.append(kind)
	_show_machines()
	game.worktop.show_all({})
	_untangle_counters()
	if _counters_there().any(func(piece): return not _has_place(piece)):
		_apply(before)
		game.worktop.show_all(on_top)


## Nothing was put there meanwhile. Cooks are not looked at: they step out by themselves.
func _has_place(piece: String) -> bool:
	return not _in_the_way(piece) and has_room(_footprint(piece).grow(-0.02), piece) and not game.decor.floor_taken().any(func(taken): return _footprint(piece).grow(-0.02).intersects(taken))


## No furniture there, besides `piece` and what this cook holds.
func has_room(area: Rect2, piece := "") -> bool:
	return not _pieces.keys().any(func(other): return other != piece and other != _held and _pieces[other].nodes[0][0].visible and area.intersects(_footprint(other)))


## The floor where robots can wait.
func waiting_room(in_hall: bool) -> Rect2:
	return room(true).merge(_line()) if in_hall else room(false)


## For a robot that waits: it leaves the ways free, and where kids queue. Beside the serving counter it has its first places.
func has_room_to_wait(area: Rect2, in_hall: bool) -> bool:
	var free := _keep_free(in_hall)
	if in_hall and not Config.buffet(school, hall_right()).robots.grow(0.05).encloses(area):
		free = free + [_kids_line()]
	return waiting_room(in_hall).grow(0.05).encloses(area) and not free.any(area.intersects) and has_room(area) and not game.decor.floor_taken().any(area.intersects)


func has_cook(area: Rect2) -> bool:
	return game.network.players.values().any(func(cook): return area.grow(0.2).has_point(Vector2(cook.position.x, cook.position.z)))


## A new table, in the hands of this cook.
func bring_table() -> void:
	if is_for_sale("table") and table_price() > 0 and savings() >= table_price():
		_buying = true
		_held = "hall_%d" % tables
		_held_from = _pieces[_held].home
		_hall_tables[tables].visible = true
		_set_style(_held, style_of("hall_0"))
		_set_solid(_held, false)


## The same with a counter.
func bring_counter() -> void:
	if is_for_sale("counters") and counter_price() > 0 and savings() >= counter_price():
		_buying = true
		_held = "counter_%d" % (how_many("counters") + 1)
		_held_from = _pieces[_held].home
		_show_counters()
		_set_solid(_held, false)


## What is held goes back where it was, to the inventory or to the shop.
func _put_back() -> void:
	if _held == "":
		return
	_place(_held, _held_from)
	_let_go()
	_buying = false
	_show_tables()
	_show_counters()
	_show_machines()


func _show_machines() -> void:
	for kind: String in NEW_ONES:
		game.stations[kind].refresh()
	game.worktop.settle()


func _show_counters() -> void:
	var there := _counters_there()
	for i: int in Config.WARES.counters.count + Config.WARES.counters.levels.size():
		var piece := "counter_%d" % (i + 1)
		_pieces[piece].nodes[0][0].visible = piece in there or piece == _held
		_set_solid(piece, piece in there and piece != _held)


func _show_tables() -> void:
	var there := _tables_there()
	for i in _hall_tables.size():
		if _held != "hall_%d" % i:
			_hall_tables[i].visible = "hall_%d" % i in there
			_set_solid("hall_%d" % i, _hall_tables[i].visible)


# --- The inventory ---

## Is this machine there, and in no hands?
func is_away(kind: String) -> bool:
	return kind in stored and kind != _held and not game.worktop.holds(kind)


## Host: a new machine waits there until a cook places it.
func put_away(kind: String) -> void:
	if not kind in stored:
		stored.append(kind)
	_bring_counter(game.service.owned + [kind])
	_show_machines()
	game.network.announce("Inventaire · " + game.hud.inventory.name_of(kind))


## With all the small machines that `owned` ones can make, there must be a counter left to put things on: one more waits in the inventory.
func _bring_counter(owned: Array) -> void:
	if how_many("counters") > game.worktop.most(owned):
		return
	stored.append("counter_%d" % (how_many("counters") + 1))
	_equip(upgrades, wares.merged({"counters": wares.get("counters", 0) + 1}, true))


## The new machines that wait.
func new_ones() -> Array:
	return NEW_ONES.filter(func(kind): return is_away(kind) and (kind == "dishwasher" or kind in game.service.machines or owns(kind)))

func _counters_there() -> Array:
	return range(how_many("counters")).map(func(i): return "counter_%d" % (i + 1)).filter(func(piece): return not piece in stored)


func _tables_there() -> Array:
	return range(tables).map(func(i): return "hall_%d" % i).filter(func(piece): return not piece in stored)


## [what, how many] for all that can be taken out of it, besides what this cook holds.
func waiting() -> Array:
	var out := new_ones().map(func(kind): return [kind, 1])
	for what: String in ["table", "counters"]:
		out.append([what, _stored(what).size()])
	for kind: String in Config.DECOR:
		out.append([kind, game.decor.how_many_wait(kind)])
	return out.filter(func(it): return it[1] > 0)


func _stored(what: String) -> Array:
	return stored.filter(func(piece): return piece != _held and (_is_table(piece) if what == "table" else _is_counter(piece)))


## Can what this cook holds go there?
func can_store() -> bool:
	return game.worktop.holds_new() or game.worktop.is_holding() and _may_store(game.worktop.held()) or _held != "" and not _buying and (_held in stored or _may_store(_held))


## One table stays, and a counter for each small machine. Nothing lies on what goes, nor cooks on it.
func _may_store(piece: String) -> bool:
	if owns(piece):
		return not piece in stored and game.stations[piece].state == "idle" and game.stations[piece].broken_turns() == 0
	var there := _tables_there() if _is_table(piece) else _counters_there() if _is_counter(piece) else []
	return piece in there and there.size() > (1 if _is_table(piece) else game.worktop.most(game.service.owned)) and not game.hands.drops.values().any(func(drop): return Hands.lies_on(drop.p, _floor_at(piece, _rests_at(piece))))


func _store() -> void:
	var piece := _held
	_put_back()
	if not piece in stored:
		ask(["store", piece])


## In the hands of this cook: it leaves the inventory once it has a place.
func take_out(what: String) -> void:
	if is_carrying():
		return
	if Config.DECOR.has(what):
		game.decor.take_out(what)
	elif game.worktop.has(what):
		game.worktop.take(what)
	elif what in NEW_ONES:
		_held = what
		_held_from = _pieces[what].place
		game.stations[what].refresh()
		_set_solid(what, false)
	elif not _stored(what).is_empty():
		_held = _stored(what)[-1]
		_held_from = _pieces[_held].place
		_pieces[_held].nodes[0][0].visible = true
		_set_solid(_held, false)


## The floor under the tables, a held one too, the trolleys, the decor, and what is behind the right wall.
func _hall_floor() -> Array:
	return _hall_without_decor() + game.decor.floor_taken()


func _hall_without_decor() -> Array:
	var taken := Config.TROLLEYS.map(func(at): return Rect2(Vector2(at.x, at.z) - Config.TROLLEY_AREA / 2.0, Config.TROLLEY_AREA))
	taken.append(Rect2(hall_right(), HALL.position.y - 1.0, 12.0, 12.0))
	for i in _hall_tables.size():
		if _hall_tables[i].visible:
			taken.append(_footprint("hall_%d" % i))
	return taken + HALL_THINGS.map(_footprint)


## Kids must be able to walk to every seat, with what is held where it is. `place` says what and where.
func kids_can_walk(place: Array) -> bool:
	if _tried.is_empty() or _tried[0] != place:
		_tried = [place, _reach_all(_hall_floor())]
	return _tried[1]


## With these areas for all the decor?
func leaves_ways(areas: Array) -> bool:
	return not _pieces.has_all(HALL_THINGS) or _reach_all(_hall_without_decor() + areas)


## What the place of the Christmas tree depends on, besides the decor.
func hall_furniture() -> Array:
	return _hall_without_decor() if _pieces.has_all(HALL_THINGS) else []


func _reach_all(taken: Array) -> bool:
	var ways := Ways.new()
	ways.furnish(taken)
	var seats := Seats.new()
	seats.furnish(_hall_tables.filter(func(table): return table.visible).map(func(table): return table.global_transform))
	var stops: Array = seats.all().map(Seats.floor_spot) + [in_place("water", Config.TAP), in_place("water", Config.CARAFE_RACK), in_place("cold_1", Vector2(0, Config.BUFFET_STOP)), game.kids.place_in_line(0), game.kids.place_in_line(game.kids.ROW - 1)]
	return stops.all(func(stop): return ways.can_reach(Config.ENTRANCE, stop))


## The hall changed: `kids_can_walk` has to look again.
func forget_walk() -> void:
	_tried.clear()


func _let_go() -> void:
	_set_solid(_held, true)
	_held = ""
	_tried.clear()
	_mark.visible = false


func _piece_of(target: Node) -> String:
	while target != null:
		for piece: String in _pieces:
			for part: Array in _pieces[piece].nodes:
				if part[0] == target:
					return piece
		target = target.get_parent()
	return ""


## While held, a piece doesn't push the cook nor stop the crosshair.
func _set_solid(piece: String, solid: bool) -> void:
	for part: Array in _pieces[piece].nodes:
		for shape in part[0].find_children("*", "CollisionShape3D", true, false):
			shape.disabled = not solid


# --- Colours ---

## C: the next colour of the piece the crosshair is on, or of the whole kitchen.
func _next_color(target: Node) -> void:
	var piece := aimed(target)
	var number: int = _next_style(piece) if has_styles(piece) else Themes.chosen + 1 if piece == "" else look_of(piece) + 1 if _is_counter(piece) else paint_of(piece) + 1
	if not game.network.is_host():
		_color(piece, number)  # at once, or a second press would ask for the same
	ask(["colors", piece, number])


func _color(piece: String, number: int) -> void:
	if has_styles(piece):
		_set_style(piece, number)
	elif piece == "":
		Materials.repaint(number)
	elif _is_counter(piece) and _pieces.has(piece):
		_set_look(piece, number)
	elif _pieces.has(piece) or piece == SERVING or game.worktop.has(piece):
		_paint(piece, number)


## What the choice of colours is about: a piece, or "" for the whole kitchen.
func aimed(target: Node) -> String:
	if _held != "":
		return _held
	if game.worktop.at(target) != "":
		return game.worktop.at(target)
	var piece := _piece_of(target)
	if piece == "" and target != null and target.has_meta(FloorLook.PIECE):
		return target.get_meta(FloorLook.PIECE)
	if piece == "" and game.canteen.is_serving(target):
		return SERVING
	return target.kind if piece == "" and target != null and "kind" in target and has_styles(target.kind) else piece


## Of those that are there already.
func _next_style(piece: String) -> int:
	var there := styles_there(piece)
	return there[(there.find(style_of(piece)) + 1) % there.size()]


func styles_there(piece: String) -> Array:
	var what := "tables" if _is_table(piece) else piece
	return range(_styled[piece].STYLES.size()).filter(func(style): return style == style_of(piece) or not is_locked([what, Woodwork.family(style) if what == "tables" else style]))


## Still to be won, see gifts.gd.
func is_locked(gift: Array) -> bool:
	return gift in (Gifts.locked(game.progress, first_tables) if game.network.is_host() else _host_locked)


## What a day brings, seen from here: the tables are those that were not chosen first.
func gift_here(gift: Array) -> Array:
	return Gifts.other_tables(gift, first_tables if first_tables >= 0 else Woodwork.family(style_of("hall_0")))


## Host: new decor waits in the inventory.
func unpack(kinds: Array) -> void:
	for kind: String in kinds:
		game.decor.store(kind)
	if not kinds.is_empty():
		save()


## Before the first day of a new canteen.
func must_choose_tables() -> bool:
	return first_tables < 0 and game.network.is_host() and game.progress.is_empty()


func try_tables(style: int) -> void:
	for i in _hall_tables.size():
		_set_style("hall_%d" % i, style)


func choose_tables(style: int) -> void:
	first_tables = style
	try_tables(style)
	save()


## Counters have styles and colours, see look_of.
func has_styles(piece: String) -> bool:
	return _styled.has(piece) and not _is_counter(piece)


## The two colours that stand for each of the styles that are there.
func dots_of(piece: String) -> Array:
	return styles_there(piece).map(func(i): return _styled[piece].STYLES[i]).map(func(style): return style.dots if style.has("dots") else [style.color, style.second])


## A counter comes in each style with the colours of the kitchen, then in the first style with each paint, then in the next.
func look_of(counter: String) -> int:
	var styles: int = _styled[counter].STYLES.size()
	return style_of(counter) if paint_of(counter) < 0 else styles + style_of(counter) * Themes.PAINTS.size() + paint_of(counter)


func _set_look(counter: String, number: int) -> void:
	var styles: int = _styled[counter].STYLES.size()
	number = posmod(number, styles * (1 + Themes.PAINTS.size()))
	_paint(counter, posmod(number - styles, Themes.PAINTS.size()) if number >= styles else -1)
	_set_style(counter, int((number - styles) / float(Themes.PAINTS.size())) if number >= styles else number)


## What there is to choose from for a counter: [two colours for each, which one it has].
func looks_for(counter: String) -> Array:
	var plain: Array = _styled[counter].STYLES.map(func(style): return [Themes.now(style.color), Themes.now(style.second)])
	return [plain + Themes.PAINTS.map(func(color): return [color, color]), style_of(counter) if paint_of(counter) < 0 else plain.size() + paint_of(counter)]


func has_looks(piece: String) -> bool:
	return _is_counter(piece)


func style_of(piece: String) -> int:
	return _styles.get(piece, 0)


func _set_style(piece: String, style: int) -> void:
	if style != style_of(piece):
		_styles[piece] = clampi(style, 0, _styled[piece].STYLES.size() - 1)
		_styled[piece].set_style(_styles[piece])
		if _is_counter(piece):  # made anew
			_paint(piece, paint_of(piece))


func _style_all(styles: Dictionary) -> void:
	for piece: String in _styled:
		_set_style(piece, styles.get(piece, maxi(first_tables, 0) if _is_table(piece) else 0))


## -1: the same as the kitchen.
func paint_of(piece: String) -> int:
	return _paints.get(piece, -1)


func _paint(piece: String, paint: int) -> void:
	if paint < 0 or paint >= Themes.PAINTS.size():
		_paints.erase(piece)
	else:
		_paints[piece] = paint
	for part: Array in _pieces[piece].nodes if _pieces.has(piece) else [[game.canteen.serving_line() if piece == SERVING else game.stations[piece]]]:
		Materials.paint(part[0], Themes.PAINTS[_paints[piece]] if _paints.has(piece) else null)


## It was made anew.
func paint_again(piece: String) -> void:
	_paint(piece, paint_of(piece))


func _paint_all(paints: Dictionary) -> void:
	for piece: String in _pieces.keys() + game.worktop.NAMES.keys() + [SERVING]:
		if paint_of(piece) != paints.get(piece, -1):
			_paint(piece, paints.get(piece, -1))


# --- When the kitchen changes ---

## The dining hall has another size.
func _move_hall() -> void:
	if game.canteen.hall != null:
		game.canteen.hall.grow(hall_right())
		game.canteen.place_buffet()
		_refresh_decor()
	game.robots.settle_in(school)


## The playground goes with the kitchen: more room, and more to play with. What was moved stays, if it still can.
func _move_yard() -> void:
	var yard: Playground = game.canteen.hall.playground
	yard.resize(kitchen)
	var fresh := []
	for piece: String in Playground.GAMES:
		var node: Node3D = _pieces[piece].nodes[0][0]
		var is_there := yard.has_game(piece)
		if is_there and not node.visible:
			fresh.append(piece)
		node.visible = is_there
		_set_solid(piece, is_there and piece != _held)
	for piece: String in yard.SIZES[kitchen].games:
		set_home(piece, yard.home_of(piece))
	for piece: String in fresh:
		if not _yard().encloses(_footprint(piece)) or not _has_place(piece):
			_place(piece, _pieces[piece].home)
			_make_way(piece)


## The right wall and the back one were at `from`, x and z. What was never moved follows them, and so does
## what was only moved along the back one; the rest stays.
func _move_walls(from: Vector2) -> void:
	game.canteen.resize_kitchen()
	game.decor.move_wall(from.x, kitchen_right(), false)
	game.decor.move_back(from.y, kitchen_back())
	var there: Dictionary = Config.KITCHENS[kitchen]
	var went_home := {}  # what follows the walls -> where it was
	var along := {}  # what follows the back one -> its new place
	for piece: String in _pieces:
		if not _in_kitchen(piece):
			continue
		var it: Dictionary = _pieces[piece]
		var home: Array = it.first.duplicate()
		if piece in game.canteen.BACK_WALL:
			home[1] += kitchen_back() - ROOM.end.y
		var other: Array = there.homes.get(piece, [])
		for i in other.size():
			home[i] = other[i]
		home = _snapped(piece, home)
		if home == it.home:
			continue
		var before: Array = it.place
		var was_home: bool = before == it.home
		for decor: Node3D in it.at_home:
			decor.position += Vector3(home[0] - it.home[0], 0, home[1] - it.home[1])
		var was_along: bool = piece in game.canteen.BACK_WALL and before[1] == it.home[1] and before[2] == it.home[2]
		it.home = home
		if was_home:
			_place(piece, home)
			went_home[piece] = before
		elif was_along:
			along[piece] = [before[0], home[1], home[2]]
	var by := kitchen_right() - ROOM.end.x - _stock_at  # the shelves go with their room
	_stock_at += by
	for piece: String in Pantry.SHELVES:
		var it: Dictionary = _pieces[piece]
		it.home = [it.home[0] + by] + it.home.slice(1)
		_place(piece, [it.place[0] + by] + it.place.slice(1))
	for piece: String in along:
		_place(piece, along[piece])
		if not _has_place(piece):
			_place(piece, _pieces[piece].home)
			_make_way(piece)
	for piece: String in went_home:  # once all have moved
		if _pieces[piece].nodes[0][0].visible and not _has_place(piece) and room(false).encloses(_floor_at(piece, went_home[piece])):
			_place(piece, went_home[piece])
	if game.is_loaded:
		_untangle_counters()
	_step_inside()
	_refresh_decor()
	_arranged()


## A new piece stands where there is most room to walk around it, close to the middle of the kitchen.
func _find_place(piece: String) -> void:
	var floor_here := room(false)
	var middle := floor_here.get_center()
	for around: float in [0.75, 0.5, 0.0]:
		var best := []
		var far := INF
		for turns in 2:
			for x in range(ceili(floor_here.position.x / 0.2), floori(floor_here.end.x / 0.2)):
				for z in range(ceili(floor_here.position.y / 0.2), floori(floor_here.end.y / 0.2)):
					var at := Vector2(x, z) * 0.2
					var place := _snapped(piece, [at.x, at.y, turns])
					at = Vector2(place[0], place[1])
					var area := _floor_at(piece, place)
					if at.distance_to(middle) < far and floor_here.encloses(area) and has_room(area.grow(around), piece):
						_place(piece, place)
						if _has_place(piece):
							best = place
							far = at.distance_to(middle)
		if not best.is_empty():
			_place(piece, best)
			return
	_place(piece, _pieces[piece].home)


## What stands where this piece belongs goes back to its own first place.
func _make_way(piece: String) -> void:
	for other: String in _pieces:
		if other != piece and _pieces[other].nodes[0][0].visible and _footprint(piece).grow(-0.02).intersects(_footprint(other)):
			_place(other, _pieces[other].home)
			if _is_counter(other) and not _has_place(other):
				_find_place(other)


## A cook who would now be behind a wall is put back in the kitchen.
func _step_inside() -> void:
	var cook: Node3D = game.network.local_player
	if cook != null and cook.position.z > ROOM.position.y and cook.position.x > ROOM.position.x and not room(false).has_point(Vector2(cook.position.x, cook.position.z)):
		cook.position = game.network.START


func _refresh_decor() -> void:
	if game.season_decor != null:  # not while loading
		game.season_decor.refresh()


## Machines that are there at once, not in the inventory: something may already stand where they go. Then they take the first
## free place along the back, or their own, and what stood there goes back to its first one.
func welcome(kinds: Array) -> void:
	kinds = kinds.filter(func(kind): return not kind in stored)
	for piece: String in kinds:
		if game.worktop.has(piece):
			game.stations[piece].refresh()
			game.worktop.settle(piece)
		if not _pieces.has(piece) or _in_stock(piece):
			continue
		game.stations[piece].refresh()
		var home: Array = _pieces[piece].place
		var x := room(false).position.x
		while not _has_place(piece) and x < kitchen_right():
			x += GRID * 2.0
			_place(piece, [snappedf(x, GRID), home[1], home[2]])
			if not room(false).encloses(_footprint(piece)):
				_place(piece, home)
				if x > 0.0:
					break
		if not _has_place(piece):
			_place(piece, home)
			_make_way(piece)
	if not kinds.is_empty() and game.network.is_host():
		save()  # what made room for them stays there
	elif not kinds.is_empty():
		_arranged()


# --- Places ---

func _transform_at(place: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, place[2] * PI / 2.0), Vector3(place[0], 0, place[1]))


func _place(piece: String, place: Array) -> void:
	var it: Dictionary = _pieces[piece]
	it.place = place
	for part: Array in it.nodes:
		part[0].global_transform = _transform_at(place) * part[1]
	if _is_counter(piece):
		game.worktop.follow_counters()
	_show_decor(piece)


func _show_decor(piece: String) -> void:
	var it: Dictionary = _pieces[piece]
	for decor: Node3D in it.at_home:
		decor.visible = it.place == it.home and it.nodes[0][0].visible


## The floor a piece covers.
func _footprint(piece: String) -> Rect2:
	return _floor_at(piece, _pieces[piece].place)


func _floor_at(piece: String, place: Array) -> Rect2:
	var size := Vector2(_pieces[piece].size.x, _pieces[piece].size.z)
	if posmod(place[2], 2) == 1:
		size = Vector2(size.y, size.x)
	return Rect2(Vector2(place[0], place[1]) - size / 2.0, size)


func _fits(piece: String) -> bool:
	if _in_the_way(piece):
		return false
	var area := _footprint(piece).grow(-0.02)
	if not _is_clear(area, _pieces[piece].size.y, piece) or game.decor.floor_taken().any(func(taken): return area.intersects(taken)):
		return false
	return not _in_hall(piece) or kids_can_walk([piece, _pieces[piece].place])


## Everything the grid on the floor depends on.
func what_stands() -> Array:
	var out := [kitchen_right(), kitchen_back(), hall_right(), _held]
	for piece: String in _pieces:
		if piece != _held and _pieces[piece].nodes[0][0].visible:
			out.append(_footprint(piece))
	return out + game.decor.floor_taken()


## Each room, what must stay free in it, where something stands besides what this cook holds, and how far what must stay free can go into a square. Cooks are not looked at.
func floors() -> Array:
	var there: Array = _pieces.keys().filter(func(piece): return piece != _held and _pieces[piece].nodes[0][0].visible).map(_footprint) + game.decor.floor_taken()
	return [[room(false), _keep_free(false), there, FloorGrid.OVER], [room(true).merge(_line()), _keep_free(true) + ([] if _held in HALL_THINGS else _for_kids()), there, FloorGrid.OVER_TABLES],
		[_yard(), game.canteen.hall.playground.keep_free(), there, FloorGrid.OVER_TABLES], [_stock_room(), _stock_free(), there, FloorGrid.OVER],
		[game.canteen.hall.toilets.floor_area(), [], game.canteen.hall.toilets.taken(), FloorGrid.OVER]]


## For decor of this height.
func is_free(area: Rect2, in_hall: bool, height: float) -> bool:
	return not (_keep_free(in_hall) + (_for_kids() if in_hall else [])).any(func(free): return area.intersects(free)) and _is_clear(area, height)


## No furniture there, besides `piece`, and no cook.
func _is_clear(area: Rect2, height: float, piece := "") -> bool:
	if height > TALL and game.decor.in_front().any(area.intersects):
		return false
	if not has_room(area, piece):
		return false
	if game.service.started and _things_on_floor().any(area.grow(0.25).has_point):
		return false
	for cook in game.network.players.values():
		if area.grow(0.36).has_point(Vector2(cook.position.x, cook.position.z)):
			return false
	return true


## Trolleys, and what was laid down.
func _things_on_floor() -> Array:
	var carts := Items.CARTS.map(func(kind): return game.stations[kind].position)
	var laid: Array = game.hands.drops.values().map(func(drop): return drop.p).filter(func(at): return at.y < Hands.ON_FURNITURE)
	return (carts + laid).map(func(at): return Vector2(at.x, at.z))


func _in_the_way(piece: String) -> bool:
	return (game.canteen.hall.playground.keep_free() if _in_yard(piece) else _stock_free() if _in_stock(piece) else _keep_free(_in_hall(piece), piece) + (_for_kids() if _in_hall(piece) and not piece in HALL_THINGS else [])).any(func(free): return _footprint(piece).grow(-FloorGrid.OVER - 0.03 if _is_counter(piece) else -0.02).intersects(free))  # a counter goes wherever its square is not red


func _furniture_floor() -> Array:
	return _pieces.keys().filter(func(piece): return _pieces[piece].nodes[0][0].visible).map(_footprint)


## Everything moved from its first place. A held piece is still where it was.
func _places() -> Dictionary:
	var moved := {}
	for piece: String in _pieces:
		var place: Array = _held_from if piece == _held else _pieces[piece].place
		if place != _pieces[piece].home:
			moved[piece] = place
	return moved


func _apply(places: Dictionary) -> void:
	for piece: String in _pieces:
		var place: Array = places.get(piece, _pieces[piece].home)
		if piece == _held:
			_held_from = place
		else:
			_place(piece, place)
	_arranged()


## Tells the others where things now stand.
func _arranged() -> void:
	_show_tables()
	game.canteen.list_spots()
	game.kids.furnish(_hall_tables.filter(func(table): return "hall_%d" % _hall_tables.find(table) in _tables_there()), _hall_floor())
	if game.canteen.hall != null:
		game.canteen.hall.playground.arranged(Playground.GAMES.keys().filter(func(piece): return _pieces.has(piece) and _pieces[piece].nodes[0][0].visible and piece != _held).map(_footprint), _pieces.has("goal") and _rests_at("goal") == _pieces.goal.home)


## Host: remembers the kitchen, and shows it to friends.
func save() -> void:
	if not _is_read:
		return
	_arranged()
	var file := ConfigFile.new()
	file.set_value("kitchen", "places", _places())
	file.set_value("kitchen", "worktop", game.worktop.saved())
	file.set_value("kitchen", "colors", Themes.chosen)
	file.set_value("kitchen", "paints", _paints)
	file.set_value("kitchen", "tables", tables)
	file.set_value("kitchen", "stored", stored)
	file.set_value("kitchen", "styles", _styles)
	file.set_value("kitchen", "first_tables", first_tables)
	file.set_value("kitchen", "robots", game.robots.owned)
	file.set_value("kitchen", "robot_places", game.robots.places)
	file.set_value("kitchen", "size", school)
	file.set_value("kitchen", "back", kitchen_back())
	file.set_value("kitchen", "right", kitchen_right())
	file.set_value("kitchen", "hall_right", hall_right())
	file.set_value("kitchen", "decor", game.decor.saved())
	file.set_value("kitchen", "lamps", true)  # they are in the decor
	file.set_value("kitchen", "upgrades", upgrades)
	file.set_value("kitchen", "wares", wares)
	file.save(_path())
	share()
	if game.shop_screen != null:
		game.shop_screen.refresh()


func share() -> void:
	if game.network.online:
		_receive.rpc(_all())


func _all() -> Dictionary:
	return {"places": _places(), "worktop": game.worktop.saved(), "colors": Themes.chosen, "paints": _paints, "tables": tables, "stored": stored, "styles": _styles, "robots": game.robots.owned, "robot_places": game.robots.places,
		"school": school, "kitchen": kitchen, "decor": game.decor.saved(), "savings": game.progress.savings,
		"stars": game.progress.stars(), "coming": game.progress.coming, "day": game.progress.next_day(), "upgrades": upgrades, "wares": wares,
		"locked": Gifts.locked(game.progress, first_tables)}


@rpc("authority", "reliable")
func _receive(it: Dictionary) -> void:
	var was_buying := _held if _buying else ""
	if was_buying != "":  # a friend may have bought that very table
		_put_back()
	_tried.clear()
	_host_savings = it.savings
	_host_stars = it.stars
	_host_coming = it.coming
	_host_day = it.day
	_host_locked = it.locked
	stored = it.stored
	_equip(it.upgrades, it.wares)
	tables = it.tables
	school = it.school
	kitchen = it.kitchen
	game.robots.places = it.robot_places
	game.robots.owned = it.robots
	Materials.repaint(it.colors)
	_paint_all(it.paints)
	_style_all(it.styles)
	game.decor.show_all(it.decor)
	_apply(it.places)
	game.worktop.show_all(it.worktop)
	if _is_table(was_buying):
		bring_table()
	elif was_buying != "":
		bring_counter()
	game.shop_screen.refresh()

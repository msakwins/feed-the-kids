extends Node3D
## The whole canteen: the walls, the light, the furniture and the stations.
## The kitchen is at z > -3 and the dining hall beyond it. The stock room is on
## the right of the kitchen, at x > 7, and behind the right wall of the hall are the kids' toilets and the
## starry room (secret_room.gd). On the left, at x < -7, are the electrical room, the changing room and the delivery bay.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Config = preload("res://src/game/config.gd")
const Settle = preload("res://src/art/settle.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")
const Kitchen = preload("res://src/world/kitchen.gd")
const ServingLine = preload("res://src/world/serving_line.gd")
const TrayStack = preload("res://src/world/tray_stack.gd")
const DiningHall = preload("res://src/world/dining_hall.gd")
const KitchenSide = preload("res://src/world/kitchen_side.gd")
const StockRoom = preload("res://src/world/stock_room.gd")
const StockWalls = preload("res://src/world/stock_walls.gd")
const ElectricalRoom = preload("res://src/world/electrical_room.gd")
const DeliveryBay = preload("res://src/world/delivery_bay.gd")
const SecretRoom = preload("res://src/world/secret_room.gd")
const ChangingRoom = preload("res://src/world/changing_room.gd")
const BigBox = preload("res://src/art/big_box.gd")
const BigBoxStation = preload("res://src/stations/big_box.gd")
const RecipeBoard = preload("res://src/world/recipe_board.gd")
const KitchenMenu = preload("res://src/world/kitchen_menu.gd")
const WorkCounter = preload("res://src/world/work_counter.gd")

const SinkStation = preload("res://src/stations/sink.gd")
const Fridge = preload("res://src/stations/fridge.gd")
const Grill = preload("res://src/stations/grill.gd")
const Fryer = preload("res://src/stations/fryer.gd")
const Dishwasher = preload("res://src/stations/dishwasher.gd")
const Bin = preload("res://src/stations/bin.gd")
const BagPile = preload("res://src/stations/bag_pile.gd")
const OrderDesk = preload("res://src/stations/order_desk.gd")
const Mixer = preload("res://src/stations/mixer.gd")
const Handbook = preload("res://src/stations/handbook.gd")
const Pot = preload("res://src/stations/pot.gd")
const Oven = preload("res://src/stations/oven.gd")
const PrepBoard = preload("res://src/stations/prep_board.gd")
const Pantry = preload("res://src/stations/pantry.gd")
const DessertFridge = preload("res://src/stations/dessert_fridge.gd")
const Cart = preload("res://src/stations/cart.gd")
const Dolly = preload("res://src/stations/dolly.gd")
const DropOff = preload("res://src/stations/drop_off.gd")
const Peeler = preload("res://src/stations/peeler.gd")
const Cutter = preload("res://src/stations/cutter.gd")
const TRAYS := Vector3(-3.75, 0.773, -3.15)
const ServingPass = preload("res://src/stations/serving_pass.gd")
const ServingDish = preload("res://src/stations/serving_dish.gd")
const StarterFridge = preload("res://src/stations/starter_fridge.gd")
const TablewareRack = preload("res://src/stations/tableware_rack.gd")
const Trolley = preload("res://src/stations/trolley.gd")
const Fountain = preload("res://src/stations/fountain.gd")
const CarafeRack = preload("res://src/stations/carafe_rack.gd")
const Breaker = preload("res://src/stations/breaker.gd")
const ToiletSupply = preload("res://src/stations/toilet_supply.gd")
const CabinDoor = preload("res://src/stations/cabin_door.gd")
const ToiletRefills = preload("res://src/stations/toilet_refills.gd")
const Hook = preload("res://src/stations/hook.gd")
const WitchHats = preload("res://src/stations/witch_hats.gd")
const Drainer = preload("res://src/stations/drainer.gd")
const Mirror = preload("res://src/stations/mirror.gd")
const TruckStation = preload("res://src/stations/truck.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const WallLook = preload("res://src/world/wall_look.gd")
const Playground = preload("res://src/world/playground.gd")
const Roundabout = preload("res://src/playground/roundabout.gd")
const Slide = preload("res://src/playground/slide.gd")
const SpiderNet = preload("res://src/playground/spider_net.gd")
const Swing = preload("res://src/playground/swing.gd")
const Scooter = preload("res://src/playground/scooter.gd")
const Ball = preload("res://src/playground/ball.gd")
const YardBins = preload("res://src/stations/yard_bins.gd")

const DISH_SIZE := Vector3(0.65, 0.1, 0.65)
const TROLLEY_SIZE := Vector3(0.8, 1.3, 0.6)
## Every station: name, script, size, place, colour, and which way it faces
## (nothing = away from the back wall).
const FROM_LEFT := -PI / 2.0  # its back to the left wall
const FROM_RIGHT := PI / 2.0
const STATIONS := [
	# Along the back, from left to right: meat, vegetables, pizza, then fries and fish
	# (fridge next to the grill).
	["fridge", Fridge, Vector3(1.7, 1.94, 0.85), Vector3(-4.85, 0.97, 5.4), Color.TRANSPARENT],
	["grill", Grill, Vector3(1.12, 0.72, 0.9), Vector3(-2.85, 0.36, 5.4), Palette.CREAM],
	["grill_2", Grill, Vector3(1.12, 0.72, 0.9), Vector3(-2.85, 0.36, 5.4), Palette.CREAM],
	["grill_3", Grill, Vector3(1.12, 0.72, 0.9), Vector3(-2.85, 0.36, 5.4), Palette.CREAM],
	["pot", Pot, Vector3(0.8, 0.72, 0.9), Vector3(-1.35, 0.36, 5.4), Palette.CREAM],
	["pot_2", Pot, Vector3(0.8, 0.72, 0.9), Vector3(-1.35, 0.36, 5.4), Palette.CREAM],
	["oven", Oven, Vector3(1.1, 1.24, 0.9), Vector3(-0.3, 0.62, 5.4), Color.TRANSPARENT],
	["fryer", Fryer, Vector3(1.4, 0.72, 0.9), Vector3(1.05, 0.36, 5.4), Color.TRANSPARENT],
	# Left wall, by the doorway to the hall: dirty trays come in here.
	["bin", Bin, Vector3(0.7, 0.8, 0.7), Vector3(-6.6, 0.4, -1.2), Color.TRANSPARENT, FROM_LEFT],
	["dishwasher", Dishwasher, Vector3(0.9, 1.5, 0.8), Vector3(-6.55, 0.75, 3.0), Color.TRANSPARENT, FROM_LEFT],
	["dishwasher_2", Dishwasher, Vector3(0.9, 1.5, 0.8), Vector3(-6.55, 0.75, 3.0), Color.TRANSPARENT, FROM_LEFT],
	["sink", SinkStation, Vector3(0.6, 0.34, 0.46), Vector3(-6.45, 0.79, 0.16), Color.TRANSPARENT, FROM_LEFT],
	["drainer", Drainer, Vector3(0.6, 0.3, 0.62), Vector3(-6.48, 0.875, -0.52), Color.TRANSPARENT, FROM_LEFT],
	# On the right wall.
	["extinguisher", Hook, Vector3(0.36, 0.68, 0.26), Vector3(5.47, 1.3, 3.2), Color.TRANSPARENT, FROM_RIGHT],
	# On the counters: worktop.gd says where.
	["prep_board", PrepBoard, Vector3(0.6, 0.04, 0.66), Vector3.UP, Color.TRANSPARENT],
	["mixer", Mixer, Vector3(0.44, 0.6, 0.62), Vector3.UP, Color.TRANSPARENT],
	["cutter", Cutter, Vector3(0.56, 0.16, 0.62), Vector3.UP, Color.TRANSPARENT],
	["prep_board_2", PrepBoard, Vector3(0.6, 0.04, 0.66), Vector3.UP, Color.TRANSPARENT],
	["mixer_2", Mixer, Vector3(0.44, 0.6, 0.62), Vector3.UP, Color.TRANSPARENT],
	["cutter_2", Cutter, Vector3(0.56, 0.16, 0.62), Vector3.UP, Color.TRANSPARENT],
	["peeler", Peeler, Vector3(0.6, 0.18, 0.62), Vector3.UP, Color.TRANSPARENT],
	# On the counter.
	["glasses", TablewareRack, Vector3(0.45, 0.06, 0.35), Vector3(-3.72, 0.79, -2.72), Color.TRANSPARENT],
	["plates", TablewareRack, Vector3(0.36, 0.4, 0.36), Vector3(-3.3, 0.96, -2.7), Color.TRANSPARENT],
	["bags", BagPile, Vector3(0.24, 0.07, 0.3), Vector3(-2.95, 0.795, -2.68), Color.TRANSPARENT],
	["pass", ServingPass, Vector3(0.7, 0.02, 0.6), Vector3(Config.PASS_X, 0.75, -3), Color.TRANSPARENT],
	["cold_0", StarterFridge, Vector3(0.94, 0.533, 0.54), Vector3(-2.65, 1.0265, -3.1), Color.TRANSPARENT],
	["dish_0", ServingDish, DISH_SIZE, Vector3(-0.7, 0.81, -3), Color.TRANSPARENT],
	["dish_1", ServingDish, DISH_SIZE, Vector3(0.02, 0.81, -3), Color.TRANSPARENT],
	["dish_2", ServingDish, DISH_SIZE, Vector3(0.74, 0.81, -3), Color.TRANSPARENT],
	["dish_3", ServingDish, DISH_SIZE, Vector3(1.46, 0.81, -3), Color.TRANSPARENT],
	# In the stock room.
	["pantry", Pantry, Vector3(2.2, 1.66, 0.5), Vector3(8.9, 0.83, 2.58), Color.TRANSPARENT],
	["pantry_2", Pantry, Vector3(2.2, 1.66, 0.5), Vector3(10.8, 0.83, -1.21), Color.TRANSPARENT, FROM_RIGHT],
	["pantry_3", Pantry, Vector3(2.2, 1.66, 0.5), Vector3(9.5, 0.83, -2.58), Color.TRANSPARENT, PI],
	["pantry_4", Pantry, Vector3(2.2, 1.66, 0.5), Vector3(10.8, 0.83, 1.03), Color.TRANSPARENT, FROM_RIGHT],
	["cart", Cart, Vector3(0.6, 0.95, 0.85), Vector3(7.85, 0.5, 0.4), Color.TRANSPARENT],
	# In the delivery bay.
	["dolly", Dolly, Vector3(Dolly.WIDE, 0.48, Dolly.LONG), Vector3(-9.3, 0.24, 2.65), Color.TRANSPARENT],
	["big_box", BigBoxStation, BigBox.SIZE, Vector3(-9.3, 0.655, 2.65), Color.TRANSPARENT],
	["drop_off", DropOff, Vector3(1.41, 0.62, 0.4), Vector3(-9.6, 0.31, 1.14), Color.TRANSPARENT, PI],
	# In the yard.
	["truck", TruckStation, TruckStation.SIZE, TruckStation.PLACE, Color.TRANSPARENT, FROM_RIGHT],
	["yard_bins", YardBins, YardBins.SIZE, Vector3(-11.42, 0.55, 5.07), Color.TRANSPARENT, FROM_RIGHT],
	# In the changing room.
	["mirror", Mirror, Vector3(ChangingRoom.MIRROR.x, ChangingRoom.MIRROR.y, 0.06), ChangingRoom.MIRROR_AT, Color.TRANSPARENT, PI],
	# Behind the painting (secret_room.gd says where).
	["hats", WitchHats, Vector3(0.6, 1.3, 0.6), Vector3(0, 0.65, SecretRoom.AT_Z[0]), Color.TRANSPARENT, FROM_RIGHT],
	# In the electrical room.
	["breaker", Breaker, Vector3(0.78, 0.86, 0.16), Vector3(-11.31, 1.3, -2.15), Color.TRANSPARENT, FROM_LEFT],
	["order", OrderDesk, Vector3(1.24, 1.24, 0.6), Vector3(-11.09, 0.644, -3.5), Color.TRANSPARENT, FROM_LEFT],
	["broom", Hook, Vector3(1.1, 1.7, 0.2), Vector3(-8.85, 0.87, -4.25), Color.TRANSPARENT, PI],
	["medikit", Hook, Vector3(0.5, 0.42, 0.24), Vector3(-7.98, 1.25, -4.23), Color.TRANSPARENT, PI],
	["wrench", Hook, Vector3(0.3, 0.52, 0.24), Vector3(-9.55, 1.27, -4.23), Color.TRANSPARENT, PI],
	["handbook", Handbook, Vector3(0.46, 0.46, 0.18), Vector3(-10.25, 1.42, -4.26), Color.TRANSPARENT, PI],
	# In the dining hall. The first one is where Config.buffet says.
	["cold_1", DessertFridge, Vector3(1.5, 1.75, 0.75), Vector3(0, 0.875, 0), Color.TRANSPARENT],
	["trolley_1", Trolley, TROLLEY_SIZE, Config.TROLLEYS[0] + Vector3(0, 0.65, 0), Color.TRANSPARENT],
	["trolley_2", Trolley, TROLLEY_SIZE, Config.TROLLEYS[1] + Vector3(0, 0.65, 0), Color.TRANSPARENT],
	["fountain", Fountain, Vector3(0.4, 0.85, 0.45), Config.WATER + Vector3(0, 0.425, 0.425), Color.TRANSPARENT, FROM_LEFT],
	["carafes", CarafeRack, Vector3(0.66, 0.8, 0.46), Config.WATER + Vector3(0, 0.4, -0.295), Palette.CREAM, FROM_LEFT],
	# In the kids' toilets, which say where (toilets.gd).
	["cabin_1", CabinDoor, Vector3(0.05, 1.81, 1.6), Vector3(0, 1.01, -5), Color.TRANSPARENT],
	["cabin_2", CabinDoor, Vector3(0.05, 1.81, 1.6), Vector3(0, 1.01, -5), Color.TRANSPARENT],
	["paper_1", ToiletSupply, Vector3(0.24, 0.22, 0.12), Vector3(0, 0.62, -5), Color.TRANSPARENT],
	["paper_2", ToiletSupply, Vector3(0.24, 0.22, 0.12), Vector3(0, 0.62, -5), Color.TRANSPARENT],
	["soap", ToiletSupply, Vector3(0.18, 0.3, 0.12), Vector3(0, 0.92, -5), Color.TRANSPARENT],
	["rolls", ToiletRefills, Vector3(0.42, 0.37, 0.24), Vector3(0, 0.9, -5), Color.TRANSPARENT],
	["soaps", ToiletRefills, Vector3(0.44, 0.27, 0.24), Vector3(0, 0.85, -5), Color.TRANSPARENT],
	# In the playground.
	["roundabout", Roundabout, Vector3(2.3, 1.0, 2.3), Playground.ROUNDABOUT + Vector3(0, 0.5, 0), Color.TRANSPARENT],
	["slide", Slide, Vector3(1.6, 2.6, 1.5), Playground.TOWER + Vector3(0, 1.3, 0), Color.TRANSPARENT],
	["spider_net", SpiderNet, Vector3(0.3, 3.0, 0.3), Playground.NET + Vector3(0, 1.5, 0), Color.TRANSPARENT],
	["swing_1", Swing, Vector3(0.9, 0.5, 0.4), Playground.SWINGS + Vector3(-0.7, 0.36, 0), Color.TRANSPARENT],
	["swing_2", Swing, Vector3(0.9, 0.5, 0.4), Playground.SWINGS + Vector3(0.7, 0.36, 0), Color.TRANSPARENT],
	["scooter_1", Scooter, Vector3(0.34, 0.9, 0.86), Vector3(1.9, 0.45, -12.95), Color.TRANSPARENT],
	["scooter_2", Scooter, Vector3(0.34, 0.9, 0.86), Vector3(2.55, 0.45, -12.95), Color.TRANSPARENT],
	["scooter_3", Scooter, Vector3(0.34, 0.9, 0.86), Vector3(3.2, 0.45, -12.95), Color.TRANSPARENT],
	["ball", Ball, Vector3.ONE * Ball.R * 2.0, Vector3(9.8, Ball.R, -18.6), Color.TRANSPARENT],
]
## Where a counter stands at first: the first ones, side by side in the middle, then those from the shop.
const COUNTERS := [Vector3(-1.05, 0.36, 2.2), Vector3(-0.35, 0.36, 2.2), Vector3(0.35, 0.36, 2.2), Vector3(1.05, 0.36, 2.2), Vector3(0, 0.36, 0.6)]
## What hangs on the right wall of the kitchen.
const ON_THE_SIDE := ["extinguisher"]
## In the electrical room.
const IN_POWER := ["breaker", "order", "broom", "medikit", "wrench", "handbook"]
## What goes with the stock room, besides its shelves (layout.gd).
const IN_STOCK := ["cart"]
const BACK_WALL := ["fridge", "grill", "grill_2", "grill_3", "fryer", "pot", "pot_2", "oven"]
## Cooks can move these and the counters (layout.gd).
const MOVABLE := BACK_WALL + ["bin", "dishwasher", "dishwasher_2"] + Pantry.SHELVES
const STEP_TIME := 6  # milliseconds of work between two frames, while loading

var game: Node
var hall: DiningHall
var secret_room := SecretRoom.new()
var _kitchen_walls := WallLook.new("walls_kitchen", WallLook.TILED, WallLook.KITCHEN)
var hall_walls := WallLook.new("walls_hall", WallLook.DRAWN, WallLook.HALL)
var floor_look := FloorLook.new(FloorLook.HALL)  # the floor of the dining hall…
var _kitchen_floor := FloorLook.new(FloorLook.KITCHEN)  # …of the kitchen, and of the rooms on its left…
var _stock_floor := FloorLook.new(FloorLook.STOCK)  # …of the stock room…
var _stock_walls := StockWalls.new()
var _power_floor := FloorLook.new(FloorLook.POWER)  # …and of the electrical room
var _kitchen: Kitchen
var _side: KitchenSide
var _line: ServingLine
var _lighting: Lighting
var _stock_room: StockRoom
var _power_room: ElectricalRoom
var _changing_room: ChangingRoom
var _recipes: RecipeBoard
var _counters := {}  # name -> counter


## Builds everything, a little per frame, so that the loading screen stays
## alive. `report` is called with the share that is done, 0 to 1.
func build(report: Callable) -> void:
	hall = DiningHall.new()
	hall.game = game
	var steps: Array[Callable] = [
		_light, _build_floors_and_ceiling, _build_walls, _shade_corners,
		_build_kitchen, _add_stock_room, _add_side, _add_bay, _add_changing_room, _add_line.bind(KitchenSide.FULL), _add_trays, func(): add_child(secret_room), func(): add_child(hall),
	]
	steps.append_array(hall.parts())
	steps.append(_open_hall)
	for i: int in Config.WARES.counters.count + Config.WARES.counters.levels.size():
		steps.append(_add_counter.bind("counter_%d" % (i + 1)))
	for s: Array in STATIONS:
		steps.append(_add_station.bind(s))
	steps.append(func(): _changing_room.behind_mirror = [_power_room] + IN_POWER.map(func(kind): return game.stations[kind]))
	steps.append(place_buffet)
	steps.append(func(): hall.place_rooms())
	steps.append(_add_water)
	steps.append(func(): hall.playground.can_move())
	steps.append(func(): Settle.still(self, [game.layout, game.decor]))
	steps.append(func(): Lighting.sort_rooms(self))
	steps.append(func():
		for it: Node in [_power_room] + IN_POWER.map(func(kind): return game.stations[kind]):  # half of it is beyond the line
			Lighting.put_in(it, Lighting.KITCHEN))
	steps.append(_light_playground)
	var since := Time.get_ticks_msec()
	for i in steps.size():
		steps[i].call()
		if Time.get_ticks_msec() - since > STEP_TIME:
			report.call((i + 1.0) / steps.size())
			await get_tree().process_frame
			since = Time.get_ticks_msec()


func _light() -> void:
	_lighting = Lighting.new()
	_lighting.game = game
	add_child(_lighting)


## Its lamps light what stays there. Scooters and the ball may come inside: they are lit like cooks.
func _light_playground() -> void:
	for toy: Node3D in get_tree().get_nodes_in_group("toys"):
		Playground.draw_outside(toy)
		if toy is Scooter or toy is Ball:
			for piece: GeometryInstance3D in toy.find_children("*", "GeometryInstance3D", true, false):
				piece.layers = 1
	hall.playground.light_again()


func _add_trays() -> void:
	var trays := TrayStack.new()
	trays.game = game
	trays.position = TRAYS
	add_child(trays)


func _add_bay() -> void:
	var bay := DeliveryBay.new()
	bay.game = game
	bay.floor_look = _kitchen_floor
	add_child(bay)


func _add_stock_room() -> void:
	_stock_room = StockRoom.new()
	_stock_room.floor_look = _stock_floor
	_stock_room.wall_look = _stock_walls
	add_child(_stock_room)


func _add_side() -> void:
	_power_room = ElectricalRoom.new()
	_power_room.floor_look = _power_floor
	add_child(_power_room)
	_build_side(KitchenSide.FULL, KitchenSide.DEEP)


func _add_line(right: float) -> void:
	if _line != null:
		_line.free()
	_line = ServingLine.new()
	add_child(_line)
	_line.build(right)


func serving_line() -> Node3D:
	return _line


func is_serving(target: Node) -> bool:
	return target != null and _line != null and _line.is_ancestor_of(target)


func _build_side(right: float, back: float) -> void:
	if _side != null:
		remove_child(_side)
		_side.queue_free()
	_side = KitchenSide.new()
	_side.wall_look = _kitchen_walls
	_side.hall_look = hall_walls
	add_child(_side)
	_side.build(right, back)


## The walls go where layout.gd wants them, with the stock room behind them.
func resize_kitchen() -> void:
	var before := _side.right
	var right: float = game.layout.kitchen_right()
	var back: float = game.layout.kitchen_back()
	_build_side(right, back)
	_add_line(right)
	var places := ServingLine.dishes(right)
	for i in places.size():
		game.stations["dish_%d" % i].position.x = places[i]
		game.stations["dish_%d" % i].enlarge(ServingLine.big(right))
	for part: Node3D in [_side, _line]:
		Settle.still(part)
		Lighting.sort_rooms(part)
	game.layout.paint_again(game.layout.SERVING)
	var moved := right - KitchenSide.FULL
	_stock_room.position = Vector3(moved, 0.003, 0.003) if moved < 0.0 else Vector3.ZERO  # just over the floor, and in front of the wall it stands against
	for kind: String in IN_STOCK:
		game.stations[kind].move_home(right - before)
	_kitchen.fit(right, back)
	game.decor.show_fixtures()
	light_from_lamps()


func light_from_lamps() -> void:
	if _lighting != null:
		_lighting.follow_lamps()


## The desserts, where there is room for them in a school of this size.
func place_buffet() -> void:
	var it := Config.buffet(game.layout.school, game.layout.hall_right())
	var shelves: Node3D = game.stations.cold_1
	if game.layout.has("cold_1"):
		game.layout.set_home("cold_1", [it.at.x, it.at.y, 0])
	else:
		shelves.position = Vector3(it.at.x, shelves.position.y, it.at.y)
		game.layout.add("cold_1", shelves.size, shelves.position, 0.0, [shelves])


## The fountain with its carafes, and the sink with where plates dry.
func _add_water() -> void:
	game.layout.add("water", Config.WATER_SIZE, Config.WATER, FROM_LEFT, [game.stations.fountain, game.stations.carafes])
	game.layout.add("sink", Kitchen.SINK, Kitchen.SINK_PLACE, FROM_LEFT, [_kitchen.sink, game.stations.sink, game.stations.drainer])


func _add_changing_room() -> void:
	_changing_room = ChangingRoom.new()
	_changing_room.game = game
	_changing_room.floor_look = _kitchen_floor
	add_child(_changing_room)
	for locker in _changing_room.lockers:
		game.layout.add_styled(locker.kind, locker)


## Tells `hands` where things can be put down, after counters have moved.
func list_spots() -> void:
	game.hands.spots.clear()
	var taken: Array = game.worktop.taken_points()
	for counter: WorkCounter in counters():
		if not taken.any(func(there): return counter.spot().distance_to(there) < 0.05):
			game.hands.spots[counter.spot()] = counter.global_rotation.y


func _build_kitchen() -> void:
	_kitchen = Kitchen.new()
	add_child(_kitchen)
	game.layout.add_styled("shelf", _kitchen.shelf)
	_recipes = RecipeBoard.new()
	_recipes.position = Vector3(game.layout.kitchen_right() - 0.05, 1.8, 0.5)
	_recipes.rotation.y = FROM_RIGHT
	add_child(_recipes)
	var menu := KitchenMenu.new()
	menu.position = game.decor.first_place("kitchen_menu").origin
	add_child(menu)
	for it: Array in [["recipes", _recipes, false], ["kitchen_menu", menu, false], ["clock_kitchen", _kitchen.clock, false], ["shelf", _kitchen.over_sink, true]]:
		game.decor.add_fixture(it[0], it[1], it[2])
	var write := func():
		_recipes.show_day(game.service.level, game.service.owned, game.service.recipes, game.service.strike, game.service.alone)
		game.decor.light("recipes")
		menu.show_day(game.service.foods())
		game.decor.light("kitchen_menu")
	game.service.began.connect(write)
	game.service.strike_changed.connect(write)


func _open_hall() -> void:
	var write := func(): hall.show_menu(game.service.rules())
	game.service.began.connect(write)
	game.service.strike_changed.connect(write)
	game.layout.add_hall_tables(hall.tables)


func _add_counter(called: String) -> void:
	var counter := WorkCounter.new()
	counter.name = called
	counter.setup(COUNTERS[mini(_counters.size(), COUNTERS.size() - 1)])
	add_child(counter)
	_counters[called] = counter
	game.layout.add(called, WorkCounter.SIZE, counter.position, 0.0, [counter])
	game.layout.add_styled(called, counter)


func counter(called: String) -> WorkCounter:
	return _counters[called]


## Those that are there.
func counters() -> Array:
	return _counters.values().filter(func(counter): return counter.visible)


func _add_station(s: Array) -> void:
	var station: StaticBody3D = s[1].new()
	station.setup(s[0], game, s[2])
	if station.is_in_group("toys") or station is ServingDish or station is TablewareRack:  # with their own shadows
		station.position = s[3]
		Blocks.shape(station, s[2])
	else:
		Blocks.fill(station, s[2], s[3], s[4])
	if s.size() > 5:
		station.rotation.y = s[5]
	add_child(station)
	game.stations[s[0]] = station
	var shadows := []
	if s[0] in BACK_WALL:
		shadows.append(Shapes.wall_shadow(self, Vector2(s[2].x, s[2].y), Vector3(s[3].x, s[3].y, 5.95), 0.22, 0.35))
	if s[0] in Pantry.SHELVES:
		game.layout.add_styled(s[0], station)
	if s[0] in ON_THE_SIDE:
		game.decor.add_fixture(s[0], station, true)
	if s[0] in MOVABLE:
		game.layout.add(s[0], s[2], s[3], station.rotation.y, [station], shadows)


func _build_floors_and_ceiling() -> void:
	var ceiling := Blocks.solid(self, Vector3(14.6, 0.2, 19.0), Vector3(0, 3.1, -2.8), Palette.CEILING)
	for piece in ceiling.get_children():
		if piece is MeshInstance3D:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.set_meta(Lighting.IS_CEILING, true)
	for each: Array in [["floor_hall", floor_look], ["floor_kitchen", _kitchen_floor], ["floor_stock", _stock_floor], ["floor_power", _power_floor], ["walls_kitchen", _kitchen_walls], ["walls_hall", hall_walls], [StockWalls.PIECE, _stock_walls]]:
		add_child(each[1])
		game.layout.add_styled(each[0], each[1])
	var under := Blocks.solid(self, Vector3(14, 0.2, 18.4), Vector3(0, -0.1, -2.8), Palette.HALL_FLOOR)
	under.set_meta(FloorLook.PIECE, "floor_hall")
	(under.get_child(0) as MeshInstance3D).material_override = floor_look.material
	_kitchen_floor.lay(self, Vector3(14, 0.02, 9.4), Vector3(0, 0.01, 1.7), "floor_kitchen")


func _build_walls() -> void:
	# The back and right walls of the kitchen are in kitchen_side.gd. The far wall of the hall is in playground_door.gd, its right one, which has a secret, in hall_side.gd.
	hall_walls.wall(self, Vector3(0.3, 3, 9.3), Vector3(-7.15, 1.5, -7.65))
	# The doorways to the electrical room and to the delivery bay.
	var power := Vector2(-ElectricalRoom.DOORWAY.x - ElectricalRoom.DOORWAY.y / 2.0, -ElectricalRoom.DOORWAY.x + ElectricalRoom.DOORWAY.y / 2.0)
	var bay := Vector2(DeliveryBay.DOORWAY.x - DeliveryBay.DOORWAY.y / 2.0, DeliveryBay.DOORWAY.x + DeliveryBay.DOORWAY.y / 2.0)
	for part: Array in [[-3.0, power.x, 0.0], [power.y, bay.x, 0.0], [power.x, power.y, ElectricalRoom.DOOR_HEIGHT], [bay.y, 6.65, 0.0], [bay.x, bay.y, DeliveryBay.DOOR_HEIGHT]]:  # along z, and from which height
		_kitchen_walls.wall(self, Vector3(0.3, 3.0 - part[2], part[1] - part[0]), Vector3(-7.15, (3.0 + part[2]) / 2.0, (part[0] + part[1]) / 2.0))
	# The middle wall, open above the counter, with a wide doorway on the left:
	# cooks go through it to clear the tables. Its hall side is apricot.
	for w: Array in [[Vector2(0.6, 3), Vector2(-4.3, 1.5)], [Vector2(2.4, 0.7), Vector2(-5.8, 2.65)], [Vector2(3, 3), Vector2(5.5, 1.5)]]:
		_kitchen_walls.wall(self, Vector3(w[0].x, w[0].y, 0.3), Vector3(w[1].x, w[1].y, -3))
		hall_walls.face(self, Vector3(w[0].x, w[0].y, 0.02), Vector3(w[1].x, w[1].y, -3.155))
	for x: float in [-6.95, -4.65]:
		Blocks.look(self, Vector3(0.1, 2.3, 0.36), Vector3(x, 1.15, -3), Palette.WOOD)
	Blocks.look(self, Vector3(2.4, 0.1, 0.36), Vector3(-5.8, 2.3, -3), Palette.WOOD)


## Soft shade where the walls meet the floor.
func _shade_corners() -> void:
	Shapes.shadow(self, Vector2(14, 0.1), Vector3(0, Blocks.HALL_FLOOR, -11.95), 0.5, 0.3)
	Shapes.shadow(self, Vector2(0.1, 9.3), Vector3(-6.95, Blocks.KITCHEN_FLOOR, 1.7), 0.5, 0.3)
	Shapes.shadow(self, Vector2(0.1, 8.9), Vector3(-6.95, Blocks.HALL_FLOOR, -7.5), 0.5, 0.3)

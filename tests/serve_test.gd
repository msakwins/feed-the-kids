extends SceneTree
## Headless check, solo: the tray flow, refilling, ordering, burning.
## godot --headless -s res://tests/serve_test.gd

const Config = preload("res://src/game/config.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Menu = preload("res://src/game/menu.gd")
const Steps = preload("res://src/game/steps.gd")

const MONDAY := 0
const STEAK_DAY := 3  # the first Thursday: steak, with fries or beans
const PIZZA_DAY := 5
const HACHIS_DAY := 8

var failures := 0
var main

const TIME_LIMIT := 60.0  # a stuck test stops here instead of hanging


func _initialize() -> void:
	create_timer(TIME_LIMIT, true, false, true).timeout.connect(func():
		print("FAIL test took longer than %d s, stopped" % TIME_LIMIT)
		quit(2))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await main.loaded
	main.service.all_machines = true
	main.service.surprises = false
	main.network.play_solo()
	_check(main.level_screen.visible and not main.service.started, "level screen shows before the service")
	main.service.start(STEAK_DAY)
	_check(main.service.started and main.service.preparing, "cooks prepare before the doors open")
	# From here on: no wait for the first kid, and the game runs 3x faster.
	main.service.fast = true
	Engine.time_scale = 3.0
	main.service.start(STEAK_DAY)
	var me: int = main.network.my_id()
	var st: Dictionary = main.stations

	_check(main.service.goods().all(func(good): return main.service.stock[good] == 0), "nothing in stock in the morning")
	_fill_stock()

	for i in 200:
		await create_timer(0.05).timeout
		if main.kids.front() != null:
			break
	var kid = main.kids.front()
	_check(kid != null and kid.has_tray, "a kid reached the pass with a tray")
	_check(kid.wants.size() == 2 and kid.wants[0] == "steak" and kid.wants[1] in ["fries", "beans"], "the kid asks for a steak and a side")
	kid.wants = ["steak", "fries"]

	main.hands.request_interact("dish_0")
	_check(st.dish_0.count == 4, "no plate in hand, nothing served")
	main.hands.request_interact("pass")
	_check(main.hands.of(me) == null and kid.has_tray, "the kid keeps their tray")

	main.hands.request_interact("plates")
	_check(main.hands.of(me) == {"t": "plate", "on": []} and st.plates.count == main.layout.how_many("plates") - 1, "took a plate")
	main.hands.request_interact("plates")
	_check(main.hands.of(me) == null and st.plates.count == main.layout.how_many("plates"), "an unused plate goes back")
	main.hands.request_interact("plates")

	# Put the plate down on the counter, then pick it back up.
	main.hands.request_put(Vector3(4.0, 0.02, 2.0))
	_check(main.hands.of(me) != null and main.hands.drops.is_empty(), "nothing can be put on the floor")
	main.hands.request_put(main.hands.spots.keys()[0])
	_check(main.hands.of(me) == null and main.hands.drops.size() == 1, "plate put down on the counter")
	await process_frame
	await process_frame
	_check(main.hands.drop_nodes.size() == 1, "the plate shows where it was put")
	main.hands.request_pick(main.hands.drops.keys()[0])
	_check(main.hands.of(me) != null and main.hands.of(me).t == "plate" and main.hands.drops.is_empty(), "plate picked back up")

	_check(kid.glass_no >= 1 and kid.glass_no <= 40 and st.glasses.count < main.layout.how_many("glasses"), "the kid took a numbered glass from the rack")
	main.hands.request_interact("dish_0")
	_check("steak" in main.hands.of(me).on and st.dish_0.count == 3, "steak put on the plate")
	main.hands.request_interact("dish_0")
	_check(st.dish_0.count == 3, "only one steak per plate")
	main.hands.request_interact("dish_1")
	_check("fries" in main.hands.of(me).on and st.dish_1.count == 3, "fries put on the plate")
	main.hands.request_interact("dish_2")
	_check(st.dish_2.count == 4 and main.hands.of(me).on.size() == Config.ON_PLATE, "a plate has room for two foods")

	var glass: int = kid.glass_no
	main.hands.request_interact("pass")
	_check(main.service.served == 1 and main.service.takings == Config.MEAL_PRICE and main.hands.of(me) == null, "plate given, meal paid")
	_check(kid.glass_no == glass and kid.state == "to_seat", "kid keeps the glass and goes to a table")
	var cook = main.network.local_player
	cook.read_glass(kid)
	_check(cook.glass_view.number == 0, "the glass can't be read before the kid sits down")

	# The first kid at a table fills its carafe, eats, then puts the tray on a trolley.
	await _until(kid, "bringing")
	_check(kid.carafe == Config.CARAFE and st.fountain.count == Config.FOUNTAIN_MAX - Config.CARAFE, "the carafe is filled at the fountain")
	await _until(kid, "eating")
	_check(kid.state == "eating" and kid.position.distance_to(main.kids.seats.seat_of(kid.kid_id).at) < 0.1, "the kid sits down to eat")
	_check(main.kids.carafes[main.kids.seats.seat_of(kid.kid_id).table] == Config.CARAFE - 1 and kid.carafe == -1, "it is back on the table, minus one glass")
	cook.read_glass(kid)
	_check(cook.glass_view.number == glass and cook.glass_view.visible, "the glass turns over and shows its number")
	kid._wait = 0.0
	await _until(kid, "leaving")
	_check(st.trolley_1.count == 1 and not kid.has_tray, "the dirty tray is on the trolley")

	# With full trolleys, trays stay on the table and block the seat.
	var eater = main.kids.front()
	st.trolley_1.count = Config.TROLLEY_MAX
	st.trolley_2.count = Config.TROLLEY_MAX
	main.kids.queue.erase(eater)
	eater.receive_meal(eater.wants)
	eater.glass_no = 0
	main.kids.go_eat(eater)
	var seat: Dictionary = main.kids.seats.seat_of(eater.kid_id)
	await _until(eater, "eating")
	eater._wait = 0.0
	await _until(eater, "leaving")
	_check(main.hands.drops.size() == 1 and main.hands.drops.has(seat.drop), "full trolleys: the tray stays on the table")
	var free := 0
	while not main.kids.seats.take(1000 + free, main.hands.drops).is_empty():
		free += 1
	_check(free == 15 and seat.kid == 0, "nobody can sit at the dirty seat (%d free)" % free)
	main.kids._find_seat(eater)
	_check(eater.state == "no_seat", "a kid without a seat waits")
	main.hands.request_pick(seat.drop)
	_check(main.hands.of(me).t == "dirty" and main.hands.of(me).n == 1, "cleared the table")
	main.kids._find_seat(eater)
	_check(eater.state == "to_seat", "the cleared seat is free again")
	main.kids.seats.reset()
	eater.queue_free()

	# The trolley of trays is pushed to the kitchen, scraped tray by tray, and loaded in the dishwasher.
	st.trolley_1.count = 2
	st.trolley_2.count = 0
	main.hands.request_interact("trolley_1")
	_check(main.hands.of(me) != null and st.trolley_1.count == 2, "a tray in the hands goes on the trolley, or the trolley is pushed")
	main.hands.request_let_go()
	main.hands.empty(me)
	st.trolley_1.count = 3
	st.trolley_1.scraped = 0
	main.hands.request_interact("trolley_1")
	main.hands.request_interact("dishwasher")
	_check(st.trolley_1.count == 3 and st.dishwasher.state == "idle", "leftovers must be scraped first")
	for i in 3:
		main.hands.request_interact("bin")
	main.hands.request_interact("dishwasher")
	main.hands.request_interact("dishwasher")
	_check(st.dishwasher.state == "cooking" and st.trolley_1.count == 0, "dishwasher running")
	main.hands.request_let_go()
	st.dishwasher.timer = 99.0
	await process_frame
	await process_frame
	main.hands.request_interact("dishwasher")
	var glasses_before: int = st.glasses.count
	main.hands.request_interact("plates")
	_check(st.plates.count == main.layout.how_many("plates") and st.glasses.count == mini(main.layout.how_many("glasses"), glasses_before + 3) and main.hands.of(me) == null, "clean plates and glasses put away")

	# The fountain: kids spill, a cook mops up and changes the water jug.
	st.fountain.puddles = 2
	st.fountain.count = 0
	main.hands.request_interact("fountain", "puddle")
	_check(st.fountain.puddles == 1 and st.fountain.count == 0, "mopped a puddle")
	main.hands.request_interact("fountain", "puddle")
	main.hands.request_interact("fountain")
	_check(st.fountain.puddles == 0 and st.fountain.count == Config.FOUNTAIN_MAX, "puddles gone, new water jug")

	# Fresh fries: potatoes -> peeler -> fry cutter -> fryer.
	main.hands.request_interact("pantry")
	main.hands.request_interact("peeler")
	main.hands.request_interact("peeler")
	st.peeler.timer = 99.0
	await process_frame
	await process_frame
	main.hands.request_interact("peeler")
	_check(main.hands.of(me).t == "peeled", "potatoes peeled")
	main.hands.request_interact("cutter")
	main.hands.request_interact("cutter")
	st.cutter.timer = 99.0
	await process_frame
	await process_frame
	main.hands.request_interact("cutter")
	_check(main.hands.of(me).t == "raw_fries" and main.hands.of(me).fresh and main.hands.of(me).n == 8, "fresh fries cut")
	main.hands.request_interact("fryer")
	main.hands.request_interact("fryer")
	_check(st.fryer.state == "cooking", "fresh fries go in the fryer")
	st.fryer.timer = 99.0
	await process_frame
	await process_frame
	main.hands.request_interact("fryer")
	main.hands.request_interact("dish_1")
	_check(st.dish_1.count == 11 and main.hands.of(me) == null, "fresh fries in the serving tray")

	main.hands.request_interact("fridge")
	_check(main.hands.of(me).n == 8 and main.service.stock.raw_steak == 24 - 8, "8 raw steaks from the fridge")
	main.hands.request_interact("grill")
	main.hands.request_interact("grill")
	_check(st.grill.state == "cooking" and st.grill.count == 8, "8 steaks on the grill at once")
	st.grill.timer = 99.0
	await process_frame
	await process_frame
	main.hands.request_interact("grill")
	_check(main.hands.of(me).t == "steaks" and main.hands.of(me).n == 8, "took 8 cooked steaks")
	main.hands.request_interact("dish_0")
	_check(st.dish_0.count == 11 and main.hands.of(me) == null, "refilled the steak dish")

	var stock_before: int = main.service.stock.raw_steak
	main.service.request_order({"raw_steak": 1})
	_check(main.service.delivery_eta("raw_steak") > 0, "ordered steaks")
	main.service.deliveries[0][1] = 0.01
	await create_timer(0.1).timeout
	_check(st.dolly.crates.size() == 1 and main.service.stock.raw_steak == stock_before, "delivery on the flat trolley")
	main.hands.request_interact("dolly")
	main.hands.request_interact("fridge")
	main.hands.request_let_go()
	_check(main.service.stock.raw_steak == stock_before + 24, "delivery put away in the fridge")

	main.hands.request_interact("freezer")
	main.hands.request_interact("fryer")
	main.hands.request_interact("fryer")
	st.fryer.timer = 99.0
	await process_frame
	await process_frame
	st.fryer.timer = 99.0
	await process_frame
	await process_frame
	_check(st.fryer.state == "burnt", "fries burn if left too long")
	main.hands.request_interact("fryer")
	main.hands.request_interact("bin")
	_check(main.hands.of(me) == null and main.service.wasted == 8, "burnt fries in the bin")

	# Overtime: when the service clock runs out, waiting and unspawned kids count as missed.
	var waiting: int = main.kids.queue.size()
	var unspawned: int = main.service.rules().kids - main.service.spawned
	var missed_before: int = main.service.missed
	main.service.elapsed = main.service.rules().time
	await process_frame
	await process_frame
	_check(main.service.closing and main.kids.queue.is_empty(), "service ends when time runs out")
	main.service.finish()
	_check(main.service.missed == missed_before + waiting + unspawned, "kids not fed by the end count as missed (%d waiting, %d not arrived)" % [waiting, unspawned])
	_check(main.service.stars == 0, "no stars with 1 kid served")

	await _pizza_day(me, st)
	_trolley(me, st)
	await _hachis_day(me, st)
	await _surprises(me, st)
	_weeks()

	print("ALL OK" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures > 0 else 0)


## Shop, make a pizza, bake it, cut it, serve the slices.
func _pizza_day(me: int, st: Dictionary) -> void:
	main.service.start(PIZZA_DAY)
	_check(main.service.foods() == ["steak", "pizza", "bread"] and st.prep_board.used_today(), "pizza day: steak, pizza and bread")
	main.hands.request_interact("pantry")
	_check(main.hands.of(me) == null, "no flour yet: it has to be bought")
	main.service.request_order({"flour": 1, "sauce": 1, "cheese": 1})
	_check(main.service.deliveries.size() == 3, "ordered flour, sauce and cheese")
	for delivery in main.service.deliveries:
		delivery[1] = 0.01
	await create_timer(0.1).timeout
	main.hands.request_interact("dolly")
	main.hands.request_interact("fridge")
	main.hands.request_interact("pantry")
	main.hands.request_let_go()
	main.hands.request_interact("pantry", "flour")
	main.hands.request_interact("pantry", "sauce")
	_check(main.hands.of(me).t == "sauce" and main.service.stock.flour == 24, "the sauce is taken in exchange for the flour")
	main.hands.request_interact("prep_board")
	_check(st.prep_board.state == "idle", "no sauce without dough")
	main.hands.request_interact("pantry", "sauce")
	_check(main.hands.of(me) == null, "and put back")
	main.hands.request_interact("pantry", "flour")
	main.hands.request_interact("prep_board")
	main.hands.request_interact("pantry", "sauce")
	main.hands.request_interact("prep_board")
	main.hands.give(me, {"t": "grated_cheese", "n": 8})
	main.hands.request_interact("prep_board")
	_check(st.prep_board.state == "raw", "dough, sauce, cheese: the pizza is ready to bake")
	main.hands.request_interact("prep_board")
	main.hands.request_interact("oven")
	main.hands.request_interact("oven")
	_check(st.oven.state == "cooking", "pizza in the oven")
	st.oven.timer = 99.0
	await process_frame
	await process_frame
	main.hands.request_interact("oven")
	main.hands.request_interact("dish_0")
	_check(main.hands.of(me).t == "baked_pizza", "a whole pizza can't be served")
	main.hands.request_interact("prep_board")
	st.prep_board.timer = 99.0
	await process_frame
	await process_frame
	main.hands.request_interact("prep_board")
	main.hands.request_interact("dish_0")
	_check(st.dish_0.count == 12 and main.hands.of(me) == null, "8 slices in the dish")


## As if everything had been bought and put away.
func _fill_stock() -> void:
	for good: String in main.service.goods():
		main.service.stock[good] = 24


## The trolley: load desserts, push, fill the display.
func _trolley(me: int, st: Dictionary) -> void:
	_fill_stock()
	main.hands.request_interact("cart")
	_check(main.hands.pushes_cart(me), "pushing the trolley")
	main.hands.request_interact("bin")
	_check(main.hands.pushes_cart(me), "the trolley doesn't go in the bin")
	main.hands.request_interact("dessert_fridge")
	_check(st.cart.carried.apples == 16 and main.service.stock.apples == 8, "16 apples on the trolley")
	main.hands.request_interact("cold_1")
	_check(st.cold_1.count == 16 and st.cart.carried.apples == 0, "dessert display full")
	main.hands.request_let_go()
	_check(main.hands.of(me) == null, "let go of the trolley")


## Second week: a hachis from cooked steaks, purée and grated cheese.
func _hachis_day(me: int, st: Dictionary) -> void:
	main.service.start(HACHIS_DAY)
	_check(main.service.foods() == ["hachis", "tomato_pasta", "bread"], "second week, other menus")
	for part: String in ["steaks", "mash", "grated_cheese"]:
		main.hands.give(me, {"t": part, "n": 8})
		main.hands.request_interact("prep_board")
	main.hands.request_interact("prep_board")
	_check(main.hands.of(me).t == "raw_hachis", "hachis ready to bake")
	main.hands.request_interact("oven")
	main.hands.request_interact("oven")
	st.oven.timer = 99.0
	await process_frame
	await process_frame
	main.hands.request_interact("oven")
	main.hands.request_interact("dish_0")
	_check(st.dish_0.count >= 8 and main.hands.of(me) == null, "8 helpings of hachis in the dish")


## Allergies, the broom, the medikit, a second plate and a power cut.
func _surprises(me: int, st: Dictionary) -> void:
	main.service.start(STEAK_DAY)
	main.service._spawn_in = 9999.0
	main.kids.spawn(200.0, ["steak"], {"trait": "", "allergy": "beans", "choice": ["fries", "beans"]})
	var kid = main.kids.queue[0]
	await _wait_until(func(): return main.kids.front() == kid and kid.glass_no > 0)
	main.hands.request_interact("pass")
	main.hands.request_interact("plates")
	main.hands.request_interact("dish_0")
	main.hands.request_interact("dish_2")
	main.hands.request_interact("pass")
	_check(main.service.served == 0 and main.hands.of(me) != null, "an allergic kid refuses the beans")
	main.hands.request_interact("bin")
	_check(main.hands.of(me).on.is_empty(), "the wrong meal goes in the bin")
	main.hands.request_interact("dish_0")
	main.hands.request_interact("dish_1")
	main.hands.request_interact("pass")
	_check(main.service.served == 1 and kid.meal == ["steak", "fries"], "fries are fine")
	await _until(kid, "eating")

	kid.hurts_in = 5.0
	kid._wait = 0.0
	await _until(kid, "hurt")
	main.hands.request_heal(kid.kid_id)
	_check(kid.state == "hurt", "no plaster without the medikit")
	main.hands.request_interact("medikit")
	main.hands.request_heal(kid.kid_id)
	_check(kid.state == "eating" and kid.has_plaster, "a plaster, and the kid eats again")
	main.hands.request_interact("medikit")
	_check(main.hands.of(me) == null and st.medikit.count == 1, "medikit back on its hook")

	kid.character = "hungry"
	kid._wait = 0.0
	await _until(kid, "queue")
	_check(kid.keeps_plate and kid.wants == ["steak"] and main.kids.queue.has(kid), "a hungry kid comes back with the same plate")

	var mess: int = main.messes.add(Vector3(0, 0, -6))
	main.messes.request_sweep(mess)
	_check(main.messes.all.has(mess), "no sweeping without the broom")
	main.hands.request_interact("broom")
	main.messes.request_sweep(mess)
	_check(main.messes.all.is_empty(), "swept")
	main.hands.request_interact("broom")

	st.grill.start_batch("raw_steak", 8)
	main.service.cut_power()
	var before: float = st.grill.timer
	await create_timer(0.3).timeout
	_check(st.grill.timer == before, "the grill stops without power")
	for i in Config.LEVERS:
		main.hands.request_interact("breaker")
	_check(main.service.powered, "all levers up: the power is back")
	await create_timer(0.3).timeout
	_check(st.grill.timer > before, "and the grill goes on")


func _wait_until(done: Callable) -> void:
	var waited := 0.0
	while not done.call() and waited < 20.0:
		await create_timer(0.1).timeout
		waited += 0.1


func _weeks() -> void:
	var first := Calendar.day(MONDAY)
	_check(Menu.goods(first) == ["raw_steak", "raw_fries", "raw_beans", "yogurt"], "the first Monday: steak with fries or beans")
	_check(not "oven" in Config.machines_at(Config.ALL_MACHINES - 1) and "oven" in Config.machines_at(Config.ALL_MACHINES), "the oven comes last")
	_check(not "peeler" in Config.machines_at(Config.CUTTING - 1) and "peeler" in Config.machines_at(Config.CUTTING), "the peeler comes with the cutter")
	_check(not "raw_potatoes" in Menu.goods(Calendar.day(1)), "frozen fries only on the first days")
	_check(Calendar.day(Config.MENUS.size() * 5).title == first.title, "the weeks take turns")
	var next := Calendar.day(5)
	_check(next.day == "Lundi" and next.week == 2 and next.kids > first.kids and next.patience < first.patience, "after Friday comes a harder Monday")


## Waits for a kid to reach a state.
func _until(kid: Node3D, state: String) -> void:
	var waited := 0.0
	while kid.state != state and waited < 20.0:
		await create_timer(0.1).timeout
		waited += 0.1


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

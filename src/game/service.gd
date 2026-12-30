extends Node
## One lunch service: the clock, the money, the stock, deliveries and stars.
## The host's copy is the true one; friends get it in snapshots 15 times a second.

signal began  # a service starts, in every game
signal opened  # the first kid comes, in every game
signal power_changed(on: bool)  # in every game
signal strike_changed  # the same: it starts, or it ends
signal rang  # the same: cooks had time to clean, they can end the day
signal unboxed  # the same: the new machine is out of its box

const Config = preload("res://src/game/config.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Menu = preload("res://src/game/menu.gd")
const Steps = preload("res://src/game/steps.gd")
const Gifts = preload("res://src/game/gifts.gd")
const Items = preload("res://src/game/items.gd")
const BurgerTray = preload("res://src/game/burger_tray.gd")
const Characters = preload("res://src/game/characters.gd")
## What the host sends to friends, besides the stations, the kids and the hands.
const GROUPS := [[1, 1, 2], [1, 2, 2, 3], [2, 2, 3, 4]]  # how many kids come together: the first days, the first week, then
const FIRST_DAYS := 3
const CROWD := 4
const GROUP_GAP := Vector2(1.5, 3.0)  # seconds between two of the same group
const LINE := 3  # nobody else comes while that many wait, plus one for each cook and each week
const SNAPSHOT_MAX := 1 << 18  # bytes, once unpacked
const PACKET_MAX := 1300  # bytes: more would be cut in two on the way
const SHARED := ["kids_left", "difficulty", "alone", "owned", "boxed", "recipes", "level", "runs", "started", "over", "elapsed", "first_kid_in", "served", "seconds", "missed", "mistakes", "extras",
	"preparing", "closing", "bell_rang", "stars", "earned", "clean", "gift", "takings", "stock", "deliveries", "powered", "strike", "striking"]

var game: Node
var level := 0:
	set(value):
		if value != level:
			level = value
			make_rules()
			show_season()
## A number in Config.DIFFICULTIES.
var difficulty := Config.NORMAL:
	set(value):
		if value != difficulty:
			difficulty = value
			make_rules()
## Is there a single cook? Known for good once the day starts.
var alone := false:
	set(value):
		if value != alone:
			alone = value
			make_rules()
## Which of Config.MACHINES there are. The last one may still be in its box.
var owned := []:
	set(value):
		if value != owned:
			owned = value
			_count_machines()
			make_rules()
## The recipes that were won, dish -> day. null: all of them.
var recipes = {}:
	set(value):
		if value != recipes:
			recipes = value
			make_rules()
var boxed := false:
	set(value):
		if value != boxed:
			boxed = value
			_count_machines()
			if not value and started:
				unboxed.emit()
var runs := 0  # goes up each time a service starts, even in the middle of another one
var started := false
## Before the day starts: no clock, no kids and nothing to cook, cooks build and shop. They start it together.
var preparing := false
var closing := false  # nobody is left to serve: the clock is stopped, cooks clean…
## …then the bell rings, and they stay for as long as they like: the day ends once they all say so.
var bell_rang := false:
	set(value):
		if value != bell_rang:
			bell_rang = value
			if value:
				rang.emit()
var over := false
var elapsed := 0.0
## Seconds left to cook before the first kid, shown on everyone's HUD. The clock of the day only runs after that.
var first_kid_in := 0.0:
	set(value):
		var comes := first_kid_in > 0.0 and value <= 0.0 and started and not preparing
		first_kid_in = value
		if comes:
			opened.emit()
var served := 0
var seconds := 0  # second plates that were right
var missed := 0
var mistakes := 0  # kids sent off with a wrong or empty plate
var extras := 0  # starters and desserts taken
var gift := []  # what the day brought once it was over, see gifts.gd
var stars := 0
var takings := 0  # what kids paid today: all of it goes to the savings
var clean := 0  # money for a clean dining hall
var earned := 0  # what the day added to the savings
var stock := Menu.start_stock()
var deliveries: Array = []  # [good, seconds left, how many]
var machines: Array = Config.FIRST_MACHINES  # those out of their box
var powered := true:  # false during a power cut
	set(value):
		if value != powered:
			powered = value
			power_changed.emit(value)
## What kids went on strike for today, "" when they did not. It stays on the menu.
var strike := "":
	set(value):
		if value != strike:
			strike = value
			make_rules()
var striking := false:  # they still wait for it
	set(value):
		if value != striking:
			striking = value
			strike_changed.emit()
var _rules := Calendar.day(0, 0, [], {})

# Host only.
var all_machines := false  # whatever the stars, and with nothing left from the day before (for the tests)
var fast := false  # the first kid comes at once
var surprises := true  # false: no characters, allergies, power cuts… (for the tests)
var spawned := 0
var kids_left := 0  # those who still have to eat, in line or on their way
var _spawn_in := 0.0
var _group := 0  # how many more kids come right behind the last one
var _snapshot_in := 0.0
var _cuts: Array = []  # when the power will go off today
var _breaks: Array = []  # when a machine will break down today
var _strike_at := INF
var _firsts: Array = []  # of Steps.WHEN_FIRST, those that are new today
var _has_met := false  # did what is new today happen?
var _tidy_for := 0.0  # seconds since the last kid is out, and since nobody waits any more
var _closed_for := 0.0


func _count_machines() -> void:
	var before := machines
	machines = Config.FIRST_MACHINES + (owned.slice(0, -1) if boxed else owned)
	if game != null and game.layout != null:
		game.layout.welcome(machines.filter(func(kind): return not kind in before))


func show_season() -> void:
	Seasons.change(get_tree(), Calendar.season())


## Again when the school has grown.
func make_rules() -> void:
	_rules = Calendar.day(level, game.layout.school if game != null and game.layout != null else 0, owned, recipes, difficulty, alone)
	if strike != "":
		_rules = Calendar.on_strike(_rules, strike)
	BurgerTray.with_cheese = "cheese" in goods() or not "burger" in foods()


## Everything about the current day (see calendar.gd).
func rules() -> Dictionary:
	return _rules


## What the difficulty changes.
func pace() -> Dictionary:
	return Config.DIFFICULTIES[difficulty]


## What the big dishes hold today, main dishes first.
func foods() -> Array:
	return Menu.foods(_rules)


## Those, the starter ("" = none) and the desserts.
func all_foods() -> Array:
	return Menu.foods(_rules) + Menu.cold(_rules)


## What today's menu is made from.
func goods() -> Array:
	return Menu.goods(_rules)


## The same without the fruits that nobody bought.
func goods_in_sight() -> Array:
	var is_there := func(good): return stock[good] > 0 or on_the_way(good) > 0
	var has_fruit: bool = Menu.FRUITS.keys().any(is_there)
	return goods().filter(func(good): return not Menu.FRUITS.has(good) or (is_there.call(good) if has_fruit else good == "apples"))


func is_picnic() -> bool:
	return _rules.picnic and surprises


## Can this machine run?
func has_power(kind: String) -> bool:
	return powered or not Config.model(kind) in Config.ELECTRIC


func time_left() -> float:
	return maxf(0.0, rules().time - elapsed)


## Can kids still be served?
func is_serving() -> bool:
	return started and not closing


# --- Host: the service ---

func start(index: int) -> void:
	started = false
	if all_machines:  # they need all the room there is
		game.layout.kitchen = Config.KITCHENS.size() - 1
	difficulty = game.progress.difficulty
	alone = _is_alone()
	owned = next_owned()
	recipes = next_recipes()
	boxed = has_new_machine() and not fast
	level = maxi(index, 0)
	striking = false
	strike = ""
	game.kids.reset()
	game.hands.reset()
	game.messes.reset()
	game.robots.reset()
	game.inspector.reset()
	game.throws.reset()
	takings = 0
	stock = Menu.start_stock()
	if not all_machines:
		for good: String in stock:  # some goods of older versions are no longer sold
			stock[good] = game.progress.stock.get(good, 0)
	for station in game.stations.values():
		station.reset()
	deliveries.clear()
	served = 0
	seconds = 0
	missed = 0
	mistakes = 0
	extras = 0
	stars = 0
	earned = 0
	clean = 0
	gift = []
	elapsed = 0.0
	spawned = 0
	first_kid_in = 0.0
	closing = false
	bell_rang = false
	powered = true
	_plan_day()
	over = false
	started = true
	preparing = not fast
	runs += 1
	began.emit()


func _is_alone() -> bool:
	return game.network.players.size() <= 1


## When things will happen.
func _plan_day() -> void:
	_firsts = Steps.firsts(level, game.progress.known, not Calendar.strike_options(level, owned, recipes).is_empty())
	_group = _pick_group(rules().kids) - 1 if surprises else 0
	_spawn_in = 0.2 if fast else _time_to_cook()
	_cuts = _plan("power")
	_breaks = _plan("breaks")
	_strike_at = rules().kids * rules().every * randf_range(0.25, 0.5) if happens("strike") and (is_new("strike") or "strike" in game.progress.known and randf() < Config.STRIKE_CHANCE * often("strike")) else INF
	_has_met = false
	game.inspector.plan()


## Seconds before the first kid.
func _time_to_cook() -> float:
	var most: float = Config.FIRST_KID * pace().every
	return maxf(most * Config.ALONE.every + Config.TO_COOK, Config.ALONE.to_cook) if alone else most + Config.TO_COOK


## Another day is being chosen: this one is given up.
func stop() -> void:
	started = false
	preparing = false
	closing = false
	bell_rang = false
	over = false
	striking = false
	powered = true
	deliveries.clear()
	game.inspector.reset()
	game.kids.reset()
	game.hands.reset()


## The day starts: time to cook, then the kids come. A new machine nobody unpacked still waits in its box.
func open_doors() -> void:
	preparing = false
	first_kid_in = _spawn_in
	if is_picnic():
		game.network.announce("Pique-nique")


func tick(delta: float) -> void:
	if started:
		if preparing and alone != _is_alone():  # a friend came, or left
			alone = _is_alone()
			_plan_day()
		_tick_deliveries(delta)
		if not preparing and not closing:
			if striking:
				delta *= Config.STRIKE_CLOCK
			if first_kid_in <= 0.0:
				elapsed += delta
			_tick_kids(delta)
			_tick_power()
			_tick_breaks()
			_tick_strike()
		elif closing and not bell_rang:
			_tick_tidying(delta)
		game.inspector.tick(delta)
	if game.network.online:
		_snapshot_in -= delta
		if _snapshot_in <= 0.0:
			_snapshot_in = Config.SNAPSHOT_EVERY
			_send(_make_snapshot())


## The machines of the day to come.
func next_owned() -> Array:
	return Config.MACHINES.keys() if all_machines else game.progress.next_owned()


## The recipes of the day to come.
func next_recipes() -> Variant:
	return null if all_machines else game.progress.recipes.duplicate()


## With the day that is about to start.
func brings_machine() -> bool:
	return not all_machines and game.progress.coming != ""


func has_new_machine() -> bool:  # not the one bought today, which comes tomorrow
	return not all_machines and game.progress.coming != "" and game.progress.coming in owned


func new_machine() -> String:
	return owned[-1]


## The new machine goes to the inventory.
func open_box() -> void:
	game.stations.big_box.state = "idle"
	game.stations.truck.carton = false
	game.stations.truck.refresh()
	game.layout.put_away(new_machine())
	boxed = false
	game.layout.save()


## A kid got a plate. `share`: how right it is (kid.how_right). A wrong one pays less, and does not
## count for the stars. A second plate is paid, but it is the same kid. Returns what was earned.
func meal_served(kid: Node3D, share := 1.0) -> int:
	var is_right := share == 1.0
	if not is_right:
		mistakes += 1
	elif kid.had_seconds:
		seconds += 1
	else:
		served += 1
	var paid := floori(Config.MEAL_PRICE * share)
	if is_right and kid.character == Characters.POLITE:
		paid += Config.TIP
	takings += paid
	kid.paid = paid
	kid.was_right = is_right
	game.kids.go_eat(kid, is_right)
	return paid


## A kid fell with it: as if they had not been served yet.
func meal_lost(kid: Node3D) -> void:
	if not kid.was_right:
		mistakes -= 1
	elif kid.had_seconds:
		seconds -= 1
	else:
		served -= 1
	takings -= kid.paid
	game.network.announce("Plateau renversé · -%d %s" % [kid.paid, Config.COIN])


## A cook put a plaster on.
func kid_healed() -> void:
	takings += Config.TIP


## A kid found the charm in the galette.
func kid_crowned() -> void:
	takings += Config.TIP
	game.network.announce("Fève trouvée")


## A kid is done eating, with nothing dirty around the table.
func ate_at_clean_table() -> void:
	clean += Config.CLEAN_TABLE
	takings += Config.CLEAN_TABLE


## Nobody came with the medikit.
func hurt_kid_left() -> void:
	takings -= Config.MEAL_PRICE
	game.network.announce("Infirmerie · -%d %s" % [Config.MEAL_PRICE, Config.COIN])


## A kid took a starter or a dessert.
func extra_taken() -> void:
	extras += 1
	takings += Config.EXTRA_PRICE


## A fed kid found nowhere to sit.
func pay_back_meal() -> void:
	takings -= Config.MEAL_PRICE
	game.network.announce("Plus de place · -%d %s" % [Config.MEAL_PRICE, Config.COIN])


## The last kid is gone from the line, or time is up. The others finish their meal, and cooks can clean.
func close() -> void:
	closing = true
	game.everyone.ask()  # they may end the day from now on, even while kids eat
	_tidy_for = 0.0
	_closed_for = 0.0
	striking = false
	_strike_at = INF
	powered = true
	_cuts.clear()
	_breaks.clear()
	game.network.announce("Service terminé")


func _tick_tidying(delta: float) -> void:
	_closed_for += delta
	if game.kids.is_empty():
		_tidy_for += delta
	if fast or _tidy_for >= Config.TIDY_TIME or _closed_for >= Config.TIDY_MAX:
		bell_rang = true


func finish() -> void:
	if boxed:
		open_box()
	game.inspector.conclude()
	game.inspector.is_here = false
	if served > 0:
		var bonus := maxi(0, Config.CLEAN_HALL - Config.DIRT_COST * game.kids.dirt())
		clean += bonus
		takings += bonus
	started = false
	closing = false
	bell_rang = false
	preparing = false
	powered = true
	over = true
	stars = rules().stars.filter(func(need): return served >= need).size()
	earned = maxi(0, takings) + stars * Config.STAR_PRIZE
	var is_first: bool = stars > 0 and game.progress.best.get(level, 0) == 0
	game.progress.shelves = game.stations.pantry.layout_of()
	game.progress.record(level, stars, earned, owned, Steps.dishes(level, owned, recipes) + (["toilets"] if level >= Config.FROM_DAY.toilets else []) + (["inspector"] if game.inspector.grade >= 0 else []) + (["strike"] if strike != "" else []), _left())
	if is_first:
		gift = Gifts.next(game.progress, level, next_owned())
	if not gift.is_empty():
		game.progress.win(gift, level)
		gift = game.layout.gift_here(gift)
	game.layout.unpack(game.progress.new_decor())


## What the next day finds: the food put away, and what was still on its way, in crates or raw in the kitchen.
func _left() -> Dictionary:
	var out := {}
	for good: String in stock:
		var n: int = stock[good] + on_the_way(good) + game.robots.saver().holds(good)
		for hand: Dictionary in game.hands.held.values() + game.hands.drops.values().map(func(drop): return drop.h):
			if hand.t == good and not hand.get("fresh", false):
				n += hand.n
		if n > 0:
			out[good] = n
	return out


func _tick_deliveries(delta: float) -> void:
	var arrived := []
	for d in deliveries.duplicate():
		d[1] -= delta
		if d[1] <= 0.0:
			deliveries.erase(d)
			var left: int = d[2]
			while left > 0:
				var n := mini(left, Menu.in_a_crate(d[0]))
				arrived.append([d[0], n])
				left -= n
	if not arrived.is_empty():
		game.stations.truck.deliver(arrived)


func _tick_kids(delta: float) -> void:
	kids_left = rules().kids - spawned + game.kids.waiting().size()
	_spawn_in -= delta
	first_kid_in = maxf(0.0, _spawn_in) if spawned == 0 else 0.0
	if spawned < rules().kids and _spawn_in <= 0.0 and game.kids.waiting().size() < _longest_line():
		_spawn_in = _next_gap()
		spawned += 1
		if surprises:
			var who := Characters.pick(rules(), level, 1.0 if is_due("allergies") else Config.ALLERGY_CHANCE * often("allergies"))
			if who.allergy != "":
				met("allergies")
			game.kids.spawn(rules().patience, who.wants, who)
		else:
			game.kids.spawn(rules().patience, Menu.pick(rules()))
	for kid in game.kids.waiting():
		if kid.patience_left <= 0.0:
			game.network.announce("Parti sans manger" if not kid.had_seconds else "Parti sans son rab")
			_send_away_hungry(kid)
	if spawned >= rules().kids and game.kids.waiting().is_empty():
		close()
	elif time_left() <= 0.0:
		# Time is up: whoever was not fed goes back to class hungry.
		missed += maxi(0, rules().kids - spawned)
		for kid in game.kids.waiting():
			_send_away_hungry(kid)
		close()


func _longest_line() -> int:
	return LINE + pace().line + game.network.players.size() + int(level / float(Config.DAYS.size()))


## Kids come alone or a few together, with quiet moments in between. On average, one
## every `rules().every` seconds.
func _next_gap() -> float:
	if not surprises:
		return rules().every
	if _group > 0:
		_group -= 1
		return randf_range(GROUP_GAP.x, GROUP_GAP.y) * (0.4 if _needs_line() else 1.0)
	_group = _pick_group(rules().kids - spawned - 1) - 1
	return rules().every * (_group + 1) * randf_range(0.55, 1.45) - _group * (GROUP_GAP.x + GROUP_GAP.y) / 2.0


## What is new today only happens in a line: with quick cooks, there would be none.
func _needs_line() -> bool:
	return is_due("fights") or is_due("strike")


func _pick_group(left: int) -> int:
	if left > 0 and _needs_line():
		return mini(left, CROWD)
	var usual: Array = GROUPS[0 if level < FIRST_DAYS or pace().calm else 1 if level < Config.DAYS.size() else 2]
	var fitting := usual.filter(func(n): return n <= left)
	return fitting.pick_random() if not fitting.is_empty() else 1


func _send_away_hungry(kid: Node3D) -> void:
	if not kid.had_seconds:
		missed += 1
	game.kids.leave_hungry(kid)


# --- Power cuts and breakdowns (host) ---

## When `what` happens today: once, or twice once cooks are used to it, while kids are there.
func _plan(what: String) -> Array:
	if not happens(what) or randf() > often(what):
		return []
	var n: int = how_many(what)
	return range(n).map(func(i): return rules().kids * rules().every * (i + randf_range(0.2, 0.8)) / n)


func _tick_power() -> void:
	if powered and not striking and not _cuts.is_empty() and elapsed >= _cuts[0]:
		_cuts.pop_front()
		cut_power()


func cut_power() -> void:
	powered = false
	game.stations.breaker.trip()
	game.network.announce("Coupure de courant")


## One trouble at a time: it waits for the power to be back, and for the last machine to be repaired.
func _tick_breaks() -> void:
	if _breaks.is_empty() or elapsed < _breaks[0] or not powered or striking:
		return
	var machines := Steps.used_on(level, owned, recipes).filter(func(kind): return kind in Config.BREAKABLE)
	if game.layout.washer() == "dishwasher":
		machines.append("dishwasher")
	machines += Config.MORE_MACHINES.filter(func(kind): return Config.model(kind) in machines and game.layout.owns(kind))
	if machines.any(func(kind): return game.stations[kind].broken > 0):
		return
	machines = machines.filter(func(kind): return not game.layout.is_away(kind) and not game.stations[kind].is_burnt())
	if machines.is_empty():
		return
	_breaks.pop_front()
	break_down(machines.pick_random())


func break_down(kind: String) -> void:
	game.stations[kind].break_down()
	game.network.announce("En panne · " + game.layout.NAMES[kind])


## All the levers are up again.
func restore_power() -> void:
	powered = true


# --- Strike (host) ---

## It waits for some kids in line, and for the other troubles to be over.
func _tick_strike() -> void:
	if striking:
		if _served_out(strike) >= Config.STRIKE_READY:
			end_strike()
	elif strike == "" and elapsed >= _strike_at and powered and game.kids.queue.size() >= 2 and game.kids.fight.is_empty() \
			and not game.stations.values().any(func(station): return station.broken_turns() > 0):
		var options := Calendar.strike_options(level, owned, recipes).filter(func(food): return _served_out(food) < Config.STRIKE_READY)
		if options.is_empty():
			if not is_due("strike"):
				_strike_at = INF
		else:
			start_strike(options.pick_random())


func _dishes() -> Array:
	return range(Config.dishes_max(owned)).map(func(i): return game.stations["dish_%d" % i])


## How many helpings of a food are on the counter, in one dish or several.
func _served_out(food: String) -> int:
	return _dishes().reduce(func(sum, dish): return sum + (dish.count if dish.food() == food else 0), 0)


## The vegetables are lost, and what they ask for finds an empty dish.
func start_strike(food: String) -> void:
	strike = food
	met("strike")
	var today := foods()
	for dish: Node3D in _dishes():
		if not dish.food() in today:
			dish.count = 0
	if _served_out(food) == 0 and _dishes().all(func(dish): return dish.count > 0):
		var twice := _dishes().filter(func(dish): return _dishes().filter(func(other): return other.food() == dish.food()).size() > 1)
		twice.sort_custom(func(a, b): return a.count < b.count)
		if not twice.is_empty():
			twice[0].count = 0
	if rules().starter == "":
		game.stations.cold_0.count = 0
	striking = true
	game.kids.go_on_strike()
	game.network.announce("Grève · " + Menu.FOODS[food].menu)


func end_strike() -> void:
	striking = false
	game.network.announce("Fin de la grève")


# --- Orders ---

## Seconds before the next `good` arrives, or -1 if none is on its way.
func delivery_eta(good: String) -> float:
	for d in deliveries:
		if d[0] == good:
			return d[1]
	return -1.0


## How many of `good` are still in crates.
func in_crates(good: String) -> int:
	var n := 0
	if not game.is_loaded:
		return n
	for crate: Array in game.stations.truck.all_crates() + game.stations.drop_off.crates + Items.CARTS.reduce(func(some, cart): return some + game.stations[cart].all_crates(), []):
		if crate[0] == good:
			n += crate[1]
	for hand: Dictionary in game.hands.held.values() + game.hands.drops.values().map(func(drop): return drop.h):
		if hand.t == "crate" and hand.good == good:
			n += hand.n
	return n + game.robots.in_crates(good)


## How many of `good` were ordered and are not put away yet.
func on_the_way(good: String) -> int:
	var n := in_crates(good)
	for d in deliveries:
		if d[0] == good:
			n += d[2]
	return n


func how_many(what: String) -> int:
	return 1 if pace().calm or often(what) < 1.0 or level < Config.FROM_DAY[what] + Config.TWICE_AFTER else 2


## Does this happen yet? See FROM_DAY in config.gd.
func happens(what: String) -> bool:
	return surprises and level >= Config.FROM_DAY[what]


## Is this its first day?
func is_new(what: String) -> bool:
	return what in _firsts if what in Steps.WHEN_FIRST else level == Config.FROM_DAY[what]


## Is it still to happen, on its first day? A few kids come before.
func is_due(what: String) -> bool:
	return surprises and is_new(what) and not _has_met and spawned >= 3


func met(what: String) -> void:
	if is_new(what):
		_has_met = true


## How often it happens today, 1 = as usual: less when something else is new.
func often(what: String) -> float:
	return 1.0 if is_new(what) else trouble() * (Config.QUIETER if Config.TROUBLES.any(is_new) else 1.0)


func trouble() -> float:
	return Config.ALONE.trouble if alone else 1.0


## How many trays' worth of `good` can still be ordered: the truck takes only so many at once, and the kitchen keeps only so many.
func room_in_truck(good: String) -> int:
	var n := 0
	for d in deliveries:
		if d[0] == good:
			n += d[2]
	var lot := float(Menu.lot(good, all_foods()))
	return maxi(0, mini(Config.TRAYS_MAX - ceili(n / lot), Config.STOCK_MAX - ceili((stock[good] + on_the_way(good)) / lot)))


## What the cooks own right now, with what kids paid today.
func money() -> int:
	return game.layout.savings() + maxi(0, takings)


## `boxes`: good -> how many trays' worth.
func request_order(boxes: Dictionary) -> void:
	_order.rpc_id(1, boxes)


@rpc("any_peer", "call_local", "reliable")
func _order(boxes: Dictionary) -> void:
	order(boxes)


## Host only. `boxes` may come from a friend's game: only what can be bought counts.
func order(boxes: Dictionary) -> void:
	var wanted := {}
	for good: String in goods():
		var n := clampi(int(boxes.get(good, 0)), 0, room_in_truck(good))
		if n > 0:
			wanted[good] = n
	if not is_serving() or wanted.is_empty():
		return
	for good: String in wanted:
		deliveries.append([good, Config.DELIVERY_TIME, wanted[good] * Menu.lot(good, all_foods())])


# --- Snapshots: host -> friends ---

func _make_snapshot() -> Dictionary:
	var shared := {}
	for key in SHARED:
		shared[key] = get(key)
	var stations := {}
	for kind in game.stations:
		stations[kind] = game.stations[kind].snapshot()
	return {"service": shared, "stations": stations, "kids": game.kids.snapshot(),
		"held": game.hands.held, "jobs": game.hands.jobs, "drops": game.hands.drops,
		"messes": game.messes.all, "spills": game.messes.spills, "flying": game.throws.flying, "carafes": game.kids.carafes, "robots": game.robots.snapshot(), "inspector": game.inspector.snapshot()}


## Packed small: over the internet, what fits in one packet arrives more surely.
## A full canteen does not fit: it goes in several, each of use without the others.
func _send(all: Dictionary) -> void:
	var packed := _pack(all)
	if packed.size() <= PACKET_MAX:
		_snapshot.rpc(packed)
		return
	_send_stations(all.stations)
	_snapshot.rpc(_pack({"kids": all.kids}))
	all.erase("stations")
	all.erase("kids")
	_snapshot.rpc(_pack(all))


func _send_stations(stations: Dictionary) -> void:
	var packed := _pack({"stations": stations})
	if packed.size() <= PACKET_MAX or stations.size() < 2:
		_snapshot.rpc(packed)
		return
	var halves := [{}, {}]
	for kind in stations:
		halves[0 if halves[0].size() < stations.size() / 2 else 1][kind] = stations[kind]
	for half in halves:
		_send_stations(half)


func _pack(what: Dictionary) -> PackedByteArray:
	return var_to_bytes(what).compress(FileAccess.COMPRESSION_DEFLATE)


@rpc("authority", "unreliable_ordered")
func _snapshot(packed: PackedByteArray) -> void:
	var s = bytes_to_var(packed.decompress_dynamic(SNAPSHOT_MAX, FileAccess.COMPRESSION_DEFLATE))
	if not s is Dictionary:
		return
	var before := runs
	if s.has("service"):
		for key in SHARED:
			set(key, s.service[key])
	for kind in s.get("stations", {}):
		game.stations[kind].apply_snapshot(s.stations[kind])
	if s.has("kids"):
		game.kids.apply_snapshot(s.kids)
	if not s.has("service"):
		return
	game.hands.held = s.held
	game.hands.jobs = s.jobs
	game.hands.drops = s.drops
	game.messes.all = s.messes
	game.messes.spills = s.spills
	game.throws.flying = s.flying
	game.kids.carafes = s.carafes
	game.robots.apply_snapshot(s.robots)
	game.inspector.apply_snapshot(s.inspector)
	if started and runs != before:
		began.emit()

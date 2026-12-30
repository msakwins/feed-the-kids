extends "res://src/stations/station.gd"
## Where pizzas, gratins and galettes are put together, one ingredient after
## the other, before the oven. What is round comes back here to be cut into
## slices, and so does the Christmas log. Burgers are finished here: the last thing is their top.

const Dishes = preload("res://src/art/dishes.gd")
const Burger = preload("res://src/art/burger.gd")
const Classics = preload("res://src/art/classics.gd")
const Market = preload("res://src/art/market.gd")
const Menu = preload("res://src/game/menu.gd")
const BurgerTray = preload("res://src/game/burger_tray.gd")
const Bits = preload("res://src/stations/bits.gd")
const FloatCard = preload("res://src/stations/float_card.gd")

const CARD_ABOVE := 0.5
const CUT_TIME := 2.6
const CUTS_FROM := 0.3  # seconds for a hand to be on the wheel
const CLOSE_TIME := 0.55  # for the tops of the burgers to come down
const FROM := 0.22  # from this high
const BOARD := Vector2(0.62, 0.66)
const DISH_AT := -0.06  # z of the dish: in front of the rolling pin
const RADIUS := 0.255  # of a pizza
const GRATIN := Vector2(0.52, 0.36)
const LOG_LONG := 0.5
const LOG_WIDE := 0.13
const BURGER := 0.07
## For each dish, in order: [ingredient, what to do with it, the text while it is missing]
const RECIPES := {
	"pizza": [["pizza_dough", "étaler la pâte"], ["sauce", "étaler la sauce tomate"], ["diced_ham", "mettre le jambon"], ["grated_cheese", "mettre le fromage"]],
	"lasagna": [["sheets", "poser les feuilles de lasagne"], ["ragu", "étaler la sauce bolognaise"], ["white_sauce", "étaler la sauce blanche"], ["cheese", "mettre le fromage"]],
	"hachis": [["steaks", "émietter la viande"], ["mash", "étaler la purée"], ["grated_cheese", "mettre le fromage"]],
	"dauphinois": [["peeled", "ranger les pommes de terre"], ["garlic", "ajouter l'ail"], ["cream", "verser la crème"], ["cheese", "mettre le fromage"]],
	"galette": [["pastry", "étaler la pâte"], ["frangipane", "étaler la frangipane"], ["pastry", "couvrir de pâte"], ["eggs", "mettre l'œuf"]],
	"croque": [["toast", "poser le pain"], ["ham", "poser le jambon"], ["grated_cheese", "ajouter pain et fromage"]],
	"quiche": [["pastry", "étaler la pâte"], ["diced_ham", "mettre le jambon"], ["eggs", "verser les œufs"], ["cream", "verser la crème"]],
	"tartiflette": [["peeled", "ranger les pommes de terre"], ["ham", "poser le jambon"], ["cheese", "mettre le fromage"]],
	"egg_mayo": [["salad", "poser la salade"], ["boiled_eggs", "poser les œufs"], ["mayo", "ajouter la mayonnaise"]],
	"tart": [["pastry", "étaler la pâte"], ["cut_apples", "ranger les pommes"], ["sugar", "ajouter le sucre"]],
	"mousse": [["melted_chocolate", "verser le chocolat"], ["eggs", "ajouter les œufs"], ["sugar", "ajouter le sucre"]],
}
## What is cut here: [the dish, what it becomes]
const CUTS := {"baked_pizza": ["pizza", "slices"], "baked_galette": ["galette", "galette_slices"], "raw_log": ["log", "log_slices"],
	"onions": ["onions", "cut_onions"], "peppers": ["peppers", "cut_peppers"], "tomatoes": ["tomatoes", "cut_tomatoes"], "raw_courgettes": ["raw_courgettes", "cut_courgettes"], "dough": ["dough", "raw_donuts"]}
## What is chopped with a knife -> how its pieces lie: [see heap in food.gd, their colour, how many in each of the four heaps].
const CHOPPED := {"onions": ["onion", Market.ONION, 24], "peppers": ["pepper", Market.PEPPER, 20], "tomatoes": ["tomato", Classics.CUT_TOMATO, 16], "raw_courgettes": ["courgette", Classics.COURGETTE, 20], "dough": []}
const CHOPS := 4  # as many heaps, from the left of the cook
const CHOP_APART := 0.125

const NO_OVEN := {"burger": "burgers", "egg_mayo": "egg_mayo", "mousse": "mousse"}  # the dish, what it becomes
const TAKE := {"burger": "prendre les burgers", "egg_mayo": "prendre les œufs mayonnaise", "mousse": "prendre les mousses"}

const SPRINKLED := ["grated_cheese", "steaks"]  # by hand, all over the dish
const WORKS := 0.9  # seconds at it
const SLANT := PI / 4.0  # what is round is cut along the right arm: from the right of the cook to the far left
const WHEEL_HANDLE := Vector3(0.0, 0.35, -0.93)  # the same for the wheel, whose z is the way it rolls: low, back toward the arm
const PIN := Vector3(0, 0.038, 0.265)  # where it lies: along the back of the board

const CUT_WORDS := {"baked_pizza": "couper la pizza", "baked_galette": "couper la galette", "raw_log": "couper la bûche",
	"onions": "couper les oignons", "peppers": "couper les poivrons", "tomatoes": "couper les tomates", "raw_courgettes": "couper les courgettes", "dough": "découper les beignets"}

var _dish := ""  # what is being made
var _step := 0  # how many of its ingredients are there…
var _amounts := []  # …and how much of each
var _in := []  # which ones, for burgers: they go in any order
var _made: Node3D
var _tops: Array[Node3D] = []  # of the burgers
var _cutter: Node3D
var _card: FloatCard  # what the dish needs
var _handle: Node3D  # of the wheel: always toward the cook
var _knife: Node3D
var _uncut: Array[Node3D] = []  # what is chopped, and under each its heap
var _heaps: Array[Node3D] = []
var _topping: Array[Node3D] = []  # what is sprinkled on it
var _falls: Bits  # out of a hand, on the dish
var _since := 9.0  # seconds since something was sprinkled here
var _by_me := true  # who cuts: this game's cook, or a friend
var _was_there := false
var _press := 0.0  # squash of the dish when something is put on it


## The dishes of the day that are made here.
func today() -> Array:
	return _menu().filter(func(food): return RECIPES.has(food) or food == "burger")


func _menu() -> Array:
	return game.service.all_foods()


func used_today() -> bool:
	return "oven" in game.service.machines or not today().is_empty() or game.service.goods().any(func(good): return CUTS.has(good)) or _menu().any(func(food): return food in ["log", "donuts"])


func refresh() -> void:
	super()
	if game.is_loaded and visible != _was_there:
		_was_there = visible
		game.worktop.settle(kind)
		game.canteen.list_spots()


func reset() -> void:
	_dish = ""
	_step = 0
	_amounts = []
	_in = []
	super()


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	from_crates = Config.BATCH


func prompt(hand) -> String:
	match state:
		"raw":
			return "E : prendre le plat" if hand == null else ""
		"open":
			return BurgerTray.words_to_close(_tray()) if hand == null else BurgerTray.words(hand, _tray()) if _completes(hand) else ""
		"closing":
			return ""
		"sliced":
			return "E : " + TAKE.get(_dish, "prendre les parts") if hand == null else ""
	if _is_cut(hand):
		return "E : " + CUT_WORDS[hand.t] if state == "idle" else "Planche occupée"
	var dish := _dish_for(hand)
	if dish == "burger":
		return BurgerTray.words(hand, {"n": Config.BATCH} if _in.is_empty() else _tray())
	if _missing(hand) >= 0:
		return "E : " + RECIPES[_dish][_missing(hand)][1] + _how_much(_amounts[_missing(hand)] + hand.n)
	if dish != "":
		return "E : " + RECIPES[dish][_step][1] + _how_much(hand.n)
	if Items.is_type(hand, "ham") and state == "making" and RECIPES.has(_dish) and (RECIPES[_dish][_step][0] == "diced_ham" or _step == 1 and RECIPES[_dish][0][0] == "pastry" and "quiche" in today()):
		return "Jambon à couper"
	if state != "making":
		return ""
	if hand == null and _dish == "burger":
		return "E : prendre " + Items.NAMES.burger_tray
	if Items.is_type(hand, "cheese") and (not "grated_cheese" in _in if _dish == "burger" else RECIPES[_dish][_step][0] == "grated_cheese"):
		return "Fromage à couper"
	return "%s · %d / %d" % [Menu.FOODS[_dish].menu, _step, BurgerTray.all().size() if _dish == "burger" else RECIPES[_dish].size()]


## A dish takes a whole batch of everything; with less, it makes fewer helpings, unless the rest comes before the last ingredient.
func _how_much(n: int) -> String:
	return " · %d / %d" % [n, Config.BATCH] if n < Config.BATCH else ""


## Which of the ingredients that are there what is held is the rest of, -1 = none.
func _missing(hand) -> int:
	if state != "making" or hand == null or not RECIPES.has(_dish) or RECIPES[_dish][_step][0] == hand.t:
		return -1
	return range(_step).find_custom(func(i): return RECIPES[_dish][i][0] == hand.t and _amounts[i] < Config.BATCH)


func _use(peer: int, hand) -> void:
	match state:
		"open":
			if hand == null:
				state = "closing"
				timer = 0.0
			elif _completes(hand):
				_add_to_burgers(peer, hand)
		"raw", "sliced":
			if hand == null:
				game.hands.give(peer, {"t": "raw_" + _dish if state == "raw" else _slices(), "n": count})
				_clear()
		"idle", "making":
			if state == "idle" and _is_cut(hand):
				_dish = CUTS[hand.t][0]
				state = "cutting"
				timer = 0.0
				count = hand.n
				game.hands.empty(peer)
			elif _dish_for(hand) == "burger":
				_add_to_burgers(peer, hand)
			elif hand == null and state == "making" and _dish == "burger":
				game.hands.give(peer, _tray())
				_clear()
			elif _missing(hand) >= 0:
				var i := _missing(hand)
				_amounts[i] = mini(Config.BATCH, _amounts[i] + hand.n)
				count = _amounts.min()
				game.hands.empty(peer)
			elif _dish_for(hand) != "":
				_dish = _dish_for(hand)
				_amounts = (_amounts if _step > 0 else []) + [hand.n]
				count = _amounts.min()
				_step += 1
				state = "making" if _step < RECIPES[_dish].size() else "sliced" if NO_OVEN.has(_dish) else "raw"
				game.hands.empty(peer)


func _add_to_burgers(peer: int, hand: Dictionary) -> void:
	var tray: Dictionary = hand if _in.is_empty() else BurgerTray.join(_tray(), hand)
	_dish = "burger"
	_in = BurgerTray.parts(tray).duplicate()
	_amounts = _in.map(func(part): return BurgerTray.amounts(tray)[part])
	_step = _in.size()
	count = tray.n
	state = "open" if _step == BurgerTray.all().size() else "making"
	game.hands.empty(peer)


## The rest of something, when there is less of it than of the others.
func _completes(hand) -> bool:
	return _dish == "burger" and not BurgerTray.join(_tray(), hand).is_empty()


func _clear() -> void:
	_dish = ""
	_step = 0
	_amounts = []
	_in = []
	state = "idle"
	count = 0


## The burgers on the board, as they are carried.
func _tray() -> Dictionary:
	var got := {}
	for i in _in.size():
		got[_in[i]] = _amounts[i]
	return {"t": "burger_tray", "n": count, "in": _in.duplicate(), "got": got}


func _is_cut(hand) -> bool:
	return hand != null and CUTS.has(hand.t)


## What the dish on the board is called once cut.
func _slices() -> String:
	if NO_OVEN.has(_dish):
		return NO_OVEN[_dish]
	for whole: String in CUTS:
		if CUTS[whole][0] == _dish:
			return CUTS[whole][1]
	return ""


## The dish that what is held goes into now ("" = none).
func _dish_for(hand) -> String:
	for dish: String in ([_dish] if state == "making" else today()):
		if dish == "burger":
			if not (BurgerTray.parts(hand) if state == "idle" else BurgerTray.join(_tray(), hand)).is_empty():
				return dish
		elif Items.is_type(hand, RECIPES[dish][_step][0]):
			return dish
	if state == "making" and _step == 1 and _dish != "burger":  # several dishes begin the same way
		for dish: String in today():
			if dish != "burger" and RECIPES[dish][0][0] == RECIPES[_dish][0][0] and Items.is_type(hand, RECIPES[dish][1][0]):
				return dish
	return ""


## [ingredient, is it in?] for the dish being made, or for the one that can be started.
func needs() -> Array:
	var dish := _dish
	if state == "idle":
		dish = _dish_for(game.hands.of(game.network.my_id()))
		if dish == "" and today().size() == 1:
			dish = today()[0]
	elif state != "making":
		dish = ""
	if dish == "burger":
		return BurgerTray.needs(_tray())
	return range(RECIPES[dish].size()).map(func(i): return [RECIPES[dish][i][0], state == "making" and i < _step and _amounts[i] >= _amounts.max()]) if dish != "" else []


func snapshot() -> Array:
	return super() + [_dish, _step, _in, _amounts]


func apply_snapshot(data: Array) -> void:
	super(data)
	_dish = data[4]
	_step = data[5]
	_in = data[6]
	_amounts = data[7]


func _build() -> void:
	Shapes.rbox(self, Vector3(BOARD.x, 0.034, BOARD.y), Vector3(0, top - 0.007, 0), Palette.WOOD.darkened(0.3), 0.015)  # darker than the counter
	for i in 7:  # a little flour
		var a := i * 2.4
		Shapes.sphere(self, 0.009 + 0.005 * (i % 3), 0.003, Vector3(cos(a) * 0.27, top + 0.0105, sin(a) * 0.24 + DISH_AT), Color(0.97, 0.94, 0.88))
	var pin := Shapes.pivot(self, PIN + Vector3(0, top, 0))
	Shapes.cylinder(pin, 0.03, 0.34, Vector3.ZERO, Palette.WOOD.lightened(0.1)).rotation.z = PI / 2.0
	for x: float in [-0.21, 0.21]:
		Shapes.cylinder(pin, 0.013, 0.1, Vector3(x, 0, 0), Palette.RED).rotation.z = PI / 2.0
	_falls = Bits.new(Bits.flake(Vector3(0.008, 0.008, 0.04)), Food.CHEESE_DONE, Vector2(0.09, 0.07), 44, 0.24, 0.05, 1.0, 9.0)
	add_child(_falls)
	_made = Shapes.pivot(self, Vector3(0, top + 0.012, DISH_AT))
	_card = FloatCard.new()
	_card.position = Vector3(0, top + CARD_ABOVE, 0)
	add_child(_card)
	_cutter = Shapes.pivot(self, Vector3(0, top + 0.09, 0))
	Shapes.cylinder(_cutter, 0.07, 0.008, Vector3.ZERO, Palette.STEEL.lightened(0.2)).rotation.z = PI / 2.0
	Shapes.cylinder(_cutter, 0.022, 0.034, Vector3.ZERO, Palette.RED).rotation.z = PI / 2.0
	_build_knife()
	_handle = Shapes.pivot(_cutter)
	Shapes.rbox(_handle, Vector3(0.028, 0.4, 0.028), Vector3(0, 0.2, 0), Palette.RED, 0.01)


func _build_knife() -> void:
	_knife = Shapes.pivot(self)
	Shapes.rbox(_knife, Vector3(0.004, 0.05, 0.17), Vector3(0, 0.025, 0), Palette.STEEL.lightened(0.25), 0.002, "steel")
	var tip := Shapes.sphere(_knife, 0.5, 1.0, Vector3(0, 0.025, -0.085), Palette.STEEL.lightened(0.25), "steel")
	tip.scale = Vector3(0.004, 0.05, 0.075)
	Shapes.rbox(_knife, Vector3(0.022, 0.032, 0.12), Vector3(0, 0.036, 0.145), Palette.RED, 0.011)


func _look() -> Array:
	return [state, _dish, _step, _in.duplicate(), count if _dish in ["burger", "croque"] else 0, _amounts.duplicate() if _dish == "burger" else []]


func _update_look() -> void:
	for piece in _made.get_children():
		piece.free()
	_tops.clear()
	_topping.clear()
	_uncut.clear()
	_heaps.clear()
	if CHOPPED.has(_dish):
		_lay_whole()
	elif _dish == "burger":
		_lay_burgers()
	elif Food.GRATINS.has(_dish):
		Food.gratin(_made, Vector3.ZERO, _dish, GRATIN, {"lasagna": [0, 1, 2, Food.WITH_WHITE, 3], "dauphinois": [0, 1, 1, 2, 3]}.get(_dish, [0, 1, 2, 3])[_step], 0.0)
		if _dish == "dauphinois" and _step == 2:
			_lay_garlic()
	elif _dish == "croque":
		Classics.croques(_made, Vector3.ZERO, 0.56, count, _step, 0.0)
	elif _dish in ["quiche", "tart"]:
		Shapes.cylinder(_made, RADIUS * 1.03, 0.012, Vector3(0, 0.0, 0), Palette.STEEL_DARK)
		Classics.tart(_made, Vector3(0, 0.006, 0), RADIUS, _dish, _step, 0.0)
	elif _dish in ["egg_mayo", "mousse"]:
		_lay_bowls()
	elif _dish == "log":
		Dishes.log_cake(_made, Vector3.ZERO, LOG_LONG, 0.02 if state == "sliced" else 0.0)
	elif _dish != "":
		var cut := state in ["cutting", "sliced"]
		var make := Food.pizza if _dish == "pizza" else Dishes.galette
		var whole: Node3D = make.call(_made, Vector3.ZERO, RADIUS, 3 if cut else _layers(), 1.0 if cut else Dishes.GLAZED if _dish == "galette" and _step > 3 else 0.0)
		if state == "sliced":
			for slice in whole.get_children():  # pulled apart a little
				slice.translate_object_local(Vector3(0, 0, 0.022))
	for piece in _made.find_children("*", "Node3D", true, false):
		if [Food.GRATIN_TOP, Food.GRATIN_SPOT, Food.PIZZA_CHEESE].any(piece.is_in_group):
			_topping.append(piece)


## Small slivers on the potatoes.
func _lay_garlic() -> void:
	for i in 16:
		var one := Shapes.rbox(_made, Vector3(0.022, 0.006, 0.012), Vector3(GRATIN.x * 0.38 * sin(i * 2.4), 0.041, GRATIN.y * 0.34 * cos(i * 3.7)), Color(0.86, 0.72, 0.79), 0.003)
		one.rotation.y = i * 1.3


## What is chopped lies in a row; each has the heap it becomes at its place.
func _lay_whole() -> void:
	for i in CHOPS:
		var at := Vector3(_chop_at(i), 0, 0)
		var one := Shapes.pivot(_made, at)
		for k in 2:
			var there := Vector3(0, 0, (k - 0.5) * 0.13)
			if i * 2 + k < count or k == 0:
				_lay_one(one, there)
		var cut := Shapes.pivot(_made, at)
		if _dish == "dough":
			for k in 2:
				Dishes.donut(cut, Vector3(0, 0.026, (k - 0.5) * 0.13), 0.04, Dishes.DOUGH_RAW, false)
		else:
			Food.heap(cut, Vector3(0, 0.002, 0), CHOPPED[_dish][0], CHOPPED[_dish][1], CHOPPED[_dish][2], Vector2(0.115, 0.24), false, i + 1)
		_uncut.append(one)
		_heaps.append(cut)
	_show_chopped()


func _lay_one(on: Node3D, at: Vector3) -> void:
	match _dish:
		"onions":
			Market.onion(on, at + Vector3(0, 0.038, 0), 0.043)
		"peppers":
			Market.pepper(on, at + Vector3(0, 0.044, 0), 0.043)
		"tomatoes":
			Burger.tomato(on, at + Vector3(0, 0.038, 0), 0.043)
		"raw_courgettes":
			if at.z < 0.0:  # one long one
				Classics.courgette(on, Vector3(0, 0.024, 0), 0.22).rotation.y = PI / 2.0
		"dough":
			if at.z < 0.0:
				Shapes.rbox(on, Vector3(CHOP_APART + 0.004, 0.034, 0.27), Vector3(0, 0.017, 0), Dishes.DOUGH_RAW, 0.014)


## x of each of the four: from the left of the cook, who stands on the other side.
static func _chop_at(i: float) -> float:
	return (1.5 - i) * CHOP_APART


func _show_chopped() -> void:
	var done := _chopped()
	for i in _uncut.size():
		_uncut[i].visible = i >= int(done)
		_heaps[i].visible = not _uncut[i].visible


## How many of the four are done.
func _chopped() -> float:
	return float(CHOPS) if state == "sliced" else clampf((timer - CUTS_FROM) / (CUT_TIME - CUTS_FROM - 0.2), 0.0, 1.0) * CHOPS


## It comes down several times on each, and goes on to the next.
func _chop() -> void:
	_knife.visible = state == "cutting" and CHOPPED.has(_dish)
	if not CHOPPED.has(_dish):
		return
	_show_chopped()
	var done := minf(_chopped(), CHOPS - 0.01)
	var up := absf(cos(done * PI * 3.0))
	_knife.position = Vector3(_chop_at(done - 0.5), top + 0.014 + 0.075 * up, DISH_AT + 0.02)
	_knife.rotation = Vector3(-0.18 * up, PI, 0)  # its handle toward the cook


## How much of what is round shows: ham goes on pizza before the cheese, and egg on a whole galette.
func _layers() -> int:
	return mini(_step, 3) if _dish == "galette" else [0, 1, 2, Food.WITH_HAM, 3][_step]


## Eight bowls filled little by little, or a big one for the mousse until it is ready.
func _lay_bowls() -> void:
	if _dish == "mousse" and state != "sliced":
		Classics.mixing_bowl(_made, Vector3(0, 0.055, 0), _step)
		return
	for i in count:
		var at := Vector3((i % 4 - 1.5) * 0.14, 0, -0.08 + int(i / 4.0) * 0.16)
		if _dish == "mousse":
			Classics.mousse(_made, at).scale *= 1.35
		else:
			Classics.egg_mayo(_made, at, _step).scale *= 1.25


func _lay_burgers() -> void:
	for i in count if state in ["closing", "sliced"] else BurgerTray.most(_tray()):
		var at := Vector3((i % 4 - 1.5) * 0.15, 0, -0.12 + int(i / 4.0) * 0.24)
		var under := Burger.open(_made, at, BURGER, _in.filter(func(part): return _amounts[_in.find(part)] > i))
		if state in ["closing", "sliced"]:
			_tops.append(Burger.lid(under, BURGER))


## They come down one after the other, then each flag pops up.
func _close_burgers() -> void:
	for i in _tops.size():
		var share := 1.0 if state == "sliced" else clampf((timer - i * 0.03) / (CLOSE_TIME - 0.24), 0.0, 1.0)
		_tops[i].position.y = Burger.HIGH * BURGER + FROM * (1.0 - share * share)
		var flag: Node3D = _tops[i].get_child(-1)
		flag.visible = state == "sliced"
		flag.scale = Vector3.ONE * move_toward(flag.scale.x, 1.0, get_process_delta_time() * 6.0) if flag.visible else Vector3.ONE * 0.01


func _on_used() -> void:
	_press = 1.0
	_since = 0.0 if _is_sprinkled() else 9.0


## Was the last thing put here sprinkled on it?
func _is_sprinkled() -> bool:
	return RECIPES.has(_dish) and _step > 0 and state in ["making", "raw"] and RECIPES[_dish][_step - 1][0] in SPRINKLED


func _process(delta: float) -> void:
	_card.show_needs(needs() if visible and game.service.started and is_cook_near() else [], count if state == "making" else Config.BATCH)
	if state == "cutting":
		timer += delta
		if game.network.is_host() and timer >= CUT_TIME:
			state = "sliced"
	elif state == "closing":
		timer += delta
		if game.network.is_host() and timer >= CLOSE_TIME:
			state = "sliced"
	_close_burgers()
	_since += delta
	_sprinkle()
	_press = move_toward(_press, 0.0, delta * 2.5)
	_made.scale = Vector3(1.0 - 0.12 * _press, 1.0 + 0.8 * _press * absf(sin(_press * 9.0)), 1.0 - 0.12 * _press)
	_cut_it()
	_chop()


## The wheel rolls back and forth on one line. Between two cuts it is lifted, and what is round turns under it; a log stays, and the wheel goes along it.
func _cut_it() -> void:
	_cutter.visible = state == "cutting" and _awaited == 0 and not CHOPPED.has(_dish)
	if state != "cutting" or CHOPPED.has(_dish):
		if state != "sliced" or CHOPPED.has(_dish):
			_made.rotation.y = 0.0
		return
	var is_log := _dish == "log"
	var many := 7 if is_log else 4
	var cuts := clampf((timer - CUTS_FROM) / (CUT_TIME - CUTS_FROM - 0.1), 0.0, 0.999) * many
	var share := fmod(cuts, 1.0)
	var is_last := int(cuts) == many - 1
	var over := smoothstep(0.0, 0.6, share)
	if int(cuts) % 2 == 1:
		over = 1.0 - over
	var turned := smoothstep(0.62, 1.0, share) if not is_last else 0.0
	var wide := LOG_WIDE if is_log else 0.2
	var along := 0.0
	if is_log:
		along = LOG_LONG * ((floorf(cuts) + turned + 1.0) / 8.0 - 0.5)
	else:
		_made.rotation.y = (floorf(cuts) + turned) * PI / 4.0
	_cutter.rotation.y = 0.0 if is_log else SLANT
	_cutter.position = Vector3(along, top + (0.13 if is_log else 0.09) + (0.05 * sin(smoothstep(0.55, 1.0, share) * PI) if not is_last else 0.0), DISH_AT) + _cutter.basis.z * lerpf(-wide, wide, over)
	_handle.basis = _along(WHEEL_HANDLE)


## Turned so that its y goes along `way`.
static func _along(way: Vector3) -> Basis:
	var up := way.normalized()
	var across := up.cross(Vector3.UP).normalized()
	return Basis(across, up, across.cross(up))


# --- Hands at work ---

func _sprinkle() -> void:
	_falls.emitting = _since > 0.05 and _since < WORKS - 0.1
	if _since > WORKS + 0.1:
		return
	_falls.position = _over_dish() + Vector3(0.02, -0.05, 0.02)
	_grow_top()


## A hand full of cheese, shaken all over the dish.
func _over_dish() -> Vector3:
	var place := Vector3(0.17 * cos(_since * 8.0) - 0.03, top + 0.25 + 0.02 * sin(_since * 30.0), -0.06 + 0.08 * sin(_since * 8.0))
	return (place if _by_me else place * Vector3(0.5, 1, 0.5) + Vector3(-0.12, -0.07, -0.01)) + Vector3(0, 0, DISH_AT)  # beside of a friend's chin


## What is sprinkled covers the dish little by little.
func _grow_top() -> void:
	var wide := lerpf(0.3, 1.0, smoothstep(0.05, WORKS - 0.05, _since))
	_falls.material_override = Materials.of(Food.STEAK_DONE if _step == 1 else Food.CHEESE_DONE, "grain")
	for piece in _topping:
		piece.scale = Vector3(wide, 1, wide)


func job(before, after, was: String) -> String:
	return "lay" if before != null and after == null and _is_sprinkled() else super(before, after, was)


## Their chin stays out of it.
func steps_most() -> float:
	return 0.5


func bends_most() -> float:
	return 0.08


func lets_go() -> float:
	return WORKS + 0.05


## Beside the dish.
func lands(now: Job, _item: HandView) -> Vector3:
	var mine := now.view != null
	return to_global(Vector3(0, top + (0.12 if mine else 0.17), 0)) - now.aside() * (0.27 if mine else 0.4) - now.aside().cross(Vector3.DOWN) * (0.15 if mine else 0.1)


## One hand keeps the bowl, the other sprinkles.
func gesture(now: Job, _item: HandView, _share: float) -> Array:
	_by_me = now.view != null
	return [null, [to_global(_over_dish()), global_basis.x, false]]

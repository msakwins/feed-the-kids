extends "res://src/stations/station.gd"
## Where pizzas, gratins and galettes are put together, one ingredient after
## the other, before the oven. What is round comes back here to be cut into
## slices, and so does the Christmas log. Burgers are finished here: the last thing is their top.

const Dishes = preload("res://src/art/dishes.gd")
const Burger = preload("res://src/art/burger.gd")
const Classics = preload("res://src/art/classics.gd")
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
	"pizza": [["flour", "étaler la pâte"], ["sauce", "étaler la sauce tomate"], ["grated_cheese", "mettre le fromage"]],
	"lasagna": [["sheets", "poser les feuilles de lasagne"], ["ragu", "étaler la sauce bolognaise"], ["cheese", "mettre le fromage"]],
	"hachis": [["steaks", "émietter la viande"], ["mash", "étaler la purée"], ["grated_cheese", "mettre le fromage"]],
	"dauphinois": [["peeled", "ranger les pommes de terre"], ["cream", "verser la crème"], ["cheese", "mettre le fromage"]],
	"galette": [["pastry", "étaler la pâte"], ["frangipane", "étaler la frangipane"], ["pastry", "couvrir de pâte"]],
	"croque": [["toast", "poser le pain"], ["ham", "poser le jambon"], ["grated_cheese", "ajouter pain et fromage"]],
	"quiche": [["pastry", "étaler la pâte"], ["diced_ham", "mettre le jambon"], ["eggs", "verser les œufs"], ["cream", "verser la crème"]],
	"tartiflette": [["peeled", "ranger les pommes de terre"], ["ham", "poser le jambon"], ["cheese", "mettre le fromage"]],
	"egg_mayo": [["salad", "poser la salade"], ["boiled_eggs", "poser les œufs"], ["mayo", "ajouter la mayonnaise"]],
	"tart": [["pastry", "étaler la pâte"], ["cut_apples", "ranger les pommes"], ["sugar", "ajouter le sucre"]],
	"mousse": [["melted_chocolate", "verser le chocolat"], ["eggs", "ajouter les œufs"], ["sugar", "ajouter le sucre"]],
}
## What is cut here: [the dish, what it becomes]
const CUTS := {"baked_pizza": ["pizza", "slices"], "baked_galette": ["galette", "galette_slices"], "raw_log": ["log", "log_slices"]}

const NO_OVEN := {"burger": "burgers", "egg_mayo": "egg_mayo", "mousse": "mousse"}  # the dish, what it becomes
const TAKE := {"burger": "prendre les burgers", "egg_mayo": "prendre les œufs mayonnaise", "mousse": "prendre les mousses"}

const SPRINKLED := ["grated_cheese", "steaks"]  # by hand, all over the dish
const WORKS := 0.9  # seconds at it
const SLANT := PI / 4.0  # what is round is cut along the right arm: from the right of the cook to the far left
const WHEEL_HANDLE := Vector3(0.0, 0.35, -0.93)  # the same for the wheel, whose z is the way it rolls: low, back toward the arm
const PIN := Vector3(0, 0.038, 0.265)  # where it lies: along the back of the board

const CUT_WORDS := {"baked_pizza": "couper la pizza", "baked_galette": "couper la galette", "raw_log": "couper la bûche"}

var _dish := ""  # what is being made
var _step := 0  # how many of its ingredients are there
var _in := []  # which ones, for burgers: they go in any order
var _made: Node3D
var _tops: Array[Node3D] = []  # of the burgers
var _cutter: Node3D
var _card: FloatCard  # what the dish needs
var _handle: Node3D  # of the wheel: always toward the cook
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
	return game.service.foods() + Menu.cold(game.service.rules())


func used_today() -> bool:
	return "oven" in game.service.machines or not today().is_empty() or "log" in _menu()


func refresh() -> void:
	super()
	if game.is_loaded and visible != _was_there:
		_was_there = visible
		game.worktop.settle(kind)
		game.canteen.list_spots()


func reset() -> void:
	_dish = ""
	_step = 0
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
			return "E : fermer les burgers" if hand == null else ""
		"closing":
			return ""
		"sliced":
			return "E : " + TAKE.get(_dish, "prendre les parts") if hand == null else ""
	if _is_cut(hand):
		return "E : " + CUT_WORDS[hand.t] if state == "idle" else "Planche occupée"
	var dish := _dish_for(hand)
	if dish == "burger":
		return BurgerTray.words(hand, {"n": Config.BATCH if _in.is_empty() else count})
	if dish != "":
		return "E : " + RECIPES[dish][_step][1] + _how_much(hand.n)
	if Items.is_type(hand, "ham") and state == "making" and _step == 1 and RECIPES.has(_dish) and RECIPES[_dish][0][0] == "pastry" and "quiche" in today():
		return "Jambon à couper"
	if state != "making":
		return ""
	if hand == null and _dish == "burger":
		return "E : prendre " + Items.NAMES.burger_tray
	if Items.is_type(hand, "cheese") and (not "grated_cheese" in _in if _dish == "burger" else RECIPES[_dish][_step][0] == "grated_cheese"):
		return "Fromage à couper"
	return "%s · %d / %d" % [Menu.FOODS[_dish].menu, _step, BurgerTray.all().size() if _dish == "burger" else RECIPES[_dish].size()]


## A dish takes a whole batch of everything; with less, it makes fewer helpings.
func _how_much(n: int) -> String:
	var whole := Config.BATCH if _step == 0 else count
	return " · %d / %d" % [n, whole] if n < whole else ""


func _use(peer: int, hand) -> void:
	match state:
		"open":
			if hand == null:
				state = "closing"
				timer = 0.0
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
				var tray: Dictionary = hand if _in.is_empty() else BurgerTray.join(_tray(), hand)
				_dish = "burger"
				_in = BurgerTray.parts(tray).duplicate()
				_step = _in.size()
				count = tray.n
				state = "open" if _step == BurgerTray.all().size() else "making"
				game.hands.empty(peer)
			elif hand == null and state == "making" and _dish == "burger":
				game.hands.give(peer, _tray())
				_clear()
			elif _dish_for(hand) != "":
				_dish = _dish_for(hand)
				count = hand.n if _step == 0 else mini(count, hand.n)
				_step += 1
				state = "making" if _step < RECIPES[_dish].size() else "sliced" if NO_OVEN.has(_dish) else "raw"
				game.hands.empty(peer)


func _clear() -> void:
	_dish = ""
	_step = 0
	_in = []
	state = "idle"
	count = 0


## The burgers on the board, as they are carried.
func _tray() -> Dictionary:
	return {"t": "burger_tray", "n": count, "in": _in.duplicate()}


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
	return range(RECIPES[dish].size()).map(func(i): return [RECIPES[dish][i][0], state == "making" and i < _step]) if dish != "" else []


func snapshot() -> Array:
	return super() + [_dish, _step, _in]


func apply_snapshot(data: Array) -> void:
	super(data)
	_dish = data[4]
	_step = data[5]
	_in = data[6]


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
	_handle = Shapes.pivot(_cutter)
	Shapes.rbox(_handle, Vector3(0.028, 0.4, 0.028), Vector3(0, 0.2, 0), Palette.RED, 0.01)


func _look() -> Array:
	return [state, _dish, _step, _in.duplicate(), count if _dish == "burger" else 0]


func _update_look() -> void:
	for piece in _made.get_children():
		piece.free()
	_tops.clear()
	_topping.clear()
	if _dish == "burger":
		_lay_burgers()
	elif Food.GRATINS.has(_dish):
		Food.gratin(_made, Vector3.ZERO, _dish, GRATIN, _step, 0.0)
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
		var whole: Node3D = make.call(_made, Vector3.ZERO, RADIUS, 3 if cut else _step, 1.0 if cut else 0.0)
		if state == "sliced":
			for slice in whole.get_children():  # pulled apart a little
				slice.translate_object_local(Vector3(0, 0, 0.022))
	for piece in _made.find_children("*", "Node3D", true, false):
		if [Food.GRATIN_TOP, Food.GRATIN_SPOT, Food.PIZZA_CHEESE].any(piece.is_in_group):
			_topping.append(piece)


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
	for i in count:
		var at := Vector3((i % 4 - 1.5) * 0.15, 0, -0.12 + int(i / 4.0) * 0.24)
		var under := Burger.open(_made, at, BURGER, _in)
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


## The wheel rolls back and forth on one line. Between two cuts it is lifted, and what is round turns under it; a log stays, and the wheel goes along it.
func _cut_it() -> void:
	_cutter.visible = state == "cutting" and _awaited == 0
	if state != "cutting":
		if state != "sliced":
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

extends "res://src/stations/station.gd"
## Where pizzas, gratins and galettes are put together, one ingredient after
## the other, before the oven. What is round comes back here to be cut into
## slices, and so does the Christmas log. Burgers are finished here: the last thing is their top.

const Dishes = preload("res://src/art/dishes.gd")
const Burger = preload("res://src/art/burger.gd")
const Menu = preload("res://src/game/menu.gd")
const BurgerTray = preload("res://src/game/burger_tray.gd")
const Bits = preload("res://src/stations/bits.gd")
const FloatCard = preload("res://src/stations/float_card.gd")

const CARD_ABOVE := 0.5
const CUT_TIME := 2.0
const CLOSE_TIME := 0.55  # for the tops of the burgers to come down
const FROM := 0.22  # from this high
const RADIUS := 0.3  # of a pizza
const GRATIN := Vector2(0.56, 0.38)
const BURGER := 0.075
## For each dish, in order: [ingredient, what to do with it, the text while it is missing]
const RECIPES := {
	"pizza": [["flour", "étaler la pâte"], ["sauce", "étaler la sauce tomate"], ["grated_cheese", "mettre le fromage"]],
	"lasagna": [["sheets", "poser les feuilles de lasagne"], ["ragu", "étaler la sauce bolognaise"], ["cheese", "mettre le fromage"]],
	"hachis": [["steaks", "émietter la viande"], ["mash", "étaler la purée"], ["grated_cheese", "mettre le fromage"]],
	"dauphinois": [["peeled", "ranger les pommes de terre"], ["cream", "verser la crème"], ["cheese", "mettre le fromage"]],
	"galette": [["pastry", "étaler la pâte"], ["frangipane", "étaler la frangipane"], ["pastry", "couvrir de pâte"]],
}
## What is cut here: [the dish, what it becomes]
const CUTS := {"baked_pizza": ["pizza", "slices"], "baked_galette": ["galette", "galette_slices"], "raw_log": ["log", "log_slices"]}

const NO_OVEN := {"burger": "burgers"}  # the dish, what it becomes

## How each thing goes on: rolled with the pin, spread with the ladle, sprinkled; the others are laid one by one.
const WAYS := {"flour": "roll", "pastry": "roll", "sauce": "spread", "ragu": "spread", "mash": "spread", "cream": "spread", "frangipane": "spread", "grated_cheese": "sprinkle", "steaks": "sprinkle"}
const WORKS := 1.15  # seconds at it
const LEANS := 0.85  # handles, toward the cook
const PIN := Vector3(0.56, 0.03, 0)  # where it lies, on the board

const CUT_WORDS := {"baked_pizza": "couper la pizza", "baked_galette": "couper la galette", "raw_log": "couper la bûche"}

var _dish := ""  # what is being made
var _step := 0  # how many of its ingredients are there
var _in := []  # which ones, for burgers: they go in any order
var _made: Node3D
var _tops: Array[Node3D] = []  # of the burgers
var _cutter: Node3D
var _card: FloatCard  # what the dish needs
var _pin: Node3D
var _ladle: Node3D
var _handle: Node3D  # of the wheel: always toward the cook
var _topping: Array[Node3D] = []  # what is sprinkled on it
var _falls: Bits  # out of a hand, on the dish
var _way := ""  # what is done with the last thing put here
var _since := 9.0  # seconds since then
var _press := 0.0  # squash of the dish when something is put on it


## The dishes of the day that are made here.
func today() -> Array:
	return _menu().filter(func(food): return RECIPES.has(food) or food == "burger")


func _menu() -> Array:
	return game.service.foods() + Menu.cold(game.service.rules())


func used_today() -> bool:
	return not today().is_empty() or "log" in _menu()


func reset() -> void:
	_dish = ""
	_step = 0
	_in = []
	super()


func prompt(hand) -> String:
	match state:
		"raw":
			return "E : prendre le plat" if hand == null else ""
		"open":
			return "E : fermer les burgers" if hand == null else ""
		"closing":
			return ""
		"sliced":
			return ("E : prendre les burgers" if NO_OVEN.has(_dish) else "E : prendre les parts") if hand == null else ""
	if _is_cut(hand):
		return "E : " + CUT_WORDS[hand.t] if state == "idle" else "Planche occupée"
	var dish := _dish_for(hand)
	if dish == "burger":
		return BurgerTray.words(hand, {"n": Config.BATCH if _in.is_empty() else count})
	if dish != "":
		return "E : " + RECIPES[dish][_step][1] + _how_much(hand.n)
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
				state = "making" if _step < RECIPES[_dish].size() else "open" if NO_OVEN.has(_dish) else "raw"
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
	Shapes.rbox(self, Vector3(0.9, 0.02, 0.68), Vector3(0, top, 0), Palette.WOOD, 0.01)
	for i in 9:  # a dusting of flour
		var a := i * 2.4
		Shapes.sphere(self, 0.03 + 0.01 * (i % 3), 0.003, Vector3(cos(a) * 0.37, top + 0.011, sin(a) * 0.27), Color(1, 1, 0.98))
	_pin = Shapes.pivot(self, PIN + Vector3(0, top, 0))
	Shapes.cylinder(_pin, 0.03, 0.34, Vector3.ZERO, Palette.WOOD.lightened(0.1)).rotation.x = PI / 2.0
	for z: float in [-0.21, 0.21]:
		Shapes.cylinder(_pin, 0.013, 0.1, Vector3(0, 0, z), Palette.RED).rotation.x = PI / 2.0
	_ladle = Shapes.pivot(self)
	Shapes.sphere(_ladle, 0.05, 0.05, Vector3.ZERO, Palette.STEEL.lightened(0.2))
	var stick := Shapes.pivot(_ladle)
	stick.rotation = Vector3(-LEANS, 0, 0.3)
	Shapes.cylinder(stick, 0.012, 0.32, Vector3(0, 0.16, 0), Palette.STEEL)
	_ladle.visible = false
	_falls = Bits.new(Bits.flake(Vector3(0.008, 0.008, 0.04)), Food.CHEESE_DONE, Vector2(0.09, 0.07), 44, 0.24, 0.05, 1.0, 9.0)
	add_child(_falls)
	_made = Shapes.pivot(self, Vector3(0, top + 0.012, 0))
	_card = FloatCard.new()
	_card.position = Vector3(0, top + CARD_ABOVE, 0)
	add_child(_card)
	_cutter = Shapes.pivot(self, Vector3(0, top + 0.09, 0))
	Shapes.cylinder(_cutter, 0.07, 0.008, Vector3.ZERO, Palette.STEEL.lightened(0.2)).rotation.z = PI / 2.0
	_handle = Shapes.pivot(_cutter)
	Shapes.rbox(_handle, Vector3(0.028, 0.32, 0.028), Vector3(0, 0.18, 0), Palette.RED, 0.01)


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
	elif _dish == "log":
		Dishes.log_cake(_made, Vector3.ZERO, 0.62, 0.02 if state == "sliced" else 0.0)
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


func _lay_burgers() -> void:
	for i in count:
		var at := Vector3(-0.3 + (i % 4) * 0.2, 0, -0.13 + int(i / 4.0) * 0.26)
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
	_since = 0.0
	_way = WAYS.get(RECIPES[_dish][_step - 1][0], "lay") if RECIPES.has(_dish) and _step > 0 and state in ["making", "raw"] else ""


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
	_move_tools()
	_press = move_toward(_press, 0.0, delta * 2.5)
	_made.scale = Vector3(1.0 - 0.12 * _press, 1.0 + 0.8 * _press * absf(sin(_press * 9.0)), 1.0 - 0.12 * _press)
	# The wheel rolls across four times, turning a little each time.
	_cutter.visible = state == "cutting"
	var cuts := clampf(timer / CUT_TIME, 0.0, 0.999) * 4.0
	_cutter.rotation.y = floorf(cuts) * PI / 4.0
	_handle.basis = _cutter.basis.inverse() * Basis.from_euler(Vector3(-LEANS, 0, 0.55))
	_cutter.position = Vector3(0, top + 0.09, 0) + Basis(Vector3.UP, _cutter.rotation.y) * Vector3(0, 0, lerpf(-RADIUS, RADIUS, fmod(cuts, 1.0)))


# --- Hands at work ---

## A hand full of cheese, shaken all over the dish.
func _over_dish() -> Vector3:
	return Vector3(0.17 * cos(_since * 5.5) - 0.03, top + 0.25 + 0.02 * sin(_since * 30.0), -0.06 + 0.08 * sin(_since * 5.5))


## What is sprinkled covers the dish little by little.
func _grow_top() -> void:
	var wide := lerpf(0.3, 1.0, smoothstep(0.1, WORKS - 0.05, _since))
	_falls.material_override = Materials.of(Food.STEAK_DONE if _step == 1 else Food.CHEESE_DONE, "grain")
	for piece in _topping:
		piece.scale = Vector3(wide, 1, wide)


## The pin comes from its place, rolls three times over the dough and goes back; the ladle turns wider and wider.
func _move_tools() -> void:
	var on := smoothstep(0.1, 0.3, _since) * (1.0 - smoothstep(WORKS - 0.1, WORKS + 0.15, _since)) if _way == "roll" else 0.0
	var turned := _since * TAU / 0.42
	_pin.position = (PIN + Vector3(0, top, 0)).lerp(Vector3(0, top + 0.13, -0.11 + 0.1 * sin(turned)), on) + Vector3(0, 0.12 * sin(on * PI), 0)
	_pin.rotation.y = PI / 2.0 * on
	_falls.emitting = _way == "sprinkle" and _since > 0.15 and _since < WORKS - 0.1
	_falls.position = _over_dish() + Vector3(0.08, -0.03, -0.03)
	if _way == "sprinkle" and _since < WORKS + 0.1:
		_grow_top()
	_ladle.visible = _way == "spread" and _since < WORKS
	var far := lerpf(0.04, 0.17, _since / WORKS)
	_ladle.position = Vector3(cos(turned) * far, top + 0.065, sin(turned) * far)


func job(before, after, was: String) -> String:
	return "cut" if state == "cutting" else "close" if state == "closing" else "make" if state in ["making", "raw"] and after == null and _dish != "burger" else super(before, after, was)


func work(now: Job) -> Array:
	match now.what:
		"cut":  # the wheel in one hand, the other keeps the dish still
			if state != "cutting" and now.t > 0.3:
				return []
			return [[to_global(Vector3(0.33, top + 0.05, -0.12)), -global_basis.z, true], [_handle.to_global(Vector3(0, 0.29, 0)), Vector3.UP, false]]
		"close":
			return now.both(to_global(Vector3(0, top + 0.34 - 0.16 * smoothstep(0.1, 0.45, now.t), -0.05)), 0.2) if now.t < 0.6 else []
		"make":
			return _making_hands(now) if now.t < WORKS else []
	return super(now)


func _making_hands(now: Job) -> Array:
	match _way:
		"roll":
			return [[_pin.to_global(Vector3(0, 0, 0.21)), -global_basis.x, false], [_pin.to_global(Vector3(0, 0, -0.21)), global_basis.x, false]]
		"spread":
			return [[to_global(Vector3(0.36, top + 0.04, -0.15)), -global_basis.z, true], [_ladle.to_global(Basis.from_euler(Vector3(-LEANS, 0, 0.3)) * Vector3(0, 0.27, 0)), Vector3.UP, false]]
		"sprinkle":  # all over the dish
			return [[to_global(Vector3(GRATIN.x / 2.0 + 0.03, top + 0.07, -0.08)), -global_basis.z, false], [to_global(_over_dish()), global_basis.x, false]]
	var along := fmod(now.t / (WORKS / 3.0), 1.0)  # three times, from left to right
	return now.both(to_global(Vector3(0.16 - 0.16 * floorf(now.t / (WORKS / 3.0)), top + 0.08 + 0.13 * sin(along * PI), -0.03)), 0.12)

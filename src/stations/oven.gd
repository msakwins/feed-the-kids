extends "res://src/stations/cooker.gd"
## The oven, for a pizza, a galette, chicken legs or a gratin. Its door drops open, and they bake
## behind the window.

const Dishes = preload("res://src/art/dishes.gd")
const Classics = preload("res://src/art/classics.gd")
const Market = preload("res://src/art/market.gd")
const GratinDish = preload("res://src/art/gratin_dish.gd")

const CHICKEN := ["raw_chicken", "herb_chicken"]
const OPEN := -1.35  # radians
const FLOOR := -0.1  # of the hot part, from the middle of the oven
const CEILING := 0.42
const HOME := -0.14  # how deep dishes stand
const UPPER := 0.64  # the floor of the second one, over the first: it comes from the shop
const UPPER_HIGH := 0.46
const HIGHER := UPPER + UPPER_HIGH + 0.05 - 0.62  # how much taller that makes it
const SHELVES := [FLOOR + 0.06, UPPER + 0.06]

var _hinge: Node3D
var _glow: MeshInstance3D
var _rounds := {}  # what goes in -> its slices, side by side, on each shelf
var _croques: Array = []  # a tray on each shelf
var _tins: Array[Node3D] = []
var _gratins := {}  # what goes in -> its dish, on each shelf
var _sponges: Array = []  # a sheet on each shelf
var _shelf: Node3D  # the second one…
var _upper: Node3D  # …in its own oven…
var _upper_hinge: Node3D  # …behind its own door
var _upper_solid: CollisionShape3D
var _on_top: Array[Node3D] = []  # its worktop and what waits there: they are higher then
var _was_full := [false, false]
var _is_tall := false
var _clock := 0.0


func _init() -> void:
	recipes = {"raw_pizza": "slices", "raw_chicken": "roast_chicken", "herb_chicken": "roast_chicken", "log_batter": "sponge", "raw_lasagna": "lasagna", "raw_hachis": "hachis", "raw_dauphinois": "dauphinois", "raw_galette": "baked_galette", "raw_croque": "croques", "raw_quiche": "quiche", "raw_tart": "tart", "raw_tartiflette": "tartiflette"}
	cook_time = 14.0
	sign_above = -0.1
	burn_time = 15.0
	fire_at = Vector3(0, 0.63, -0.1)
	fire_size = 0.75
	load_text = "mettre au four"
	start_text = "allumer le four"
	take_text = "sortir du four"


func _build() -> void:
	_build_shell()
	_glow = Shapes.rbox(self, Vector3(size.x - 0.2, CEILING - FLOOR, 0.02), Vector3(0, (CEILING + FLOOR) / 2.0, 0.3), Color.WHITE, 0.005)
	_glow.material_override = Materials.glowing(Color(0.3, 0.2, 0.16), Color.BLACK)
	_shelf = Shapes.pivot(self)
	for shelf: float in SHELVES:
		for i in 7:
			Shapes.rbox(self if shelf == SHELVES[0] else _shelf, Vector3(0.012, 0.012, 0.6), Vector3(-0.36 + i * 0.12, shelf, -0.06), Palette.STEEL, 0.004)
	var places := SHELVES.map(func(shelf): return Vector3(0, shelf + 0.015, HOME))
	_rounds.raw_pizza = places.map(func(at): return Food.pizza(self, at, 0.31, 3, 0.0))
	_rounds.raw_galette = places.map(func(at): return Dishes.galette(self, at, 0.31, 3, Dishes.GLAZED))
	for kind: String in ["quiche", "tart"]:
		_rounds["raw_" + kind] = places.map(func(at): return _in_its_dish(at, kind))
	_croques = places.map(func(at): return Classics.croques(self, at, 0.72, Config.BATCH, 3, 0.0))
	_sponges = places.map(func(at): return _sheet_of_sponge(at))
	_build_chicken(places)
	for dish: String in Food.GRATINS:
		_gratins["raw_" + dish] = places.map(func(at): return Food.gratin(self, at, dish, Vector2(0.66, 0.46), 3, 0.0))
	_build_door()
	_control_band([-0.4, -0.25, 0.25, 0.4])
	_feet()
	_dress_body(top - 0.03)
	_build_top()
	_add_steam(Vector3(0, top - 0.05, front), Vector2(0.8, 0.05))
	for foods: Array in _rounds.values() + _gratins.values() + [_croques, _sponges]:
		for food: Node3D in foods:
			food.set_meta(Settle.APART, true)  # its pieces change colour


func _in_its_dish(at: Vector3, kind: String) -> Node3D:
	const SIZE := 1.36
	var it: Node3D = Classics.tart(self, at + Vector3(0, GratinDish.ROUND_FLOOR * SIZE, 0), 0.188 * SIZE, kind, 4, 0.0)
	var dish := GratinDish.round_one(it, Vector3(0, -GratinDish.ROUND_FLOOR * SIZE, 0))
	dish.scale = Vector3.ONE * SIZE
	dish.set_meta("dish", true)
	return it


## Baking tins waiting on the top.
func _build_top() -> void:
	for i in 3:
		var tin := Shapes.pivot(self, Vector3(-0.12, top + 0.04 + i * 0.022, 0.03))
		tin.rotation.y = 0.05 * (i - 1)
		_on_top.append(tin)
		Shapes.rbox(tin, Vector3(0.6, 0.01, 0.44), Vector3.ZERO, Palette.STEEL_DARK, 0.004, "steel")
		Shapes.frame(tin, Vector2(0.62, 0.46), 0.0, 0.014, 0.036, Palette.STEEL_DARK)


func _sheet_of_sponge(at: Vector3) -> Node3D:
	var it := Shapes.pivot(self, at)
	Shapes.rbox(it, Vector3(0.7, 0.012, 0.48), Vector3.ZERO, Palette.STEEL_DARK, 0.004)
	Market.sponge(it, Vector3.ZERO, Vector2(0.64, 0.42), 0.0)
	return it


## The chicken legs of one cooking in each roasting tin.
func _build_chicken(places: Array) -> void:
	var legs: Array[Node3D] = []
	for at: Vector3 in places:
		var tin := Shapes.pivot(self, at)
		Shapes.rbox(tin, Vector3(0.74, 0.012, 0.54), Vector3.ZERO, Palette.STEEL_DARK, 0.004)
		Shapes.frame(tin, Vector2(0.76, 0.56), 0.0, 0.016, 0.045, Palette.STEEL_DARK)
		for i in Config.BATCH:
			var leg := Food.drumstick(tin, Vector3(-0.15 + (i % 2) * 0.3, 0.045, -0.12 if i < 2 else 0.13), Food.CHICKEN_RAW, 0.178)
			leg.rotation.y = 1.2 if i % 2 == 0 else -1.9
			legs.append(leg)
		_tins.append(tin)
	batches = {"raw_chicken": legs}


## A cream box, hollow where the pizza goes.
func _build_shell() -> void:
	var below := FLOOR + top
	var above := top - CEILING
	Shapes.rbox(self, Vector3(size.x, below, size.z), Vector3(0, -top + below / 2.0, 0), Palette.CREAM, 0.045)
	Shapes.rbox(self, Vector3(size.x, above, size.z), Vector3(0, top - above / 2.0, 0), Palette.CREAM, 0.02)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.1, CEILING - FLOOR + 0.04, size.z), Vector3(side * (size.x / 2.0 - 0.05), (CEILING + FLOOR) / 2.0, 0), Palette.CREAM, 0.015)
	Shapes.rbox(self, Vector3(size.x - 0.04, CEILING - FLOOR + 0.04, 0.1), Vector3(0, (CEILING + FLOOR) / 2.0, -front - 0.06), Palette.DARK, 0.01)
	Fittings.worktop(self, Vector2(size.x, size.z), top)
	_on_top.append(get_child(-1))
	var drawer := Vector2(size.x - 0.14, below - 0.24)
	_door(Vector2(0, -top + below / 2.0), drawer)
	_door_handle(Vector2(0, -top + below / 2.0), drawer, 0.3)


## A frame around a dark window, hinged at the bottom.
func _build_door() -> void:
	_hinge = _hang_door(FLOOR, CEILING - FLOOR, self)
	Fittings.towel(_hinge, Vector3(-0.2, CEILING - FLOOR - 0.012, -0.068), 0.2, Palette.COTTON)


func _hang_door(low: float, height: float, on: Node3D) -> Node3D:
	var hung := Shapes.pivot(on, Vector3(0, low, front - 0.02))
	for y: float in [0.03, height - 0.03]:
		Shapes.rbox(hung, Vector3(size.x - 0.08, 0.07, 0.04), Vector3(0, y, 0), Palette.CREAM.lightened(0.25), 0.012, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(hung, Vector3(0.07, height, 0.04), Vector3(side * (size.x / 2.0 - 0.075), height / 2.0, 0), Palette.CREAM.lightened(0.25), 0.012, "enamel")
	Shapes.rbox(hung, Vector3(size.x - 0.2, height - 0.08, 0.012), Vector3(0, height / 2.0, 0), Color(0.3, 0.22, 0.2, 0.28), 0.004)
	# A dark lip around the glass, screws in the corners, and a long bar to pull.
	var lip := Vector2(size.x - 0.215, height - 0.13)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(hung, Vector3(lip.x, 0.014, 0.03), Vector3(0, height / 2.0 + side * lip.y / 2.0, -0.008), Palette.DARK, 0.005)
		Shapes.rbox(hung, Vector3(0.014, lip.y, 0.03), Vector3(side * lip.x / 2.0, height / 2.0, -0.008), Palette.DARK, 0.005)
		for y: float in [0.03, height - 0.03]:
			Shapes.sphere(hung, 0.011, 0.01, Vector3(side * (size.x / 2.0 - 0.075), y, -0.02), Palette.STEEL_DARK).rotation.x = PI / 2.0
	Fittings.handle(hung, Vector3(0, height - 0.03, -0.02), size.x - 0.34, false, accent, 0.018)
	return hung


func _update_look() -> void:
	super()
	var hot: bool = is_on() and works()
	_glow.material_override.emission = Color(1.0, 0.45, 0.15) if hot else Color(0.12, 0.07, 0.05)
	_shelf.visible = _is_tall
	for i in SHELVES.size():
		var full := count > i * Config.BATCH
		for put: String in _rounds:
			_rounds[put][i].visible = full and what == put
		_tins[i].visible = full and what in CHICKEN
		_sponges[i].visible = full and what == "log_batter"
		_croques[i].visible = full and what == "raw_croque"
		for dish: String in _gratins:
			_gratins[dish][i].visible = full and what == dish
	if what == "raw_croque":
		for tray: Node3D in _croques:
			Classics.bake_croques(tray, 2.0 if is_burnt() else progress())
	if _gratins.has(what):
		for dish: Node3D in _gratins[what]:
			Food.bake_pizza(dish, 2.0 if is_burnt() else progress())
	if what == "log_batter":
		for sheet: Node3D in _sponges:
			Market.bake_sponge(sheet.get_child(1), 2.0 if is_burnt() else progress())
	if what in CHICKEN:
		units = batches.raw_chicken
		show_units(count)
		for leg in units:
			Food.cook(leg, Food.CHICKEN_RAW, Food.CHICKEN_DONE, state, progress())
		return
	if _rounds.has(what):
		for whole: Node3D in _rounds[what]:
			for slice in whole.get_children().filter(func(it): return not it.has_meta("dish")):
				Food.bake_pizza(slice, 2.0 if is_burnt() else progress())


## The heat glows softly.
func _process(delta: float) -> void:
	super(delta)
	_clock += delta
	_glow.material_override.emission_energy_multiplier = 1.0 + 0.08 * sin(_clock * 2.0)


func _on_used() -> void:
	if state != "cooking" or timer > 0.5:  # its door stays shut when it is only switched on
		var full := [count > 0, count > Config.BATCH]
		for i in 2:  # the door of what was filled or emptied
			if full[i] != _was_full[i] or i == 0 and full == _was_full and not full[1]:
				_swing_open([_hinge, _upper_hinge][i], "x", OPEN)
		if full == _was_full and full[1]:
			_swing_open(_upper_hinge, "x", OPEN)
	_was_full = [count > 0, count > Config.BATCH]


func sticks_out(_x: float) -> float:
	return (CEILING - FLOOR + 0.07) * sin(-minf(_hinge.rotation.x, _upper_hinge.rotation.x))


## Over the open door.
func bends_most() -> float:
	return 0.3 if _hinge.rotation.x < -0.5 and not _is_tall else 0.0


func lets_heads_in() -> float:
	return 0.0 if _is_tall else sticks_out(0.0)


## Twice as high, with two doors and the buttons in between; then a fan at the back of both.
func _dress_up() -> void:
	_upper = _when(Shapes.pivot(self), 1)
	var low := top - 0.03
	var high := top + HIGHER
	Shapes.rbox(_upper, Vector3(size.x, UPPER - low + 0.01, size.z), Vector3(0, (UPPER + low) / 2.0, 0), Palette.CREAM, 0.02, "enamel")
	Shapes.rbox(_upper, Vector3(size.x, 0.07, size.z), Vector3(0, high - 0.035, 0), Palette.CREAM, 0.02, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(_upper, Vector3(0.1, UPPER_HIGH + 0.06, size.z), Vector3(side * (size.x / 2.0 - 0.05), UPPER + UPPER_HIGH / 2.0, 0), Palette.CREAM, 0.015, "enamel")
	Shapes.rbox(_upper, Vector3(size.x - 0.04, UPPER_HIGH + 0.04, 0.1), Vector3(0, UPPER + UPPER_HIGH / 2.0, -front - 0.06), Palette.DARK, 0.01)
	Shapes.rbox(_upper, Vector3(size.x - 0.2, UPPER_HIGH, 0.02), Vector3(0, UPPER + UPPER_HIGH / 2.0, 0.3), Color.WHITE, 0.005).material_override = _glow.material_override
	Fittings.side_panels(_upper, size, low + 0.05, high - 0.03, Palette.CREAM)
	_upper_hinge = _hang_door(UPPER, UPPER_HIGH, _upper)
	for floor_at: float in [FLOOR + 0.22, UPPER + 0.24]:
		_fan(_when(Shapes.pivot(self, Vector3(0, floor_at, 0.27)), 2))
	_upper_solid = CollisionShape3D.new()
	_upper_solid.shape = BoxShape3D.new()
	_upper_solid.shape.size = Vector3(size.x, HIGHER, size.z)
	_upper_solid.position.y = top + HIGHER / 2.0
	_upper_solid.disabled = true
	add_child(_upper_solid)


## Hot air turns: a round grille with its blades.
func _fan(it: Node3D) -> void:
	it.rotation.x = PI / 2.0
	Shapes.ring(it, 0.118, 0.142, Vector3.ZERO, Palette.STEEL.lightened(0.2), "steel")
	for i in 6:
		var blade := Shapes.pivot(it)
		blade.rotation.y = i * TAU / 6.0
		Shapes.rbox(blade, Vector3(0.078, 0.012, 0.046), Vector3(0.062, 0, 0), Palette.CREAM.lightened(0.2), 0.0055, "enamel").rotation.x = 0.5
	Shapes.cylinder(it, 0.03, 0.03, Vector3.ZERO, accent, "enamel")


## What is over it goes up with its top.
func _dress() -> void:
	super()
	if _is_tall == (_level() > 0):
		return
	_is_tall = not _is_tall
	var by := HIGHER if _is_tall else -HIGHER
	for part: Node3D in _on_top + [_fire, _ring]:
		part.position.y += by
	_damage.raise(by)
	_upper_solid.disabled = not _is_tall

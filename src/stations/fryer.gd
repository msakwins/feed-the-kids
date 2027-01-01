extends "res://src/stations/cooker.gd"
## Two deep tanks of hot oil. The baskets slide in, the oil simmers, and
## once the fries, the fish or the doughnuts are golden the baskets come back up and drip.

const Bits = preload("res://src/stations/bits.gd")
const Liquid = preload("res://src/art/liquid.gd")

const Dishes = preload("res://src/art/dishes.gd")
const Classics = preload("res://src/art/classics.gd")
const FryArm = preload("res://src/robots/fry_arm.gd")

const TANKS := [-0.33, 0.33]
const TANK := Vector3(0.54, 0.24, 0.62)
const OIL := -0.045  # from the top
const OIL_COLOR := Color(0.88, 0.6, 0.16, 0.8)
const OIL_LIGHT := Color(1.0, 0.86, 0.48)
const OIL_BURNT := Color(0.42, 0.28, 0.14, 0.92)
## what is in it -> [colour raw, colour cooked]
const COLORS := {"raw_fries": [Food.FRIES_RAW, Food.FRIES_DONE], "raw_fish": [Food.FISH_RAW, Food.FISH_DONE], "raw_donuts": [Dishes.DOUGH_RAW, Dishes.DONUT], "raw_cordon": [Classics.CORDON_RAW, Classics.CORDON_DONE]}
const IN_BASKET := 4  # fish or doughnuts
const BASKET := Vector3(0.42, 0.15, 0.46)
const BASKET_UP := 0.27
const BASKET_DOWN := 0.035  # the fries float half out of the oil
const DRIP_TIME := 1.8
const ARM := Vector3(0, 0.02, 0.36)  # from the middle of the top
const HANDLE := Vector3(0, 0.16, 0.21)  # where it holds a basket
const WAITS := 3.0  # seconds for the rest of what goes in, before the arm puts half full baskets in the oil
const PLUNGES := 0.8  # when they are full
const LIFT_TIMES := [0.9, 0.9, 0.5]  # for each basket: at first, then with the arm improved once and twice

var _baskets: Array[Node3D] = []
var _bubbles: Array[Bits] = []  # only while frying
var _drips: Array[Bits] = []  # only just after
var _splashes: Array[Bits] = []  # when the baskets go in
var _oils: Array[Liquid] = []
var _pieces := {"raw_fish": [], "raw_donuts": [], "raw_cordon": []}  # instead of the fries in `units`
var _heights := [BASKET_UP, BASKET_UP]
var _speeds := [0.0, 0.0]
var _arm: FryArm  # once it is bought
var _clock := 0.0
var _since := 0.0  # seconds since something was put in the baskets
var _had := 0


func _init() -> void:
	recipes = {"raw_fries": "fries", "raw_fish": "cooked_fish", "raw_donuts": "plain_donuts", "raw_cordon": "cordons"}
	cook_time = 8.0
	burn_time = 15.0
	fire_at = Vector3(0, 0.44, 0)
	fire_size = 0.9
	sign_above = 0.38
	load_text = "remplir les paniers"
	start_text = "plonger les paniers"
	take_text = "remonter les paniers"


func _build() -> void:
	_build_body()
	Shapes.rbox(self, Vector3(size.x, 0.42, 0.05), Vector3(0, top + 0.22, -front - 0.03), Palette.STEEL.lightened(0.15), 0.02)
	Shapes.rbox(self, Vector3(size.x - 0.16, 0.035, 0.05), Vector3(0, top + 0.34, -front - 0.08), Palette.STEEL_DARK, 0.012)  # where baskets hang
	Shapes.cylinder(self, 0.034, size.x, Vector3(0, top + 0.43, -front - 0.03), Palette.STEEL.lightened(0.25), "steel").rotation.z = PI / 2.0
	_build_hooks()
	for x: float in TANKS:
		_build_tank(x)
	_control_band([-0.5, -0.33, 0.33, 0.5])
	_rail(top - 0.27, size.x - 0.1)
	_feet()
	_dress_body(top)
	_add_steam(Vector3(0, top + 0.12, 0), Vector2(1.1, 0.4))
	_arm = FryArm.new()
	_arm.position = ARM + Vector3(0, top, 0)
	add_child(_arm)


func can_burn() -> bool:
	return super() and not game.robots.has("fry_arm")


func holds(_put := what) -> int:
	return Config.BATCH * _baskets.size()


## Both baskets go on one tray, unless each of them fills one: fries.
func taken_at_once() -> int:
	return Config.BATCH if what == "raw_fries" else holds()


## The arm goes to each basket, lifts it, and holds the last one until a cook takes everything.
func _move_arm() -> void:
	_arm.visible = game.robots.has("fry_arm")
	if _arm.level != game.robots.level("fry_arm"):
		_arm.level = game.robots.level("fry_arm")
	var i := mini(_baskets.size() - 1, int(timer / _lift_time()))
	_arm.goal = _baskets[i].position + _baskets[i].get_parent().position + HANDLE - _arm.position if state == "ready" else FryArm.REST


## Host: the improved arm starts it, once nobody puts more in.
func _plunge(delta: float) -> void:
	if state != "loaded" or count != _had:
		_since = 0.0
		_had = count if state == "loaded" else 0
		return
	if not game.network.is_host() or not game.robots.has("fry_arm") or not game.robots.is_better("fry_arm") or not works():
		return
	_since += delta
	if _since >= (PLUNGES if count >= holds() else WAITS):
		state = "cooking"
		timer = 0.0
		refresh()


func _lift_time() -> float:
	return LIFT_TIMES[game.robots.level("fry_arm")]


func _is_down(i: int) -> bool:
	return state in ["cooking", "burnt", "fire"] or state == "ready" and (not _arm.visible or timer < (i + 0.45) * _lift_time())


func _build_tank(x: float) -> void:
	var tank := Shapes.pivot(self, Vector3(x, top, 0.0))
	Shapes.rbox(tank, Vector3(TANK.x, 0.01, TANK.z), Vector3(0, -TANK.y, 0), Color(OIL_BURNT, 1.0), 0.003)
	Shapes.frame(tank, Vector2(TANK.x + 0.02, TANK.z + 0.02), -TANK.y, 0.012, TANK.y + 0.02, Palette.STEEL)
	Shapes.frame(tank, Vector2(TANK.x + 0.06, TANK.z + 0.06), 0.02, 0.035, 0.025, Palette.STEEL.lightened(0.25))
	var oil := Liquid.new(Vector2(TANK.x, TANK.z), OIL_COLOR, OIL_LIGHT)
	oil.position.y = OIL
	tank.add_child(oil)
	_oils.append(oil)
	var splash := Bits.new(Bits.ball(0.013), Color(OIL_COLOR, 1.0), Vector2(0.4, 0.44), 10, 0.45, 1.1, 6.0, 18.0)
	splash.one_shot = true
	splash.explosiveness = 0.9
	splash.position.y = OIL
	tank.add_child(splash)
	_splashes.append(splash)
	for look: Array in [[Bits.ball(0.014), 5, 1.1, 0.03, 0.0], [Bits.ball(0.008), 14, 0.9, 0.04, 0.0]]:  # big and small foam
		var bits := Bits.new(look[0], Color(1.0, 0.86, 0.48), Vector2(0.48, 0.56), look[1], look[2], look[3], look[4])
		bits.position.y = OIL
		tank.add_child(bits)
		_bubbles.append(bits)

	var basket := Shapes.pivot(tank)
	var wires := Shapes.part(basket, Shapes.wire_basket(BASKET, 0.042), Vector3.ZERO, Palette.STEEL_DARK)
	wires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # a grid that fine would only be noise
	Shapes.frame(basket, Vector2(BASKET.x + 0.02, BASKET.z + 0.02), BASKET.y / 2.0 - 0.008, 0.018, 0.018, Palette.STEEL)
	Shapes.rbox(basket, Vector3(0.025, 0.02, 0.2), Vector3(0, 0.08, -0.3), Palette.STEEL, 0.008)
	Shapes.rbox(basket, Vector3(0.05, 0.05, 0.2), Vector3(0, 0.085, -0.45), Palette.TERRACOTTA, 0.022)
	units.append(Food.heap(basket, Vector3(0, -BASKET.y / 2.0 + 0.006, 0), "fries", Food.FRIES_RAW, 120, Vector2(BASKET.x - 0.02, BASKET.z - 0.02), false, 1 if x > 0 else 2))
	for i in IN_BASKET:
		var side := Vector2(-1 if i % 2 else 1, -1 if i < 2 else 1)
		_pieces.raw_donuts.append(Dishes.donut(basket, Vector3(0.09 * side.x, -0.005, 0.1 * side.y), 0.05, Dishes.DOUGH_RAW, false))
		var fish := Food.fish(basket, Vector3(0.1 * side.x, -0.02, 0.107 * side.y), Food.FISH_RAW, 0.165)
		fish.rotation.y = PI / 2.0 * side.x + 0.12 * side.y
		_pieces.raw_fish.append(fish)
		_pieces.raw_cordon.append(Classics.cordon(basket, Vector3(0.1 * side.x, -0.02, 0.108 * side.y), Classics.CORDON_RAW, 0.17))
	var drip := Bits.new(Bits.ball(0.007), OIL_COLOR, Vector2(BASKET.x, BASKET.z) * 0.8, 7, 0.35, 0.05, 6.0)
	drip.position.y = -BASKET.y / 2.0
	basket.add_child(drip)
	_drips.append(drip)
	_baskets.append(basket)
	_door(Vector2(x, -0.12), Vector2(0.58, 0.42))
	_door_handle(Vector2(x, -0.12), Vector2(0.58, 0.42), 0.2, -signf(x))


func _process(delta: float) -> void:
	super(delta)
	var cooking := state == "cooking"
	var hot: bool = (is_running() or is_burnt()) and works()
	_clock += delta
	_move_arm()
	_plunge(delta)
	# Baskets slide down into the oil and back up, without a bounce.
	var step := minf(delta, 0.03)
	for i in _baskets.size():
		var was: float = _heights[i]
		_speeds[i] = (_speeds[i] + ((BASKET_DOWN if _is_down(i) else BASKET_UP) - was) * 45.0 * step) * exp(-13.0 * step)
		_heights[i] = was + _speeds[i] * step
		if cooking and was > 0.08 and _heights[i] <= 0.08:
			_splashes[i].restart()
	for i in _oils.size():
		_oils[i].boiling = hot
	for i in _baskets.size():
		var shake := 1.0 if hot and cooking else maxf(0.0, 1.0 - timer / DRIP_TIME) if state == "ready" and _arm.visible else 0.0
		_baskets[i].position.y = _heights[i] + sin(_clock * 5.0 + i * 2.0) * 0.002 * shake
	for bits in _bubbles:
		bits.emitting = hot
	for bits in _drips:
		bits.emitting = state == "ready" and _arm.visible and timer < DRIP_TIME


func _update_look() -> void:
	super()
	var full := ceili(count / float(Config.BATCH))
	show_units(0 if _pieces.has(what) else full)
	for each: String in _pieces:
		for i in _pieces[each].size():
			_pieces[each][i].visible = i < full * IN_BASKET and what == each
	for oil in _oils:
		oil.tint(OIL_BURNT if is_burnt() else OIL_COLOR, OIL_LIGHT.darkened(0.5) if is_burnt() else OIL_LIGHT)
	if COLORS.has(what):
		for food: Node3D in _pieces.get(what, units):
			Food.cook(food, COLORS[what][0], COLORS[what][1], state, progress())


## A cream cabinet, hollow under the two tanks, with a steel top around them.
func _build_body() -> void:
	const LOW := 0.62  # height of the closed part
	Shapes.rbox(self, Vector3(size.x, LOW, size.z), Vector3(0, -top + LOW / 2.0, 0), Palette.CREAM, 0.025, "enamel")
	var high := size.y - LOW + 0.02
	var y := top - high / 2.0
	var strip := (size.z - TANK.z) / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(size.x, high, strip - 0.02), Vector3(0, y, side * (size.z - strip + 0.02) / 2.0), Palette.CREAM, 0.02, "enamel")
		Shapes.rbox(self, Vector3(0.08, high, size.z - 0.02), Vector3(side * (size.x / 2.0 - 0.04), y, 0), Palette.CREAM, 0.02, "enamel")
		Shapes.rbox(self, Vector3(size.x + 0.02, 0.04, strip), Vector3(0, top + 0.004, side * (size.z + 0.02 - strip) / 2.0), Palette.STEEL.lightened(0.3), 0.014, "steel")
		Shapes.rbox(self, Vector3(0.11, 0.038, size.z - 0.1), Vector3(side * (size.x / 2.0 - 0.045), top + 0.004, 0), Palette.STEEL.lightened(0.3), 0.012, "steel")
	Shapes.rbox(self, Vector3(0.12, 0.038, size.z - 0.1), Vector3(0, top + 0.004, 0), Palette.STEEL.lightened(0.3), 0.012, "steel")


## Two hooks on the back panel for each basket, and a thermometer between them.
func _build_hooks() -> void:
	for x: float in TANKS:
		for side: float in [-0.12, 0.12]:
			Shapes.rbox(self, Vector3(0.025, 0.05, 0.05), Vector3(x + side, top + 0.33, -front - 0.115), Palette.STEEL, 0.008)
	var at := Vector3(0, top + 0.2, -front - 0.06)
	Fittings.gauge(self, at, 0.066, Palette.ORANGE, 0.5)


## Wide burners around both tanks, once it is faster.
func _dress_up() -> void:
	for x: float in TANKS:
		var around := _when(Shapes.pivot(self, Vector3(x, top, 0)), 2)
		Shapes.frame(around, Vector2(TANK.x + 0.09, TANK.z + 0.09), 0.02, 0.046, 0.05, accent)
		Shapes.frame(around, Vector2(TANK.x + 0.02, TANK.z + 0.02), 0.02, 0.014, 0.036, PALE)

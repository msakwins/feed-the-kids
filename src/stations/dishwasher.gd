extends "res://src/stations/cooker.gd"
## A canteen dishwasher: a rack of plates and glasses on a cabinet, under a hood
## that comes down to wash them, and goes up when they are clean.

const Bits = preload("res://src/stations/bits.gd")
const Liquid = preload("res://src/art/liquid.gd")

const CABINET := 0.8  # its height
const HOOD := 0.42
const RAISED := 0.36  # how far up the hood goes
const RACK := Vector2(0.68, 0.56)

var _hood: Node3D
var _dirty: Array[Node3D] = []
var _clean: Array[Node3D] = []
var _spray: Bits
var _foam: Bits
var _suds: Liquid
var _arm: Node3D  # turns under the rack and throws water
var _drop := 0.0  # speed of the hood
var _clock := 0.0
var _bench := 0.0  # height of the top of the cabinet


func _init() -> void:
	accent = Palette.COUNTER_BLUE
	recipes = {"dirty": "clean"}
	cook_time = 8.0
	load_text = "remplir le lave-vaisselle"
	start_text = "lancer le lavage"
	takes = Items.TRAY_CARTS


## It comes from the shop.
func used_today() -> bool:
	return game.layout.washer() == kind


func _accepts(hand) -> bool:
	if hand != null and hand.t in takes:
		return game.stations[hand.t].count > 0 and game.stations[hand.t].to_scrape() == 0
	return super(hand) and not Items.is_unscraped(hand)


func _put_in(peer: int, hand: Dictionary) -> void:
	if hand.t in takes:
		load_up("dirty", game.stations[hand.t].take(room()).n)
	else:
		super(peer, hand)


func _adds(hand) -> bool:
	return state == "loaded" and count < holds() and _accepts(hand)


func _is_the_same(_hand: Dictionary) -> bool:
	return true


## How many more trays it takes now.
func room() -> int:
	return 0 if broken > 0 else Config.BATCH if state == "idle" else Config.BATCH - count if state == "loaded" else 0


## The robot puts some in. Returns how many.
func fill(most: int) -> int:
	var n := mini(most, room())
	if n > 0:
		load_up("dirty", n)
		_uses += 1
		refresh()
	return n


func _build() -> void:
	_bench = -top + CABINET
	Shapes.rbox(self, Vector3(size.x, CABINET, size.z), Vector3(0, -top + CABINET / 2.0, 0), Palette.CREAM, 0.035, "enamel")
	Fittings.worktop(self, Vector2(size.x, size.z), _bench)
	_control_band([-0.32, 0.32], _bench - 0.12)
	_feet()
	_build_sign()
	_dress_body(_bench)
	for side: float in [-1.0, 1.0]:  # hot, and cold
		Fittings.gauge(self, Vector3(side * 0.31, -top + 0.42, front), 0.066, Palette.ORANGE if side > 0 else Palette.BLUE, 0.6 * side)
	_suds = Liquid.new(Vector2(0.8, 0.68), Color(0.55, 0.77, 0.88), Color(0.96, 0.99, 1.0))
	_suds.position.y = _bench + 0.029
	add_child(_suds)
	_arm = Shapes.pivot(self, Vector3(0, _bench + 0.05, 0))
	Shapes.rbox(_arm, Vector3(0.52, 0.012, 0.045), Vector3.ZERO, Palette.STEEL.lightened(0.2), 0.005)
	_build_rack()
	_build_hood()
	_spray = Bits.new(Bits.ball(0.011), Color(0.8, 0.94, 1.0), Vector2(0.6, 0.5), 70, 0.42, 2.0, 5.5, 24.0)
	_spray.position = Vector3(0, _bench + 0.03, 0)
	add_child(_spray)
	_foam = Bits.new(Bits.ball(0.022), Color(0.97, 0.99, 1.0), Vector2(0.84, 0.72), 46, 0.9, 0.09)
	_foam.position.y = _bench + 0.035
	add_child(_foam)
	_add_steam(Vector3(0, _bench + 0.3, 0), Vector2(0.6, 0.4))


## What the machine is for, on its front: a plate under drops of water.
func _build_sign() -> void:
	var at := Vector3(0, -top + 0.35, front - 0.004)
	var sign := Shapes.pivot(self)
	_come_off(sign, Vector2(at.x, at.y), Vector2(0.4, 0.4))
	Shapes.rbox(sign, Vector3(0.4, 0.4, 0.02), at, Palette.CREAM.lightened(0.25), 0.06, "enamel")
	Fittings.picture(sign, "wash", at + Vector3(0, 0, -0.014), 0.32)


## A blue basket: plates stand in two rows, glasses upside down in front.
func _build_rack() -> void:
	var base := _bench + 0.035
	for i in 7:  # open, so that the water shows through
		Shapes.rbox(self, Vector3(0.012, 0.012, RACK.y), Vector3((i - 3) * 0.11, base + 0.02, 0), Palette.COUNTER_BLUE, 0.005)
	Shapes.frame(self, RACK, base, 0.018, 0.07, Palette.COUNTER_BLUE)
	for i in Config.BATCH:
		var x := -0.27 + (i % 4) * 0.18
		var z := -0.02 if i < 4 else 0.17
		for soiled: bool in [true, false]:
			var piece := Shapes.pivot(self)
			var plate := Tableware.plate(piece, Vector3(x, base + 0.12, z), 0.105, soiled)
			plate.rotation = Vector3(-1.2, 0, 0)
			Tableware.glass(piece, Vector3(-0.28 + i * 0.08, base + 0.05, -0.21), true)
			(_dirty if soiled else _clean).append(piece)


## Open below, with a window all along the front and a big handle.
func _build_hood() -> void:
	const WALL := 0.03
	_hood = Shapes.pivot(self, Vector3(0, _bench + 0.03, 0))
	var color := Palette.CREAM.lightened(0.3)
	var wide := size.x - 0.04
	var deep := size.z - 0.06
	Shapes.rbox(_hood, Vector3(wide, 0.05, deep), Vector3(0, HOOD, 0), color, 0.022, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(_hood, Vector3(WALL, HOOD, deep), Vector3(side * (wide - WALL) / 2.0, HOOD / 2.0, 0), color, 0.012, "enamel")
		Shapes.cylinder(self, 0.018, size.y - CABINET, Vector3(side * 0.34, (top + _bench) / 2.0, -front - 0.035), Palette.STEEL)
	Shapes.rbox(_hood, Vector3(wide, HOOD, WALL), Vector3(0, HOOD / 2.0, (deep - WALL) / 2.0), color, 0.012, "enamel")
	for y: float in [0.05, HOOD - 0.05]:
		Shapes.rbox(_hood, Vector3(wide, 0.1, WALL), Vector3(0, y, -(deep - WALL) / 2.0), color, 0.012, "enamel")
	Shapes.rbox(_hood, Vector3(wide - 0.04, HOOD - 0.18, 0.008), Vector3(0, HOOD / 2.0, -(deep - WALL) / 2.0), Color(0.7, 0.88, 1.0, 0.28), 0.003)
	Shapes.cylinder(_hood, 0.018, wide - 0.1, Vector3(0, 0.05, -deep / 2.0 - 0.05), accent).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(_hood, Vector3(0.03, 0.03, 0.07), Vector3(side * (wide / 2.0 - 0.09), 0.05, -deep / 2.0 - 0.02), Palette.STEEL_DARK, 0.008)
	# A raised top with a steel edge, and screws by the window.
	Shapes.rbox(_hood, Vector3(wide - 0.16, 0.04, deep - 0.16), Vector3(0, HOOD + 0.03, 0), color, 0.018, "enamel")
	Shapes.rbox(_hood, Vector3(wide + 0.012, 0.014, deep + 0.012), Vector3(0, HOOD - 0.028, 0), Palette.STEEL.lightened(0.3), 0.006, "steel")
	_hood.position.y += RAISED


func _update_look() -> void:
	super()
	units = _clean
	show_units(count if state == "ready" else 0)
	units = _dirty
	show_units(count if state in ["loaded", "cooking"] else 0)


func _process(delta: float) -> void:
	super(delta)
	var closed := state == "cooking" and _awaited == 0
	var on := is_running()
	_spray.emitting = on
	_clock += delta
	_foam.emitting = on
	_suds.boiling = on
	if on:
		_arm.rotation.y += delta * 7.0
	# The hood falls and bounces on the cabinet; a spring lifts it back up.
	var low := _bench + 0.03
	var step := minf(delta, 0.03)
	if closed and _on_for < HAND_TIME:
		_drop = 0.0
	elif closed:
		_drop -= 6.0 * step
	else:
		_drop += (low + RAISED - _hood.position.y) * 60.0 * step
		_drop *= exp(-7.0 * step)
	_hood.position.y += _drop * step
	if closed and _hood.position.y < low:
		_hood.position.y = low
		_drop = -_drop * 0.3 if _drop < -0.3 else 0.0
	for i in _dirty.size():
		_dirty[i].position.y = 0.003 * sin(_clock * 31.0 + i * 1.7) if on else 0.0
	_hood.rotation.z = sin(_clock * 41.0) * 0.003 if on else 0.0


## Both hands pull the hood down.
func _start_hands(now: Job) -> Array:
	if now.t > 0.9:
		return []
	var bar := Vector3(0, 0.05, -(size.z - 0.06) / 2.0 - 0.05)
	return [[_hood.to_global(bar + Vector3(0.2, 0, 0)), -global_basis.x, false], [_hood.to_global(bar - Vector3(0.2, 0, 0)), global_basis.x, false]]


func _spot(_now: Job) -> Vector3:
	return to_global(Vector3(0, _bench + 0.16, front + 0.18))


## On the rack.
func lands(_now: Job, item: HandView) -> Vector3:
	return to_global(Vector3(0, _bench + 0.1 + item.low() * item.scale.y, front + 0.2))

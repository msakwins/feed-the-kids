extends "res://src/stations/cooker.gd"
## A peeler for potatoes, carrots and apples: an open drum with a spinning rough
## plate. Vegetables tumble and hop in it, peelings fly, and pile up in front.

const Bits = preload("res://src/stations/bits.gd")
const Classics = preload("res://src/art/classics.gd")

const DRUM := 0.25  # radius, inside
const DEEP := 0.24
const PEELS := 9
## what is in it -> [colour of its skin, colour under it]
const SKINS := {"raw_potatoes": [Food.POTATO_SKIN, Food.POTATO_PEELED], "raw_carrots": [Food.CARROT_RAW, Food.CARROT_PEELED], "apples": [Food.APPLE, Classics.FLESH]}

var _drum: Node3D
var _plate: Node3D
var _water: Bits
var _flying: Bits
var _peels: Array[MeshInstance3D] = []  # the pile in the little tray
var _clock := 0.0


func _init() -> void:
	accent = Palette.MUSTARD
	recipes = {"raw_potatoes": "peeled", "raw_carrots": "peeled_carrots", "apples": "peeled_apples"}
	cook_time = 5.0
	load_text = "mettre dans l'éplucheuse"
	start_text = "éplucher"
	sign_above = 0.36


func _build() -> void:
	_small_body()
	_drum = Shapes.pivot(self, Vector3(0, top + 0.03, 0.02))
	Shapes.part(_drum, Shapes.lathe(PackedVector2Array([Vector2(0, 0.02), Vector2(DRUM - 0.02, 0.02), Vector2(DRUM, 0.045), Vector2(DRUM + 0.005, DEEP),
		Vector2(DRUM + 0.012, DEEP + 0.012), Vector2(DRUM + 0.026, DEEP + 0.012), Vector2(DRUM + 0.032, DEEP), Vector2(DRUM + 0.03, 0.0), Vector2(0, 0.0)])), Vector3.ZERO, Palette.STEEL.lightened(0.2))
	Shapes.ring(_drum, DRUM + 0.01, DRUM + 0.045, Vector3(0, DEEP, 0), accent, "enamel")
	Shapes.ring(_drum, DRUM + 0.022, DRUM + 0.042, Vector3(0, 0.05, 0), accent, "enamel")
	_plate = Shapes.pivot(_drum, Vector3(0, 0.03, 0))
	Shapes.cylinder(_plate, DRUM - 0.03, 0.012, Vector3.ZERO, Palette.STEEL_DARK)
	for i in 3:
		var ridge := Shapes.rbox(_plate, Vector3(DRUM * 1.7, 0.014, 0.03), Vector3(0, 0.01, 0), Palette.DARK, 0.006)
		ridge.rotation.y = i * PI / 3.0
	# A tap bends over the drum.
	Shapes.cylinder(self, 0.02, 0.42, Vector3(0.24, top + 0.21, 0.25), Palette.STEEL_DARK)
	Shapes.cylinder(self, 0.018, 0.2, Vector3(0.17, top + 0.43, 0.18), Palette.STEEL_DARK).rotation = Vector3(PI / 2.0, PI / 4.0, 0)
	Shapes.cylinder(self, 0.03, 0.05, Vector3(0.1, top + 0.41, 0.11), Palette.STEEL)
	_water = _bits(Bits.new(Bits.ball(0.007), Color(0.7, 0.88, 1.0), Vector2.ONE * 0.3, 26, 0.45, 1.1, 6.0, 30.0))
	_flying = _bits(Bits.new(Bits.flake(Vector3(0.045, 0.004, 0.016)), Food.POTATO_SKIN, Vector2.ONE * 0.24, 26, 0.75, 2.0, 6.5, 38.0))
	_build_peel_tray()
	_control_band([-0.18, 0.18], 0.03, 0.58)  # above the tray
	# A red wheel opens the tap.
	Shapes.part(self, Shapes.lathe(PackedVector2Array([Vector2(0, 0.022), Vector2(0.04, 0.022), Vector2(0.046, 0.012), Vector2(0.04, 0.0), Vector2(0, 0.0)]), 72, 6, 0.1), Vector3(0.24, top + 0.44, 0.25), Palette.RED, "enamel")
	var potatoes: Array[Node3D] = []
	var carrots: Array[Node3D] = []
	var apples: Array[Node3D] = []
	for i in Config.BATCH:
		apples.append(Classics.bare_apple(_drum, _resting(i), 0.052, Food.APPLE))
		potatoes.append(Food.potato(_drum, 0.052, _resting(i), Food.POTATO_SKIN))
		carrots.append(Food.carrot(_drum, _resting(i), Food.CARROT_RAW, 0.155, false))
		carrots[i].rotation.y = i * 1.1
	batches = {"raw_potatoes": potatoes, "raw_carrots": carrots, "apples": apples}


func _bits(bits: Bits) -> Bits:
	bits.position.y = DEEP * 0.7
	_drum.add_child(bits)
	return bits


## It is what hangs crooked when the machine is broken.
func _build_peel_tray() -> void:
	const WIDE := Vector2(0.36, 0.06)
	var tray := Shapes.pivot(self, Vector3(0, -top + 0.022, front - 0.04))
	_come_off(tray, Vector2(0, -top + 0.036), WIDE)
	Shapes.rbox(tray, Vector3(0.34, 0.015, 0.14), Vector3.ZERO, Palette.STEEL, 0.006)
	Shapes.frame(tray, Vector2(0.36, 0.16), 0.0, 0.014, 0.045, Palette.STEEL.lightened(0.15))
	for i in PEELS:
		var peel := Shapes.rbox(tray, Vector3(0.09, 0.006, 0.026), Vector3(sin(i * 2.4) * 0.1, 0.016 + i * 0.005, cos(i * 3.1) * 0.03), Food.POTATO_SKIN, 0.003)
		peel.rotation = Vector3(0.3 * sin(i * 1.3), i * 1.9, 0.35 * cos(i * 2.1))
		_peels.append(peel)


## Where each vegetable lies in the drum: a ring of six, two on top.
func _resting(i: int) -> Vector3:
	var a := i * TAU / 6.0
	return Vector3(cos(a), 0, sin(a)) * (0.155 if i < 6 else 0.05) + Vector3(0, 0.09 if i < 6 else 0.16, 0)


## They turn paler as they get peeled, and the peelings pile up.
func _update_look() -> void:
	super()
	var look: Array = SKINS.get(what, SKINS.raw_potatoes)
	for piece in units:
		Food.paint(piece, look[0].lerp(look[1], progress()))
	var skin := Materials.of(look[0], "grain")
	_flying.material_override = skin
	for i in PEELS:
		_peels[i].visible = i < roundi(progress() * PEELS)
		_peels[i].material_override = skin


func _process(delta: float) -> void:
	super(delta)
	var on := is_running()
	_water.emitting = on
	_flying.emitting = on and progress() < 0.85
	if not on:
		_drum.rotation = Vector3.ZERO
		return
	_clock += delta
	_plate.rotation.y += delta * 16.0
	_drum.rotation = Vector3(sin(_clock * 31.0), 0, cos(_clock * 27.0)) * 0.012
	for i in units.size():
		var hop := absf(sin(_clock * (6.5 + i % 3) + i * 1.7))
		units[i].position = _resting(i).rotated(Vector3.UP, _clock * 5.0) * Vector3(1.0 - 0.15 * hop, 1, 1.0 - 0.15 * hop) + Vector3(0, hop * 0.13, 0)
		units[i].rotation += Vector3(7.0, 3.0, 5.0 if i % 2 == 0 else -5.0) * delta

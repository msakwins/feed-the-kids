extends "res://src/stations/cooker.gd"
## A peeler for potatoes and carrots: an open drum with a spinning rough
## plate. Vegetables tumble and hop in it, peelings fly, and pile up in front.

const Bits = preload("res://src/stations/bits.gd")

const DRUM := 0.25  # radius, inside
const DEEP := 0.24
const PEELS := 9

var _drum: Node3D
var _plate: Node3D
var _water: Bits
var _flying: Bits
var _peels: Array[MeshInstance3D] = []  # the pile in the little tray
var _clock := 0.0


func _init() -> void:
	accent = Palette.MUSTARD
	recipes = {"raw_potatoes": "peeled", "raw_carrots": "peeled_carrots"}
	cook_time = 5.0
	load_text = "mettre dans l'éplucheuse"
	start_text = "éplucher"
	sign_above = 0.36


func _build() -> void:
	Fittings.worktop(self, Vector2(size.x, size.z), top)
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
	Shapes.cylinder(self, 0.02, 0.5, Vector3(0.24, top + 0.27, 0.25), Palette.STEEL_DARK)
	Shapes.cylinder(self, 0.018, 0.2, Vector3(0.17, top + 0.51, 0.18), Palette.STEEL_DARK).rotation = Vector3(PI / 2.0, PI / 4.0, 0)
	Shapes.cylinder(self, 0.03, 0.05, Vector3(0.1, top + 0.49, 0.11), Palette.STEEL)
	_water = _bits(Bits.new(Bits.ball(0.007), Color(0.7, 0.88, 1.0), Vector2.ONE * 0.3, 26, 0.45, 1.1, 6.0, 30.0))
	_flying = _bits(Bits.new(Bits.flake(Vector3(0.045, 0.004, 0.016)), Food.POTATO_SKIN, Vector2.ONE * 0.24, 26, 0.75, 2.0, 6.5, 38.0))
	_build_peel_tray()
	_control_band([-0.2, 0.2], top - 0.21)  # below the tray
	_dress_body(top)
	# A red wheel opens the tap.
	Shapes.part(self, Shapes.lathe(PackedVector2Array([Vector2(0, 0.022), Vector2(0.04, 0.022), Vector2(0.046, 0.012), Vector2(0.04, 0.0), Vector2(0, 0.0)]), 72, 6, 0.1), Vector3(0.24, top + 0.52, 0.25), Palette.RED, "enamel")
	_door(Vector2(0, -0.14), Vector2(size.x - 0.16, 0.34))
	_vent(Vector3(0, -0.22, front - 0.018), size.x - 0.36, 4, Palette.CREAM.lightened(0.25))
	_feet()
	var potatoes: Array[Node3D] = []
	var carrots: Array[Node3D] = []
	for i in Config.BATCH:
		potatoes.append(Food.potato(_drum, 0.06, _resting(i), Food.POTATO_SKIN))
		carrots.append(Food.carrot(_drum, _resting(i), Food.CARROT_RAW, 0.17, false))
		carrots[i].rotation.y = i * 1.1
	batches = {"raw_potatoes": potatoes, "raw_carrots": carrots}


func _bits(bits: Bits) -> Bits:
	bits.position.y = DEEP * 0.7
	_drum.add_child(bits)
	return bits


func _build_peel_tray() -> void:
	var tray := Shapes.pivot(self, Vector3(0, top - 0.04, front - 0.1))
	Shapes.rbox(tray, Vector3(0.34, 0.015, 0.2), Vector3.ZERO, Palette.STEEL, 0.006)
	Shapes.frame(tray, Vector2(0.36, 0.22), 0.0, 0.014, 0.05, Palette.STEEL.lightened(0.15))
	for i in PEELS:
		var peel := Shapes.rbox(tray, Vector3(0.09, 0.006, 0.026), Vector3(sin(i * 2.4) * 0.1, 0.016 + i * 0.005, cos(i * 3.1) * 0.05), Food.POTATO_SKIN, 0.003)
		peel.rotation = Vector3(0.3 * sin(i * 1.3), i * 1.9, 0.35 * cos(i * 2.1))
		_peels.append(peel)


## Where each vegetable lies in the drum: a ring of six, two on top.
func _resting(i: int) -> Vector3:
	var a := i * TAU / 6.0
	return Vector3(cos(a), 0, sin(a)) * (0.155 if i < 6 else 0.05) + Vector3(0, 0.09 if i < 6 else 0.16, 0)


## They turn paler as they get peeled, and the peelings pile up.
func _update_look() -> void:
	super()
	var is_carrot := what == "raw_carrots"
	for piece in units:
		Food.paint(piece, Food.CARROT_RAW.lerp(Food.CARROT_PEELED, progress()) if is_carrot else Food.POTATO_SKIN.lerp(Food.POTATO_PEELED, progress()))
	var skin := Materials.of(Food.CARROT_RAW if is_carrot else Food.POTATO_SKIN, "grain")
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


func _spot(_now: Job) -> Vector3:
	return to_global(Vector3(0, top + 0.4, -0.08))


func is_poured(_thing: String) -> bool:
	return true


func lands(now: Job, item: HandView) -> Vector3:
	return _above(now, item, Vector3(0, top + 0.4, -0.12)) if now.had != null else _spot(now)

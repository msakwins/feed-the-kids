extends "res://src/stations/cooker.gd"
## The stove: a pan for each steak, sausage, omelette or crêpe. More of them can be bought (Config.MORE).
## They come down from left to right, and the spatula flattens them.

const Bits = preload("res://src/stations/bits.gd")

const Dishes = preload("res://src/art/dishes.gd")
const Classics = preload("res://src/art/classics.gd")

## what is on it -> [colour raw, colour cooked]
const COLORS := {
	"raw_steak": [Food.STEAK_RAW, Food.STEAK_DONE], "beaten_eggs": [Dishes.EGG_RAW, Dishes.OMELETTE],
	"raw_sausage": [Dishes.SAUSAGE_RAW, Dishes.SAUSAGE], "raw_merguez": [Dishes.MERGUEZ_RAW, Dishes.MERGUEZ], "batter": [Dishes.BATTER, Dishes.CREPE], "bacon": [Classics.BACON_RAW, Classics.BACON_DONE],
	"raw_beef": [Classics.BEEF_RAW, Classics.BEEF_DONE],
}
const HOLDS := 4
const PANS := [Vector2(0.28, 0.19), Vector2(-0.19, 0.19), Vector2(0.28, -0.2), Vector2(-0.19, -0.2)]  # from the left of the cook
const PAN := 0.168  # radius
const THICK := 1.75  # how much higher, once improved twice
const LAYS := 0.7  # seconds to lay all of them…
const FALLS := 0.14  # …and for each to come down
const FOLLOWS := 0.2  # the spatula taps those that are down: it starts later
const FAR_LEFT := 0.28  # where the first ones go
const SPATULA := Vector3(-0.465, -0.02, -0.05)  # where it lies

var _spits: Bits
var _heat: StandardMaterial3D  # of the ridges
var _had := 0  # how many lay on it just before
var _from := 0  # the first of those being laid now
var _laid := -1.0  # seconds since then; less than 0 = none is
var _sizzle := 0.0
var _spatula: Node3D


func _init() -> void:
	recipes = {"raw_steak": "steaks", "beaten_eggs": "omelettes", "raw_sausage": "sausages", "raw_merguez": "merguez", "batter": "plain_crepes", "bacon": "grilled_bacon", "raw_beef": "beef"}
	cook_time = 10.0
	burn_time = 15.0
	fire_at = Vector3(0, 0.48, 0)
	sign_above = 0.38
	load_text = "mettre sur la plaque"
	start_text = "allumer la plaque"


func _build() -> void:
	Fittings.worktop(self, Vector2(size.x, size.z), top)
	_heat = Materials.glowing(SEAM, Color(1.0, 0.32, 0.08), 0.0)
	# Two sunk plates, a stand of cast iron over each fire.
	for x: float in [0.28, -0.19]:
		Shapes.rbox(self, Vector3(0.44, 0.02, 0.82), Vector3(x, top + 0.03, 0), Palette.CORAL, 0.009, "enamel")
		Shapes.rbox(self, Vector3(0.41, 0.018, 0.79), Vector3(x, top + 0.034, 0), Palette.DARK, 0.008)
	for pan: Vector2 in PANS:
		var fire := Vector3(pan.x, top, pan.y)
		Shapes.cylinder(self, 0.062, 0.022, fire + Vector3(0, 0.05, 0), SEAM)
		Shapes.ring(self, 0.066, 0.092, fire + Vector3(0, 0.052, 0), SEAM).material_override = _heat
		for k in 4:
			var way := Vector3(1, 0, 0).rotated(Vector3.UP, k * PI / 2.0 + PI / 4.0)
			Shapes.rod(self, fire + way * 0.06 + Vector3(0, 0.072, 0), fire + way * 0.18 + Vector3(0, 0.072, 0), 0.011, SEAM)
			Shapes.rod(self, fire + way * 0.18 + Vector3(0, 0.072, 0), fire + way * 0.18 + Vector3(0, 0.04, 0), 0.011, SEAM)
	_put_pans(_when(Shapes.pivot(self), 0, 1), 1.0)
	Shapes.rbox(self, Vector3(size.x, 0.26, 0.05), Vector3(0, top + 0.14, -front - 0.03), Palette.STEEL.lightened(0.15), 0.02)
	Shapes.cylinder(self, 0.034, size.x, Vector3(0, top + 0.27, -front - 0.03), Palette.STEEL.lightened(0.25), "steel").rotation.z = PI / 2.0
	_build_bottles()
	Fittings.gauge(self, Vector3(-0.3, top + 0.16, -front - 0.056), 0.062, Palette.ORANGE, 0.3)
	_dress_body(top)
	_control_band([-0.42, -0.24, 0.24, 0.42])
	_door(Vector2(0, -0.12), Vector2(size.x - 0.14, 0.42))
	_door_handle(Vector2(0, -0.12), Vector2(size.x - 0.14, 0.42), 0.4)
	_rail(top - 0.27, size.x - 0.1)
	_feet()
	_add_steam(Vector3(0.04, top + 0.12, 0), Vector2(0.8, 0.6))
	_spatula = Tableware.spatula(self)
	_spatula.position = SPATULA + Vector3(0, _grill_y() + 0.004, 0)
	_spits = Bits.new(Bits.ball(0.006), Color(1.0, 0.86, 0.55), Vector2(0.8, 0.6), 6, 0.35, 0.5, 5.0, 15.0)
	_spits.position.y = _grill_y()
	add_child(_spits)
	var steaks: Array[Node3D] = []
	for i in HOLDS:
		steaks.append(Food.patty(self, _place(i), Food.STEAK_RAW, 0.11))
	batches = {"raw_steak": steaks}
	for put: String in ["beaten_eggs", "raw_sausage", "raw_merguez", "batter", "raw_beef", "bacon"]:
		var pieces: Array[Node3D] = []
		for i in HOLDS:
			pieces.append(Dishes.on_grill(self, _place(i), put))
		batches[put] = pieces


## More than a cook takes from it in one go is needed for a dish: the next ones go with those in hand.
func _tops_up(hand) -> bool:
	return state == "ready" and hand != null and hand.t == recipes[what] and hand.n < Config.BATCH


func holds(_put := what) -> int:
	return HOLDS


## Oil, salt and pepper on the ledge at the back.
func _build_bottles() -> void:
	Shapes.rbox(self, Vector3(0.5, 0.025, 0.12), Vector3(0.24, top + 0.27, -front - 0.07), Palette.STEEL, 0.008)
	for bottle: Array in [[0.08, 0.034, 0.17, Palette.YELLOW, Palette.GREEN], [0.24, 0.028, 0.1, Palette.CHINA, Palette.STEEL_DARK], [0.36, 0.028, 0.1, Palette.DARK, Palette.STEEL]]:
		Shapes.cylinder(self, bottle[1], bottle[2], Vector3(bottle[0], top + 0.283 + bottle[2] / 2.0, -front - 0.07), bottle[3])
		Shapes.cylinder(self, bottle[1] * 0.7, 0.04, Vector3(bottle[0], top + 0.3 + bottle[2], -front - 0.07), bottle[4])


func _update_look() -> void:
	super()
	if not COLORS.has(what):
		return
	for piece in units:
		Food.cook(piece, COLORS[what][0], COLORS[what][1], state, progress())


func _on_used() -> void:
	if state == "loaded" and count > _had:
		_from = _had
		_laid = 0.0
		_lay(0.0)
	super()


## One after the other; the spatula follows them, then goes back to its place.
func _lay(delta: float) -> void:
	_had = count
	var to := SPATULA + Vector3(0, _grill_y() + 0.004, 0)
	if _laid >= 0.0:
		var gone := clampf((_laid - FOLLOWS) / (LAYS - FOLLOWS), 0.0, 1.0)
		to = Vector3(lerpf(FAR_LEFT, -FAR_LEFT, gone), _grill_y() + 0.1 - 0.025 * absf(sin(gone * PI * 4.0)), -0.08)
	_spatula.position = _spatula.position.lerp(to, 1.0 - exp(-20.0 * delta))
	if _laid < 0.0:
		return
	_laid += delta
	var done := _laid > LAYS or state != "loaded"  # switched on already: all are down
	for i in range(_from, mini(count, units.size())):
		var share := 1.0 if done else clampf((_laid - _leaves(i)) / FALLS, 0.0, 1.0)
		units[i].visible = share > 0.0
		units[i].position = _place(i) + Vector3(0, 0.12 * (1.0 - share * share), 0)
	if done:
		_laid = -1.0


## From the left of the cook to their right, those at the back first.
func _leaves(i: int) -> float:
	var place := _place(i)
	return (LAYS - FALLS - 0.08) * inverse_lerp(FAR_LEFT, -FAR_LEFT, place.x) + (0.06 if place.z < 0.0 else 0.0)


func _process(delta: float) -> void:
	super(delta)
	_spits.emitting = is_running()
	var glow := 0.35 if is_on() and works() else 0.0
	_heat.emission_energy_multiplier = lerpf(_heat.emission_energy_multiplier, glow, minf(1.0, 3.0 * delta))
	_lay(delta)
	if not is_running():
		return
	_sizzle += delta
	for i in mini(count, units.size()):
		units[i].position.y = _grill_y() + 0.0025 * absf(sin(_sizzle * 9.0 + i * 1.9))


func _place(i: int) -> Vector3:
	return Vector3(PANS[i].x, _grill_y(), PANS[i].y)


## Wide burners all around the pans, then thick pans.
func _dress_up() -> void:
	var burners := _when(Shapes.pivot(self), 1)
	for pan: Vector2 in PANS:
		Shapes.part(burners, Shapes.lathe(PackedVector2Array([Vector2(0.158, 0.0), Vector2(0.158, 0.016), Vector2(0.163, 0.021), Vector2(0.182, 0.021), Vector2(0.188, 0.015), Vector2(0.19, 0.0)])), Vector3(pan.x, top + 0.04, pan.y), accent, "enamel")
	_put_pans(_when(Shapes.pivot(self), 2), THICK)


func _put_pans(on: Node3D, tall: float) -> void:
	for i in PANS.size():
		_pan(on, Vector3(PANS[i].x, top + 0.083, PANS[i].y), [Vector2(0.35, -0.94), Vector2(-0.35, -0.94)][i % 2] if i >= 2 else [Vector2(-0.5, -0.87), Vector2(0.5, -0.87)][i], tall)


## A round pan with a thick rim, its handle toward `way`. `tall`: how much higher than a plain one.
func _pan(on: Node3D, at: Vector3, way: Vector2, tall := 1.0) -> void:
	const r := PAN
	var it := Shapes.pivot(on, at)
	var more := 0.056 * (tall - 1.0)
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(r + 0.002, 0.056 + more), Vector2(r + 0.009, 0.051 + more), Vector2(r + 0.006, 0.044 + more), Vector2(r - 0.004 * minf(1.0, 2.0 - tall), 0.03 + more * 0.4), Vector2(r - 0.018, 0.01), Vector2(r - 0.034, 0.0), Vector2(0, 0.0)])), Vector3.ZERO, Palette.CORAL, "enamel")
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0, 0.009), Vector2(r - 0.036, 0.009), Vector2(r - 0.022, 0.018), Vector2(r - 0.01, 0.04 + more * 0.8), Vector2(r - 0.004, 0.054 + more), Vector2(r + 0.002, 0.056 + more)])), Vector3.ZERO, Palette.CHINA, "enamel")
	Shapes.ring(it, r - 0.05, r - 0.045, Vector3(0, 0.009, 0), Palette.CHINA.darkened(0.12), "enamel")  # drawn at the bottom
	if tall > 1.0:
		Shapes.ring(it, r - 0.004, r + 0.0095, Vector3(0, 0.04 + more * 0.75, 0), Palette.MUSTARD, "enamel")
	it = Shapes.pivot(it, Vector3(0, more, 0))
	var out := Vector3(way.x, 0, way.y)
	Shapes.rod(it, out * (r - 0.004) + Vector3(0, 0.042, 0), out * (r + 0.035) + Vector3(0, 0.052, 0), 0.014, Palette.CORAL, "enamel")
	Shapes.rod(it, out * (r + 0.03) + Vector3(0, 0.051, 0), out * (r + 0.045) + Vector3(0, 0.055, 0), 0.021, Palette.MUSTARD, "enamel")
	Shapes.rod(it, out * (r + 0.045) + Vector3(0, 0.055, 0), out * (r + 0.14) + Vector3(0, 0.072, 0), 0.0185, Palette.WOOD, "wood")
	for side: float in [-1.0, 1.0]:  # rivets
		var across := Vector3(-way.y, 0, way.x) * side * 0.016
		Shapes.sphere(it, 0.006, 0.012, out * (r - 0.009) + across + Vector3(0, 0.038, 0), Palette.MUSTARD)


func _grill_y() -> float:
	return top + 0.099

extends "res://src/stations/cooker.gd"
## The griddle: eight steaks, fish, sausages, omelettes or crêpes at once. They sizzle, and
## half way through a spatula flips them one after the other.

const Bits = preload("res://src/stations/bits.gd")

const Dishes = preload("res://src/art/dishes.gd")

## what is on it -> [colour raw, colour cooked]
const COLORS := {
	"raw_steak": [Food.STEAK_RAW, Food.STEAK_DONE], "raw_fish": [Food.FISH_RAW, Food.FISH_DONE], "eggs": [Dishes.EGG_RAW, Dishes.OMELETTE],
	"raw_sausage": [Dishes.SAUSAGE_RAW, Dishes.SAUSAGE], "raw_merguez": [Dishes.MERGUEZ_RAW, Dishes.MERGUEZ], "batter": [Dishes.BATTER, Dishes.CREPE],
}
const FLIP_START := 0.42  # of the cooking time
const FLIP_EVERY := 0.32
const FLIP_TIME := 0.5
const FLIPS := 0.5  # of the cooking time, at most
const MOST := 16
const LAY_EVERY := 0.15
const LAY_TIME := 0.24
const PRESSES := 0.3  # seconds for each, with the spatula
const ASIDE := 0.7  # its handle goes to the right of the cook: held from above, fingers around it

var _spits: Bits
var _heat: StandardMaterial3D  # of the ridges
var _spatula: Node3D
var _had := 0  # how many lay on it just before
var _from := 0  # the first of those being laid now
var _laid := -1.0  # seconds since then; less than 0 = none is
var _cook_at := 0.0  # where who does it stands, along it


func _init() -> void:
	recipes = {"raw_steak": "steaks", "raw_fish": "cooked_fish", "eggs": "omelettes", "raw_sausage": "sausages", "raw_merguez": "merguez", "batter": "crepes"}
	cook_time = 8.0
	burn_time = 15.0
	fire_at = Vector3(0, 0.48, 0)
	sign_above = 0.38
	load_text = "mettre sur la plaque"
	start_text = "allumer la plaque"


func _build() -> void:
	# A steel top, the black ridged plate in it, and a splashback.
	Fittings.worktop(self, Vector2(size.x, size.z), top)
	Shapes.rbox(self, Vector3(size.x - 0.2, 0.03, size.z - 0.16), Vector3(0, top + 0.035, 0), Palette.DARK, 0.012)
	_heat = Materials.glowing(SEAM, Color(1.0, 0.32, 0.08), 0.0)
	for i in 9:
		Shapes.rbox(self, Vector3(size.x - 0.3, 0.016, 0.018), Vector3(0, top + 0.052, -0.3 + i * 0.075), SEAM, 0.007).material_override = _heat
	Shapes.rbox(self, Vector3(size.x, 0.26, 0.05), Vector3(0, top + 0.14, -front - 0.03), Palette.STEEL.lightened(0.15), 0.02)
	Shapes.cylinder(self, 0.034, size.x, Vector3(0, top + 0.27, -front - 0.03), Palette.STEEL.lightened(0.25), "steel").rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:  # low guards on both sides
		Shapes.rbox(self, Vector3(0.028, 0.12, size.z - 0.16), Vector3(side * (size.x / 2.0 - 0.025), top + 0.07, 0.05), Palette.STEEL.lightened(0.15), 0.012, "steel")
	_build_bottles()
	# A gutter for the grease, screws and a dial on the splashback, a cloth on the rail.
	Shapes.rbox(self, Vector3(size.x - 0.26, 0.012, 0.035), Vector3(0, top + 0.034, front + 0.05), SEAM, 0.005)
	Fittings.gauge(self, Vector3(-0.5, top + 0.16, -front - 0.056), 0.062, Palette.ORANGE, 0.3)
	_dress_body(top)
	_control_band([-0.75, -0.5, -0.25, 0.25, 0.5, 0.75])
	_door(Vector2(-0.4, -0.12), Vector2(1.0, 0.42))
	_door(Vector2(0.58, -0.12), Vector2(0.68, 0.42))
	_door_handle(Vector2(-0.4, -0.12), Vector2(1.0, 0.42), 0.4)
	_door_handle(Vector2(0.58, -0.12), Vector2(0.68, 0.42), 0.3)
	_rail(top - 0.27, size.x - 0.1)
	_feet()
	_add_steam(Vector3(0, top + 0.12, 0), Vector2(1.5, 0.5))
	_spits = Bits.new(Bits.ball(0.006), Color(1.0, 0.86, 0.55), Vector2(1.5, 0.5), 8, 0.35, 0.5, 5.0, 15.0)
	_spits.position.y = _grill_y()
	add_child(_spits)
	_spatula = Shapes.pivot(self)
	Shapes.rbox(_spatula, Vector3(0.17, 0.008, 0.18), Vector3(0, -0.035, 0), Palette.STEEL.lightened(0.2), 0.003)
	Shapes.rbox(_spatula, Vector3(0.025, 0.015, 0.2), Vector3(0, 0.0, -0.17), Palette.STEEL, 0.006).rotation.x = 0.35
	Shapes.rbox(_spatula, Vector3(0.04, 0.035, 0.2), Vector3(0, 0.08, -0.34), Palette.TERRACOTTA, 0.016).rotation.x = 0.35
	var steaks: Array[Node3D] = []
	var fish: Array[Node3D] = []
	for i in MOST:
		steaks.append(Food.patty(self, _place(i), Food.STEAK_RAW, 0.11))
		fish.append(Food.fish(self, _place(i), Food.FISH_RAW, 0.26))
	batches = {"raw_steak": steaks, "raw_fish": fish}
	for put: String in ["eggs", "raw_sausage", "raw_merguez", "batter"]:
		var pieces: Array[Node3D] = []
		for i in MOST:
			pieces.append(Dishes.on_grill(self, _place(i), put))
		batches[put] = pieces


## With more on it, they lie closer to each other.
func equip() -> void:
	super()
	for put: String in batches:
		for i in MOST:
			batches[put][i].position = _place(i)


## Oil, salt and pepper on the ledge at the back.
func _build_bottles() -> void:
	Shapes.rbox(self, Vector3(0.6, 0.025, 0.12), Vector3(0.6, top + 0.27, -front - 0.07), Palette.STEEL, 0.008)
	for bottle: Array in [[0.42, 0.034, 0.17, Palette.YELLOW, Palette.GREEN], [0.6, 0.028, 0.1, Palette.CHINA, Palette.STEEL_DARK], [0.72, 0.028, 0.1, Palette.DARK, Palette.STEEL]]:
		Shapes.cylinder(self, bottle[1], bottle[2], Vector3(bottle[0], top + 0.283 + bottle[2] / 2.0, -front - 0.07), bottle[3])
		Shapes.cylinder(self, bottle[1] * 0.7, 0.04, Vector3(bottle[0], top + 0.3 + bottle[2], -front - 0.07), bottle[4])


func _update_look() -> void:
	super()
	if not COLORS.has(what):
		return
	var color := Food.cooking_color(COLORS[what][0], COLORS[what][1], state, progress())
	for piece in units:
		Food.paint(piece, color)


func _on_used() -> void:
	if state == "loaded" and count > _had:
		_from = _had
		_laid = 0.0
	super()


## Cooks lay them down one after the other: each goes from a hand to its place.
func _lay(delta: float) -> void:
	_had = count
	if _laid < 0.0:
		return
	_laid += delta
	var done := _laid > _laying() or state != "loaded"  # switched on already: all are down
	for i in range(_from, mini(count, units.size())):
		var share := 1.0 if done else clampf((_laid - 0.12 - (i - _from) * LAY_EVERY) / LAY_TIME, 0.0, 1.0)
		units[i].visible = share > 0.0 or i == _next()  # the next one waits in the hand
		units[i].position = (_hand() + Vector3(-0.03, -0.04, 0.06)).lerp(_place(i), share) + Vector3(0, 0.04 * sin(share * PI), 0)
	if done:
		_laid = -1.0


func _laying() -> float:
	return _lands(count) + 2.0 * PRESSES


## The first one still in the hand.
func _next() -> int:
	return _from + maxi(0, ceili((_laid - 0.12) / LAY_EVERY))


## The left one, that lays them down, over the front of the plate.
func _hand() -> Vector3:
	return Vector3(_cook_at + 0.24, top + 0.22 + 0.03 * sin(maxf(0.0, _laid - 0.12) * TAU / LAY_EVERY), -0.3)


## The right one has the spatula. It waits above while food goes by under it, then presses those
## in front of the cook, on its side, one after the other.
func _press_down(delta: float) -> void:
	var at := Vector3(_cook_at - 0.2, top + 0.27, -0.08)
	var under := range(_from, mini(count, MOST)).filter(func(i): return _place(i).x < _cook_at - 0.05)
	var since := _laid - _lands(under[-1]) if not under.is_empty() else -1.0
	under = under.filter(func(i): return _place(i).x > _cook_at - 0.4 and _place(i).z < 0.0)  # within reach
	if since > 0.0 and not under.is_empty():
		at = _place(under[mini(int(since / PRESSES), under.size() - 1)])
		at.z = maxf(at.z, -0.12)
		at.y += 0.07 + 0.08 * (1.0 - sin(fmod(since / PRESSES, 1.0) * PI))
	var soon := 1.0 - exp(-20.0 * delta)
	_spatula.position = _spatula.position.lerp(at, soon)
	_spatula.rotation = Vector3(0, ASIDE, 0)
	_spatula.visible = true


## When one is in its place.
func _lands(i: int) -> float:
	return 0.12 + (i - _from) * LAY_EVERY + LAY_TIME


func work(now: Job) -> Array:
	if not now.what.begins_with("put"):
		return super(now)
	_cook_at = clampf(to_local(now.ahead()).x, -0.45, 0.45)
	if _laid < 0.0 and now.t > 0.2 or now.t > 4.0:
		return []
	return [[to_global(_hand()), -global_basis.x, true], [_spatula.to_global(Vector3(0, 0.085, -0.34)), _spatula.global_basis.z, false]]


func _process(delta: float) -> void:
	super(delta)
	_lay(delta)
	_spits.emitting = is_running()
	var glow := 0.35 if is_on() and works() else 0.0
	_heat.emission_energy_multiplier = lerpf(_heat.emission_energy_multiplier, glow, minf(1.0, 3.0 * delta))
	var since := timer - cook_time * FLIP_START
	var every := minf(FLIP_EVERY, cook_time * FLIPS / maxi(1, count))
	_spatula.visible = state == "cooking" and since > -0.25 and since < count * every + 0.35
	if _laid >= 0.0:
		_press_down(delta)
	else:
		_spatula.rotation.y = 0.0
	if not is_running():
		return
	for i in mini(count, units.size()):
		var flip := clampf((since - i * every) / FLIP_TIME, 0.0, 1.0)
		units[i].position.y = _grill_y() + sin(flip * PI) * 0.13
		# Half a turn. On edge, it swaps sides unseen: the same face always lands up.
		units[i].rotation.x = (flip if flip < 0.5 else flip - 1.0) * PI
	if _spatula.visible:
		var turn := clampf(since / every, 0.0, count - 1.0)
		var lift := maxf(0.0, sin(fmod(turn, 1.0) * PI))
		_spatula.position = _spatula.position.lerp(_place(int(turn)) + Vector3(0, 0.02 + 0.09 * lift, 0), minf(1.0, 22.0 * delta))
		_spatula.rotation.x = 0.5 * lift


func _place(i: int) -> Vector3:
	if holds() > 12:
		return Vector3(-0.68 + (i % 6) * 0.272 + (0.136 if i >= 12 else 0.0), _grill_y(), (int(i / 6.0) - 1) * 0.225)
	if holds() > Config.BATCH:
		return Vector3(-0.68 + (i % 6) * 0.272, _grill_y(), -0.15 if i < 6 else 0.15)
	return Vector3(-0.66 + (i % 4) * 0.44, _grill_y(), -0.16 if i < 4 else 0.16)


func _grill_y() -> float:
	return top + 0.085

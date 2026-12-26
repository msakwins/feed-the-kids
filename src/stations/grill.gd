extends "res://src/stations/cooker.gd"
## The griddle: eight steaks, fish, sausages, omelettes or crêpes at once. A cook slides them off a tray, from left to right.

const Bits = preload("res://src/stations/bits.gd")

const Dishes = preload("res://src/art/dishes.gd")

## what is on it -> [colour raw, colour cooked]
const COLORS := {
	"raw_steak": [Food.STEAK_RAW, Food.STEAK_DONE], "raw_fish": [Food.FISH_RAW, Food.FISH_DONE], "eggs": [Dishes.EGG_RAW, Dishes.OMELETTE],
	"raw_sausage": [Dishes.SAUSAGE_RAW, Dishes.SAUSAGE], "raw_merguez": [Dishes.MERGUEZ_RAW, Dishes.MERGUEZ], "batter": [Dishes.BATTER, Dishes.CREPE],
}
const MOST := 16
const LAYS := 1.9  # seconds to lay all of them…
const STARTS := 0.2  # …from this moment…
const SLIDE := 0.3  # …and for each to slide down
const FAR_LEFT := 0.68  # where the first ones go
const ARMS := 0.4  # how far aside a tray goes

var _spits: Bits
var _heat: StandardMaterial3D  # of the ridges
var _had := 0  # how many lay on it just before
var _from := 0  # the first of those being laid now
var _laid := -1.0  # seconds since then; less than 0 = none is
var _sizzle := 0.0
var _tray := Vector3.ZERO  # its front edge
var _laid_by := 0.0  # where who does it stands, along it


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
		_lay(0.0)
	super()


## Each one leaves the front edge of the tray when it is over its place.
func _lay(delta: float) -> void:
	_had = count if _awaited == 0 else _had
	if _laid < 0.0:
		return
	_laid += delta
	var done := _laid > LAYS or state != "loaded"  # switched on already: all are down
	for i in range(_from, mini(count, units.size())):
		var share := 1.0 if done else clampf((_laid - _leaves(i)) / SLIDE, 0.0, 1.0)
		var place := _place(i)
		var edge := Vector3(lerpf(place.x, _tray.x, 0.5), _tray.y, minf(_tray.z, place.z))
		units[i].visible = share > 0.0
		units[i].position = edge.lerp(place, smoothstep(0.0, 1.0, share))
		units[i].position.y = lerpf(edge.y, place.y, share * share)
	if done:
		_laid = -1.0


## From the left of the cook to their right, those at the back first.
func _leaves(i: int) -> float:
	var place := _place(i)
	return STARTS + (LAYS - STARTS - SLIDE - 0.25) * inverse_lerp(FAR_LEFT, -FAR_LEFT, place.x) + (0.12 if place.z < 0.0 else 0.0)


func is_poured(_thing: String) -> bool:
	return true


func lets_go(_thing: String) -> float:
	return LAYS


func lands_after(what_for: String) -> float:
	return Job.GOES if what_for == "put" else super(what_for)


## Low over the plate, on the left of the cook.
func lands(now: Job, item: HandView) -> Vector3:
	if now.had == null:
		return super(now, item)
	_laid_by = clampf(to_local(now.ahead()).x, -0.3, 0.3)
	return _above(now, item, Vector3(_laid_by + ARMS, _grill_y() + 0.07, -0.12))


func gesture(now: Job, item: HandView, share: float) -> Array:
	var along := clampf(inverse_lerp(STARTS, LAYS - SLIDE - 0.25, share * LAYS), 0.0, 1.0)
	item.global_position += now.aside() * ARMS * 2.0 * smoothstep(0.0, 1.0, along)
	item.lean_out(share, STARTS / LAYS, along)
	_tray = to_local(item.edge())
	return [null, null]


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
	if holds() > 12:
		return Vector3(-0.68 + (i % 6) * 0.272 + (0.136 if i >= 12 else 0.0), _grill_y(), (int(i / 6.0) - 1) * 0.225)
	if holds() > Config.BATCH:
		return Vector3(-0.68 + (i % 6) * 0.272, _grill_y(), -0.15 if i < 6 else 0.15)
	return Vector3(-0.66 + (i % 4) * 0.44, _grill_y(), -0.16 if i < 4 else 0.16)


func _grill_y() -> float:
	return top + 0.085

extends "res://src/stations/cooker.gd"
## The stand mixer, on a counter. What a dish needs goes in its bowl in any order; once it is all there, it mixes.

const Dishes = preload("res://src/art/dishes.gd")
const Classics = preload("res://src/art/classics.gd")

## What comes out -> [the dishes it is for, what goes in].
const MIXES := {
	"beaten_eggs": [["omelette"], ["eggs", "milk"]],
	"batter": [["crepes"], ["flour", "eggs", "milk"]],
	"dough": [["donuts"], ["flour", "eggs", "milk"]],
	"mash": [["mash", "hachis"], ["boiled_potatoes", "milk", "butter"]],
	"pizza_dough": [["pizza"], ["flour"]],
	"white_sauce": [["lasagna"], ["flour", "milk", "butter"]],
	"frangipane": [["galette"], ["almonds", "sugar", "butter"]],
	"log_batter": [["log"], ["flour", "eggs", "sugar"]],
}
const PICTURES := {"omelette": "omelettes", "log": "log_slices"}  # of the dishes that have another name there
## The colour of each thing in the bowl…
const COLORS := {"flour": Color(0.98, 0.95, 0.88), "sugar": Color(0.99, 0.98, 0.95), "eggs": Dishes.EGG_RAW, "milk": Color(0.98, 0.96, 0.91), "butter": Color(0.99, 0.87, 0.5),
	"boiled_potatoes": Food.MASH, "almonds": Dishes.FRANGIPANE}
const YELLOW := Color(0.99, 0.78, 0.2)
const BLUE := Color(0.16, 0.5, 0.8)
const WIRE := Color(0.8, 0.8, 0.78)
const SIZE := 0.92  # of the drawing below
const SHAFT := Vector3(0, 0.412, 0.13)  # what turns hangs there
const BOWL := Vector3(0, 0.062, 0.13)
const BOWL_WIDE := 0.172
const LEVELS := [0.06, 0.145]  # in the bowl, with one thing in it, then with four
const WIDE := [0.115, 0.147]  # …and how far it reaches
const CARD_ABOVE := 0.14
const CARD_ROW := 0.1  # half of a dish on it

var _added: Array = []  # what went in after the first thing
var _whisk: Node3D
var _food: MeshInstance3D  # what is in the bowl
var _swirl: MeshInstance3D  # on it, once mixed
var _pieces := {}  # thing -> its pieces, until they are mixed in
var _card: FloatCard  # what the dish needs


func _init() -> void:
	accent = Palette.MUSTARD
	cook_time = 4.0
	load_text = "mettre dans le batteur"
	start_text = "mélanger"


func start_batch(put: String, n: int) -> void:
	_added = []
	super(put, n)


func reset() -> void:
	_added = []
	super()


func used_today() -> bool:
	return super() if kind in Config.MORE_MACHINES else not _today().is_empty()


func refresh() -> void:
	var was_there := visible
	super()
	if game.is_loaded and visible != was_there:
		game.worktop.settle(kind)
		game.canteen.list_spots()


## What today's dishes want from it.
func _today() -> Array:
	var foods: Array = game.service.all_foods()
	return MIXES.keys().filter(func(mix): return MIXES[mix][0].any(func(dish): return dish in foods))


## Those that all of these go in.
func _mixes(things: Array) -> Array:
	return _today().filter(func(mix): return things.all(func(thing): return thing in MIXES[mix][1]))


## The one that is all there ("" = none).
func _mix() -> String:
	for mix: String in _mixes([what] + _added):
		if MIXES[mix][1].size() == _added.size() + 1:
			return mix
	return ""


func holds(_put := what) -> int:
	return Config.BATCH


func _accepts(hand) -> bool:
	return hand != null and not _mixes([hand.t]).is_empty()


func _adds(hand) -> bool:
	return state == "loaded" and hand != null and hand.t != what and not hand.t in _added and not _mixes([what, hand.t] + _added).is_empty()


func _put_in(peer: int, hand: Dictionary) -> void:
	if state != "loaded":
		_added = []
		super(peer, hand)
		return
	_added = _added + [hand.t]
	count = mini(count, hand.n)
	game.hands.empty(peer)


func prompt(hand) -> String:
	if state != "loaded" or _adds(hand):
		return super(hand)
	var mixes := _mixes([what] + _added)
	if _mix() == "":
		return "%s · %d / %d" % [_dish_of(mixes[0]), _added.size() + 1, MIXES[mixes[0]][1].size()] if mixes.size() == 1 else "Ajouter le reste"
	if not works():
		return super(hand)
	return "E : " + start_text + (" · " + _dish_of(_mix()) if mixes.size() > 1 else "")


func _dish_of(mix: String) -> String:
	var foods: Array = game.service.all_foods()
	return Menu.FOODS[MIXES[mix][0].filter(func(dish): return dish in foods)[0]].menu


func _use(peer: int, hand) -> void:
	if state == "loaded" and not _adds(hand) and _mix() == "":
		return
	super(peer, hand)


func _output() -> Dictionary:
	return {"t": _mix(), "n": Menu.helpings(_mix(), count, game.service.all_foods())}


## Every dish that can still come out, for what is in or in the hands: [its picture, what it needs: [ingredient, is it in?]].
func dishes() -> Array:
	var hand = game.hands.of(game.network.my_id())
	var there: Array = [what] + _added if state == "loaded" else [hand.t] if state == "idle" and hand != null and hand.has("n") else []
	if there.is_empty():
		return []
	var foods: Array = game.service.all_foods()
	return _mixes(there).map(func(mix):
		var dish: String = MIXES[mix][0].filter(func(food): return food in foods)[0]
		return [PICTURES.get(dish, dish), MIXES[mix][1].map(func(thing): return [thing, state == "loaded" and thing in there])])


func snapshot() -> Array:
	return super() + [_added]


func apply_snapshot(data: Array) -> void:
	super(data)
	_added = data[7]


func _look() -> Array:
	return super() + [_added.duplicate()]


# --- Its look ---

func _build() -> void:
	var it := Shapes.pivot(self, Vector3(0, -top, 0))
	it.rotation.y = PI
	it.scale = Vector3.ONE * SIZE
	Shapes.shadow(it, Vector2(0.34, 0.56), Vector3(0, 0.003, 0.02), 0.07, 0.35)
	_build_body(it)
	_build_dial(it)
	_whisk = Shapes.pivot(it, SHAFT)
	_build_whisk()
	_build_bowl(Shapes.pivot(it, BOWL))
	_card = FloatCard.new()
	_card.position = Vector3(0, top + CARD_ABOVE, 0)
	add_child(_card)


## The foot, round in front under the bowl, the neck and the head.
func _build_body(it: Node3D) -> void:
	var line := PackedVector2Array()
	for i in 25:
		line.append(Vector2.from_angle(PI + PI * i / 24.0) * 0.185 - Vector2(0, 0.13))
	for i in 9:
		line.append(Vector2.from_angle(PI * i / 8.0) * Vector2(0.135, 0.09) + Vector2(0, 0.2))
	Shapes.part(it, Shapes.slab("mixer_foot", line, 0.055, 0.02), Vector3(0, 0.034, 0), YELLOW, "smooth").rotation.x = -PI / 2.0
	var neck := []
	for ring: Array in [[0.045, -0.2, 0.118, 0.1], [0.09, -0.205, 0.1, 0.085], [0.2, -0.215, 0.084, 0.072], [0.32, -0.215, 0.083, 0.074], [0.43, -0.2, 0.09, 0.09], [0.5, -0.185, 0.09, 0.1]]:
		neck.append([Vector3(0, ring[0], ring[1]), Vector3(ring[2], 0, 0), Vector3(0, 0, ring[3])])
	Shapes.part(it, Shapes.loft("mixer_neck", neck, 5, 40), Vector3.ZERO, YELLOW, "smooth")
	var head := []
	for ring: Array in [[-0.345, 0.004, 0.52], [-0.34, 0.036, 0.52], [-0.325, 0.066, 0.522], [-0.285, 0.098, 0.527], [-0.19, 0.123, 0.535], [-0.06, 0.128, 0.54], [0.07, 0.119, 0.54], [0.18, 0.102, 0.537], [0.222, 0.0945, 0.535]]:
		head.append([Vector3(0, ring[2], ring[0]), Vector3(ring[1], 0, 0), Vector3(0, ring[1] * 0.93, 0)])
	Shapes.part(it, Shapes.loft("mixer_head", head, 5, 44), Vector3.ZERO, YELLOW, "smooth")
	for side: float in [-1.0, 1.0]:  # the axle it tilts on, and a pale line along the head
		_turned(it, [Vector2(0, 0.016), Vector2(0.026, 0.014), Vector2(0.032, 0.0), Vector2(0, 0.0)], Vector3(side * 0.089, 0.415, -0.2), Palette.CHINA).rotation.z = -side * PI / 2.0
		var last := Vector3.ZERO
		for i in 15:
			var z := lerpf(-0.25, 0.2, i / 14.0)
			var at := Vector3(side * (_head_wide(head, z) + 0.0005), 0.535, z)
			if i > 0:
				Shapes.rod(it, last, at, 0.0075, Palette.CHINA)
			Shapes.sphere(it, 0.0075, 0.015, at, Palette.CHINA, "smooth")
			last = at
	Shapes.rod(it, Vector3(0.075, 0.25, -0.205), Vector3(0.125, 0.262, -0.195), 0.009, WIRE)
	Shapes.sphere(it, 0.022, 0.044, Vector3(0.13, 0.264, -0.194), BLUE, "smooth")
	_turned(it, [Vector2(0, 0.06), Vector2(0.066, 0.06), Vector2(0.064, 0.02), Vector2(0.05, 0.004), Vector2(0.03, 0.0), Vector2(0, 0.0)], Vector3(0, 0.408, 0.13), Palette.CHINA)


## On its nose: the lamp in the middle of the button, and the little lights around it, as on the other machines.
func _build_dial(it: Node3D) -> void:
	var nose := _turned(it, [Vector2(0, 0.045), Vector2(0.045, 0.043), Vector2(0.078, 0.03), Vector2(0.096, 0.008), Vector2(0.101, -0.006), Vector2(0.101, -0.022), Vector2(0.097, -0.03), Vector2(0, -0.03)], Vector3(0, 0.535, 0.244), Palette.CHINA)
	nose.rotation.x = PI / 2.0
	nose.scale.z = 0.93
	var dial := Shapes.pivot(it, Vector3(0, 0.535, 0.283))
	_turned(dial, [Vector2(0, 0.016), Vector2(0.046, 0.014), Vector2(0.053, 0.008), Vector2(0.056, -0.004), Vector2(0, -0.004)], Vector3.ZERO, BLUE).rotation.x = PI / 2.0
	for i in PIPS:  # clockwise from the top, seen from the front
		_pips.append(Shapes.sphere(dial, 0.0062, 0.0124, Vector3(sin(i * TAU / PIPS), cos(i * TAU / PIPS), 0) * 0.036 + Vector3(0, 0, 0.0155), Color.WHITE))
	_lamp = Shapes.sphere(dial, 0.019, 0.03, Vector3(0, 0, 0.0145), LAMP_COLORS.idle)
	_lamp.material_override = Materials.glowing(LAMP_COLORS.idle, Color.BLACK)


func _build_whisk() -> void:
	const HIGH := 0.29
	const ROUND := 0.078
	var from := Vector3(0, -HIGH * 0.27, 0)
	Shapes.rod(_whisk, Vector3.ZERO, Vector3(0, -HIGH * 0.3, 0), 0.015, WIRE)
	Shapes.sphere(_whisk, 0.021, 0.036, from, WIRE, "smooth")
	for i in 5:
		var out := Vector3(1, 0, 0).rotated(Vector3.UP, i * PI / 5.0)
		var last := from
		for k in range(1, 25):
			var low := (1.0 - cos(TAU * k / 24.0)) / 2.0
			var at := Vector3(0, -HIGH * (0.27 + 0.73 * low), 0) + out * ROUND * sin(TAU * k / 24.0) * (0.35 + 0.65 * low)
			Shapes.rod(_whisk, last, at, 0.0045, WIRE)
			last = at


func _build_bowl(bowl: Node3D) -> void:
	const R := BOWL_WIDE
	_turned(bowl, [Vector2(0, 0.03), Vector2(0.09, 0.035), Vector2(0.135, 0.09), Vector2(0.155, 0.17), Vector2(R - 0.006, 0.222), Vector2(R, 0.229), Vector2(R + 0.008, 0.226), Vector2(R + 0.009, 0.217), Vector2(R + 0.001, 0.208),
		Vector2(0.166, 0.165), Vector2(0.147, 0.085), Vector2(0.112, 0.03), Vector2(0.084, 0.012), Vector2(0.08, 0.0), Vector2(0, 0.0)], Vector3.ZERO, Palette.CHINA)
	Shapes.ring(bowl, 0.156, 0.1715, Vector3(0, 0.165, 0), BLUE).scale.y = 1.2
	var last := Vector3.ZERO
	for i in 33:  # its handle
		var a := -PI / 2.0 + PI * i / 32.0
		var at := Vector3(0.152 + cos(a) * 0.062, 0.135 + sin(a) * 0.052, 0)
		if i > 0:
			Shapes.rod(bowl, last, at, 0.0125, Palette.CHINA)
		Shapes.sphere(bowl, 0.0125, 0.025, at, Palette.CHINA, "smooth")
		last = at
	_food = Shapes.cylinder(bowl, 1.0, 0.012, Vector3.ZERO, Color.WHITE)
	_swirl = Shapes.ring(bowl, 0.055, 0.066, Vector3.ZERO, Color.WHITE)
	for thing: String in COLORS:
		var some := Shapes.pivot(bowl)
		var i := COLORS.keys().find(thing)
		match thing:
			"eggs":
				for k in 4:
					Shapes.sphere(some, 0.021, 0.026, _around(k * TAU / 4.0 + 0.4, 0.092), Classics.YOLK, "smooth")
			"butter":
				for k in 4:
					Shapes.rbox(some, Vector3(0.034, 0.026, 0.03), _around(k * TAU / 4.0 + 1.1, 0.1), COLORS.butter, 0.006).rotation.y = k * 1.3
			"boiled_potatoes":
				for k in 6:
					Food.potato(some, 0.034, _around(k * TAU / 6.0, 0.09) + Vector3(0, 0.008, 0), Food.MASH).rotation.y = k * 1.7
			"almonds":
				for k in 14:
					var nut := Shapes.sphere(some, 0.5, 1.0, _around(k * 2.4, 0.045 + 0.005 * k), Color(0.72, 0.45, 0.24), "smooth")
					nut.scale = Vector3(0.014, 0.011, 0.024)
					nut.rotation.y = k * 1.9
			"flour", "sugar":
				Shapes.sphere(some, 0.05, 0.05, _around(2.2 + i * 2.0, 0.07), COLORS[thing])
		_pieces[thing] = some


static func _around(a: float, far: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a)) * far


static func _turned(to: Node3D, points: Array, at: Vector3, color: Color) -> MeshInstance3D:
	return Shapes.part(to, Shapes.turned(points), at, color, "smooth")


## Half as wide as the head is there.
static func _head_wide(head: Array, z: float) -> float:
	for i in head.size() - 1:
		var from: float = head[i][0].z
		var to: float = head[i + 1][0].z
		if z <= to:
			var share := (z - from) / (to - from)
			return lerpf(head[i][1].x, head[i + 1][1].x, 0.3 * smoothstep(0.0, 1.0, share) + 0.7 * share)
	return head.back()[1].x


## What went in lies in the bowl, then turns into one smooth thing.
func _update_look() -> void:
	super()
	var there: Array = [] if state == "idle" else [what] + _added
	_food.visible = not there.is_empty()
	_swirl.visible = _food.visible and progress() > 0.5
	for thing: String in _pieces:
		var left := 1.0 - progress() * 1.6
		_pieces[thing].visible = thing in there and left > 0.05
		_pieces[thing].scale = Vector3(1, maxf(left, 0.05), 1)
	if there.is_empty():
		return
	var mixed := Color.BLACK
	for thing: String in there:
		mixed += COLORS[thing] / there.size()
	var color := mixed.lerp(_color_of(_mix()), progress()) if _mix() != "" else mixed
	color.a = 1.0
	var full := (there.size() - 1) / 3.0
	var level := lerpf(LEVELS[0], LEVELS[1], full)
	_food.material_override = Materials.of(Materials.snapped_color(color), "smooth")
	_food.position.y = level
	_food.scale = Vector3(lerpf(WIDE[0], WIDE[1], full), 1, lerpf(WIDE[0], WIDE[1], full))
	_swirl.position.y = level + 0.006
	_swirl.material_override = Materials.of(Materials.snapped_color(color.lightened(0.25)), "smooth")
	for thing: String in _pieces:
		_pieces[thing].position.y = level + 0.008


static func _color_of(mix: String) -> Color:
	return Classics.MIXED[mix]


func list_card() -> Node3D:
	return _card if _card.visible else super()


func _process(delta: float) -> void:
	super(delta)
	var rows := dishes() if visible and works() and game.service.started and is_cook_near() else []
	_card.position.y = top + CARD_ABOVE + CARD_ROW * rows.size()
	_card.show_dishes(rows)
	if is_running():
		_whisk.rotation.y += delta * 14.0

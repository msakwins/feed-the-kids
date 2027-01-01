extends "res://src/stations/cooker.gd"
## A big enamel pot on a gas ring, for vegetables and pasta. They turn in the
## boiling water while a wooden spoon stirs. Once cooked, lentils wait for their sausages. Pasta is strained: a cook takes
## the whole pot to the sink (sink.gd), puts it back, and pours the sauce in it.

const Bits = preload("res://src/stations/bits.gd")
const Liquid = preload("res://src/art/liquid.gd")

const Dishes = preload("res://src/art/dishes.gd")
const Stockpot = preload("res://src/art/stockpot.gd")
const Spaghetti = preload("res://src/art/spaghetti.gd")
const Classics = preload("res://src/art/classics.gd")

const STIR := 0.7  # seconds of cooking won each time a cook stirs…
const STIR_AGAIN := 1.2  # …which takes this long
const CARD_ABOVE := 0.34  # over the ring
const SPOON := Color(0.5, 0.29, 0.16)  # wood, darker than hands
const SPOON_LONG := 0.58
const STICK := 0.015  # how thick, from its middle
const PIECES := 8  # that float in it: two for each helping…
const SINGLES := ["peeled", "eggs", "beef"]  # …but one of these
const WATER := 0.27  # above the top of the stove
const DRAINED := 0.2  # where pasta lies once the water is gone
const STRAINED := ["drained_pasta", "drained_spaghetti"]
const TO_STRAIN := {"raw_pasta": "boiled_pasta", "raw_spaghetti": "boiled_spaghetti"}
const SAUCES := {"ragu": Food.RAGU, "sauce": Food.TOMATO, "carbo": Food.PASTA_CREAM}  # what pasta lies in
## What goes in the pot for each dish made of several things: first what boils,
## then the rest, in any order, once it is cooked.
const DISHES := {
	"bolognese": ["drained_spaghetti", "ragu"], "napolitana": ["drained_pasta", "sauce"], "carbonara": ["drained_pasta", "carbo"],
	"lentil_dish": ["raw_lentils", "sausages", "cut_onions"],
	"couscous": ["semolina", "merguez", "cut_courgettes"], "chili": ["red_beans", "steaks", "cut_onions"],
	"curry": ["raw_rice", "roast_chicken", "cut_onions", "curry_sauce"], "paella": ["raw_rice", "roast_chicken", "cut_peppers", "prawns"],
}
## What goes in together, in any order, before it cooks.
const MIXES := {
	"beef_stew": ["peeled_carrots", "beef"], "ratatouille": ["cut_courgettes", "cut_aubergines", "cut_tomatoes"],
	"soup": ["peeled_carrots", "peeled", "cream"], "compote": ["peeled_apples", "sugar"],
}
## The liquid it turns into, and how much of the pieces is left at the end.
const LIQUIDS := {"beef_stew": [Classics.GRAVY, 1.0], "ratatouille": [Food.TOMATO, 0.95], "soup": [Classics.SOUP, 0.35], "compote": [Classics.COMPOTE, 0.45], "melted_chocolate": [Dishes.CHOCOLATE, 0.1]}
const WATER_COLOR := Color(0.55, 0.76, 0.84)
const WATER_LIGHT := Color(0.9, 0.97, 1.0)
const WITH_CREAM := Color(0.97, 0.95, 0.9)
## What to say when it goes in; the others are poured.
const WORDS := {"sausages": "ajouter les saucisses", "merguez": "ajouter les merguez", "steaks": "émietter les steaks", "roast_chicken": "ajouter le poulet", "prawns": "ajouter les crevettes",
	"cut_onions": "ajouter les oignons", "cut_courgettes": "ajouter les courgettes", "cut_peppers": "ajouter les poivrons"}
const ADDED_AT := {"prawns": 0.33, "cut_onions": 0.66, "cut_courgettes": 0.5, "cut_peppers": 0.66}
## What changes the colour of all that is in the pot.
## Grains cook all together, in one bed: [half the size of one, how many are seen].
const GRAINS := {"raw_lentils": [Vector3(0.0085, 0.0045, 0.0085), 1100], "semolina": [Vector3(0.0055, 0.005, 0.0055), 2600], "red_beans": [Vector3(0.0165, 0.0095, 0.01), 480],
	"raw_rice": [Vector3(0.0115, 0.0048, 0.0048), 1500]}
const BED := 0.25  # its radius…
const BED_HIGH := 0.045
const FULL := 1.06  # …how much wider it is with two packs
const TINTS := {"curry_sauce": Dishes.CURRY, "steaks": Dishes.CHILI, "sauce": Food.PASTA_TOMATO, "carbo": Food.PASTA_CREAM}
## what is in -> [colour raw, colour cooked]
const COLORS := {
	"raw_beans": [Food.BEANS_RAW, Food.BEANS_DONE], "peeled_carrots": [Food.CARROT_PEELED, Food.CARROT_DONE],
	"raw_pasta": [Food.PASTA_RAW, Food.PASTA_DONE], "drained_pasta": [Food.PASTA_DONE, Food.PASTA_DONE],
	"raw_spaghetti": [Color(0.97, 0.95, 0.88), Color.WHITE], "drained_spaghetti": [Color.WHITE, Color.WHITE],  # they are painted already
	"raw_lentils": [Dishes.LENTILS_RAW, Dishes.LENTILS], "semolina": [Dishes.SEMOLINA_RAW, Dishes.SEMOLINA],
	"red_beans": [Dishes.KIDNEY_RAW, Dishes.KIDNEY], "raw_rice": [Dishes.RICE_RAW, Dishes.RICE],
	"cut_courgettes": [Classics.COURGETTE, Classics.COURGETTE], "cut_aubergines": [Classics.AUBERGINE, Classics.AUBERGINE], "cut_tomatoes": [Classics.CUT_TOMATO, Classics.CUT_TOMATO],
	"beef": [Classics.BEEF_DONE, Classics.BEEF_DONE], "peeled_apples": [Classics.FLESH, Classics.COMPOTE],
	"peeled": [Food.POTATO_PEELED, Food.MASH], "raw_broccoli": [Food.BROCCOLI_RAW, Food.BROCCOLI_DONE], "raw_peas": [Food.PEAS_RAW, Food.PEAS_DONE],
}

var _floats := 0  # how many pieces float
var _afloat := []  # [a piece in the water, its place, what it is]
var _added: Array = []  # what went in after the first thing…
var _got := {}  # …and how many of each: cooks may bring them in several times
var _additions := {}  # what can be added -> its pieces
var _card: FloatCard  # what the dish needs
var _stirred := 0.0  # seconds since a cook did
var _clock := 0.0
var _turn := 0.0
var _pot: Node3D
var _bed: MeshInstance3D  # under strained pasta: more of it, then its sauce
var _spoon: Node3D
var _lid: Node3D
var _open := 0.0  # 0 = the lid is on, 1 = it stands behind the pot
var _bubbles: Bits
var _water: Liquid
var _flames: Array[Node3D] = []


func _init() -> void:
	recipes = {"raw_beans": "plain_beans", "peeled_carrots": "plain_carrots", "peeled": "boiled_potatoes", "raw_broccoli": "plain_broccoli", "raw_peas": "plain_peas", "raw_pasta": "boiled_pasta", "raw_spaghetti": "boiled_spaghetti", "drained_pasta": "", "drained_spaghetti": "", "raw_lentils": "", "semolina": "", "red_beans": "", "raw_rice": "", "eggs": "boiled_eggs", "chocolate": "melted_chocolate"}
	cook_time = 9.0
	burn_time = 18.0
	sign_above = 0.4
	fire_at = Vector3(0, 0.7, 0)
	fire_size = 0.55
	load_text = "mettre dans la marmite"
	start_text = "faire bouillir"


func start_batch(put: String, n: int) -> void:
	_forget()
	super(put, n)


func load_up(put: String, n: int) -> void:
	_forget()
	super(put, n)


## Nothing was added.
func _forget() -> void:
	_added = []
	_got = {}


func _add(hand: Dictionary, most: int) -> void:
	if not hand.t in _added:
		_added = _added + [hand.t]
	_got[hand.t] = mini(most, _got.get(hand.t, 0) + hand.n)


## How many helpings there is enough of everything for.
func _whole() -> int:
	return _added.map(func(thing): return _got[thing]).reduce(func(least, n): return mini(least, n), count)


## How many of these there will be with what is held, when that is not all.
func _how_many(hand: Dictionary, most: int) -> String:
	var n: int = hand.n + (count if hand.t == what else _got.get(hand.t, 0))
	return " · %d / %d" % [n, most] if n < most else ""


## What is finished with something else comes from cooks who carry one batch.
func holds(put := what) -> int:
	return super(put) if recipes.get(put, "") != "" and not TO_STRAIN.has(put) and _added.is_empty() else Config.BATCH


## Strained pasta only comes back in the pot itself.
func _accepts(hand) -> bool:
	return hand != null and not hand.t in STRAINED and (super(hand) or _mixes([hand.t]).size() > 0)


## Today's mixes that all of these go in.
func _mixes(things: Array) -> Array:
	var ready := _today()
	return MIXES.keys().filter(func(dish): return dish in ready and things.all(func(thing): return thing in MIXES[dish]))


## The mix that is all there ("" = none, or not finished).
func _mix() -> String:
	var there := [what] + _added
	for dish: String in MIXES:
		if MIXES[dish].size() == there.size() and there.all(func(thing): return thing in MIXES[dish]):
			return dish
	return ""


func _joins(hand) -> bool:
	if state != "loaded" or hand == null or count > Config.BATCH:
		return false
	if hand.t == what:
		return count < Config.BATCH and (not _added.is_empty() or not _is_enough()) and not _mixes([what] + _added).is_empty()
	return _got.get(hand.t, 0) < Config.BATCH and not _mixes([what, hand.t] + _added).is_empty()


## Is what went in first a dish already, or part of another one?
func _is_enough() -> bool:
	if not _added.is_empty() or not recipes.has(what):
		return _mix() != ""
	return _mixes([what]).is_empty() or recipes[what] in _today() or Menu.ONLY_FOR.has(recipes[what]) and Menu.is_of_use(recipes[what], game.service.rules())


func _adds(hand) -> bool:
	return _joins(hand) or _added.is_empty() and _is_enough() and super(hand)


func _put_in(peer: int, hand: Dictionary) -> void:
	if not _joins(hand):
		super(peer, hand)
		return
	if hand.t == what:
		count = mini(Config.BATCH, count + hand.n)
	else:
		_add(hand, Config.BATCH)
	game.hands.empty(peer)


## What today's dishes are called once ready.
func _today() -> Array:
	return game.service.all_foods().filter(func(food): return food != "").map(func(food): return Menu.FOODS[food].ready)


## In the hands of a cook, or put down somewhere.
func _is_away() -> bool:
	return state == "away"


## Off the fire, once it was at the sink.
func can_burn() -> bool:
	return not what in STRAINED and super()


func is_on() -> bool:
	return super() and not _is_away() and not what in STRAINED


func has_to_stay() -> bool:
	return true


func _is_strainable() -> bool:
	return state == "ready" and TO_STRAIN.has(what)


## Strained, with no sauce yet: a cook can take it back, to the bin too.
func _is_plain() -> bool:
	return state == "ready" and what in STRAINED and _added.is_empty()


func reset() -> void:
	_forget()
	super()


func prompt(hand) -> String:
	if _is_away():
		return "" if hand == null or not hand.t in Items.POTS else "E : reposer la marmite" if hand.t in STRAINED else "E : remettre sur le feu"
	if hand == null and (_is_strainable() or _is_plain()):
		return "E : prendre la marmite"
	if hand == null and is_running():
		return "E : remuer"
	if state == "loaded" and broken == 0 and not _adds(hand) and not _is_enough():
		var dishes := _mixes([what] + _added)
		return "" if dishes.is_empty() else "%s · %d / %d" % [Menu.FOODS[Menu.served_as(dishes[0])].menu, _added.size() + 1, MIXES[dishes[0]].size()] if dishes.size() == 1 else "Ajouter le reste"
	if _joins(hand):
		return "E : ajouter" + _how_many(hand, Config.BATCH)
	if _goes_in(hand):
		return "E : " + WORDS.get(hand.t, "verser la sauce") + _how_many(hand, count)
	if _is_unfinished():
		return ""
	return super(hand) + (" · %d / %d" % [_whole(), count] if hand == null and state == "ready" and _whole() < count else "")


func _use(peer: int, hand) -> void:
	if _is_away():
		if hand != null and hand.t in Items.POTS:
			what = hand.t if hand.t in STRAINED else TO_STRAIN.find_key(hand.t)
			count = hand.n
			state = "ready"
			timer = 0.0
			_forget()
			game.hands.empty(peer)
		return
	if hand == null and (_is_strainable() or _is_plain()):
		game.hands.give(peer, {"t": TO_STRAIN.get(what, what), "n": count})
		state = "away"
		count = 0
		return
	if hand == null and is_running():
		if _stirred >= STIR_AGAIN:
			timer = minf(cook_time, timer + STIR)
		return
	if state == "loaded" and not Items.is_type(hand, "wrench") and not _adds(hand) and not _is_enough():
		return
	if _goes_in(hand):
		_add(hand, count)
		if what in STRAINED:
			what = DISHES[_possible()[0]][0]
		game.hands.empty(peer)
		timer = 0.0
	elif hand == null and _is_short() and _dish() != "" and broken == 0:
		_give_some(peer)
	elif not _is_unfinished():
		super(peer, hand)


## What there is enough of everything for. The rest stays in, and waits for what is missing.
func _give_some(peer: int) -> void:
	var some := _output()
	var n := _whole()
	game.hands.give(peer, some)
	count -= n
	for thing: String in _got.keys():
		_got[thing] -= some.n
		if _got[thing] <= 0:
			_got.erase(thing)
	_added = _added.filter(func(thing): return _got.has(thing))
	timer = 0.0


func _on_used() -> void:
	if state == "cooking":
		_stirred = 0.0


## Cooked, but something must still be added.
func _is_unfinished() -> bool:
	return state == "ready" and recipes.get(what, "-") == "" and _dish() == ""


## All in, but not enough of everything for all that is in the pot.
func _is_short() -> bool:
	return state == "ready" and _whole() < count and recipes.get(what, "-") == ""


## Before it starts: how many it makes.
func _how_full() -> String:
	if _added.is_empty():
		return super()
	return " · %d / %d" % [_whole(), Config.BATCH] if _whole() < Config.BATCH else ""


## [ingredient, is it in?] once something must be added, and only one dish can come out.
func needs() -> Array:
	if state == "loaded":
		var mixes := _mixes([what] + _added)
		return MIXES[mixes[0]].map(func(thing): return [thing, thing == what or thing in _added]) if mixes.size() == 1 else []
	var dishes := _possible() if _is_unfinished() or _is_short() else []
	return DISHES[dishes[0]].map(func(thing): return [thing, thing == DISHES[dishes[0]][0] or _got.get(thing, 0) >= count]) if dishes.size() == 1 else []


## Today's dishes that can still come out of what is in the pot. Any pasta takes any sauce: that decides which dish it is.
func _possible() -> Array:
	var ready: Array = game.service.foods().map(func(food): return Menu.FOODS[food].ready)
	return DISHES.keys().filter(func(dish): return dish in ready and (DISHES[dish][0] == what or what in STRAINED and DISHES[dish][0] in STRAINED) and _added.all(func(thing): return thing in DISHES[dish]))


## The bolognese sauce is made here: the one that is bought goes in lasagna.
func _goes_in(hand) -> bool:
	return state == "ready" and hand != null and _got.get(hand.t, 0) < count and not (hand.t == "ragu" and Items.is_good(hand)) and _possible().any(func(dish): return hand.t in DISHES[dish].slice(1))


## What is made of all that is in ("" = not finished).
func _dish() -> String:
	for dish: String in _possible():
		if _added.size() == DISHES[dish].size() - 1:
			return dish
	return ""


func _output() -> Dictionary:
	if _mix() != "":
		return {"t": _mix(), "n": Menu.helpings(_mix(), _whole(), game.service.all_foods())}
	return {"t": _dish(), "n": Menu.helpings(_dish(), _whole(), game.service.all_foods())} if recipes[what] == "" else super()


func _was_to_be() -> String:
	if _mix() != "":
		return _mix()
	return recipes[what] if recipes[what] != "" else DISHES.keys().filter(func(dish): return DISHES[dish][0] == what)[0]


func _look() -> Array:
	return super() + [_added, _got.duplicate()]


func snapshot() -> Array:
	return super() + [_added, _got]


func apply_snapshot(data: Array) -> void:
	super(data)
	_added = data[7]
	_got = data[8]


func _build() -> void:
	Fittings.worktop(self, Vector2(size.x, size.z), top)
	Shapes.rbox(self, Vector3(size.x - 0.1, 0.016, size.z - 0.14), Vector3(0, top + 0.034, 0), Palette.DARK, 0.005)
	for i in 12:  # the gas ring: little flames, only when it is on
		var a := i * TAU / 12.0
		var flame := Shapes.sphere(self, 0.02, 0.07, Vector3(cos(a) * 0.2, top + 0.045, sin(a) * 0.2), Color.WHITE)
		flame.material_override = Materials.glowing(Color(0.4, 0.65, 1.0), Color(0.25, 0.5, 1.0), 1.4)
		_flames.append(flame)
	for i in 4:
		var bar := Shapes.rbox(self, Vector3(0.24, 0.025, 0.028), Vector3(0, top + 0.05, 0), Palette.DARK.lightened(0.1), 0.008)
		bar.rotation.y = i * PI / 2.0
		bar.translate_object_local(Vector3(0.22, 0, 0))
	Shapes.frame(_when(Shapes.pivot(self), 0, 0), Vector2(0.6, 0.6), top + 0.04, 0.022, 0.026, Palette.DARK.lightened(0.1))  # the cast iron grate
	# A steel upstand at the back.
	Shapes.rbox(self, Vector3(size.x, 0.13, 0.035), Vector3(0, top + 0.08, -front - 0.018), Palette.STEEL.lightened(0.2), 0.015, "steel")
	_dress_body(top)
	_card = FloatCard.new()
	_card.position = Vector3(0, top + sign_above + RING_ABOVE + CARD_ABOVE, 0)
	add_child(_card)
	_build_pot()
	_control_band([-0.24, 0.24])
	_door(Vector2(0, -0.14), Vector2(size.x - 0.16, 0.38))
	_door_handle(Vector2(0, -0.14), Vector2(size.x - 0.16, 0.38), 0.24)
	_feet()
	_add_steam(Vector3(0, top + 0.36, 0), Vector2(0.35, 0.35))
	var beans: Array[Node3D] = []
	var carrots: Array[Node3D] = []
	for i in PIECES:
		beans.append(Food.bean_pile(self, _floating(i), Food.BEANS_RAW, 9, 0.045, i + 1))
		carrots.append(Food.carrot_pile(self, _floating(i), Food.CARROT_PEELED, 8, 0.05, i + 1))
	var pasta: Array[Node3D] = []
	for i in PIECES:
		pasta.append(Food.pasta_pile(self, _floating(i), Food.PASTA_RAW, 9, 0.05, i + 1))
	var potatoes: Array[Node3D] = []
	var broccoli: Array[Node3D] = []
	var peas: Array[Node3D] = []
	for i in PIECES:
		potatoes.append(Food.potato(self, 0.048, _floating(i), Food.POTATO_PEELED))
		broccoli.append(Food.broccoli_pile(self, _floating(i), Food.BROCCOLI_RAW, 4, 0.05, i + 1))
		peas.append(Food.pea_pile(self, _floating(i), Food.PEAS_RAW, 16, 0.06, i + 1))
	var strained: Array[Node3D] = []
	for i in PIECES:
		strained.append(Food.pasta_pile(self, _floating(i) - Vector3(0, WATER - DRAINED, 0), Food.PASTA_DONE, 26, 0.085, i + 1))
	var long: Array[Node3D] = []
	var drained: Array[Node3D] = []
	for i in PIECES:
		long.append(Spaghetti.nest(self, _floating(i), 0.2, 26, 0.0048))
		drained.append(Spaghetti.nest(self, _floating(i) - Vector3(0, WATER - DRAINED, 0), 0.27, 46, 0.0056))
	batches = {"raw_beans": beans, "peeled_carrots": carrots, "raw_pasta": pasta, "drained_pasta": strained, "raw_spaghetti": long, "drained_spaghetti": drained, "peeled": potatoes, "raw_broccoli": broccoli, "raw_peas": peas}
	for grain: String in GRAINS:
		var one: Array[Node3D] = [_grains(grain)]
		batches[grain] = one
	for each: Array in [["cut_courgettes", "courgette"], ["cut_aubergines", "aubergine"], ["cut_tomatoes", "tomato"]]:
		var rounds: Array[Node3D] = []
		for i in PIECES:
			rounds.append(Classics.round_pile(self, _floating(i), each[1], 5, 0.055, i + 1))
		batches[each[0]] = rounds
	var eggs: Array[Node3D] = []
	var squares: Array[Node3D] = []
	var apples: Array[Node3D] = []
	var meat: Array[Node3D] = []
	for i in PIECES:
		eggs.append(Shapes.pivot(self, _floating(i)))
		Dishes.egg(eggs[i], Vector3.ZERO, 0.036)
		squares.append(Shapes.pivot(self, _floating(i)))
		for k in 3:
			Shapes.rbox(squares[i], Vector3(0.05, 0.018, 0.044), Vector3(0.03 * sin(k * 2.1), 0.006 * k, 0.03 * cos(k * 2.1)), Dishes.CHOCOLATE.lightened(0.05 * k), 0.006).rotation = Vector3(0.15 * k, k * 1.2, 0.1)
		apples.append(Shapes.pivot(self, _floating(i)))
		for k in 3:
			Classics.moon_piece(apples[i], Vector3(0.028 * sin(k * 2.1), 0.004 * k, 0.028 * cos(k * 2.1)), 0.055).rotation = Vector3(0.2, k * 2.3, 0.15)
		meat.append(Classics.beef(self, _floating(i) + Vector3(0, 0.006, 0), Classics.BEEF_DONE, 0.078))
	batches.merge({"eggs": eggs, "chocolate": squares, "peeled_apples": apples, "beef": meat})
	for heaps: Array in batches.values():
		for heap: Node3D in heaps:
			heap.set_meta("size", heap.scale)
	for thing: String in WORDS:
		_additions[thing] = Shapes.pivot(self, Vector3(0, top + WATER + 0.018, 0))
		for i in 6:
			var a: float = (i + ADDED_AT.get(thing, 0.0)) * TAU / 6.0  # they take turns
			Dishes.bit(_additions[thing], Vector3(cos(a), 0, sin(a)) * 0.13, thing).rotation.y = a * 1.7
	_additions["ragu"] = Shapes.pivot(self, Vector3(0, top + DRAINED + 0.026, 0))
	Spaghetti.ragu(_additions["ragu"], "pot", Vector3.ZERO, Vector2(0.18, 0.17), 0.03, 110, 0.0145)


func _grains(grain: String) -> Node3D:
	var bed := Shapes.pivot(self, Vector3(0, top + WATER - 0.012, 0))
	Dishes._plain(Shapes.sphere(bed, BED, BED_HIGH * 2.0, Vector3(0, -0.012, 0), Color.WHITE, "smooth"), 0.0)
	var one := SphereMesh.new()
	one.radius = 1.0
	one.height = 2.0
	one.radial_segments = 8
	one.rings = 3
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = one
	many.instance_count = GRAINS[grain][1]
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i in many.instance_count:
		var r := (BED - 0.006) * sqrt((i + 0.5) / many.instance_count)
		var a := i * 2.39996 + dice.randf() * 0.5
		var y := -0.012 + BED_HIGH * sqrt(maxf(0.0, 1.0 - pow(r / BED, 2.0))) + dice.randf_range(-0.001, 0.004)
		var lies := Basis.from_euler(Vector3(dice.randf_range(-0.45, 0.45), dice.randf() * TAU, dice.randf_range(-0.45, 0.45))).scaled_local(GRAINS[grain][0])
		many.set_instance_transform(i, Transform3D(lies, Vector3(cos(a) * r, y, sin(a) * r)))
		many.set_instance_color(i, Color.WHITE * dice.randf_range(0.86, 1.1))
	var all := MultiMeshInstance3D.new()
	all.multimesh = many
	all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bed.add_child(all)
	all.material_override = Materials.of(COLORS[grain][0], "smooth")
	return bed


func _build_pot() -> void:
	_pot = Shapes.pivot(self, Vector3(0, top + 0.06, 0))
	Stockpot.body(_pot)
	_bed = Shapes.cylinder(self, 0.268, 0.02, Vector3(0, top + DRAINED - 0.012, 0), Food.PASTA_DONE, "smooth")
	_water = Liquid.new(Vector2.ONE * 0.53, WATER_COLOR, WATER_LIGHT, true)
	_water.position.y = top + WATER
	add_child(_water)
	_bubbles = Bits.new(Bits.ball(0.015), Color(0.88, 0.96, 1.0), Vector2(0.36, 0.36), 12, 0.9, 0.04)
	_bubbles.position.y = top + WATER
	add_child(_bubbles)
	_spoon = Shapes.pivot(self, Vector3(0, top + WATER, 0))
	Shapes.cylinder(_spoon, STICK, SPOON_LONG, Vector3(0, SPOON_LONG / 2.0, 0), SPOON)
	Shapes.sphere(_spoon, 0.019, 0.038, Vector3(0, SPOON_LONG, 0), SPOON)
	Shapes.sphere(_spoon, 0.5, 1.0, Vector3.ZERO, SPOON).scale = Vector3(0.036, 0.19, 0.135)
	_build_lid()


func _build_lid() -> void:
	_lid = Shapes.pivot(self)
	Stockpot.cover(_lid)
	_move_lid(0.0)


## On the pot, or standing behind it while something cooks.
func _move_lid(delta: float) -> void:
	_open = move_toward(_open, 0.0 if state == "idle" else 1.0, delta * 2.5)
	var share := smoothstep(0.0, 1.0, _open)
	_lid.position = Vector3(0, top + 0.374 + 0.16 * sin(share * PI), 0).lerp(Vector3(0, top + 0.345 + 0.16 * sin(share * PI), -front - 0.06), share)
	_lid.rotation.x = lerpf(0.0, PI / 2.0 - 0.06, share)
	_spoon.visible = _open > 0.5 and not _is_away()


## Where each piece floats: seven around, one in the middle; when there are few of them, all around.
func _floating(i: int, all := PIECES) -> Vector3:
	var a := i * TAU / (7.0 if all > 4 else 4.0)
	return Vector3(cos(a), 0, sin(a)) * (0.0 if i == 7 else 0.16 if all > 4 else 0.12) + Vector3(0, top + WATER - 0.008, 0)


func _update_look() -> void:
	super()
	_pot.visible = not _is_away()
	_lid.visible = not _is_away()
	_bed.visible = state == "ready" and what in STRAINED
	_bed.material_override = Materials.of((Spaghetti.NOODLE.darkened(0.2) if what == "drained_spaghetti" else Food.PASTA_DONE) if _added.is_empty() else SAUCES.get(_added[0], Food.PASTA_DONE), "smooth")
	_water.visible = not _is_away() and (not what in STRAINED or state == "idle")
	_share_water()
	for each: Array in _afloat:
		var thing: String = each[2]
		if not COLORS.has(thing):
			continue
		var cooked: Color = COLORS[thing][1]
		for more: String in _added:
			cooked = TINTS.get(more, cooked)
		Food.cook(each[0], COLORS[thing][0], cooked, state, progress())
		if GRAINS.has(thing):  # the grains are drawn apart from what is under them
			each[0].get_child(1).material_override = each[0].get_child(0).material_override
	var turns_into: Array = LIQUIDS.get(_mix() if _mix() != "" else recipes.get(what, ""), [])
	var share := progress() if state != "idle" else 0.0
	for each: Array in _afloat:  # the fuller, the bigger; some of it melts
		each[0].scale = each[0].get_meta("size") * (1.0 + (FULL - 1.0 if GRAINS.has(each[2]) else 0.4) * maxf(0.0, count - Config.BATCH) / Config.BATCH) * (lerpf(1.0, turns_into[1], share) if not turns_into.is_empty() else 1.0)
	var color := WATER_COLOR
	if state != "idle" and "cream" in [what] + _added:
		color = color.lerp(WITH_CREAM, 0.8)
	if not turns_into.is_empty():
		color = color.lerp(turns_into[0], smoothstep(0.0, 0.8, share))
	if is_burnt() and not turns_into.is_empty():
		color = Food.BURNT.lightened(0.1)
	_water.tint(color, WATER_LIGHT if turns_into.is_empty() else color.lightened(0.35))
	for thing: String in _additions:
		_additions[thing].visible = state != "idle" and thing in _added
		if WORDS.has(thing):  # on the grains, not under them
			_additions[thing].position.y = top + WATER + 0.018 + (GRAINS[what][0].y * 2.4 if GRAINS.has(what) else 0.0)
	for flame in _flames:
		flame.visible = is_on() and works()


## What is in takes turns around the pot, when there are several things.
func _share_water() -> void:
	_afloat.clear()
	if state == "idle":
		return
	var things := ([what] + (_added if MIXES.values().any(func(mix): return what in mix) else [])).filter(func(thing): return batches.has(thing))
	_floats = count if what in SINGLES and things.size() == 1 else count * 2
	for k in things.size():
		var pieces: Array = batches[things[k]]
		for i in pieces.size():
			pieces[i].visible = GRAINS.has(things[k]) or i < _floats and i % things.size() == k
			if pieces[i].visible:
				if what in SINGLES:
					pieces[i].position = _floating(i, _floats)
				_afloat.append([pieces[i], i, things[k]])


func list_card() -> Node3D:
	return _card if _card.visible else super()


func _process(delta: float) -> void:
	super(delta)
	_clock += delta
	_stirred += delta
	if _is_away() and game.network.is_host() and not game.hands.is_somewhere(Items.POTS):  # its food was thrown away
		reset()
		refresh()
	_move_lid(delta)
	_card.show_needs(needs() if visible and works() and is_cook_near() else [], count)
	for i in _flames.size():
		_flames[i].scale.y = 0.9 + 0.12 * sin(_clock * 8.0 + i * 2.3)
	_bubbles.emitting = is_running()
	_water.boiling = is_running()
	if is_running():
		_turn += delta * (0.45 + 2.6 * maxf(0.0, 1.0 - _stirred / 0.9))
	_move_spoon(delta)
	if not is_running():
		return
	for each: Array in _afloat:
		var i: int = each[1]
		if GRAINS.has(each[2]):
			each[0].position = Vector3(0, top + WATER - 0.012 + sin(_clock * 2.5) * 0.003, 0)
			each[0].rotation = Vector3(0.02 * sin(_clock * 2.0), _turn, 0.02 * cos(_clock * 1.7))
			continue
		each[0].position = _floating(i, _floats).rotated(Vector3.UP, _turn) + Vector3(0, sin(_clock * 2.5 + i * 1.9) * 0.005, 0)
		each[0].rotation = Vector3(0.05 * sin(_clock * 2.0 + i), _turn * 1.5, 0.05 * cos(_clock * 1.7 + i))


## Its bowl is at the origin, its handle goes up. Alone, it stands in the pot and turns with the food. Who
## stirs makes it go faster.
func _move_spoon(delta: float) -> void:
	var a := -_turn * 2.2
	var bowl := Vector3(-0.02 * cos(a), 0.19, 0.02 * sin(a))
	var to := bowl + Vector3(cos(a) * 0.48, 0.88, -sin(a) * 0.48)
	var up := (to - bowl).normalized()
	var across := Vector3(up.x, 0, up.z).cross(Vector3.UP).normalized()
	var soon := 1.0 - exp(-14.0 * delta)
	_spoon.quaternion = _spoon.quaternion.slerp(Basis(up.cross(across), up, across).get_rotation_quaternion(), soon)
	_spoon.position = _spoon.position.lerp(bowl + Vector3(0, top, 0), soon)
	# On its way from one to the other, over the rim too.
	up = _spoon.quaternion * Vector3.UP
	var flat := Vector2(up.x, up.z)
	var from := Vector2(_spoon.position.x, _spoon.position.z)
	if flat.length() < 0.01:
		return
	var half := from.dot(flat) / flat.length_squared()
	var far := -half + sqrt(maxf(0.0, half * half - (from.length_squared() - Stockpot.RIM.x * Stockpot.RIM.x) / flat.length_squared()))
	if far < SPOON_LONG + 0.04:
		_spoon.position.y = maxf(_spoon.position.y, top + 0.377 + (STICK + 0.025 * up.y) / flat.length() - up.y * far)  # the steeper, the higher


## A wide burner around it, then a thick stand that keeps the heat even.
func _dress_up() -> void:
	Shapes.part(_when(Shapes.pivot(self), 1), Shapes.lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.3, 0.018), Vector2(0.306, 0.024), Vector2(0.33, 0.024), Vector2(0.337, 0.017), Vector2(0.339, 0.0)])), Vector3(0, top + 0.029, 0), accent, "enamel")
	var stand := _when(Shapes.pivot(self, Vector3(0, top + 0.06, 0)), 2)
	Shapes.part(stand, Shapes.lathe(PackedVector2Array([Vector2(0.27, 0.004), Vector2(0.296, 0.03), Vector2(0.309, 0.062), Vector2(0.316, 0.068), Vector2(0.326, 0.064), Vector2(0.328, 0.054), Vector2(0.32, 0.026), Vector2(0.302, 0.0), Vector2(0.27, -0.004)])), Vector3.ZERO, PALE, "enamel")
	Shapes.ring(stand, 0.31, 0.3295, Vector3(0, 0.05, 0), Palette.MUSTARD, "enamel")

extends "res://src/stations/stock_station.gd"
## The wooden shelves of the stock room, for what keeps without a fridge. Food stays in the crates it came in: a cook
## puts each one on the place they look at, and takes from it. A crate goes away once it is empty. Before the day and after the
## last kid, they take whole crates instead, to tidy up.
## Desserts leave in hands like the rest, or many at once on their trolley.
##
## There are two ("pantry" and "pantry_3"), and two more can be bought (BOUGHT). The first one knows what is on all (`boxes`); how much there is of each food in
## all is in service.stock, as for the fridges: `settle` makes the crates agree with it.

const Woodwork = preload("res://src/art/woodwork.gd")
static var STYLES := Woodwork.STYLES.slice(0, Woodwork.FOR_SHELVES)
const Crate = preload("res://src/art/crate.gd")

const GOODS := ["flour", "sauce", "raw_pasta", "raw_spaghetti", "sheets", "ragu", "raw_lentils", "semolina", "red_beans", "raw_rice", "curry_sauce", "baguettes", "buns", "yogurt", "apples", "oranges", "pears", "raw_potatoes", "raw_carrots", "raw_courgettes", "raw_aubergines", "tomatoes", "toast", "sugar", "chocolate", "almonds", "onions", "peppers", "lemons", "garlic", "breadcrumbs",
	"raw_beans", "raw_broccoli", "raw_peas", "raw_cucumbers", "salad", "herbs"]
const DESSERTS := ["yogurt", "apples", "oranges", "pears"]
const LEVELS := 4  # the last one is the top
const IN_A_ROW := 4
const PLACES := LEVELS * IN_A_ROW
const SHELVES := ["pantry", "pantry_2", "pantry_3", "pantry_4"]  # in the order of `boxes`
const BOUGHT := {"pantry_2": 1, "pantry_4": 2}  # how many were bought once it is there
const TAG := Vector2(0.115, 0.075)

var boxes := []  # the first shelves only: one for each place of all, [] or [good, how many]
var _wood: Node3D
var _crates := {}  # place here -> {"look", "node", "count", "out"}
var _spot_mark: Node3D  # where the crate would go


func _init() -> void:
	takes = ["cart"]
	holds = GOODS
	boxes.resize(PLACES * SHELVES.size())
	boxes.fill([])


func used_today() -> bool:
	return _is_there(SHELVES.find(kind)) if BOUGHT.has(kind) else super()


func reset() -> void:
	if _store_of() == self:
		boxes = []
		for good in game.progress.shelves if not game.service.all_machines else []:
			boxes.append([good, 0] if good in holds else [])
		boxes.resize(PLACES * SHELVES.size())
		for i in boxes.size():
			if boxes[i] == null:
				boxes[i] = []
	super()


## Which food is on each place, for the next day.
func layout_of() -> Array:
	return boxes.map(func(box): return "" if box.is_empty() else box[0])


func _store_of() -> Node3D:
	return self if kind == "pantry" else game.stations.pantry


## The number of the first place here.
func _first() -> int:
	return SHELVES.find(kind) * PLACES


func _box(place: int) -> Array:
	return _store_of().boxes[place + _first()]


static func _fits(good: String) -> int:
	return Menu.in_a_crate(good)


# --- What is where (host) ---

## More or less of a food than the crates hold: some fill up, come, or go. `near`: the place where it happened.
func settle(near := -1) -> void:
	if not game.network.is_host():
		return
	for good: String in holds:
		var here := range(boxes.size()).filter(func(i): return not boxes[i].is_empty() and boxes[i][0] == good)
		if near in here:
			here.erase(near)
			here.push_front(near)
		var more: int = stock(good) - here.reduce(func(sum, i): return sum + boxes[i][1], 0)
		for i: int in here:
			var n := clampi(more, -boxes[i][1], maxi(0, _fits(good) - boxes[i][1]))
			boxes[i] = [good, boxes[i][1] + n]
			more -= n
		while more > 0:
			var free := _free_place(near)
			if free < 0:
				var first: int = boxes.find_custom(func(box): return box[0] == good)
				if first >= 0:  # as many places as foods: always
					boxes[first] = [good, boxes[first][1] + more]
				break
			boxes[free] = [good, mini(more, _fits(good))]
			more -= boxes[free][1]
	for i in boxes.size():
		if not boxes[i].is_empty() and boxes[i][1] <= 0:
			boxes[i] = []


## A place with nothing on it, the closest to `near`; two crates of the same food become one when there is none. -1 = none.
func _free_place(near: int) -> int:
	var there := range(boxes.size()).filter(func(i): return _is_there(int(i / float(PLACES))))
	var free := there.filter(func(i): return boxes[i].is_empty())
	if free.is_empty():
		for i: int in there:
			for k: int in there.filter(func(other): return other < i):
				if boxes[i][0] == boxes[k][0]:
					boxes[k] = [boxes[k][0], boxes[k][1] + boxes[i][1]]
					boxes[i] = []
					return i
		return -1
	if near >= 0:
		free.sort_custom(func(a, b): return _steps(a, near) < _steps(b, near))
	return free[0]


## Is there such a shelf? `number`: in SHELVES.
func _is_there(number: int) -> bool:
	return game.stations.has(SHELVES[number]) and game.layout.wares.get("pantry_2", 0) >= BOUGHT.get(SHELVES[number], 0)


## How far apart two places are.
static func _steps(a: int, b: int) -> float:
	return absf(int(a / float(PLACES)) - int(b / float(PLACES))) * 100.0 + absi(a % IN_A_ROW - b % IN_A_ROW) + absi(int(a / float(IN_A_ROW)) - int(b / float(IN_A_ROW))) * 1.5


## Puts a crate on a place, or on the closest free one.
func _put_crate(good: String, n: int, place: int) -> void:
	var here: int = place if place >= 0 and boxes[place].is_empty() else _free_place(place)
	game.service.stock[good] += n
	if here >= 0:
		boxes[here] = [good, n]
	settle(here)


## The one with a free place.
func shelf_for(_good: String) -> Node3D:
	var store := _store_of()
	for i: int in store.boxes.size():
		var number := int(i / float(PLACES))
		if store.boxes[i].is_empty() and _is_there(number):
			return game.stations[SHELVES[number]]
	return self


func put_away(good: String, n: int) -> void:
	_store_of()._put_crate(good, n, -1)
	_show_all()


# --- What a cook does ---

func prompt(hand) -> String:
	if Items.is_type(hand, "cart") and _incoming(hand).is_empty():
		var dessert := _dessert(aimed)
		return "E : charger " + Menu.words(dessert, _to_load(dessert)) if dessert != "" else ""
	var coming := _incoming(hand)
	if not coming.is_empty():
		var there := _good_at(aimed)
		return "E : ranger la caisse · " + Menu.GOODS[coming[0]].name if there == "" else "E : échanger les caisses · " + Menu.GOODS[there].name
	if not can_browse(hand):
		return ""
	var good := _good_at(aimed)
	if hand != null:
		return "E : remettre" if not _swaps(hand, good) else "E : échanger contre " + Menu.words(good, mini(Config.BATCH, stock(good)))
	if good == "":
		return ""
	if _tidies():
		return "E : déplacer la caisse · " + Menu.GOODS[good].name
	return Menu.GOODS[good].name + " · x0" if stock(good) == 0 else "E : prendre " + Menu.words(good, mini(Config.BATCH, stock(good)))


func _use(peer: int, hand) -> void:
	var store := _store_of()
	var place := _place_of(asked)
	if Items.is_type(hand, "cart") and _incoming(hand).is_empty():
		var dessert := _dessert(asked)
		if dessert != "":
			game.service.stock[dessert] -= game.stations.cart.add(dessert, _to_load(dessert))
			store.settle()
		_show_all()
		return
	var coming := _incoming(hand)
	if not coming.is_empty():
		var there: Array = store.boxes[place] if place >= 0 and hand.t == "crate" and _swaps_crates() else []
		if hand.t == "crate":
			game.hands.empty(peer)
		else:
			game.stations[hand.t].take_off(coming)
		if not there.is_empty():
			store.boxes[place] = []
			game.service.stock[there[0]] -= there[1]
			game.hands.give(peer, {"t": "crate", "good": there[0], "n": there[1]})
		store._put_crate(coming[0], coming[1], place)
	elif hand == null and _tidies():
		var box: Array = [] if place < 0 else store.boxes[place]
		if not box.is_empty() and box[1] > 0:
			store.boxes[place] = []
			game.service.stock[box[0]] -= box[1]
			game.hands.give(peer, {"t": "crate", "good": box[0], "n": box[1]})
			store.settle()
	elif can_browse(hand):
		var good := _good_at(asked)
		if good == "" and hand == null:
			var some := today().filter(func(each): return stock(each) > 0)
			good = "" if some.is_empty() else some[0]
		var takes_some: bool = good != "" and stock(good) > 0 and (hand == null or _swaps(hand, good))
		if hand != null and place >= 0 and store.boxes[place].is_empty():
			store._put_crate(hand.t, hand.n, place)
			game.hands.empty(peer)
		elif hand != null:
			game.service.stock[hand.t] += hand.n
			game.hands.empty(peer)
		if takes_some:
			var n := mini(Config.BATCH, stock(good))
			game.service.stock[good] -= n
			game.hands.give(peer, {"t": good, "n": n})
		store.settle(place)
	_show_all()


func can_browse(hand) -> bool:
	return hand == null or hand.t in holds and not _is_fresh(hand)


## Is there no kid to cook for?
func _tidies() -> bool:
	return game.service.preparing or game.service.closing


## With a crate in their hands, they can look at any place: the crate that is there comes in their hands instead.
func _swaps_crates() -> bool:
	return _tidies()


func _swaps(hand, good: String) -> bool:
	return good != "" and good != hand.t and stock(good) > 0


## The crate a cook brings, in their hands or on a trolley: [good, how many], or [].
func _incoming(hand) -> Array:
	if Items.is_type(hand, "crate"):
		return [hand.good, hand.n] if hand.good in holds else []
	if hand != null and hand.t in Items.CARTS:
		var some: Array = game.stations[hand.t].all_crates().filter(func(crate): return crate[0] in holds)
		return [] if some.is_empty() else some.back()
	return []


## For the trolley: the one they look at, or else the first of today's that can go on it.
func _dessert(what: String) -> String:
	var here := today().filter(func(good): return good in DESSERTS and _to_load(good) > 0)
	var good := _good_at(what)
	return good if good in here else "" if here.is_empty() else here[0]


func _to_load(dessert: String) -> int:
	return mini(stock(dessert), game.stations.cart.room_for(dessert))


# --- Looking at them ---

## What a cook is after is the number of a place; the name of a food means the first crate of it. -1 = nothing.
func _place_of(what: String) -> int:
	if what.is_valid_int():
		return clampi(int(what), 0, PLACES * SHELVES.size() - 1)
	return _store_of().boxes.find_custom(func(box): return not box.is_empty() and box[0] == what)


func _good_at(what: String) -> String:
	var place := _place_of(what)
	return "" if place < 0 or _store_of().boxes[place].is_empty() else _store_of().boxes[place][0]


## Returns the place the crosshair is on: a crate to take from, or a free place for the one that is brought. Food in the hands goes to any of them.
func look_in(eye: Vector3, way: Vector3, hand) -> String:
	aimed = ""
	var brings := not _incoming(hand).is_empty()
	var anywhere := Items.is_type(hand, "crate") and brings and _swaps_crates()
	var puts_back: bool = not brings and hand != null and can_browse(hand)
	if not brings and not can_browse(hand) and not Items.is_type(hand, "cart"):
		return ""
	_looked = true
	var near := INF
	for i in PLACES:
		if _box(i).is_empty() != brings and not puts_back and not anywhere:
			continue
		var away := (to_global(_at(i) + Vector3(0, Crate.SIZE.y / 2.0, 0)) - eye).cross(way.normalized()).length()
		if away < near:
			near = away
			aimed = str(i + _first())
	return aimed


func outlined() -> Array:
	if aimed == "":
		return super()
	var here := int(aimed) - _first()
	return [_crates[here].node] if _crates.has(here) else [_spot_mark] if _spot_mark.visible else super()


func _process(delta: float) -> void:
	var here := int(aimed) - _first() if _looked and aimed != "" else -1
	for i: int in _crates:
		var crate: Dictionary = _crates[i]
		var out := move_toward(crate.out, 1.0 if i == here else 0.0, delta * 8.0)
		if out != crate.out:
			crate.out = out
			crate.node.position.z = _at(i).z - PULL * smoothstep(0.0, 1.0, out)
	_spot_mark.visible = here >= 0 and _box(here).is_empty()
	if _spot_mark.visible:
		_spot_mark.position = _at(here)
	_looked = false


## The middle of the crate of what was taken or put.
func job_at() -> Vector3:
	var place := _place_of(asked) - _first()
	return to_global(_at(place) + Vector3(0, Crate.SIZE.y / 2.0, -Crate.SIZE.z / 2.0)) if place >= 0 and place < PLACES else Vector3.ZERO


## The middle of the underside of a crate on that place: from the top left, as a cook sees them.
func _at(place: int) -> Vector3:
	return Vector3(0.765 - (place % IN_A_ROW) * 0.51, _shelf_y(LEVELS - 1 - int(place / float(IN_A_ROW))) + 0.02, -0.02)


# --- Its look ---

func _build() -> void:
	set_style(0)
	_spot_mark = Shapes.pivot(self)
	Shapes.rbox(_spot_mark, Vector3(Crate.SIZE.x, 0.01, Crate.SIZE.z), Vector3(0, 0.008, 0), Palette.PAPER, 0.004, "smooth")
	_spot_mark.visible = false


## One of those in woodwork.gd.
func set_style(style: int) -> void:
	if _wood != null:
		_wood.free()
	_wood = Shapes.pivot(self)
	Woodwork.shelves(_wood, style, size, range(LEVELS).map(_shelf_y))


func _shelf_y(row: int) -> float:
	return -0.6 + row * 0.39


func refresh() -> void:
	if kind == "pantry":
		settle()
	super()


func _show_all() -> void:
	for each: String in SHELVES:
		if game.stations.has(each):
			game.stations[each].refresh()


func snapshot() -> Array:
	return super() + ([boxes] if kind == "pantry" else [])


func apply_snapshot(data: Array) -> void:
	super(data)
	if kind == "pantry":
		boxes = data[4]


func _look() -> Array:
	return range(PLACES).map(_box) if game.stations.has("pantry") else []


func _update_look() -> void:
	for i in PLACES:
		var box: Array = _box(i) if game.stations.has("pantry") else []
		var look := [] if box.is_empty() else [box[0], Crate.shown(box[0], box[1])]
		if _crates.has(i) and _crates[i].look != look:
			_crates[i].node.queue_free()
			_crates.erase(i)
		if look.is_empty():
			continue
		if not _crates.has(i):
			var node := Crate.build(self, _at(i), box[0], 0.02 * sin(i * 2.3), box[1])
			var count := Fittings.count_card(node, Vector3(Crate.SIZE.x / 2.0 - TAG.x / 2.0 - 0.012, 0.055, -Crate.SIZE.z / 2.0 - 0.012), TAG)
			_crates[i] = {"look": look, "node": node, "count": count, "out": 0.0}
		_crates[i].count.text = "x%d" % Menu.units(box[0], box[1])

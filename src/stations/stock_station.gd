extends "res://src/stations/station.gd"
## Where food is kept. Deliveries are put away here. Cooks aim at what they
## want: E takes one pack of it (four helpings), or puts it back. E first opens the door, if there is one; the second key shuts it, or it shuts once nobody is there.

const Menu = preload("res://src/game/menu.gd")
const BoxShelves = preload("res://src/art/box_shelves.gd")
const SIGN_TILE := 0.32
const LINGER := 0.7  # seconds the door stays open once nobody is in front of it
const NEAR := 1.6  # metres in front of it…
const FACES := 0.2  # …and turned toward it
const DOOR_SPEED := 3.4
const PULL := 0.06  # how far the boxes aimed at come out

signal door_moved(open: bool)

var holds: Array = []  # every good that can be here
var has_door := false
var extras: Array = []  # what is left here for other days, once seen today
var places := 0  # how many boxes fit
var aimed := ""  # what this game's cook looks at
var _looked := false  # since the last frame
var _alone := 0.0  # seconds since a cook was in front of its open door
var _opened := 0.0  # 0 = shut, 1 = open
var _sign: Node3D  # only where the door hides what is inside
var _signed := []  # what is on it…
var _cards := []  # …and for each, its card and its number


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	takes = Items.CARTS


func today() -> Array:
	return holds.filter(func(good): return good in game.service.goods())


## What the shelves show: today's food, then what is kept for other days when there is room.
func on_shelves() -> Array:
	var now := today()
	for good: String in holds:
		if stock(good) > 0 and not good in now and not good in extras:
			extras.append(good)
	return now + extras.filter(func(good): return not good in now).slice(0, maxi(0, places - now.size()))


func reset() -> void:
	extras.clear()
	super()


func stock(good: String) -> int:
	return game.service.stock[good]


func prompt(hand) -> String:
	if hand != null and (hand.t == "crate" or hand.t in Items.CARTS):
		return _prompt_to_store(hand)
	if _is_shut() and hand == null:
		return "E : ouvrir"
	if not can_browse(hand):
		return "E : fermer" if hand == null and is_open() else ""
	var next := _choice(hand, aimed)
	if next == "":
		return Menu.GOODS[aimed].name + " · x0" if hand == null and aimed != "" else "" if hand == null else "E : remettre"
	return "E : %s %s" % ["prendre" if hand == null else "échanger contre", Menu.words(next, mini(Config.BATCH, stock(next)))]


func _use(peer: int, hand) -> void:
	var was_shut := _is_shut() and asked == ""  # who points at something saw it open
	if has_door and (hand == null or can_browse(hand) or _prompt_to_store(hand) != ""):
		state = "open"
		_alone = 0.0
	if was_shut and hand == null:
		return
	if hand == null and not can_browse(hand):  # nothing to take
		shut()
		return
	if _store(peer, hand) or not can_browse(hand):
		return
	var next := _choice(hand, asked)
	if hand != null:
		game.service.stock[hand.t] += hand.n
		game.hands.empty(peer)
	if next != "":
		var n := mini(Config.BATCH, stock(next))
		game.service.stock[next] -= n
		game.hands.give(peer, {"t": next, "n": n})


## With empty hands, or something that comes from here. Nothing is cooked before the day starts.
func can_browse(hand) -> bool:
	return not on_shelves().is_empty() and (hand == null and not game.service.preparing or hand != null and hand.t in holds and not _is_fresh(hand))


## What E gives to a cook who points at `good` ("" = nothing). Without pointing, the first thing left.
func _choice(hand, good: String) -> String:
	if good in on_shelves():
		return good if stock(good) > 0 and (hand == null or hand.t != good) else ""
	for each: String in today() if hand == null else []:
		if stock(each) > 0:
			return each
	return ""


func is_open() -> bool:
	return has_door and state == "open"


## Host: a cook shuts its door.
func shut() -> void:
	if is_open():
		state = "idle"
		refresh()


func _is_shut() -> bool:
	return has_door and state != "open"


## Host: does a cook stand in front of it?
func _has_someone() -> bool:
	return game.network.players.values().any(func(cook: Node3D):
		var way := (global_position - cook.global_position) * Vector3(1, 0, 1)
		return way.length() < NEAR + size.z / 2.0 and -cook.global_basis.z.dot(way.normalized()) > FACES)


# --- Looking inside (in each game) ---

## A cook looks here, from `eye`: returns what the crosshair is on.
func look_in(eye: Vector3, way: Vector3, hand) -> String:
	aimed = ""
	_looked = can_browse(hand) and not _is_shut()
	if _looked:
		var near := INF
		for good: String in on_shelves():
			for at: Vector3 in _places_of(good):
				var away := (at - eye).cross(way.normalized()).length()
				if away < near:
					near = away
					aimed = good
	return aimed


## The boxes aimed at, or all of it when crates are put away.
func outlined() -> Array:
	var boxes := _box_shelves().boxes_of(aimed) if _box_shelves() != null else []
	return boxes if not boxes.is_empty() else super()


## Where a good is, in the room.
func _places_of(good: String) -> Array:
	return [] if _box_shelves() == null else _box_shelves().places_of(good)


func _box_shelves() -> BoxShelves:
	return null


func _process(delta: float) -> void:
	if _box_shelves() != null:
		_box_shelves().pull(aimed if _looked else "", PULL, delta)
	_looked = false
	if not has_door:
		return
	if state == "open" and game.network.is_host():
		_alone = 0.0 if _has_someone() else _alone + delta
		if _alone > LINGER and not _is_in_the_way():
			state = "idle"
	var before := _opened
	_opened = move_toward(_opened, 1.0 if state == "open" else 0.0, DOOR_SPEED * delta)
	if _opened != before:
		if before == 0.0 or _opened == 0.0:
			door_moved.emit(before == 0.0)
		_show_door(smoothstep(0.0, 1.0, _opened))


## Host: does its door have to wait, open?
func _is_in_the_way() -> bool:
	return false


## `share`: 0 = shut, 1 = wide open.
func _show_door(_share: float) -> void:
	pass


## What came in crates goes here, from a trolley or carried.
func _store(peer: int, hand) -> bool:
	var came := []
	if Items.is_type(hand, "crate") and hand.good in holds:
		came = [[hand.good, hand.n]]
		game.hands.empty(peer)
	elif hand != null and hand.t in Items.CARTS:
		came = game.stations[hand.t].unload(holds)
	for crate: Array in came:
		game.service.stock[crate[0]] += crate[1]
	return not came.is_empty()


## Where the robot brings this.
func shelf_for(_good: String) -> Node3D:
	return self


## Host: the robot puts a crate away.
func put_away(good: String, n: int) -> void:
	if has_door:
		state = "open"
		_alone = 0.0
	game.service.stock[good] += n
	refresh()


func _prompt_to_store(hand) -> String:
	if hand.t == "crate":
		return "E : ranger la caisse" if hand.good in holds else ""
	if not hand.t in Items.CARTS:
		return ""
	var n: int = game.stations[hand.t].all_crates().filter(func(crate): return crate[0] in holds).size()
	return "E : ranger %d caisse%s" % [n, "s" if n > 1 else ""] if n > 0 else ""


## Pictures of what is inside today, on two posts; red when there is none left.
func _show_sign(at: Vector3) -> void:
	var goods := today()
	if _sign != null and goods == _signed:  # only the numbers changed
		for i in goods.size():
			_write_left(goods[i], i)
		return
	if _sign != null:
		_sign.queue_free()
	_signed = goods.duplicate()
	_sign = Shapes.pivot(self, at)
	_cards.clear()
	if goods.is_empty():
		return
	var tile := minf(SIGN_TILE, (size.x - 0.04) / goods.size())
	Shapes.rbox(_sign, Vector3(tile * goods.size() + 0.04, tile + 0.04, 0.03), Vector3.ZERO, Palette.CREAM.lightened(0.3), 0.03, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.cylinder(_sign, 0.012, 0.2, Vector3(side * tile * goods.size() * 0.35, -tile / 2.0 - 0.06, 0.01), Palette.STEEL, "steel")
	for i in goods.size():
		var x := ((goods.size() - 1) / 2.0 - i) * tile
		var card := Shapes.rbox(_sign, Vector3(tile - 0.03, tile - 0.03, 0.012), Vector3(x, 0, -0.016), Palette.PAPER, 0.02)
		Fittings.picture(_sign, goods[i], Vector3(x, tile * 0.13, -0.026), tile * 0.6)
		var number := Fittings.count_text(tile * 0.27)
		number.position = Vector3(x, -tile * 0.29, -0.026)
		_sign.add_child(number)
		_cards.append([card, number])
		_write_left(goods[i], i)


func _write_left(good: String, i: int) -> void:
	_cards[i][0].material_override = Materials.of(Palette.PAPER if stock(good) > 0 else Palette.RED.lightened(0.35))
	_cards[i][1].text = "x%d" % Menu.units(good, stock(good))


## Home-cut fries don't go in the freezer with the frozen ones.
func _is_fresh(hand) -> bool:
	return hand != null and hand.get("fresh", false)


func _look() -> Array:
	var goods := on_shelves()
	return [goods, goods.map(stock)]


# --- Hands at work ---

## The box of what was taken, or put back.
func job_at() -> Vector3:
	var good := asked
	for peer: int in game.network.players if good == "" else []:
		var hand = game.hands.of(peer)
		if hand != null and hand.t in holds and hand.t in on_shelves():
			good = hand.t
	var here := _places_of(good) if good != "" else []
	return here[0] if not here.is_empty() else Vector3.ZERO

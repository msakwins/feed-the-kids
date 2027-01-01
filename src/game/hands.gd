extends Node3D
## What every cook holds, and the things put down around the kitchen.
## Cooks ask; the host decides; friends get the result in the snapshots.

const Shapes = preload("res://src/art/shapes.gd")
const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Messes = preload("res://src/game/messes.gd")
const HandView = preload("res://src/actors/hand_view.gd")
const BurgerTray = preload("res://src/game/burger_tray.gd")
const Together = preload("res://src/game/together.gd")
const FloatCard = preload("res://src/stations/float_card.gd")
const Jet = preload("res://src/art/jet.gd")

const DROP_FAR := 0.75  # how far in front of a cook who falls
const DROP_ROOM := 0.3  # between it and a wall or furniture
const CARD_ABOVE := 0.3  # over what still needs something
const ON_TRAY := 0.4  # how close to it a throw lands
const CARD_ZOOM := 0.6  # closer than over a machine, so smaller
const READS := 2.4  # how close a cook reads it
const REACH := 3.2  # how far from them a cook can lay a tool on the floor
const PUSHES := 1.6  # how close another cook has to be for the broom to push them
const BROOM := 1.6  # metres it takes on the floor
const LEAST := Vector3(0.36, 0.12, 0.3)  # what the crosshair finds of small things…
const TRAY := Vector3(0.75, 0.4, 0.6)  # …and of dirty trays: no need to aim well
const TRAYS_AROUND := 1.5  # metres: one press takes all those
const ON_FURNITURE := 0.5  # what lies higher than this is on a counter
const SPOT_REACH := 0.8  # how far from the crosshair a free spot can be

var game: Node
var held := {}  # peer id -> hand (see items.gd), absent = empty hands
var spots := {}  # where cooks can put things down -> which way they lie, see work_counter.gd
var drops := {}  # id -> {"h": hand, "p": Vector3}, and "robot" when the cook robot carries it
var drop_nodes := {}  # id -> what shows it, in every game
const JET := 3.0  # metres at most, from the extinguisher to what it blows on
var _jets := {}  # cook -> what comes out of their extinguisher
var jobs := {}  # peer id -> what they did last, for their hands: [number, what, station or "", place], see job.gd
var pushes := {}  # cook -> when they last pushed another, or were (in every game)
var _next_drop := 1
var _card: FloatCard


func _ready() -> void:
	_card = FloatCard.new()
	_card.zoom = CARD_ZOOM
	add_child(_card)


func of(peer: int):
	return held.get(peer)


func give(peer: int, hand: Dictionary) -> void:
	held[peer] = hand


func empty(peer: int) -> void:
	held.erase(peer)


## Does a cook hold one of these `things`, or does it lie somewhere?
func is_somewhere(things: Array) -> bool:
	return held.values().any(func(hand): return hand.t in things) or drops.values().any(func(drop): return drop.h.t in things)


## The trolley a cook pushes, or null.
func pushed_by(peer: int) -> Node3D:
	var hand = of(peer)
	return game.stations[hand.t] if hand != null and hand.t in Items.CARTS else null


func pushes_cart(peer: int) -> bool:
	return pushed_by(peer) != null


## The free spot closest to `point`, or null when there is none within reach.
func free_spot(point: Vector3):
	var best = null
	for spot: Vector3 in spots:
		var taken := drops.values().any(func(drop): return drop.p.distance_to(spot) < 0.05)
		if not taken and spot.distance_to(point) < (SPOT_REACH if best == null else best.distance_to(point)):
			best = spot
	return best


## Those with nothing on them.
func free_spots() -> Array:
	return spots.keys().filter(func(spot): return not drops.values().any(func(drop): return drop.p.distance_to(spot) < 0.05))


## What lies there and what is brought, put together, or {} (see burger_tray.gd and together.gd).
func joined(id: int, hand) -> Dictionary:
	if not drops.has(id):
		return {}
	hand = Together.unpacked(hand)
	var tray := BurgerTray.join(drops[id].h, hand) if "burger" in game.service.foods() else {}
	return tray if not tray.is_empty() else Together.join(drops[id].h, hand, game.service.all_foods())


## How many of what is held go onto the same finished food there, 0 = none: two small trays make a full one.
func adds_to(id: int, hand) -> int:
	if hand == null or not drops.has(id) or drops[id].h.t != hand.t or not hand.has("n") or not Menu.FOODS.values().any(func(food): return food.ready == hand.t):
		return 0
	return clampi(Config.TRAY - drops[id].h.n, 0, hand.n)


## The food that a plate takes one helping of there, or "": like on the kids' counter.
func served_from(id: int, hand) -> String:
	if not drops.has(id) or not Items.is_meal(hand):
		return ""
	for food: String in game.service.foods():
		if Menu.FOODS[food].ready == drops[id].h.t:
			return food if Items.has_room_for(hand, food) else ""
	return ""


## Host: a counter went somewhere else, with what lies on it.
func move_drops(area: Rect2, from: Transform3D, to: Transform3D) -> void:
	for drop: Dictionary in drops.values():
		if lies_on(drop.p, area):
			drop.p = to * (from.affine_inverse() * drop.p)


## On a piece of furniture that covers `area`, not on the floor.
static func lies_on(point: Vector3, area: Rect2) -> bool:
	return point.y > ON_FURNITURE and area.has_point(Vector2(point.x, point.z))


## Leaves something at `point`; returns its id.
func put_down(hand: Dictionary, point: Vector3) -> int:
	drops[_next_drop] = {"h": hand, "p": point}
	_next_drop += 1
	return _next_drop - 1


## Thrown onto what needs it.
func land_on_tray(hand: Dictionary, at: Vector3) -> bool:
	for id: int in drops:
		if hand.t != "crate" and drops[id].p.distance_to(at) < ON_TRAY and not joined(id, hand).is_empty():
			drops[id].h = joined(id, hand)
			return true
		if drops[id].p.distance_to(at) < ON_TRAY and adds_to(id, hand) > 0 and adds_to(id, hand) == hand.n:
			drops[id].h = drops[id].h.merged({"n": drops[id].h.n + hand.n}, true)
			return true
	return false


## Host: a cook did something, and every game shows their hands do it.
func did(peer: int, what: String, kind := "", at := Vector3.ZERO) -> void:
	if what != "" and game.network.players.has(peer):
		jobs[peer] = [jobs[peer][0] + 1 if jobs.has(peer) else 1, what, kind, at]


func reset() -> void:
	held.clear()
	drops.clear()


# --- Requests from this game's cook ---

## `good`: what the crosshair is on, where there are several things to take.
func request_interact(kind: String, good := "") -> void:
	_interact.rpc_id(1, kind, good)


## Something off a trolley, in empty hands or with the same things they hold. `what`: what the crosshair is on there.
func request_unload(kind: String, what := "") -> void:
	_unload.rpc_id(1, kind, what)


## What that would be, "" = nothing.
func words_to_unload(peer: int, kind: String, what := "") -> String:
	return game.stations[kind].words_to_take(of(peer), what) if kind in Items.CARTS and game.stations[kind].pusher() == null else ""


## The door of the fridge or of the freezer.
func request_shut(kind: String) -> void:
	_shut.rpc_id(1, kind)


func can_unload(peer: int, kind: String, what := "") -> bool:
	return words_to_unload(peer, kind, what) != ""


func request_put(point: Vector3) -> void:
	_put.rpc_id(1, point)


## A tool, on the floor.
func request_lay(point: Vector3) -> void:
	_lay.rpc_id(1, point)


## The extinguisher, where there is no fire.
func request_spray(from: Vector3, way: Vector3) -> void:
	_spray.rpc_id(1, from, way)


## They fell: what they hold lies on the floor in front of them, as it was.
func request_drop() -> void:
	_drop.rpc_id(1)


func request_let_go() -> void:
	var cart := pushed_by(game.network.my_id())
	if cart != null:
		_let_go_of_cart.rpc_id(1, cart.position, cart.rotation.y)


func request_ride(on: bool) -> void:
	_ride.rpc_id(1, on)


## Of the swing, the scooter…
func request_get_off() -> void:
	_get_off.rpc_id(1)


func request_shove(way: Vector3) -> void:
	_shove.rpc_id(1, way)


func request_heal(kid_id: int) -> void:
	_heal.rpc_id(1, kid_id)


func request_pick(id: int) -> void:
	_pick.rpc_id(1, id)


## With another cook: gives, takes, or swaps when both hold something.
func request_exchange(other: int) -> void:
	_exchange.rpc_id(1, other)


@rpc("any_peer", "call_local", "reliable")
func _interact(kind: String, good: String) -> void:
	var peer := _sender()
	if game.stations.has(kind) and (not pushes_cart(peer) or of(peer).t in game.stations[kind].takes):
		game.stations[kind].asked = good
		game.stations[kind].use(peer)
		game.stations[kind].asked = ""


@rpc("any_peer", "call_local", "reliable")
func _unload(kind: String, what: String) -> void:
	var peer := _sender()
	if not can_unload(peer, kind, what):
		return
	var hand = of(peer)
	var things: Dictionary = game.stations[kind].hand_over(hand, what)
	did(peer, "take", kind, game.stations[kind].position)
	if hand == null:
		give(peer, things)
	else:
		Items.pile(hand, things)


@rpc("any_peer", "call_local", "reliable")
func _shut(kind: String) -> void:
	if game.stations[kind].has_method("shut"):
		game.stations[kind].shut()


@rpc("any_peer", "call_local", "reliable")
func _let_go_of_cart(place: Vector3, yaw: float) -> void:
	var peer := _sender()
	if pushes_cart(peer):
		pushed_by(peer).leave_at(place, yaw)
		empty(peer)


@rpc("any_peer", "call_local", "reliable")
func _ride(on: bool) -> void:
	game.stations.dolly.ride(_sender(), on)


@rpc("any_peer", "call_local", "reliable")
func _get_off() -> void:
	_off_toys(_sender())


func _off_toys(peer: int) -> void:
	for toy: Node3D in get_tree().get_nodes_in_group("toys"):
		if peer in toy.riders:
			toy.let_go(peer)


@rpc("any_peer", "call_local", "reliable")
func _shove(way: Vector3) -> void:
	var peer := _sender()
	if pushed_by(peer) == game.stations.dolly:
		empty(peer)
		game.stations.dolly.shove(way)


@rpc("any_peer", "call_local", "reliable")
func _put(point: Vector3) -> void:
	var peer := _sender()
	var spot = free_spot(point)  # asked again here: a friend may just have taken it
	if held.has(peer) and spot != null and not pushes_cart(peer):
		did(peer, _word("put", held[peer]), "", spot)
		put_down(held[peer], spot)
		empty(peer)


## The cook that this one can push with their broom now, or 0.
func can_push(peer: int) -> int:
	if not Items.is_type(of(peer), "broom") or not game.network.players.has(peer) or _rests(peer):
		return 0
	var cook: Node3D = game.network.players[peer]
	for other: int in game.network.players:
		var them: Node3D = game.network.players[other]
		var way := (them.global_position - cook.global_position) * Vector3(1, 0, 1)
		if other != peer and way.length() < PUSHES and -cook.global_basis.z.dot(way.normalized()) > 0.8 and absf(them.global_position.y - cook.global_position.y) < 0.4 \
				and not _rests(other) and not them.is_down and not pushes_cart(other) and not them.rides() and them.toy() == null:
			return other
	return 0


func _rests(peer: int) -> bool:
	return Time.get_ticks_msec() - pushes.get(peer, -INF) < Config.PUSH_REST * 1000.0


func request_push() -> void:
	_push.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _push() -> void:
	var peer := _sender()
	var other := can_push(peer)
	if other != 0:
		did(peer, "push", "", game.network.players[other].position)
		_pushed.rpc(peer, other)


## Host: this cook took a new machine out of its box, and sees where it went.
func show_unpacked(peer: int, machine: String) -> void:
	_unpacked.rpc(peer, machine)


@rpc("authority", "call_local", "reliable")
func _unpacked(peer: int, machine: String) -> void:
	if peer == game.network.my_id():
		game.show_in_inventory(machine)


@rpc("authority", "call_local", "reliable")
func _pushed(peer: int, other: int) -> void:
	pushes[peer] = Time.get_ticks_msec()
	pushes[other] = pushes[peer]
	if other == game.network.my_id() and game.network.players.has(peer):
		game.network.local_player.be_pushed(game.network.players[peer].global_position)


@rpc("any_peer", "call_local", "reliable")
func _lay(point: Vector3) -> void:
	var peer := _sender()
	if not can_lay(of(peer)) or not point.is_finite() or not game.network.players.has(peer) or point.distance_to(game.network.players[peer].position) > REACH:
		return
	_lay_down(peer, Vector3(point.x, _floor_at(point.z), point.z))


## Food and dishes go on counters: only tools and rubbish lie on the floor. But nobody is left with their hands full once all the counters are taken.
func can_lay(hand) -> bool:
	return hand != null and (hand.t in Items.TOOLS or hand.t == "rubbish" or not hand.t in Items.CARTS and free_spots().is_empty())


@rpc("any_peer", "call_local", "reliable")
func _spray(from: Vector3, way: Vector3) -> void:
	var peer := _sender()
	if Items.is_type(of(peer), "extinguisher") and from.is_finite() and way.is_finite() and not way.is_zero_approx():
		var cook: Node3D = game.network.players[peer]
		_show_jet.rpc(peer, cook.to_local(from), cook.global_basis.inverse() * way.limit_length(JET))


@rpc("authority", "call_local", "unreliable")
func _show_jet(peer: int, from: Vector3, way: Vector3) -> void:
	if not game.network.players.has(peer):
		return
	if not _jets.has(peer):
		_jets[peer] = Jet.new()
		add_child(_jets[peer])
	_jets[peer].set_meta("way", [from, way])
	_jets[peer].press()
	_follow_jets()
	game.sounds.spray(_jets[peer].global_position)


## They go with the cooks.
func _follow_jets() -> void:
	for peer: int in _jets.keys():
		if _jets[peer].is_over() or not game.network.players.has(peer):
			_jets[peer].queue_free()
			_jets.erase(peer)
			continue
		var cook: Node3D = game.network.players[peer]
		var way: Array = _jets[peer].get_meta("way")
		var to: Vector3 = cook.to_global(way[0] + way[1])
		_jets[peer].global_position = cook.hand_view.nozzle(cook.to_global(way[0]))
		_jets[peer].blow_to(to)


@rpc("any_peer", "call_local", "reliable")
func _drop() -> void:
	var peer := _sender()
	if not held.has(peer) or pushes_cart(peer) or not game.network.players.has(peer):
		return
	_lay_down(peer, _floor_ahead(game.network.players[peer]))


## A broom is long: across in front of who lays it, or the way they look where there is no room.
func _lay_down(peer: int, at: Vector3) -> void:
	var yaw := 0.0
	if Items.is_type(held[peer], "broom"):
		var looks: float = game.network.players[peer].rotation.y
		var free := [looks, looks + PI / 2.0].map(func(turned): return _room_along(at, turned))
		var best := 0 if minf(free[0].x + free[0].y, BROOM) >= minf(free[1].x + free[1].y, BROOM) else 1
		yaw = looks + best * PI / 2.0
		# Away from the closest wall, just enough.
		at += Basis(Vector3.UP, yaw).x * (maxf(0.0, BROOM / 2.0 - free[best].x) - maxf(0.0, BROOM / 2.0 - free[best].y))
	did(peer, _word("put", held[peer]), "", at)
	var id := put_down(held[peer], at)
	drops[id].yaw = yaw
	empty(peer)


## How far it is free on both sides of `at`, up to the length of a broom.
func _room_along(at: Vector3, yaw: float) -> Vector2:
	var from := at + Vector3(0, 0.12, 0)
	var way := Basis(Vector3.UP, yaw).x * BROOM
	var out := Vector2.ONE * BROOM
	for side in 2:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * (side * 2 - 1), 1))
		if not hit.is_empty():
			out[side] = from.distance_to(hit.position)
	return out


func _floor_ahead(cook: Node3D) -> Vector3:
	var from := Vector3(cook.global_position.x, 0.3, cook.global_position.z)
	var way := -cook.global_basis.z
	var ray := PhysicsRayQueryParameters3D.create(from, from + way * (DROP_FAR + DROP_ROOM), 1)
	ray.exclude = [cook.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var far := DROP_FAR if hit.is_empty() else maxf(0.0, from.distance_to(hit.position) - DROP_ROOM)
	var at := from + way * far
	return Vector3(at.x, _floor_at(at.z), at.z)


func _floor_at(z: float) -> float:
	return Blocks.KITCHEN_FLOOR if z > Messes.KITCHEN else Blocks.HALL_FLOOR


@rpc("any_peer", "call_local", "reliable")
func _pick(id: int) -> void:
	var peer := _sender()
	if not drops.has(id):
		return
	var hand = of(peer)
	if drops[id].h.t == "dirty":
		_take_trays(peer, id)
		return
	var food := served_from(id, hand)
	if food != "":
		did(peer, "put", "", drops[id].p)
		hand.on.append(food)
		drops[id].h.n -= 1
		if drops[id].h.n <= 0:
			drops.erase(id)
		return
	var more := adds_to(id, hand)
	if more > 0:
		did(peer, "put", "", drops[id].p)
		drops[id].h = drops[id].h.merged({"n": drops[id].h.n + more}, true)
		if hand.n > more:
			give(peer, hand.merged({"n": hand.n - more}, true))
		else:
			empty(peer)
		return
	var tray := joined(id, hand)
	if not tray.is_empty():
		did(peer, "put", "", drops[id].p)
		drops[id].h = tray
		if hand.t == "crate" and hand.n > Config.BATCH:
			give(peer, {"t": "crate", "good": hand.good, "n": hand.n - Config.BATCH})
		else:
			empty(peer)
		return
	if hand == null and BurgerTray.is_full(drops[id].h):
		did(peer, "put", "", drops[id].p)
		drops[id].h = {"t": "burgers", "n": drops[id].h.n}
		return
	if hand == null:
		did(peer, _word("take", drops[id].h), "", drops[id].p)
		give(peer, drops[id].h)
	elif Items.can_pile(hand, drops[id].h):
		did(peer, "nudge", "", drops[id].p)
		Items.pile(hand, drops[id].h)
	else:
		return
	drops.erase(id)


## The dirty trays around that one, itself first.
func trays_around(id: int) -> Array:
	var at: Vector3 = drops[id].p
	var all := drops.keys().filter(func(each): return each == id or drops[each].h.t == "dirty" and not drops[each].has("robot") and drops[each].p.distance_to(at) < TRAYS_AROUND)
	all.sort_custom(func(a, b): return drops[a].p.distance_to(at) < drops[b].p.distance_to(at))
	return all


## With a trolley, they go on it; or else in the hands, as many as they hold.
func _take_trays(peer: int, id: int) -> void:
	for each: int in trays_around(id):
		var hand = of(peer)
		var trays: Dictionary = drops[each].h
		if hand == null:
			did(peer, "take", "", drops[each].p)
			give(peer, trays)
		elif hand.t in Items.TRAY_CARTS:
			if not game.stations[hand.t].load_trays(trays):
				continue
		elif Items.can_pile(hand, trays):
			Items.pile(hand, trays)
		else:
			continue
		drops.erase(each)


@rpc("any_peer", "call_local", "reliable")
func _exchange(other: int) -> void:
	var peer := _sender()
	if peer == other or not game.network.players.has(other) or not can_exchange(peer, other):
		return
	var mine = of(peer)
	var theirs = of(other)
	for each: Array in [[peer, other, theirs], [other, peer, mine]]:
		did(each[0], _word("take", each[2]) if each[2] != null else "give", "", game.network.players[each[1]].position + Vector3(0, 0.9, 0) * (0.0 if each[2] == null else 1.0))
	if Items.can_pile(theirs, mine if mine != null else {"t": ""}):
		Items.pile(theirs, mine)
		empty(peer)
		return
	empty(peer)
	empty(other)
	if theirs != null:
		give(peer, theirs)
	if mine != null:
		give(other, mine)


## Trolleys stay with who pushes them.
func can_exchange(peer: int, other: int) -> bool:
	return (held.has(peer) or held.has(other)) and not pushes_cart(peer) and not pushes_cart(other)


## A plaster for a hurt kid.
@rpc("any_peer", "call_local", "reliable")
func _heal(kid_id: int) -> void:
	if Items.is_type(of(_sender()), "medikit"):
		for kid: Node3D in game.kids.get_children():
			if kid.kid_id == kid_id:
				did(_sender(), "heal", "", kid.position + Vector3(0, 0.8, 0))
		game.kids.heal(kid_id)


## Done with one hand, or both.
static func _word(what: String, hand: Dictionary) -> String:
	return what + "_one" if HandView.ONE_HAND.has(hand.t) else what


## Who sent the current request (0 means this very game, solo or host).
func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()


# --- When a cook leaves (host) ---

## What they held goes back where it belongs.
func on_cook_left(peer: int) -> void:
	var hand = of(peer)
	if Items.is_type(hand, "plate"):
		game.stations.plates.put_back(1)
	elif hand != null and hand.t in Items.TOOLS:
		game.stations[hand.t].count = 1
	elif Items.is_type(hand, "dirty"):
		for i in hand.n:
			game.stations.trolley_1.add_tray()
	elif Items.is_type(hand, "clean"):
		game.stations.plates.put_back(hand.n)
		game.stations.glasses.put_back(hand.n)
	elif hand != null and hand.t in Items.CARAFES:
		game.stations.carafes.put_back(hand.n)
	elif Items.is_type(hand, "crate"):
		game.stations.drop_off.leave([hand.good, hand.n])
	empty(peer)
	jobs.erase(peer)
	game.stations.dolly.ride(peer, false)
	_off_toys(peer)


# --- Showing it (every game) ---

func show_all() -> void:
	_follow_jets()
	for peer in game.network.players:
		game.network.players[peer].show_held(of(peer))
	for id in drop_nodes.keys():
		if not drops.has(id):
			drop_nodes[id].queue_free()
			drop_nodes.erase(id)
	for id in drops:
		if not drop_nodes.has(id):
			drop_nodes[id] = _new_drop_node(id)
		drop_nodes[id].position = game.layout.carried(drops[id].p)
		drop_nodes[id].rotation.y = drops[id].get("yaw", _yaw_at(drops[id].p))
		if drops[id].has("robot"):
			drop_nodes[id].global_transform = game.robots.saver().rack.global_transform
		if not drop_nodes[id].get_meta("view").shows(drops[id].h):
			_lay_flat(drop_nodes[id], drops[id].h)
	_show_needs()


## It rests on what is under it, and the crosshair finds all of it.
func _lay_flat(node: StaticBody3D, hand: Dictionary) -> void:
	var view: Node3D = node.get_meta("view")
	view.show_hand(hand)
	var room: AABB = view.bounds()
	view.position.y = -room.position.y
	if node.has_node("Shade"):
		node.get_node("Shade").free()
	var shade := Shapes.pivot(node)
	shade.name = "Shade"
	for foot: Array in view.feet():
		var under: AABB = foot[0]
		Shapes.shadow(shade, Vector2(under.size.x, under.size.z) * 0.92, Vector3(under.get_center().x, 0.0025, under.get_center().z), 0.045, 0.5, foot[1])
	var shape: CollisionShape3D = node.get_meta("shape")
	shape.shape.size = room.size.max(TRAY if hand.t == "dirty" else LEAST)
	shape.position = Vector3(room.get_center().x, shape.shape.size.y / 2.0, room.get_center().z)


## What the closest of those that need something still needs.
func _show_needs() -> void:
	var cook: Node3D = game.network.local_player
	var best := 0
	if cook != null and game.service.started:
		for id: int in drops:
			if drops[id].p.distance_to(cook.position) < (READS if best == 0 else drops[best].p.distance_to(cook.position)) and needs_of(drops[id].h).any(func(need): return not need[1]):
				best = id
	if best == 0:
		_card.visible = false
		return
	_card.position = drops[best].p + Vector3(0, CARD_ABOVE, 0)
	_card.show_needs(needs_of(drops[best].h), drops[best].h.n)


## [ingredient, is it in?] for what lies on a counter, [] when nothing more goes with it.
func needs_of(hand: Dictionary) -> Array:
	if "burger" in game.service.foods() and (hand.t == "burger_tray" or hand.t == "buns"):
		return BurgerTray.needs(hand)
	return Together.needs(hand, game.service.all_foods())


func _yaw_at(point: Vector3) -> float:
	for spot: Vector3 in spots:
		if spot.distance_to(point) < 0.05:
			return spots[spot]
	return 0.0  # on a table in the hall


## Something put down, with a small body so the crosshair finds it.
func _new_drop_node(id: int) -> StaticBody3D:
	var node := StaticBody3D.new()
	node.collision_layer = 4  # the crosshair sees it, cooks walk through it
	node.collision_mask = 0
	node.set_meta("drop_id", id)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	shape.shape = box
	node.set_meta("shape", shape)
	node.add_child(shape)
	var view := HandView.new()
	view.is_laid = true
	node.add_child(view)
	node.set_meta("view", view)
	add_child(node)
	return node


## The list over a tray on a counter, while there is one.
func list_card() -> FloatCard:
	return _card if _card.visible else null

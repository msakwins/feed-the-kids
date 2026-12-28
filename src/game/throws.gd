extends Node3D
## Food thrown across the kitchen. A cook with empty hands catches it, a machine
## or a counter takes it if it can, and otherwise it ends on the floor.
## The host decides; friends get what flies in the snapshots.

const Items = preload("res://src/game/items.gd")
const HandView = preload("res://src/actors/hand_view.gd")
const WorkCounter = preload("res://src/world/work_counter.gd")

const SPEED := 8.5
const UP := 2.2  # a little higher than where the cook looks
const GRAVITY := 12.0
const CATCH := 0.75  # how close to a cook's chest
const CHEST := Vector3(0, 1.15, 0)
const LOST := -1.0  # below the floor: gone
const NOBODY := 0  # who puts a thrown thing in a machine
## Not food: these stay in the hands.
const KEPT := ["plate", "bag", "dirty", "clean", "crate", "rubbish"] + Items.CARAFES + Items.POTS + Items.CARTS + Items.TOOLS + Items.FOR_TOILETS

var game: Node
var flying := {}  # id -> {"h": hand, "p": where}
var _moves := {}  # id -> [speed, who threw it], host only
var _views := {}
var _next := 1


func reset() -> void:
	flying.clear()
	_moves.clear()


static func can_throw(hand) -> bool:
	return hand != null and not hand.t in KEPT


func request(from: Vector3, way: Vector3) -> void:
	_throw.rpc_id(1, from, way)


@rpc("any_peer", "call_local", "reliable")
func _throw(from: Vector3, way: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	var peer := id if id != 0 else multiplayer.get_unique_id()
	var hand = game.hands.of(peer)
	if not game.service.started or not can_throw(hand) or not way.is_finite() or not game.network.players.has(peer):
		return
	if from.distance_to(game.network.players[peer].position) > 3.0:
		return
	game.hands.empty(peer)
	game.hands.did(peer, "throw")
	flying[_next] = {"h": hand, "p": from}
	_moves[_next] = [way.limit_length(1.0) * SPEED + Vector3.UP * UP, peer]
	_next += 1


# --- In the air (host) ---

func _physics_process(delta: float) -> void:
	for id: int in _moves.keys():
		_fly(id, delta)


func _fly(id: int, delta: float) -> void:
	var it: Dictionary = flying[id]
	var move: Array = _moves[id]
	move[0] += Vector3.DOWN * GRAVITY * delta
	var to: Vector3 = it.p + move[0] * delta
	for peer: int in game.network.players:
		var cook: Node3D = game.network.players[peer]
		if peer != move[1] and game.hands.of(peer) == null and to.distance_to(cook.position + CHEST) < CATCH:
			game.hands.give(peer, it.h)
			_end(id)
			return
	var ray := PhysicsRayQueryParameters3D.create(it.p, to, 1 | 8)
	ray.exclude = game.network.players.values().map(func(cook): return cook.get_rid())
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	it.p = to
	if not hit.is_empty():
		_land(it.h, hit.collider, hit.position)
		_end(id)
	elif to.y < LOST:
		_end(id)


func _end(id: int) -> void:
	flying.erase(id)
	_moves.erase(id)


func _land(hand: Dictionary, on: Node, at: Vector3) -> void:
	if on.has_meta("kid"):
		game.kids.hit(on.get_meta("kid"))
	elif on.has_method("use"):
		if _goes_in(hand, on):
			return
	elif on is WorkCounter:
		if game.hands.land_on_tray(hand, at):
			return
		var spot = game.hands.free_spot(at)
		if spot != null:
			game.hands.put_down(hand, spot)
			return
	game.service.wasted += hand.n
	game.messes.add(at)


## The machine takes it as if a cook had put it there.
func _goes_in(hand: Dictionary, station: Node) -> bool:
	var before := hand.duplicate(true)
	game.hands.give(NOBODY, hand)
	station.use(NOBODY)
	var left = game.hands.of(NOBODY)
	game.hands.empty(NOBODY)
	if left != null and left != before:  # there was no room for all
		game.service.wasted += left.n
	return left != before


# --- Showing it (every game) ---

func _process(delta: float) -> void:
	for id: int in _views.keys():
		if not flying.has(id):
			_views[id].queue_free()
			_views.erase(id)
	for id: int in flying:
		if not _views.has(id):
			_views[id] = HandView.new()
			add_child(_views[id])
			_views[id].position = flying[id].p
			_views[id].show_hand(flying[id].h)
		var view: Node3D = _views[id]
		view.position = view.position.lerp(flying[id].p, minf(1.0, 25.0 * delta))
		view.rotate_x(-7.0 * delta)

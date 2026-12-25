extends "res://src/stations/station.gd"
## A trolley. A cook who holds it (their hand is {"t": its kind}) pushes it around,
## and it stays where they let go. See cart.gd and dolly.gd.

const SecretRoom = preload("res://src/world/secret_room.gd")

const TAKE_TIME := 0.3  # seconds to come in front of the cook
const SMOOTH := 14.0  # how quickly friends' games catch up with one that rolls alone

const LATE := 1.5  # metres
const GUESS := 0.1  # seconds it is thought to go on, until there is news
const ROUND := 0.33  # the room it needs around its middle; less than a cook, or walking along a wall would stop it
const COMES_IN := 32.0  # how quickly it comes closer when something is in the way…
const GOES_OUT := 7.0  # …and gets back to its place once there is room again

var close := 0.6  # the closest it comes to the cook; they step back when there is less room
var nose := 0.0  # how much longer than ROUND it is, in front
var ahead := 0.9  # how far in front of the cook it rolls, when nothing is in the way
var bar := Vector3.ZERO  # the right end of its push bar, held at both ends
var home_yaw := 0.0
var _place := Vector3.ZERO
var _yaw := 0.0
var _speed := Vector3.ZERO  # in friends' games: how it rolls, from one piece of news to the next
var _heard := 0.0  # how old the last one is
var _home := Vector3.ZERO
var _out := 0.0  # how far it is now
var _feeler: PhysicsShapeQueryParameters3D
var _taken := 0.0  # 0 = just taken, 1 = in front of the cook
var _from := Transform3D.IDENTITY


func _ready() -> void:
	_home = position
	_out = ahead
	_feeler = PhysicsShapeQueryParameters3D.new()
	var around := CylinderShape3D.new()
	around.radius = ROUND
	around.height = 0.9
	_feeler.shape = around
	_feeler.collision_mask = 1
	super()


func reset() -> void:
	_place = _home
	_yaw = home_yaw
	super()


## Its room moved along x: so does it, unless a cook left it elsewhere.
func move_home(by: float) -> void:
	var was_home := _place.distance_to(_home) < 0.1
	_home.x += by
	if was_home:
		_place = _home
		position = _home


## The cook who pushes it, or null.
func pusher() -> Node3D:
	for peer in game.hands.held:
		if Items.is_type(game.hands.held[peer], kind):
			return game.network.players.get(peer)
	return null


## How far it can be in front of this cook before it meets something, at most `ahead`.
func room_ahead(cook: Node3D) -> float:
	var way := -cook.global_basis.z * (ahead + nose)
	_feeler.transform = Transform3D(Basis.IDENTITY, Vector3(cook.global_position.x, 0.55, cook.global_position.z))
	_feeler.motion = Vector3(way.x, 0.0, way.z)
	var skip: Array[RID] = [get_rid(), get_tree().get_first_node_in_group("secret_way").get_rid()]
	for player: PhysicsBody3D in game.network.players.values():  # who rides it is not in its way
		skip.append(player.get_rid())
	_feeler.exclude = skip
	return get_world_3d().direct_space_state.cast_motion(_feeler)[0] * (ahead + nose) - nose


## Where hands hold the bar: left, then right.
func grips() -> Array:
	return [to_global(bar * Vector3(-1, 1, 1)), to_global(bar)]


func snapshot() -> Array:
	return super() + [_place, _yaw]


func apply_snapshot(data: Array) -> void:
	super(data)
	_speed = (data[4] - _place) / Config.SNAPSHOT_EVERY if _place.distance_to(data[4]) < LATE else Vector3.ZERO
	_heard = 0.0
	_place = data[4]
	_yaw = data[5]


## Every game rolls it in front of the cook it sees pushing; only its last
## place is shared.
func _process(delta: float) -> void:
	var cook := pusher()
	collision_layer = 1 if visible and cook == null and not _is_ridden() else 0
	if cook != null:
		if _taken == 0.0:
			_from = transform
		_taken = move_toward(_taken, 1.0, delta / TAKE_TIME)
		var share := smoothstep(0.0, 1.0, _taken)
		var room := maxf(close, room_ahead(cook))
		_out = lerpf(_out, room, 1.0 - exp(-(COMES_IN if room < _out else GOES_OUT) * delta))
		var goal: Vector3 = cook.seen() - cook.basis.z * _out
		position = _from.origin.lerp(Vector3(goal.x, _home.y, goal.z), share)
		rotation.y = lerp_angle(_from.basis.get_euler().y, cook.rotation.y, share)
		_stay_here()
		return
	_taken = 0.0
	_out = ahead
	if SecretRoom.holds(_place) and not _is_ridden() and not game.network.players.values().any(func(it): return SecretRoom.holds(it.position)):
		_place = _home  # nobody could get it back
		_yaw = home_yaw
	if not _moves_alone(delta):
		_heard += delta
		var there := _place + _speed * minf(_heard, GUESS)
		position = position.lerp(there, 1.0 - exp(-SMOOTH * delta)) if position.distance_to(_place) < LATE else _place
		rotation.y = lerp_angle(rotation.y, _yaw, minf(1.0, SMOOTH * delta))


## Where the cook who pushed it saw it when letting go: their game is a little ahead of this one (host).
func leave_at(place: Vector3, yaw: float) -> void:
	if place.distance_to(position) < LATE:
		_place = Vector3(place.x, _home.y, place.z)
		_yaw = yaw


## Out of the way of the truck (host).
func move_to(place: Vector3) -> void:
	_place = place


func _stay_here() -> void:
	if game.network.is_host():
		_place = position
		_yaw = rotation.y


func _is_ridden() -> bool:
	return false


## True when something else than a cook's hands moves it.
func _moves_alone(_delta: float) -> bool:
	return false

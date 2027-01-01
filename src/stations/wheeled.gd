extends "res://src/stations/station.gd"
## A trolley. A cook who holds it (their hand is {"t": its kind}) pushes it around,
## and it stays where they let go. See cart.gd and dolly.gd.

const SecretRoom = preload("res://src/world/secret_room.gd")

const TAKE_TIME := 0.3  # seconds to come in front of the cook…
const NEARLY := 0.75  # …and the share of it after which hands are on its bar
const BY_HAND := 1.0
const SMOOTH := 14.0  # how quickly friends' games catch up with one that rolls alone

const LATE := 1.5  # metres
const GUESS := 0.1  # seconds it is thought to go on, until there is news
const SKIN := 0.03  # it feels its way a little smaller than it is, or walking along a wall would stop it
const COMES_IN := 3.0  # how quickly it comes closer when something is in the way and the cook has no room to step back…
const COMES_IN_TAKEN := 32.0  # …the same while they take it…
const GOES_OUT := 5.0  # …and gets back to its place once there is room again

var close := 0.6  # the closest it comes to the cook; they step back when there is less room (player.gd)
var ahead := 0.9  # how far in front of the cook it rolls, when nothing is in the way
var through_walls := false  # the one behind the painting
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


## What the second key takes off it for who holds `hand`, "" = nothing. `what`: what they look at there.
func words_to_take(_hand, _what: String) -> String:
	return ""


# --- Crates on it: each kind of trolley says where they go ---

## All of them, each [good, how many].
func all_crates() -> Array:
	return []


## How many more crates it takes.
func room() -> int:
	return 0


func put_on(_crate: Array) -> void:
	pass


## Takes away one of its crates.
func take_off(_crate: Array) -> void:
	pass


## Takes away the crates of these goods.
func unload(goods: Array) -> Array:
	var out := all_crates().filter(func(crate): return crate[0] in goods)
	for crate: Array in out:
		take_off(crate)
	return out


## The same thing, in their hands (host).
func hand_over(_hand, _what: String) -> Dictionary:
	return {}


func _ready() -> void:
	_home = position
	_out = ahead
	_feeler = PhysicsShapeQueryParameters3D.new()
	_feeler.shape = BoxShape3D.new()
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


## How far it can be in front of this cook before it meets something, from `close` to `ahead`.
func room_ahead(cook: Node3D) -> float:
	var near := closest()
	_feel(cook.global_position, cook.global_rotation.y, near)
	_feeler.motion = -cook.global_basis.z * (ahead - near)
	return near + get_world_3d().direct_space_state.cast_motion(_feeler)[0] * (ahead - near)


## Is there room for it `out` in front of who would stand at `at`, with nothing between them? Or it could be behind a wall.
func fits(at: Vector3, yaw: float, out := closest()) -> bool:
	_feel(at, yaw, out)
	_feeler.motion = Vector3.ZERO
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(_feeler, 1).is_empty():
		return false
	var from := Vector3(at.x, 0.55, at.z)
	var half: Vector3 = _feeler.shape.size / 2.0
	for corner: Vector3 in [Vector3(-half.x, 0, -half.z), Vector3(0, 0, -half.z), Vector3(half.x, 0, -half.z), Vector3(-half.x, 0, half.z), Vector3(half.x, 0, half.z)]:
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, _feeler.transform * corner, 1, _feeler.exclude)):
			return false
	return true


func _feel(at: Vector3, yaw: float, out: float) -> void:
	var turned := Basis(Vector3.UP, yaw)
	var room := bulk()
	_feeler.shape.size = Vector3(room.x - SKIN * 2.0, 0.9, room.z - SKIN * 2.0)
	_feeler.transform = Transform3D(turned, Vector3(at.x, 0.55, at.z) - turned.z * out)
	var skip: Array[RID] = [get_rid()]
	if through_walls:
		skip.append(get_tree().get_first_node_in_group("secret_way").get_rid())
	for player: PhysicsBody3D in game.network.players.values():  # who rides it is not in its way
		skip.append(player.get_rid())
	_feeler.exclude = skip


## `close`, or more when someone is on it.
func closest() -> float:
	return close


## With what is on it.
func bulk() -> Vector3:
	return size


## How far it is in front of who pushes it now. 0 while it still comes to their hands.
func reach() -> float:
	return _out if _taken >= 1.0 else 0.0


## How far in front of this cook its bar is.
func bar_ahead(cook: Node3D) -> float:
	return -cook.to_local(to_global(Vector3(0, bar.y, bar.z))).z if _taken >= 1.0 else BY_HAND


## Where hands hold the bar: left, then right; nowhere until it is there, or arms would go and get it.
func grips() -> Array:
	return [] if _taken < NEARLY else [to_global(bar * Vector3(-1, 1, 1)), to_global(bar)]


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
		var room := room_ahead(cook)
		_out = lerpf(_out, room, 1.0 - exp(-(GOES_OUT if room > _out else COMES_IN if _taken >= 1.0 else COMES_IN_TAKEN) * delta))
		if _taken >= 1.0 and room < _out and not fits(cook.global_position, cook.global_rotation.y, _out):  # never in a wall, even for a moment
			_out = room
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

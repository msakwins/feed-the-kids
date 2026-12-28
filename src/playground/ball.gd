extends "res://src/stations/station.gd"
## The red ball: cooks kick it as they run into it, or harder with E. The host moves it.

const R := 0.17
const GRAVITY := 12.0
const ROLLS := 1.3  # lost each second on the ground
const BOUNCE := 0.62
const REACH := 0.35 + R + 0.06  # a cook's middle and the ball: they touch
const TOUCH := 1.35  # how much faster than them it goes
const KICK := 9.5
const KICK_UP := 3.2
const FOLLOWS := 20.0
const AGAIN := 2.5  # seconds before it is back in the middle after a goal

var look: Node3D
var _shadow: Node3D
var _place := Vector3.ZERO
var _speed := Vector3.ZERO
var first := Vector3.ZERO  # its place, in front of the goal
var _home := Vector3.ZERO
var _goals := 0
var _goals_seen := 0
var _back_in := 0.0
var _seen_at := Vector3.ZERO


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	add_to_group("toys")


func _ready() -> void:
	first = position
	_home = position
	super()


func reset() -> void:
	_place = _home
	position = _home
	_speed = Vector3.ZERO
	_back_in = 0.0
	super()


## Somewhere else, or in its first place again: null.
func waits_at(place) -> void:
	var to := first if place == null else place + Vector3(0, R, 0) as Vector3
	if to == _home:
		return
	var was_there := _place.distance_to(_home) < R
	_home = to
	if was_there:
		_place = to
		position = to


## It comes when the school grows.
func used_today() -> bool:
	return game.canteen.hall.playground.has_toy(kind)


## The crosshair sees it, cooks walk on.
func refresh() -> void:
	super()
	collision_layer = 4 if visible else 0


## So that who asks which toy a cook is on can ask any of them.
var riders := []


func snapshot() -> Array:
	return super() + [_place, _goals]


func apply_snapshot(data: Array) -> void:
	super(data)
	_place = data[4]
	_goals = data[5]


func prompt(hand) -> String:
	return "E : tirer" if hand == null else ""


func _use(peer: int, _hand) -> void:
	var cook: Node3D = game.network.players.get(peer)
	if cook != null:
		_speed = -cook.global_basis.z * KICK + Vector3(0, KICK_UP, 0)
		_uses += 1


func _build() -> void:
	look = Shapes.pivot(self)
	_shadow = Shapes.shadow(self, Vector2.ONE * R * 1.3, Vector3.ZERO, 0.08, 0.3, true)
	Shapes.sphere(look, R, R * 2.0, Vector3.ZERO, Palette.RED, "smooth")
	for turned: Vector3 in [Vector3.ZERO, Vector3(PI / 2.0, 0, 0)]:
		Shapes.ring(look, R - 0.006, R + 0.002, Vector3.ZERO, Palette.CHINA, "smooth").rotation = turned


func _physics_process(delta: float) -> void:
	if not visible or not game.network.is_host() or not game.is_loaded:
		return
	if _back_in > 0.0:
		_back_in -= delta
		if _back_in <= 0.0:
			_place = _home
			position = _home
			_speed = Vector3.ZERO
			return
	_get_kicked()
	var on_ground := _place.y <= R + 0.005
	if on_ground and _speed.length() < 0.05:
		_speed = Vector3.ZERO
		return
	_speed.y -= GRAVITY * delta
	if on_ground:
		var flat := Vector3(_speed.x, 0, _speed.z).move_toward(Vector3.ZERO, ROLLS * delta)
		_speed = Vector3(flat.x, _speed.y, flat.z)
	position = _place
	for cook: PhysicsBody3D in game.network.players.values():  # they walk through it: `_get_kicked` moves it
		if not cook in get_collision_exceptions():
			add_collision_exception_with(cook)
	var hit := move_and_collide(_speed * delta)
	if hit != null:
		_speed = _speed.bounce(hit.get_normal()) * BOUNCE
	if position.y < R:
		position.y = R
		_speed.y = absf(_speed.y) * BOUNCE if _speed.y < -1.0 else 0.0
	_place = position
	if _back_in <= 0.0 and game.canteen.hall.playground.is_goal(_place):
		_goals += 1
		_back_in = AGAIN
	if _place.y < -1.0 or _place.length() > 60.0:
		_place = _home


func _get_kicked() -> void:
	for peer: int in game.network.players:
		var cook: Node3D = game.network.players[peer]
		var way := _place - cook.position
		if way.y > 1.2 or way.y < -0.3:
			continue
		way.y = 0.0
		if way.length() > REACH or way.length() < 0.001:
			continue
		var runs: Vector3 = cook.velocity if cook.is_local else cook.net_speed
		var push := maxf(0.0, Vector3(runs.x, 0, runs.z).dot(way.normalized()))
		if push > 0.3 and Vector3(_speed.x, 0, _speed.z).dot(way.normalized()) < push * TOUCH:
			_speed = way.normalized() * push * TOUCH + Vector3(0, push * 0.16, 0)
			_uses += 1


func _process(delta: float) -> void:
	var was := position
	if not game.network.is_host():
		position = position.lerp(_place, 1.0 - exp(-FOLLOWS * delta)) if position.distance_to(_place) < 3.0 else _place
	_shadow.position.y = 0.016 - position.y
	var moved := position - _seen_at
	_seen_at = position
	if moved.length() > 0.0005 and moved.length() < 2.0:
		look.rotate(Vector3(moved.z, 0, -moved.x).normalized() if Vector2(moved.x, moved.z).length() > 0.0001 else Vector3.RIGHT, moved.length() / R)
	if _goals != _goals_seen:
		_goals_seen = _goals
		game.sounds.play_at(self, "coin", 0.9)


extends "res://src/stations/station.gd"
## Something cooks play on in the playground. E gets on it, with empty hands, and E gets off.
## The host says who is on it. Each game moves its own cook (`carry`), or its own cook walks and the
## toy follows them (scooter.gd). For friends' cooks, `seat_of` says where they are when the toy moves.
##
## The pieces a toy is made of go in `look`: playground.gd hides them when nobody can see them.

const FEET := 0  # how a cook is on it: standing…
const SEAT := 1  # …sitting…
const ROLLING := 2  # …or on a scooter

var riders := []  # their peer ids
var holds := 1
var words := "monter"
var rolls := false  # their cook goes around as they like, and it goes along
var lifts := 0.0  # how far off the ground they stand on it
var look: Node3D


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	add_to_group("toys")


func _build() -> void:
	look = Shapes.pivot(self, Vector3(0, -top, 0))
	_build_toy(look)


func _build_toy(_on: Node3D) -> void:
	pass


## Does it make the shadow of who is on it?
func has_shade() -> bool:
	return false


## It comes when the school grows.
func used_today() -> bool:
	return game.canteen.hall.playground.has_toy(kind)


func reset() -> void:
	riders = []
	super()


func snapshot() -> Array:
	return super() + [riders]


func apply_snapshot(data: Array) -> void:
	super(data)
	riders = data[4]


func prompt(hand) -> String:
	return "E : " + words if hand == null and riders.size() < holds else ""


func _use(peer: int, hand) -> void:
	if peer in riders:
		let_go(peer)
	elif hand == null and riders.size() < holds and not get_tree().get_nodes_in_group("toys").any(func(toy): return peer in toy.riders) and not peer in game.stations.dolly.riders:
		riders.append(peer)


## They got off, or left the game (host).
func let_go(peer: int) -> void:
	riders.erase(peer)


## A box cooks bump into, besides its own: its size, and its place on the ground around the toy.
func _block(box: Vector3, at: Vector3, turn := 0.0) -> void:
	var it := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box
	it.shape = shape
	it.position = at - Vector3(0, top, 0)
	it.rotation.y = turn
	add_child(it)


# --- For each toy to fill in ---

## The cook of this game just got on it.
func begin(_cook: Node3D) -> void:
	pass


## Moves the cook of this game, with each picture. False once it is over.
func carry(_cook: Node3D, _delta: float, _way: Vector2) -> bool:
	return true


## Where the cook of this game lands.
func way_off(cook: Node3D) -> Vector3:
	return cook.position


## Where this friend's cook is, for toys that move the same in every game; null = where their game says.
func seat_of(_peer: int) -> Variant:
	return null


## FEET, SEAT or ROLLING, for a cook who is there.
func pose_at(_place: Vector3) -> int:
	return FEET


## Which way the body of a friend's cook is turned, in the world; null = where they look.
func facing(_cook: Node3D) -> Variant:
	return null


## How far out their legs are, sitting: 0 to 1.
func kick() -> float:
	return 1.0


## Where their hands hold it: left, then right; none = nowhere.
func grips(_cook: Node3D) -> Array:
	return []


## Which way their thumbs point there; none = toward each other.
func thumbs() -> Array:
	return []

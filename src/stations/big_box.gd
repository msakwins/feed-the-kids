extends "res://src/stations/station.gd"
## The new machine that enough stars bring (Config.MACHINES). The truck leaves it on the flat trolley
## in a big carton, and cooks push it into the kitchen and unpack it there. When that trolley is not at its place, or not empty, the carton is left on the floor
## of the delivery bay, where it can be unpacked. The machine is then in the inventory.

const BigBox = preload("res://src/art/big_box.gd")

const FLOOR := Vector3(-7.8, 0, 3.78)  # in a corner, out of the way
const TRUCK := 0.5  # seconds after the day starts, when the truck sets off

var _box: Node3D


func _init() -> void:
	takes = ["dolly"]


func _ready() -> void:
	super()
	game.service.unboxed.connect(_open)


func reset() -> void:
	super()
	state = "coming" if game.service.boxed else "idle"


func is_here() -> bool:
	return state == "here"


func is_on_floor() -> bool:
	return state == "floor"


func used_today() -> bool:
	return is_here() or is_on_floor()


## On the trolley, only the crosshair meets it: what cooks bump into is under it.
func refresh() -> void:
	super()
	collision_layer = 0 if not visible else 5 if is_on_floor() else 4
	collision_mask = 0


func prompt(hand) -> String:
	if not _can_open():
		return game.stations.dolly.prompt(null) if hand == null else ""
	return "E : déballer · " + Config.MACHINES[game.service.new_machine()] if hand == null or Items.is_type(hand, "dolly") else ""


func _use(peer: int, hand) -> void:
	if not used_today():
		return
	if _can_open():
		if hand == null or Items.is_type(hand, "dolly"):
			var machine: String = game.service.new_machine()
			game.service.open_box()
			game.hands.show_unpacked(peer, machine)
	elif hand == null:
		game.stations.dolly.use(peer)


func _can_open() -> bool:
	return is_on_floor() or game.layout.room(false).has_point(Vector2(position.x, position.z))


func _process(delta: float) -> void:
	var dolly: Node3D = game.stations.dolly
	var truck: Node3D = game.stations.get("truck")
	if truck == null:  # the game is still being built
		return
	if state == "coming" and game.network.is_host() and game.service.started:
		timer += delta
		if timer >= TRUCK:
			truck.visit()
		if truck.is_here() and truck.carton and truck.timer >= truck.OPENS:
			_unload("here" if dolly.is_parked() and dolly.crates.is_empty() else "floor")
	if state == "coming":
		transform = truck.transform * Transform3D(Basis.IDENTITY, Vector3(0, truck.CARTON_HIGH - truck.top + top, truck.CARTON))
	if is_here():
		transform = dolly.transform * Transform3D(Basis.IDENTITY, Vector3(0, dolly.RIDE_HEIGHT - dolly.top + top, -0.06))
	elif is_on_floor():
		transform = Transform3D(Basis.IDENTITY, FLOOR + Vector3(0, top, 0))


## Host: from the truck to the trolley, or to the floor.
func _unload(to: String) -> void:
	state = to
	game.stations.truck.carton = false
	game.stations.truck.refresh()
	game.network.announce("Livré · " + Config.MACHINES[game.service.new_machine()])
	refresh()


func _look() -> Array:
	return [state if used_today() else "", game.service.owned.size()]


func _update_look() -> void:
	if _box != null:
		_box.queue_free()
		_box = null
	if used_today():
		_box = BigBox.build(self, Vector3(0, -top, 0), "at_" + game.service.new_machine())
	if is_on_floor() and game.network.local_player != null:
		game.network.local_player.step_out()


## In every game.
func _open() -> void:
	var opened := BigBox.build(game, Vector3.ZERO, "at_" + game.service.new_machine())
	opened.transform = transform * Transform3D(Basis.IDENTITY, Vector3(0, -top, 0))
	BigBox.open(opened)
	refresh()
	if game.network.local_player != null:
		game.network.local_player.step_out()

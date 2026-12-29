extends "res://src/stations/station.gd"
## The new machine that enough stars bring (Config.MACHINES). The truck leaves it on the flat trolley
## in a big carton, or keeps it inside until that trolley comes empty (truck.gd); cooks push it into the kitchen and unpack it there. The machine is then in the inventory.

const BigBox = preload("res://src/art/big_box.gd")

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


func used_today() -> bool:
	return is_here()


## Only the crosshair meets it: the trolley under it is what cooks bump into.
func refresh() -> void:
	super()
	collision_layer = 4 if visible else 0
	collision_mask = 0


func prompt(hand) -> String:
	if not _is_in_kitchen():
		return game.stations.dolly.prompt(null) if hand == null else ""
	return "E : déballer · " + Config.MACHINES[game.service.new_machine()] if hand == null or Items.is_type(hand, "dolly") else ""


func _use(peer: int, hand) -> void:
	if not is_here():
		return
	if _is_in_kitchen():
		if hand == null or Items.is_type(hand, "dolly"):
			game.service.open_box()
	elif hand == null:
		game.stations.dolly.use(peer)


func _is_in_kitchen() -> bool:
	return game.layout.room(false).has_point(Vector2(position.x, position.z))


func _process(delta: float) -> void:
	var dolly: Node3D = game.stations.dolly
	var truck: Node3D = game.stations.get("truck")
	if truck == null:  # the game is still being built
		return
	if state == "coming" and game.network.is_host() and game.service.started:
		timer += delta
		if timer >= TRUCK:
			truck.visit()
		if truck.is_here() and truck.carton and truck.timer >= truck.OPENS and dolly.is_parked() and dolly.crates.is_empty():
			load_up()
	if state == "coming":
		transform = truck.transform * Transform3D(Basis.IDENTITY, Vector3(0, truck.CARTON_HIGH - truck.top + top, truck.CARTON))
	if is_here():
		transform = dolly.transform * Transform3D(Basis.IDENTITY, Vector3(0, dolly.RIDE_HEIGHT - dolly.top + top, -0.06))


## Host: from the truck to the trolley.
func load_up() -> void:
	state = "here"
	game.stations.truck.carton = false
	game.stations.truck.refresh()
	game.network.announce("Livré · " + Config.MACHINES[game.service.new_machine()])
	refresh()


func _look() -> Array:
	return [is_here(), game.service.owned.size()]


func _update_look() -> void:
	if _box != null:
		_box.queue_free()
		_box = null
	if is_here():
		_box = BigBox.build(self, Vector3(0, -top, 0), "at_" + game.service.new_machine())


## In every game.
func _open() -> void:
	var opened := BigBox.build(game, Vector3.ZERO, "at_" + game.service.new_machine())
	opened.transform = transform * Transform3D(Basis.IDENTITY, Vector3(0, -top, 0))
	BigBox.open(opened)
	refresh()
	if game.network.local_player != null:
		game.network.local_player.step_out()

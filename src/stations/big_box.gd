extends "res://src/stations/station.gd"
## The new machine that enough stars bring (Config.MACHINES). The truck leaves it on the flat trolley
## in a big carton; cooks push it into the kitchen and unpack it there. The machine then hops to its place.

const BigBox = preload("res://src/art/big_box.gd")

const TRUCK := 0.5  # seconds after the day starts, when the truck sets off
const RISE := 0.3  # seconds straight up, out of the carton…
const RISE_HIGH := 1.05
const HOP := 0.8  # …then in the air
const HOP_HIGH := 0.7
const APART := 0.2  # seconds between two machines of the same box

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
	return "E : déballer · " + _names().capitalize() if hand == null or Items.is_type(hand, "dolly") else ""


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
	if state == "coming" and game.network.is_host() and game.service.started:
		timer += delta
		if timer >= TRUCK:
			game.stations.truck.visit()
		if game.stations.truck.is_here() and dolly.is_parked() and dolly.crates.is_empty():
			state = "here"
			game.network.announce("Livré · " + game.service.new_machine())
			refresh()
	if is_here():
		transform = dolly.transform * Transform3D(Basis.IDENTITY, Vector3(0, dolly.RIDE_HEIGHT - dolly.top + top, -0.06))


func _look() -> Array:
	return [is_here(), game.service.tier]


func _update_look() -> void:
	if _box != null:
		_box.queue_free()
		_box = null
	if is_here():
		_box = BigBox.build(self, Vector3(0, -top, 0), _pictures())


func _names() -> String:
	return " et ".join(Config.MACHINES[game.service.tier].shown.map(func(machine): return game.layout.NAMES[machine]))


func _pictures() -> Array:
	return Config.MACHINES[game.service.tier].shown.map(func(machine): return "at_" + machine)


## In every game.
func _open() -> void:
	var opened := BigBox.build(game, Vector3.ZERO, _pictures())
	opened.transform = transform * Transform3D(Basis.IDENTITY, Vector3(0, -top, 0))
	BigBox.open(opened)
	refresh()
	var from := position
	var i := 0
	for machine: String in Config.MACHINES[game.service.tier].kinds:
		_hop(game.stations[machine], from, i * APART)
		i += 1
	if game.network.local_player != null:
		game.network.local_player.step_out()


func _hop(machine: Node3D, from: Vector3, wait: float) -> void:
	var goal := machine.transform
	var out := from + Vector3(0, RISE_HIGH, 0)
	machine.refresh()
	_set_solid(machine, false)
	var move := func(share: float) -> void:
		var at := out.lerp(goal.origin, share) + Vector3(0, HOP_HIGH * sin(PI * share), 0)
		machine.transform = Transform3D(goal.basis.scaled(Vector3.ONE * lerpf(0.3, 1.0, share)), at)
	var rise := func(share: float) -> void:
		machine.transform = Transform3D(goal.basis.scaled(Vector3.ONE * lerpf(0.2, 0.3, share)), from.lerp(out, share))
	rise.call(0.0)
	var tween := machine.create_tween()
	tween.tween_interval(wait + BigBox.PEEL + BigBox.SECOND + BigBox.UNFOLD)
	tween.tween_method(rise, 0.0, 1.0, RISE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(move, 0.0, 1.0, HOP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func():
		machine.transform = goal
		_set_solid(machine, true)
		game.sounds.play_at(machine, "pat"))


func _set_solid(machine: Node3D, on: bool) -> void:
	for shape in machine.find_children("*", "CollisionShape3D", true, false):
		shape.disabled = not on


## The flaps go to both sides.
func work(now: Job) -> Array:
	return now.both(to_global(Vector3(0, top, 0)), 0.08 + 0.35 * smoothstep(0.3, 0.85, now.t)) if now.t < 1.0 else []

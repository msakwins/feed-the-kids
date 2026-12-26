extends "res://src/stations/station.gd"
## The basin of the sink: cooks tip the pot over it to strain pasta, and wash carafes in it.
## The sink itself is in src/world/sink.gd.

const Steam = preload("res://src/stations/steam.gd")
const Bits = preload("res://src/stations/bits.gd")
const Carafe = preload("res://src/world/carafe.gd")

const DEEP := 0.17  # of what lies in it
const STAND := 0.76  # where a cook strains, in front of its middle…
const OVER := Vector3(0, 0.27, -0.13)  # …and where they hold the pot

var _carafes: Array[Node3D] = []
var _foam: CPUParticles3D
var _steam: CPUParticles3D
var _drops: CPUParticles3D


func prompt(hand) -> String:
	if state == "idle":
		return "E : égoutter les pâtes" if Items.is_type(hand, "boiled_pasta") else "E : laver les carafes" if Items.is_type(hand, "used_carafe") else ""
	return "E : prendre les carafes" if state == "washed" and hand == null else ""


func _use(peer: int, hand) -> void:
	if state == "idle" and Items.is_type(hand, "boiled_pasta"):
		state = "straining"
		timer = 0.0
		game.hands.give(peer, {"t": "drained_pasta", "n": hand.n})  # still in the pot
	elif state == "idle" and Items.is_type(hand, "used_carafe"):
		count = hand.n
		state = "washing"
		timer = 0.0
		game.hands.empty(peer)
	elif state == "washed" and hand == null:
		game.hands.give(peer, {"t": "clean_carafe", "n": count})
		state = "idle"
		count = 0


## Where the feet of a cook who strains are, on the floor.
func stand() -> Vector3:
	return to_global(Vector3(0, 0, -STAND))


## Where they hold the pot.
func over() -> Vector3:
	return to_global(OVER)


func _process(delta: float) -> void:
	_drops.emitting = state == "straining" and timer > Config.STRAIN_TIME * 0.3 and timer < Config.STRAIN_TIME * 0.75
	_steam.emitting = _drops.emitting
	_foam.emitting = state == "washing"
	if state in ["straining", "washing"]:
		timer += delta
	if not game.network.is_host():
		return
	if state == "straining" and timer >= Config.STRAIN_TIME:
		state = "idle"
		timer = 0.0
	elif state == "washing" and timer >= Config.CARAFE_WASH * count:
		state = "washed"
		timer = 0.0


func _update_look() -> void:
	for i in _carafes.size():
		_carafes[i].visible = state in ["washing", "washed"] and i < count


func _build() -> void:
	_steam = Steam.new(Vector2(0.3, 0.24))
	_steam.position.y = -0.04
	add_child(_steam)
	_drops = Bits.new(Bits.ball(0.012), Color(0.75, 0.9, 0.96), Vector2(0.16, 0.14), 26, 0.45, 0.75, 4.0, 40.0)
	_drops.position = Vector3(0, -DEEP, -0.02)
	add_child(_drops)
	for i in Config.CARAFES_HELD:
		var carafe := Carafe.new()
		carafe.position = Vector3((i % 2 - 0.5) * 0.19 - 0.015, -DEEP, (0.5 - int(i / 2.0)) * 0.18)
		add_child(carafe)
		_carafes.append(carafe)
	_foam = Bits.new(Bits.ball(0.018), Color(0.97, 0.99, 1.0), Vector2(0.42, 0.34), 40, 0.8, 0.14)
	_foam.position.y = 0.02
	add_child(_foam)


## Straining has its own movement, with the pot (hand_view.gd); carafes are scrubbed.
func job(before, after, was: String) -> String:
	return "" if state == "straining" else "wash" if state == "washing" else super(before, after, was)


func work(now: Job) -> Array:
	if now.what != "wash":
		return super(now)
	if state != "washing" and now.t > 0.3:
		return []
	var round := Vector3(cos(now.t * 9.0) * 0.07, 0.03 * sin(now.t * 18.0), sin(now.t * 9.0) * 0.05)
	return [[to_global(Vector3(0.1, 0.05, -0.06)), Vector3.UP, false], [to_global(Vector3(-0.09, 0.09, -0.06) + round), Vector3.UP, false]]


func _spot(_now: Job) -> Vector3:
	return to_global(Vector3(0, 0.08, -0.04))

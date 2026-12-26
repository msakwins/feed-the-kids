extends "res://src/stations/station.gd"
## The basin of the sink: cooks tip the pot over it to strain pasta, and wash carafes in it. Until there is a dishwasher,
## dirty plates pile up in it too: they are washed one by one, and dry on the side (drainer.gd).
## The sink itself is in src/world/sink.gd.

const Steam = preload("res://src/stations/steam.gd")
const Bits = preload("res://src/stations/bits.gd")
const Carafe = preload("res://src/world/carafe.gd")

const DEEP := 0.17  # of what lies in it
const PILE := Vector3(-0.12, 0.012 - DEEP, 0.06)  # the dirty plates
const WASHED_AT := Vector3(0.05, 0.1, -0.1)  # the one in the hands
const PLATE := 0.12
const STAND := 0.76  # where a cook strains, in front of its middle…
const OVER := Vector3(0, 0.27, -0.13)  # …and where they hold the pot

var plates := 0  # dirty ones in it
var _pile: Array[Node3D] = []
var _heap: Node3D  # all of them, with their shadow
var _soiled: Node3D  # the one that is washed, before…
var _rinsed: Node3D  # …and after
var _carafes: Array[Node3D] = []
var _foam: CPUParticles3D
var _steam: CPUParticles3D
var _drops: CPUParticles3D


func _init() -> void:
	takes = Items.TRAY_CARTS


func reset() -> void:
	plates = 0
	super()


## How many more plates it takes now, once their leftovers are gone.
func room() -> int:
	return 0 if state in ["washing", "washed"] else Config.SINK_MAX - plates


## The robot puts some in. Returns how many.
func fill(most: int) -> int:
	var n := mini(most, room())
	if n > 0:
		plates += n
		_uses += 1
		refresh()
	return n


func _brings_plates(hand) -> bool:
	if hand == null or room() == 0 or game.layout.washer() != kind:
		return false
	if hand.t in takes:
		return game.stations[hand.t].count > 0 and game.stations[hand.t].to_scrape() == 0
	return Items.is_type(hand, "dirty") and not Items.is_unscraped(hand)


func snapshot() -> Array:
	return super() + [plates]


func apply_snapshot(data: Array) -> void:
	super(data)
	plates = data[4]


func prompt(hand) -> String:
	if _brings_plates(hand):
		return "E : mettre dans l'évier"
	if Items.is_type(hand, "used_carafe") and plates > 0:
		return ""
	if hand == null and state == "idle" and plates > 0:
		return "E : laver une assiette" if game.stations.drainer.has_room() else ""
	if state == "idle":
		return "E : égoutter les pâtes" if Items.is_type(hand, "boiled_pasta") else "E : laver les carafes" if Items.is_type(hand, "used_carafe") else ""
	return "E : prendre les carafes" if state == "washed" and hand == null else ""


func _use(peer: int, hand) -> void:
	if _brings_plates(hand):
		var n := mini(hand.n if hand.t == "dirty" else game.stations[hand.t].count, room())
		plates += n
		if hand.t in takes:
			game.stations[hand.t].take(n)
			return
		hand.n -= n
		if hand.n <= 0:
			game.hands.empty(peer)
	elif hand == null and state == "idle" and plates > 0:
		if game.stations.drainer.has_room():
			state = "scrubbing"
			timer = 0.0
	elif state == "idle" and Items.is_type(hand, "boiled_pasta"):
		state = "straining"
		timer = 0.0
		game.hands.give(peer, {"t": "drained_pasta", "n": hand.n})  # still in the pot
	elif state == "idle" and Items.is_type(hand, "used_carafe") and plates == 0:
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
	_foam.emitting = state in ["washing", "scrubbing"]
	_soiled.visible = state == "scrubbing" and timer < Config.PLATE_WASH * 0.55
	_rinsed.visible = state == "scrubbing" and not _soiled.visible
	if state in ["straining", "washing", "scrubbing"]:
		timer += delta
	if not game.network.is_host():
		return
	if state == "straining" and timer >= Config.STRAIN_TIME:
		state = "idle"
		timer = 0.0
	elif state == "scrubbing" and timer >= Config.PLATE_WASH:
		state = "idle"
		timer = 0.0
		plates -= 1
		game.stations.drainer.add_plate()
		refresh()
	elif state == "washing" and timer >= Config.CARAFE_WASH * count:
		state = "washed"
		timer = 0.0


func _look() -> Array:
	return [state, count, plates]


func _update_look() -> void:
	_heap.visible = plates > (1 if state == "scrubbing" else 0)
	for i in _pile.size():
		_pile[i].visible = i < plates - (1 if state == "scrubbing" else 0)
	for i in _carafes.size():
		_carafes[i].visible = state in ["washing", "washed"] and i < count


func _build() -> void:
	_heap = Shapes.pivot(self)
	_pile = Tableware.plate_stack(_heap, PILE, PLATE, Config.SINK_MAX, true)
	for dirty: bool in [true, false]:
		var plate := Tableware.plate(self, WASHED_AT, PLATE, dirty)
		plate.rotation.x = -0.5
		if dirty:
			_soiled = plate
		else:
			_rinsed = plate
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
	return "" if state == "straining" else "wash" if state in ["washing", "scrubbing"] else super(before, after, was)


func work(now: Job) -> Array:
	if now.what != "wash":
		return super(now)
	if not state in ["washing", "scrubbing"] and now.t > 0.3:
		return []
	if plates > 0:  # one hand holds the edge, the other goes round on it
		var turn := Vector3(cos(now.t * 9.0) * 0.045, 0.045 + sin(now.t * 9.0) * 0.02, sin(now.t * 9.0) * 0.04)
		return [[to_global(WASHED_AT + Vector3(PLATE + 0.01, 0.0, 0)), Vector3.BACK, false], [to_global(WASHED_AT + turn), Vector3.UP, true]]
	var round := Vector3(cos(now.t * 9.0) * 0.07, 0.03 * sin(now.t * 18.0), sin(now.t * 9.0) * 0.05)
	return [[to_global(Vector3(0.1, 0.05, -0.06)), Vector3.UP, false], [to_global(Vector3(-0.09, 0.09, -0.06) + round), Vector3.UP, false]]


func _spot(_now: Job) -> Vector3:
	return to_global(Vector3(0, 0.08, -0.04))


func lands(now: Job, _item: HandView) -> Vector3:
	return _spot(now)

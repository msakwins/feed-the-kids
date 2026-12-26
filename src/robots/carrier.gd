extends "res://src/robots/robot.gd"
## The tray robot: it collects the dirty trays left on the tables and on the floor, or else those of the trolleys,
## empties the leftovers in the bin, and fills the dishwasher. A cook starts it.
## They are a pile like any other (hands.gd), except that it lies on the robot.

const TAKES := 0.8  # seconds to take a tray

var rack: Node3D  # where the pile lies
var _pile := 0  # its id
var _brings := false  # on its way to the bin or to the dishwasher, or waiting there
var _busy := 0.0


func reset() -> void:
	super()
	_pile = 0
	_brings = false
	_busy = TAKES


func load_size() -> int:
	return game.hands.drops[_pile].h.n if game.hands.drops.has(_pile) else 0


func _process(delta: float) -> void:
	super(delta)
	if game.is_loaded and game.network.is_host() and game.hands.drops.has(_pile):
		game.hands.drops[_pile].p = rack.global_position


func _think(delta: float) -> void:
	var n := load_size()
	if n == 0:
		_brings = false
	if _brings:
		_unload(delta)
		return
	var tray := _closest_tray()
	var trolley := _trolley() if tray == 0 and n < Config.ROBOT_CARRIES else null
	if tray == 0 and trolley == null:
		is_working = false
		_brings = n > 0
		if n == 0:
			go_home()
		return
	var at: Vector3 = trolley.position if trolley != null else game.hands.drops[tray].p
	if not is_at(at):
		_busy = TAKES
		go(at)
		return
	is_working = true
	_turn(atan2(at.x - position.x, at.z - position.z), delta * 6.0)
	_busy -= delta
	if _busy > 0.0:
		return
	_busy = TAKES
	if trolley != null:
		_add(trolley.take(Config.ROBOT_CARRIES - n))
	else:
		var hand: Dictionary = game.hands.drops[tray].h
		game.hands.drops.erase(tray)
		_add(hand)


## Leftovers first, one tray at a time, then all the trays once the dishwasher has room.
func _unload(delta: float) -> void:
	var pile: Dictionary = game.hands.drops[_pile].h
	var it: Node3D = game.stations.bin if pile.w > 0 else game.stations[game.layout.washer()]
	var place := _next_to(it)
	if Vector2(position.x - place.x, position.z - place.z).length() > 0.3:
		_busy = TAKES
		go(place)
		return
	is_working = not it.is_full() if pile.w > 0 else it.room() > 0
	_turn(atan2(it.position.x - position.x, it.position.z - position.z), delta * 6.0)
	_busy -= delta
	if _busy > 0.0:
		return
	_busy = TAKES
	if pile.w > 0:
		if it.is_full():  # until a cook takes the bag out
			return
		pile.w -= 1
		it.scraped_one()
		return
	pile.n -= it.fill(pile.n)
	if pile.n <= 0:
		game.hands.drops.erase(_pile)


func _add(trays: Dictionary) -> void:
	if load_size() == 0:
		_pile = game.hands.put_down(trays, rack.global_position)
		game.hands.drops[_pile].robot = true
		return
	var pile: Dictionary = game.hands.drops[_pile].h
	pile.n += trays.n
	pile.w += trays.w


## Its id, 0 = none that fits.
func _closest_tray() -> int:
	var drops: Dictionary = game.hands.drops
	var room := Config.ROBOT_CARRIES - load_size()
	var ids := drops.keys().filter(func(id): return id != _pile and Items.is_type(drops[id].h, "dirty") and drops[id].h.n <= room and drops[id].p.z < Messes.KITCHEN)
	ids.sort_custom(func(a, b): return drops[a].p.distance_to(position) < drops[b].p.distance_to(position))
	for id: int in ids:
		if is_at(drops[id].p) or can_reach(drops[id].p):
			return id
	return 0


func _trolley() -> Node3D:
	for kind: String in Items.TRAY_CARTS:
		var it: Node3D = game.stations[kind]
		if it.is_here() and it.count >= Config.ROBOT_FROM_TROLLEY and can_reach(it.position):
			return it
	return null


## Next to a machine, not in the way of the cook who uses it.
func _next_to(it: Node3D) -> Vector3:
	return game.robots.ways().route(it.position, it.position - it.basis.z * 1.0 + it.basis.x * 0.8)[-1]


func _ready() -> void:
	for x: float in [-1.0, 1.0]:
		for wheel: Array in [[0.1, 0.07, Palette.DARK], [0.05, 0.082, Palette.YELLOW]]:
			Shapes.cylinder(self, wheel[0], wheel[1], Vector3(x * 0.2, 0.1, 0), wheel[2]).rotation.z = PI / 2.0
		Shapes.sphere(self, 0.035, 0.07, Vector3(x * 0.2, 0.36, 0.02), Palette.DARK, "smooth")
		var hand := Vector3(x * 0.2, 0.3, 0.24)
		var arm := hand - Vector3(x * 0.2, 0.36, 0.02)
		Shapes.cylinder(self, 0.02, arm.length(), hand - arm / 2.0, Palette.DARK).quaternion = Quaternion(Vector3.UP, arm.normalized())
		Shapes.sphere(self, 0.034, 0.068, hand, Palette.YELLOW, "smooth")
	Shapes.part(self, round_shape([[0, 0.08], [0.13, 0.08], [0.17, 0.1], [0.185, 0.14], [0.19, 0.4], [0.18, 0.43]]), Vector3.ZERO, TEAL, "smooth")
	Shapes.part(self, round_shape([[0.184, 0.17], [0.196, 0.178], [0.197, 0.202], [0.186, 0.21]]), Vector3.ZERO, Palette.YELLOW, "smooth")
	Shapes.part(self, round_shape([[0.19, 0.42], [0.195, 0.44], [0.19, 0.52], [0.165, 0.59], [0.11, 0.635], [0.05, 0.65], [0, 0.652]]), Vector3.ZERO, BODY, "smooth")
	_face(Vector3(0, 0.505, 0.178), Vector3(0.25, 0.115, 0.08), 0.05, 0.045)
	Shapes.cylinder(self, 0.008, 0.08, Vector3(0.06, 0.67, 0), Palette.DARK)
	Shapes.sphere(self, 0.02, 0.04, Vector3(0.06, 0.72, 0), Palette.YELLOW, "smooth")
	Shapes.rbox(self, Vector3(0.46, 0.02, 0.32), Vector3(0, 0.27, 0.37), Palette.STEEL, 0.008)
	rack = Shapes.pivot(self, Vector3(0, 0.29, 0.37))
	Shapes.shadow(self, Vector2(0.36, 0.3), Vector3(0, 0.003, 0), 0.12, 0.4)

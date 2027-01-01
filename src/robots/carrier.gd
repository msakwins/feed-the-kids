extends "res://src/robots/robot.gd"
## The delivery robot: it brings the crates from the truck, or those left by the back door, to where they are kept: the
## shelves, the fridge. A few at a time, one on the other.


const Crate = preload("res://src/art/crate.gd")
const StockStation = preload("res://src/stations/stock_station.gd")

const FAST := 1.6
const FASTER := 2.4  # improved twice
const AT_TRUCK := Vector3(-12.5, 0, 2.65)  # behind it, in the yard
const MORE := 5  # crates at once, once it is improved
const TAKES := 0.6  # seconds for each crate

var crates := []  # each one [good, how many]
var _rack: Node3D
var _shown := []
var _is_unloading := false


func reset() -> void:
	super()
	crates = []
	_left = TAKES


func _think(delta: float) -> void:
	var from := _source()
	if crates.is_empty() and from == null:
		is_working = false
		go_home()
		return
	if from != null and crates.size() < (MORE if is_better("carrier") else Config.ROBOT_CARRIES) and (crates.is_empty() or is_working and not _is_unloading):
		_fetch(from, delta)
	else:
		_put_away(delta)


func _fetch(from: Node3D, delta: float) -> void:
	_is_unloading = false
	var place: Vector3 = _closest_to(AT_TRUCK) if from.kind == "truck" else before(from)
	if not place.is_finite():
		return
	if not is_by(place):
		_left = TAKES
		go(place)
		return
	is_working = true
	look_at_place(from.position)
	_left -= delta
	if _left > 0.0:
		return
	_left = TAKES
	crates = crates + [from.give_one(_kept)]


func _put_away(delta: float) -> void:
	_is_unloading = true
	var store := _store_of(crates.back()[0])
	var place := before(store)
	if not place.is_finite():
		return
	if not is_by(place):
		_left = TAKES
		go(place)
		return
	is_working = true
	look_at_place(store.position)
	_left -= delta
	if _left > 0.0:
		return
	_left = TAKES
	var crate: Array = crates.back()
	crates = crates.slice(0, -1)
	store.put_away(crate[0], crate[1])


## Where there are crates to take: the truck, or by the back door.
func _source() -> Node3D:
	var truck: Node3D = game.stations.truck
	if truck.is_here() and truck.crates.any(_kept):
		return truck
	return game.stations.drop_off if game.stations.drop_off.crates.any(_kept) else null


## Is there a place for what is in this crate?
func _kept(crate: Array) -> bool:
	return _store_of(crate[0]) != null


func _store_of(good: String) -> Node3D:
	for it: Node3D in game.stations.values():
		if it is StockStation and good in it.holds and it.used_today():
			return it.shelf_for(good)
	return null


func _process(delta: float) -> void:
	speed = FASTER if level("carrier") > 1 else FAST
	super(delta)
	if crates != _shown:
		_shown = crates.duplicate(true)
		Crate.pile(_rack, crates, func(i: int) -> Array: return [Vector3(0, i * Crate.SIZE.y, 0), 0.0])


func snapshot() -> Array:
	return super() + [crates]


func apply_snapshot(data: Array) -> void:
	super(data)
	crates = data[3]


func _ready() -> void:
	speed = FAST
	for z: float in [-0.17, 0.17]:
		_wheels(0.23, 0.075, z)
	Shapes.rbox(self, Vector3(0.42, 0.17, 0.56), Vector3(0, 0.17, 0), TEAL, 0.06, "smooth")
	Shapes.rbox(self, Vector3(0.43, 0.035, 0.57), Vector3(0, 0.23, 0), Palette.YELLOW, 0.016, "smooth")
	_face(Vector3(0, 0.165, 0.265), Vector3(0.25, 0.095, 0.05), 0.05, 0.04)
	for s: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.035, 0.52, 0.045), Vector3(s * 0.15, 0.5, -0.24), BODY, 0.014, "smooth")
	Shapes.rbox(self, Vector3(0.34, 0.045, 0.05), Vector3(0, 0.75, -0.24), Palette.YELLOW, 0.018, "smooth")
	Shapes.rbox(self, Vector3(0.44, 0.03, 0.44), Vector3(0, 0.31, 0.01), BODY, 0.012, "smooth")
	Shapes.cylinder(self, 0.05, 0.1, Vector3(0, 0.27, 0.01), Palette.DARK, "smooth")
	Shapes.cylinder(self, 0.09, 0.03, Vector3(0, 0.255, 0.01), Palette.YELLOW, "smooth")
	_settle()
	_dress("carrier", func(to):
		Shapes.rbox(to, Vector3(0.346, 0.05, 0.055), Vector3(0, 0.75, -0.24), ORANGE, 0.02, "smooth")
	, func(to):
		Shapes.rbox(to, Vector3(0.442, 0.04, 0.582), Vector3(0, 0.23, 0), ORANGE, 0.018, "smooth"))
	_rack = Shapes.pivot(self, Vector3(0, 0.326, 0.0))

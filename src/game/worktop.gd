extends Node3D
## The small machines that stand on the counters, one on each. Cooks put things down on the other counters.
## They are moved in the same mode as the furniture (layout.gd), which also saves where they are and sends it to friends.

const Config = preload("res://src/game/config.gd")
const Shapes = preload("res://src/art/shapes.gd")
const WorkCounter = preload("res://src/world/work_counter.gd")

const NAMES := {"prep_board": "planche", "mixer": "batteur", "cutter": "découpeuse", "peeler": "éplucheuse", "prep_board_2": "planche", "mixer_2": "batteur", "cutter_2": "découpeuse"}
const HOMES := {"mixer": ["counter_1", 0], "prep_board": ["counter_2", 0], "cutter": ["counter_3", 0], "peeler": ["counter_4", 0],
	"prep_board_2": ["counter_5", 0], "mixer_2": ["counter_6", 0], "cutter_2": ["counter_7", 0]}  # which counter, quarter turns
const REACH := 3.6  # metres
const AIMS := 0.45  # how far from the crosshair a counter can be
const AHEAD := 1.1  # where it is held, while the cook looks at no free counter
const LOWER := 0.35  # than their eyes

var game: Node
var _places := {}  # machine -> its place, like HOMES
var _held := ""
var _from := []  # its place before
var _to := []  # the free counter it is over, or []
var _turns := 0
var _mark: MeshInstance3D  # green, under it


func _ready() -> void:
	_mark = MeshInstance3D.new()
	var flat := BoxMesh.new()
	flat.size = Vector3(WorkCounter.SIZE.x - 0.03, 0.012, WorkCounter.SIZE.z)
	_mark.mesh = flat
	_mark.visible = false
	add_child(_mark)


func has(kind: String) -> bool:
	return NAMES.has(kind)


## The machine the crosshair is on, or "".
func at(target: Node) -> String:
	return target.kind if target != null and "kind" in target and has(target.kind) else ""


func _is_there(kind: String) -> bool:
	return game.stations.has(kind) and game.stations[kind].visible


## How many there can be on one day, once the kitchen has `owned` machines.
func most(owned: Array) -> int:
	return NAMES.keys().filter(func(kind): return game.layout.owns(kind) if kind in Config.MORE_MACHINES else not Config.MACHINES.has(kind) or kind in owned).size()


## How many of the counters they take.
func how_many() -> int:
	return NAMES.keys().filter(_is_there).size()


# --- Where they are ---

## What is saved and sent: a held one is still where it was.
func saved() -> Dictionary:
	return _places.merged({_held: _from}, true) if is_holding() else _places.duplicate()


func show_all(places: Dictionary) -> void:
	for kind: String in NAMES:
		var place: Array = places.get(kind, HOMES[kind])
		if kind == _held:
			_from = place
		else:
			_places[kind] = place
	settle()


## Everything stands on its counter. Two that would share one, or one whose counter is gone, go to a free one: `last`, the one
## that just came, rather than another.
func settle(last := "") -> void:
	var taken := []
	for kind: String in NAMES.keys().filter(func(each): return each != last) + ([last] if last != "" else []):
		if kind == _held or not _is_there(kind):
			continue
		var place: Array = _places.get(kind, HOMES[kind])
		if not _exists(place) or taken.has(place[0]) or kind == last and _has_drop(place):
			var others: Array = NAMES.keys().filter(func(other): return other != kind and _is_there(other)).map(func(other): return _places.get(other, HOMES[other])[0])
			var free := _all().filter(func(counter): return not counter in taken + others)
			free = free.filter(func(counter): return not _has_drop([counter])) + free
			if not free.is_empty():
				place = [free[0], place[1]]
		_places[kind] = place
		taken.append(place[0])
	follow_counters()


## The counters moved.
func follow_counters() -> void:
	for kind: String in NAMES:
		if kind != _held and game.stations.has(kind) and _exists(_places.get(kind, HOMES[kind])):
			game.stations[kind].global_transform = _transform_at(kind, _places.get(kind, HOMES[kind]))


## The counters that are there.
func _all() -> Array:
	return game.canteen.counters().map(func(counter): return String(counter.name))


func _exists(place: Array) -> bool:
	return place[0] in _all()


func _point(place: Array) -> Vector3:
	return game.canteen.counter(place[0]).spot()


func _transform_at(kind: String, place: Array) -> Transform3D:
	var under: Transform3D = game.canteen.counter(place[0]).global_transform
	return Transform3D(under.basis * Basis(Vector3.UP, place[1] * PI / 2.0), _point(place) + Vector3(0, game.stations[kind].size.y / 2.0, 0))


## Where cooks can't put things down.
func taken_points() -> Array:
	return NAMES.keys().filter(func(kind): return _is_there(kind) and _exists(saved().get(kind, HOMES[kind]))).map(func(kind): return _point(saved().get(kind, HOMES[kind])))


func _has_drop(place: Array) -> bool:
	return game.hands.drops.values().any(func(drop): return drop.p.distance_to(_point(place)) < 0.05)


func _is_free(place: Array, but := "") -> bool:
	return _exists(place) and not _has_drop(place) and not NAMES.keys().any(func(kind): return kind != but and kind != _held and _is_there(kind) and _places.get(kind, HOMES[kind])[0] == place[0])


# --- Moving one ---

func is_holding() -> bool:
	return _held != ""


func held() -> String:
	return _held


func holds(kind: String) -> bool:
	return _held == kind


## From the inventory?
func holds_new() -> bool:
	return _held in game.layout.stored


func pick_up(target: Node) -> void:
	take(at(target))


func take(kind: String) -> void:
	_held = kind
	_from = _places.get(_held, HOMES[_held])
	_turns = _from[1]
	_to = []
	game.stations[_held].refresh()
	_set_solid(_held, false)


func turn() -> void:
	_turns = (_turns + 1) % 4


func prompt(target: Node) -> String:
	if not is_holding():
		return "E : déplacer : " + NAMES[at(target)]
	return ("E : poser : " if not _to.is_empty() else "") + NAMES[_held]


## Keeps the held one over the free counter the cook looks at from `eye`, or in front of them.
func follow(eye: Transform3D) -> void:
	if not is_holding():
		return
	var way := -eye.basis.z
	var best := AIMS
	_to = []
	for counter: String in _all():
		if not _is_free([counter]):
			continue
		var there := _point([counter]) - eye.origin
		var far := there.cross(way).length()
		if there.length() < REACH and there.dot(way) > 0.0 and far < best:
			best = far
			_to = [counter, _turns]
	var it: Node3D = game.stations[_held]
	_mark.visible = not _to.is_empty()
	if _to.is_empty():
		it.global_transform = Transform3D(Basis(Vector3.UP, eye.basis.get_euler().y + PI + _turns * PI / 2.0), eye.origin + way * AHEAD - Vector3(0, LOWER, 0))
		return
	it.global_transform = _transform_at(_held, _to)
	_mark.global_transform = Transform3D(game.canteen.counter(_to[0]).global_transform.basis, _point(_to))
	_mark.material_override = game.layout.mark_look(true)


func put_down() -> void:
	if _to.is_empty():
		return
	var change := ["worktop", _held, _to]
	put_back()
	game.layout.ask(change)


## It goes back where it was.
func put_back() -> void:
	if not is_holding():
		return
	var kind := _held
	_places[kind] = _from
	_held = ""
	_mark.visible = false
	_set_solid(kind, true)
	game.stations[kind].refresh()
	settle()


## Host: a cook puts one there, if nothing came meanwhile. Returns whether it is there.
func move(kind: String, place: Array) -> bool:
	if not has(kind) or kind == _held or place.size() != 2 or not _is_free(place, kind):
		return false
	_places[kind] = place
	settle()
	return true


func _set_solid(kind: String, solid: bool) -> void:
	for shape in game.stations[kind].find_children("*", "CollisionShape3D", true, false):
		shape.disabled = not solid

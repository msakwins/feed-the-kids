extends Node3D
## The school inspector. Some days they come in from the playground, look at the dining hall, then at the kitchen,
## and give a grade out of 20. Only what is still dirty when they look at it counts.
## The host moves them; friends' games follow the snapshots. Like the kids, they face +z.

signal came  # in every game
signal gave_grade

const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Messes = preload("res://src/game/messes.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Body = preload("res://src/actors/inspector_body.gd")

const SPEED := 1.3
const LOOKS_FOR := 4.0  # seconds at each stop
const STOPS := 2  # in each room
const APART := 2.2  # metres between two stops, at least when there is room
const ROOM := 0.75  # how close to someone they stop…
const PATIENCE := 2.5  # …for this many seconds at most
const LOW := 0.35  # what is higher than this is on a counter
const WIDE := 0.26
const TALL := 1.7

var game: Node
var is_here := false:
	set(value):
		if value == is_here:
			return
		is_here = value
		visible = value
		_solid.disabled = not value
		if value:
			_dress(game.service.level % Body.LOOKS.size())
			came.emit()
## Out of 20, -1 when there is none today.
var grade := -1:
	set(value):
		if value != grade:
			grade = value
			if value >= 0:
				gave_grade.emit()
var is_looking := false
var _comes_at := INF  # on the clock of the day
var _faults := {}  # what was seen -> points it costs
var _stops: Array[Vector3] = []  # still to look at
var _path: Array[Vector3] = []
var _left := 0.0  # seconds of looking
var _waited := 0.0
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0
var _solid := CollisionShape3D.new()
var _body: Node3D
var _look := -1


func _ready() -> void:
	visible = false
	var around := AnimatableBody3D.new()
	around.sync_to_physics = false
	_solid.shape = CylinderShape3D.new()
	_solid.shape.radius = WIDE
	_solid.shape.height = TALL
	_solid.position.y = TALL / 2.0
	_solid.disabled = true
	around.add_child(_solid)
	add_child(around)


## There are a few of them, who take turns.
func _dress(look: int) -> void:
	if look == _look:
		return
	_look = look
	if _body != null:
		_body.queue_free()
	_body = Body.new()
	_body.dress(look)
	add_child(_body)


## Host: a new day.
func reset() -> void:
	is_here = false
	is_looking = false
	grade = -1
	_faults.clear()
	_stops.clear()
	_path.clear()
	_comes_at = INF


## Host: will they come today? Always the day the morning page shows them (steps.gd), never before.
func plan() -> void:
	if game.service.happens("inspector") and (game.service.is_new("inspector") or "inspector" in game.progress.known and randf() < Config.INSPECTOR_CHANCE * game.service.often("inspector")):
		_comes_at = game.service.rules().kids * game.service.rules().every * randf_range(0.3, 0.6)


## Host only.
func tick(delta: float) -> void:
	if is_here:
		_go_round(delta)
	elif game.service.is_serving() and not game.service.preparing and not game.service.striking and game.service.elapsed >= _comes_at:
		_comes_at = INF
		come()


func come() -> void:
	var ways: RefCounted = game.robots.ways()  # looked at while they are still outside
	position = Config.DOORSTEP
	_net_pos = position
	_faults.clear()
	_stops.clear()
	for in_hall: bool in [true, false]:
		_stops.append_array(_places(ways, game.layout.room(in_hall)))
	_stops.insert(1, game.canteen.hall.toilets.inside())
	is_here = true
	_body.stand_at(position)
	game.network.announce("Inspection")
	_path = [Config.ENTRANCE]


## Where to look from in a room: free floor, not twice the same corner.
func _places(ways: RefCounted, room: Rect2) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 60:
		if out.size() == STOPS:
			break
		var at := Vector3(randf_range(room.position.x + 0.8, room.end.x - 0.8), 0, randf_range(room.position.y + 0.8, room.end.y - 0.8))
		var is_far: bool = out.all(func(other): return other.distance_to(at) > APART * (1.0 - i / 60.0))
		if is_far and ways.can_reach(Config.ENTRANCE, at) and ways.route(Config.ENTRANCE, at)[-1].distance_to(at) < 0.3:
			out.append(at)
	return out


func _go_round(delta: float) -> void:
	if is_looking:
		_left -= delta
		_look_around()
		if _left <= 0.0:
			is_looking = false
			_stops.pop_front()
			if _stops.is_empty():
				conclude()
		return
	if not _path.is_empty():
		_walk(delta)
	elif grade >= 0:
		if position.distance_to(Config.DOORSTEP) < 0.4:
			is_here = false
		else:
			_path = _way_to(Config.ENTRANCE)
			_path.append(Config.DOORSTEP)
	elif _stops.is_empty():
		conclude()
	elif Vector2(position.x - _stops[0].x, position.z - _stops[0].z).length() < 0.35:
		is_looking = true
		_left = LOOKS_FOR
	else:
		_path = _way_to(_stops[0])


## Through the door of the toilets, in or out.
func _way_to(there: Vector3) -> Array[Vector3]:
	var toilets: Node3D = game.canteen.hall.toilets
	var out: Array[Vector3] = []
	var from := position
	if toilets.holds(position):
		from = toilets.outside()
		out.append(from)
	if toilets.holds(there):
		out.append_array(game.robots.ways().route(from, toilets.outside()))
		out.append(there)
	else:
		out.append_array(game.robots.ways().route(from, there))
	return out


func _walk(delta: float) -> void:
	var way := _path[0] - position
	way.y = 0.0
	if way.length() < 0.05:
		_path.remove_at(0)
		return
	rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), minf(1.0, delta * 7.0))
	if _is_someone_ahead(way.normalized()):
		_waited += delta
		if _waited < PATIENCE:
			return
	else:
		_waited = 0.0
	position += way.limit_length(SPEED * delta)
	position.y = Blocks.KITCHEN_FLOOR if position.z > Messes.KITCHEN or game.canteen.hall.toilets.holds(position) else Blocks.HALL_FLOOR


func _is_someone_ahead(way: Vector3) -> bool:
	return (game.network.players.values() + game.kids.get_children()).any(func(who):
		var there: Vector3 = who.position - position
		there.y = 0.0
		return there.length() < ROOM and there.dot(way) > 0.2)


## They turn to what is wrong, and write it down.
func _look_around() -> void:
	var seen := _wrong_here()
	for what: String in seen:
		_faults[what] = maxi(_faults.get(what, 0), seen[what][0])
	var closest: Variant = null
	for what: String in seen:
		if closest == null or seen[what][1].distance_to(position) < closest.distance_to(position):
			closest = seen[what][1]
	if closest != null and closest.distance_to(position) > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(closest.x - position.x, closest.z - position.z), 0.06)


## The toilets have walls: what is there is only seen from there.
func _wrong_here() -> Dictionary:
	var toilets: Node3D = game.canteen.hall.toilets
	var seen := _wrong_in(position.z < Messes.KITCHEN)
	for what: String in seen.keys():
		if toilets.holds(seen[what][1]) != toilets.holds(position):
			seen.erase(what)
	return seen


## What is not clean in a room right now: name -> [points, where].
func _wrong_in(hall: bool) -> Dictionary:
	var costs: Dictionary = Config.INSPECTOR_COSTS
	var out := {}
	for id: int in game.messes.all:
		if game.messes.all[id].z < Messes.KITCHEN == hall:
			out["mess %d" % id] = [costs.floor, game.messes.all[id]]
	for id: int in game.hands.drops:
		var drop: Dictionary = game.hands.drops[id]
		if not drop.has("robot") and drop.p.y < LOW and drop.p.z < Messes.KITCHEN == hall and not drop.h.t in ["crate"] + Items.TOOLS:
			out["drop %d" % id] = [costs.floor, drop.p]
	if hall:
		for i: int in game.stations.fountain.puddles:
			out["puddle %d" % i] = [costs.floor, game.stations.fountain.last_puddle()]
		for kind: String in game.kids.toilets_lack():
			out[kind] = [costs.empty, game.stations[kind].position]
		return out
	for id: int in game.messes.spills:
		out["spill %d" % id] = [costs.floor, game.messes.spills[id][0]]
	for kind: String in game.stations:
		var station: Node3D = game.stations[kind]
		if station.is_visible_in_tree() and station.state in ["burnt", "fire"]:
			out[kind] = [costs[station.state], station.position]
	if game.stations.bin.is_full():
		out["bin"] = [costs.bin, game.stations.bin.position]
	return out


## The grade, with what they have seen so far: faults cost half when the day is an easy one. It pays from 10 up.
func conclude() -> void:
	if not is_here or grade >= 0:
		return
	var cost: int = _faults.values().reduce(func(sum, one): return sum + one, 0)
	grade = maxi(0, 20 - (int(cost / 2.0) if game.service.pace().calm else cost))
	game.service.takings += prize()
	game.network.announce("Inspection · %d / 20" % grade)


func prize() -> int:
	return maxi(0, grade - 10) * Config.INSPECTOR_PAYS


func _process(delta: float) -> void:
	if not is_here:
		return
	if not game.network.is_host():
		position = position.lerp(_net_pos, minf(1.0, 10.0 * delta))
		rotation.y = lerp_angle(rotation.y, _net_yaw, minf(1.0, 10.0 * delta))
	_body.animate_visit(delta, global_position, is_looking)


func snapshot() -> Array:
	return [is_here, position, rotation.y, is_looking, grade]


func apply_snapshot(data: Array) -> void:
	_net_pos = data[1]
	_net_yaw = data[2]
	if data[0] and not is_here:
		position = _net_pos
		rotation.y = _net_yaw
	is_here = data[0]
	is_looking = data[3]
	grade = data[4]

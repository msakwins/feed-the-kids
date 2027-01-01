extends RefCounted
## How kids walk through the dining hall, around the tables wherever they stand, and how robots drive.

const HALL := Rect2(-6.8, -11.8, 19.2, 8.2)  # x and z, once the school is big
const CELL := 0.2
const BODY := 0.18  # half of a kid's shoulders
const LOOK := 0.1  # how closely a shortcut is checked
const CORNER := 0.9  # metres it is worth to go for a corner instead of along a wall
const CORNER_FAR := 9.0
const GO_BY := 4  # free cells beside a place in a corner
const SEARCH := 12  # cells around a taken place, to find a free one

var _grid := AStarGrid2D.new()
var _area: Rect2
var _cell_size := CELL
var _parked: Array[Vector2i] = []


func _init(area := HALL, cell := CELL) -> void:
	_cell_size = cell
	_area = area
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((_area.size / _cell_size).round()))
	_grid.cell_size = Vector2.ONE * _cell_size
	_grid.offset = _area.position + Vector2.ONE * _cell_size / 2.0
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()


## `taken`: the floor under each piece of furniture.
func furnish(taken: Array) -> void:
	_grid.fill_solid_region(_grid.region, false)
	for area: Rect2 in taken:
		var wide := area.grow(BODY)
		var from := _cell(wide.position)
		var to := _cell(wide.end)
		for x in range(from.x, to.x + 1):
			for y in range(from.y, to.y + 1):
				var cell := Vector2i(x, y)
				if _grid.is_in_boundsv(cell) and wide.has_point(_grid.get_point_position(cell)):
					_grid.set_point_solid(cell)


## The same with a question for each place: is it taken?
func block(is_taken: Callable) -> void:
	for x in _grid.region.size.x:
		for y in _grid.region.size.y:
			_grid.set_point_solid(Vector2i(x, y), is_taken.call(_at(Vector2i(x, y))))


## What can be pushed away, where it is now, on top of the rest: [its place, its size, how far from it to stay].
func park(things: Array) -> void:
	for cell in _parked:
		_grid.set_point_solid(cell, false)
	_parked.clear()
	for it: Array in things:
		var half: Vector2 = Vector2(it[1].x, it[1].z) / 2.0 + Vector2.ONE * it[2]
		var back: Transform3D = it[0].affine_inverse()
		var middle := _cell(Vector2(it[0].origin.x, it[0].origin.z))
		var far: int = ceili(half.length() / _cell_size)
		for x in range(-far, far + 1):
			for y in range(-far, far + 1):
				var cell := middle + Vector2i(x, y)
				if not _is_free(cell):
					continue
				var at: Vector3 = back * (_at(cell) + Vector3(0, it[0].origin.y, 0))
				if absf(at.x) < half.x and absf(at.z) < half.y:
					_grid.set_point_solid(cell)
					_parked.append(cell)


## A free place in a corner or along a wall, not in a narrow passage, close to `to`: [it, which way to face], or [].
func corner(to: Vector3, is_good: Callable) -> Array:
	var best := []
	var most := -INF
	for x in _grid.region.size.x:
		for y in _grid.region.size.y:
			var cell := Vector2i(x, y)
			if not _is_free(cell):
				continue
			var at := _at(cell)
			var away := Vector2(at.x - to.x, at.z - to.z).length()
			if away > CORNER_FAR or CORNER * 2.0 - away < most:
				continue
			var sides: Array = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].map(func(way): return not _is_free(cell + way))
			var beside: int = sides.count(true)
			if beside == 0 or sides[0] and not _is_open(cell, Vector2i.RIGHT) or sides[1] and not _is_open(cell, Vector2i.LEFT) or sides[2] and not _is_open(cell, Vector2i.DOWN) or sides[3] and not _is_open(cell, Vector2i.UP):
				continue
			var good := beside * CORNER - away
			if good > most and is_good.call(at):
				most = good
				best = [at, PI / 2.0 if sides[0] else -PI / 2.0 if sides[1] else 0.0 if sides[2] else PI]
	return best


## Can others still go by?
func _is_open(cell: Vector2i, way: Vector2i) -> bool:
	return range(1, GO_BY + 1).all(func(i): return _is_free(cell + way * i))


func is_free(at: Vector3) -> bool:
	return _is_free(_cell(Vector2(at.x, at.z)))


## Is there a way to exactly there?
func leads(from: Vector3, to: Vector3) -> bool:
	var goal := _cell(Vector2(to.x, to.z))
	return _is_free(goal) and not _grid.get_id_path(_free_near(from), goal).is_empty()


## The same, to the free place closest to there. Without one, route() goes straight on, through walls.
func leads_near(from: Vector3, to: Vector3) -> bool:
	return not _grid.get_id_path(_free_near(from), _free_near(to)).is_empty()


## The corners of the shortest way, without `from`. Ends next to `to` when
## something stands there.
func route(from: Vector3, to: Vector3) -> Array[Vector3]:
	var goal := _free_near(to)
	var ids := _grid.get_id_path(_free_near(from), goal)
	if ids.is_empty():
		return [to]
	var points: Array[Vector3] = [from]
	for id in ids:
		points.append(_at(id))
	if goal == _cell(Vector2(to.x, to.z)):
		points[-1] = to
	var out: Array[Vector3] = []
	var here := 0
	while here < points.size() - 1:  # straight to the farthest point in sight
		var next := points.size() - 1
		while next > here + 1 and not _sees(points[here], points[next]):
			next -= 1
		out.append(points[next])
		here = next
	return out


func can_reach(from: Vector3, to: Vector3) -> bool:
	var start := _cell(Vector2(from.x, from.z))
	var goal := _cell(Vector2(to.x, to.z))
	return _is_free(start) and _is_free(goal) and not _grid.get_id_path(start, goal).is_empty()


func _sees(from: Vector3, to: Vector3) -> bool:
	var steps := ceili(from.distance_to(to) / LOOK)
	for i in range(1, steps):
		var at := from.lerp(to, i / float(steps))
		if not _is_free(_cell(Vector2(at.x, at.z))):
			return false
	return true


func _free_near(at: Vector3) -> Vector2i:
	var middle := _cell(Vector2(at.x, at.z)).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)
	var best := middle
	var near := INF
	for ring in SEARCH:
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var cell := middle + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and _is_free(cell) and _at(cell).distance_to(at) < near:
					near = _at(cell).distance_to(at)
					best = cell
		if near < INF:
			break
	return best


func _is_free(cell: Vector2i) -> bool:
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func _cell(at: Vector2) -> Vector2i:
	return Vector2i(((at - _area.position) / _cell_size).floor())


func _at(cell: Vector2i) -> Vector3:
	var at := _grid.get_point_position(cell)
	return Vector3(at.x, 0, at.y)

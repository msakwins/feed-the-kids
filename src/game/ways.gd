extends RefCounted
## How kids walk through the dining hall, around the tables wherever they stand, and how robots drive.

const HALL := Rect2(-6.8, -11.8, 19.2, 8.2)  # x and z, once the school is big
const CELL := 0.2
const BODY := 0.18  # half of a kid's shoulders
const LOOK := 0.1  # how closely a shortcut is checked
const SEARCH := 12  # cells around a taken place, to find a free one

var _grid := AStarGrid2D.new()
var _area: Rect2


func _init(area := HALL) -> void:
	_area = area
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((_area.size / CELL).round()))
	_grid.cell_size = Vector2.ONE * CELL
	_grid.offset = _area.position + Vector2.ONE * CELL / 2.0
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
	return Vector2i(((at - _area.position) / CELL).floor())


func _at(cell: Vector2i) -> Vector3:
	var at := _grid.get_point_position(cell)
	return Vector3(at.x, 0, at.y)

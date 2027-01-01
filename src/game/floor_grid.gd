extends MeshInstance3D
## Squares on the floor while the kitchen is being arranged, from the corner on the left at the back: a counter fills one.
## The places already taken are in red.
## It is drawn again when something moved, not at every frame.

const CELL := 0.7
const LINE := Color(0.15, 0.42, 0.72, 0.5)
const EVEN := Color(0.2, 0.5, 0.8, 0.2)  # one square out of two
const TAKEN := Color(0.95, 0.35, 0.3, 0.42)
const HIGH := 0.034
const EDGE := 0.02  # something that only touches the side of a square does not take it
const OVER := 0.15  # what must stay free takes whole squares, all those it goes into farther than this…
const OVER_TABLES := 0.35  # …where things do not stand on the squares

var layout: Node
var _drawn := []  # what it was drawn for
var _corners := PackedVector3Array()
var _colors := PackedColorArray()


func _ready() -> void:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _process(_delta: float) -> void:
	visible = layout.editing
	if not visible:
		return
	var now: Array = layout.what_stands()
	if now != _drawn:
		_drawn = now
		_draw_rooms()


func _draw_rooms() -> void:
	_corners.clear()
	_colors.clear()
	for floor_there: Array in layout.floors():
		var room: Rect2 = floor_there[0]
		var xs := _edges(room.position.x, room.end.x)
		var ys := _edges(room.position.y, room.end.y)
		var taken: Array = floor_there[2].filter(room.intersects).map(room.intersection)
		var free := []
		for i in xs.size() - 1:
			for j in ys.size() - 1:
				var cell := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
				var over: Vector2 = (Vector2.ONE * floor_there[3]).min(cell.size * 0.45)
				if floor_there[1].any(cell.grow_individual(-over.x, -over.y, -over.x, -over.y).intersects):
					taken.append(cell)
				elif (i + j) % 2 == 0:
					free.append(cell)
		_fill(taken)
		for cell: Rect2 in free:
			if not taken.any(cell.grow(-EDGE).intersects):
				_square(cell, HIGH, EVEN)
		for x: float in xs:
			_square(Rect2(x - 0.01, room.position.y, 0.02, room.size.y), HIGH + 0.002, LINE)
		for y: float in ys:
			_square(Rect2(room.position.x, y - 0.01, room.size.x, 0.02), HIGH + 0.002, LINE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _corners
	arrays[Mesh.ARRAY_COLOR] = _colors
	var all := ArrayMesh.new()
	all.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = all


## Whole squares from wall to wall. Those of the kitchen are all of CELL, its walls stand where they end; in the other rooms they are a little smaller or larger.
func _edges(from: float, to: float) -> Array:
	var many := roundi((to - from) / CELL)
	return range(many + 1).map(func(i): return lerpf(from, to, i / float(many)))


## How many squares fit in a room…
static func squares(room: Rect2) -> Vector2i:
	return Vector2i(((room.size + Vector2.ONE * 0.02) / CELL).floor())


## …and where the first one is.
static func corner(room: Rect2) -> Vector2:
	return Vector2(room.position.x, room.end.y - squares(room).y * CELL)


## How far `area` has to move to be in the middle of as many half squares as it needs.
static func onto(room: Rect2, area: Rect2) -> Vector2:
	var by := Vector2.ZERO
	for i in 2:
		var all := 2 * roundi(room.size[i] / CELL)
		var half := room.size[i] / all
		var many := clampi(ceili(area.size[i] / half - 0.03), 1, all)
		var first := clampi(roundi((area.get_center()[i] - room.position[i]) / half - many / 2.0), 0, all - many)
		by[i] = room.position[i] + (first + many / 2.0) * half - area.get_center()[i]
	return by


## The same along x (0) or z (1) for one of its sides to be on the closest line of the squares.
static func lines(room: Rect2, area: Rect2, axis: int) -> Array:
	var cell := room.size[axis] / roundi(room.size[axis] / CELL)
	return [area.position[axis], area.end[axis]].map(func(side): return room.position[axis] + roundf((side - room.position[axis]) / cell) * cell - side)


## All of these places, each bit of floor once.
func _fill(areas: Array) -> void:
	var xs := []
	var ys := []
	for area: Rect2 in areas:
		xs.append_array([area.position.x, area.end.x])
		ys.append_array([area.position.y, area.end.y])
	xs.sort()
	ys.sort()
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var bit := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if bit.size.x > 0.001 and bit.size.y > 0.001 and areas.any(func(area): return area.has_point(bit.get_center())):
				_square(bit, HIGH, TAKEN)


func _square(area: Rect2, high: float, color: Color) -> void:
	for corner: Vector2 in [area.position, Vector2(area.end.x, area.position.y), area.end, area.position, area.end, Vector2(area.position.x, area.end.y)]:
		_corners.append(Vector3(corner.x, high, corner.y))
		_colors.append(color)

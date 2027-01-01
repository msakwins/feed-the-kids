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
		var taken: Array = floor_there[1].filter(room.intersects).map(room.intersection)
		_fill(taken)
		var many := squares(room)
		var from := corner(room)
		for i in many.x:
			for j in many.y:
				var cell := Rect2(from + Vector2(i, j) * CELL, Vector2.ONE * CELL)
				if i == many.x - 1:  # the last ones go on to the wall
					cell.end.x = room.end.x
				if j == 0:
					cell = cell.expand(Vector2(cell.position.x, room.position.y))
				if (i + j) % 2 == 0 and not taken.any(cell.grow(-EDGE).intersects):
					_square(cell, HIGH, EVEN)
		for i in many.x + 1:
			_square(Rect2((from.x + i * CELL if i < many.x else room.end.x) - 0.01, room.position.y, 0.02, room.size.y), HIGH + 0.002, LINE)
		for j in many.y + 1:
			_square(Rect2(room.position.x, (from.y + j * CELL if j > 0 else room.position.y) - 0.01, room.size.x, 0.02), HIGH + 0.002, LINE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _corners
	arrays[Mesh.ARRAY_COLOR] = _colors
	var all := ArrayMesh.new()
	all.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = all


## How many squares fit in a room…
static func squares(room: Rect2) -> Vector2i:
	return Vector2i(((room.size + Vector2.ONE * 0.02) / CELL).floor())


## …and where the first one is.
static func corner(room: Rect2) -> Vector2:
	return Vector2(room.position.x, room.end.y - squares(room).y * CELL)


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

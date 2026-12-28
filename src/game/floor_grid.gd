extends MeshInstance3D
## White lines on the floor while the kitchen is being arranged, with the places already taken in red.
## It is drawn again when something moved, not at every frame.

const CELL := 0.5
const LINE := Color(1, 1, 1, 0.55)
const TAKEN := Color(0.95, 0.35, 0.3, 0.42)
const HIGH := 0.034
const EDGE := 0.12  # something that only touches the side of a square does not take it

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
		var taken: Array = floor_there[1].filter(room.intersects)
		for i in ceili(room.size.x / CELL):
			for j in ceili(room.size.y / CELL):
				var cell := Rect2(room.position + Vector2(i, j) * CELL, Vector2.ONE * CELL).intersection(room)
				if cell.size.x > EDGE and cell.size.y > EDGE and taken.any(cell.grow(-EDGE / 2.0).intersects):  # by the walls, some are cut very thin
					_square(cell.grow(-0.02), HIGH, TAKEN)
				_square(Rect2(cell.position - Vector2(0.01, 0), Vector2(0.02, cell.size.y)), HIGH + 0.002, LINE)
				_square(Rect2(cell.position - Vector2(0, 0.01), Vector2(cell.size.x, 0.02)), HIGH + 0.002, LINE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _corners
	arrays[Mesh.ARRAY_COLOR] = _colors
	var all := ArrayMesh.new()
	all.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = all


func _square(area: Rect2, high: float, color: Color) -> void:
	for corner: Vector2 in [area.position, Vector2(area.end.x, area.position.y), area.end, area.position, area.end, Vector2(area.position.x, area.end.y)]:
		_corners.append(Vector3(corner.x, high, corner.y))
		_colors.append(color)

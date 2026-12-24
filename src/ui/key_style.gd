extends StyleBox
## A flat key with its front edge below. Pressed, it sinks onto it.

const RADIUS := 15
const DEEP := 5.0  # how much of the edge shows

var _down := 0.0
var _deep := DEEP
var _edge := StyleBoxFlat.new()
var _face := StyleBoxFlat.new()


## `deep`: 0 for a key that can't be pressed.
func _init(color := Color.WHITE, pressed := false, deep := DEEP) -> void:
	_deep = deep
	_down = deep if pressed else 0.0
	_edge.bg_color = color.darkened(0.2)
	_face.bg_color = color
	for part: StyleBoxFlat in [_edge, _face]:
		part.set_corner_radius_all(RADIUS)
		part.corner_detail = 12
	content_margin_left = 14
	content_margin_right = 14
	content_margin_top = _down
	content_margin_bottom = DEEP - _down


func _draw(canvas: RID, rect: Rect2) -> void:
	_edge.draw(canvas, rect.grow_side(SIDE_TOP, -_down))
	_face.draw(canvas, rect.grow_side(SIDE_TOP, -_down).grow_side(SIDE_BOTTOM, _down - _deep))

extends Control
## The colours to choose from while the kitchen is being arranged: those of the
## piece the crosshair is on, the styles of furniture and utensils, or the sets for the whole kitchen. The chosen one is bigger.

const Themes = preload("res://src/art/themes.gd")
const Items = preload("res://src/game/items.gd")
const Palette = preload("res://src/art/palette.gd")

const RADIUS := 13.0
const STEP := 46.0

var game: Node
var _shown := []


## Is there anything to choose?
func has_choice() -> bool:
	return _sets().size() > 1


func _sets() -> Array:
	if _decor() >= 0:
		return game.decor.looks_of(game.decor.all[_decor()].kind).map(func(color): return color if color is Array or color is String else [color, color])
	if _is_plain():
		return []
	if _piece() == "":
		return Themes.ALL.map(func(colors): return [colors[Palette.CUPBOARD], colors[Palette.SAGE]])
	if game.layout.has_looks(_piece()):
		return game.layout.looks_for(_piece())[0]
	if game.layout.has_styles(_piece()):
		return game.layout.dots_of(_piece())
	return Themes.PAINTS.map(func(color): return [color, color])


## The piece of decor that comes in several colours the crosshair is on, or -1.
func _decor() -> int:
	return game.decor.colored_at(game.network.local_player.target()) if not game.layout.is_carrying() else -1


## Decor that only has one.
func _is_plain() -> bool:
	return not game.layout.is_carrying() and game.decor.at(game.network.local_player.target()) >= 0 and not game.layout.has_styles(_piece())


func _piece() -> String:
	return game.layout.aimed(game.network.local_player.target())


func _process(_delta: float) -> void:
	if not game.layout.editing:
		return
	var piece := _piece()
	var now := [_sets(), game.decor.look_of(_decor()) if _decor() >= 0 else Themes.chosen if piece == "" else game.layout.looks_for(piece)[1] if game.layout.has_looks(piece) else game.layout.styles_there(piece).find(game.layout.style_of(piece)) if game.layout.has_styles(piece) else game.layout.paint_of(piece)]
	if _shown != now:
		_shown = now
		custom_minimum_size = Vector2(STEP * now[0].size(), RADIUS * 3.6)
		queue_redraw()


func _draw() -> void:
	for i: int in _shown[0].size() if not _shown.is_empty() else 0:
		var middle := Vector2((i + 0.5) * STEP, size.y / 2.0)
		var r := RADIUS * (1.5 if i == _shown[1] else 1.0)
		if _shown[0][i] is String:  # a picture of a good
			r *= 1.15
			draw_texture_rect(load("res://assets/icons/%s.svg" % Items.icon_of(_shown[0][i])), Rect2(middle - Vector2.ONE * r, Vector2.ONE * r * 2.0), false)
			continue
		draw_circle(middle, r, _shown[0][i][0], true, -1.0, true)
		var half := PackedVector2Array()
		for k in 25:
			half.append(middle + Vector2.from_angle(PI / 2.0 + k * PI / 24.0) * r)
		draw_colored_polygon(half, _shown[0][i][1])

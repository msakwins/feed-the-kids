extends Control
## The clock of the HUD: a ring that empties, green, then orange, then red.

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")

const RING := 8.0
const LOW := 0.4  # orange below this share

var share := 1.0:  # of the time left
	set(value):
		if absf(value - share) > 0.001:
			share = value
			queue_redraw()
var hurry := false:
	set(value):
		if value != hurry:
			hurry = value
			queue_redraw()


func _init(px: float) -> void:
	custom_minimum_size = Vector2(px, px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1
	var icon := Icon.new("clock", px * 0.56)
	icon.position = Vector2.ONE * px * 0.22
	icon.size = Vector2.ONE * px * 0.56
	add_child(icon)


func _draw() -> void:
	var middle := size / 2.0
	var r := size.x / 2.0
	draw_circle(middle + Vector2(0, 4), r, Color(Kit.INK, 0.25), true, -1.0, true)
	draw_circle(middle, r, Color.WHITE, true, -1.0, true)
	draw_arc(middle, r - RING, 0.0, TAU, 64, Kit.TRACK, RING, true)
	var color := Kit.RED if hurry else Kit.ORANGE if share < LOW else Kit.GREEN
	if share > 0.0:
		draw_arc(middle, r - RING, -PI / 2.0, -PI / 2.0 + TAU * minf(share, 1.0), 64, color, RING, true)

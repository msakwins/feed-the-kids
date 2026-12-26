extends CanvasLayer
## Covers the screen from the launch until the canteen is built: the title, and a bar. Once it is full, FRENCH is
## stamped on the title, and the menu shows.

const Kit = preload("res://src/ui/kit.gd")
const FrenchStamp = preload("res://src/ui/french_stamp.gd")

const BACK := Color(0.965, 0.906, 0.769)  # also in project.godot, for the very first image
const TRACK := Color(0.89, 0.812, 0.624)
const FILL := Color(0.294, 0.184, 0.286)
const BAR := Vector2(380, 16)
const LOOK := 0.55  # seconds to see it stamped
const SPEED := 1.6  # the bar glides to where it should be, at most this fast

var stamp := FrenchStamp.new()
var _back: ColorRect
var _fill: Panel
var _share := 0.0
var _goal := 0.0


func _ready() -> void:
	layer = 30
	_back = ColorRect.new()
	_back.color = BACK
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_back)
	var column := Kit.centered(_back, 54)
	Kit.logo(column, 560.0).add_child(stamp)
	var track := _bar(column, TRACK)
	track.custom_minimum_size = BAR
	track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fill = _bar(track, FILL)
	_process(0.0)


func _bar(parent: Node, color: Color) -> Panel:
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Kit.flat(color, int(BAR.y / 2.0)))
	parent.add_child(bar)
	return bar


## `share`: 0 to 1.
func show_progress(share: float) -> void:
	_goal = share


## Lets the bar reach the end, stamps the title, then fades away.
func finish() -> void:
	_goal = 1.0
	while _share < 1.0:
		await get_tree().process_frame
	await stamp.fall(stamp.get_parent().get_parent())
	await get_tree().create_timer(LOOK).timeout
	var fade := create_tween()
	fade.tween_property(_back, "modulate:a", 0.0, 0.25)
	await fade.finished
	queue_free()


func _process(delta: float) -> void:
	delta = minf(delta, 0.04)  # building the canteen makes some frames long
	_share = move_toward(_share, _goal, delta * minf(SPEED, 0.25 + 3.0 * (_goal - _share)))
	_fill.size = Vector2(lerpf(BAR.y, BAR.x, _share), BAR.y)

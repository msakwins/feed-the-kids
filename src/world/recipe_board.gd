extends Node3D
## A chalkboard in the kitchen with today's recipes, one on each line, in icons only:
## the food, the machine it goes in, and so on up to what is served.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Fittings = preload("res://src/art/fittings.gd")
const Items = preload("res://src/game/items.gd")
const Config = preload("res://src/game/config.gd")
const Steps = preload("res://src/game/steps.gd")

const SIZE := Vector2(1.7, 1.16)
const SLATE := Color(0.17, 0.35, 0.25)
const CHALK := Color(0.78, 0.86, 0.76)
const ICON := 0.15  # the largest an icon can be
const ROOM := Vector2(1.56, 1.04)

## Once cooked they look like what was bought: here they are shown in a bowl.
const IN_A_BOWL := ["carrots", "peas", "beans", "broccoli", "cucumbers"]

var _lines: Node3D


func _ready() -> void:
	Shapes.wall_shadow(self, SIZE, Vector3(0, -0.05, 0.03), 0.12, 0.4).rotation.y = PI
	Shapes.rbox(self, Vector3(SIZE.x, SIZE.y, 0.04), Vector3.ZERO, Palette.WOOD, 0.015, "wood")
	Shapes.rbox(self, Vector3(SIZE.x - 0.08, SIZE.y - 0.08, 0.02), Vector3(0, 0, -0.014), SLATE, 0.006)


## `level`, `owned`, `recipes`: the day whose dishes are written, its machines and what is known. `strike`: what kids ask for instead of vegetables, first.
func show_day(level: int, owned: Array, recipes: Variant, strike := "", alone := false) -> void:
	if _lines != null:
		_lines.queue_free()
	_lines = Shapes.pivot(self, Vector3(0, 0, -0.03))
	var dishes := Steps.dishes(level, owned, recipes, alone).filter(func(dish): return Steps.IN_SHORT.has(dish))
	if strike == "fries":  # made from potatoes: the name of its line
		strike = "fresh_fries"
	if strike != "":
		dishes = [strike] + dishes.filter(func(dish): return dish != strike and not dish in Config.VEGETABLES)
	var longest := 0
	for dish: String in dishes:
		longest = maxi(longest, Steps.IN_SHORT[dish].size() + 1)
	# As wide for every dish, so that lines keep in columns.
	var apart := minf(ROOM.x / maxi(longest, 6), 0.25)
	var high := minf(ROOM.y / dishes.size(), 0.26)
	for i in dishes.size():
		_write(dishes[i], ((dishes.size() - 1) / 2.0 - i) * high, apart, minf(ICON, minf(apart * 0.8, high * 0.86)))


func _write(dish: String, y: float, apart: float, px: float) -> void:
	var line: Array = Steps.IN_SHORT[dish]
	for i in line.size() + 1:
		var x := ROOM.x / 2.0 - (i + 0.5) * apart
		var is_last := i == line.size()
		var machine: bool = not is_last and line[i] in Steps.UNLOCKED + ["prep_board", "mixer", "sink"]
		Fittings.picture(_lines, _dish_icon(dish) if is_last else "at_" + line[i] if machine else Items.icon_of(line[i]), Vector3(x, y, 0), px)
		if machine or is_last:
			var arrow := Label3D.new()
			arrow.text = "›"
			arrow.font_size = 96
			arrow.outline_size = 0
			arrow.pixel_size = px * 0.0055
			arrow.modulate = CHALK
			arrow.position = Vector3(x + apart / 2.0, y + px * 0.06, 0)
			arrow.rotation.y = PI
			_lines.add_child(arrow)


func _dish_icon(dish: String) -> String:
	if dish in IN_A_BOWL:
		return "bowl_" + dish
	return Items.icon_of_food({"fresh_fries": "fries", "plain_burger": "burger"}.get(dish, dish))

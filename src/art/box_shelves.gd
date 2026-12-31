extends Node3D
## Boxes of food side by side on shelves. Each food gets its own places, next to
## each other, and as many boxes as it takes.

const FoodBox = preload("res://src/art/food_box.gd")
const ShelfFood = preload("res://src/art/shelf_food.gd")
const OpenCrate = preload("res://src/art/open_crate.gd")

var _places: Array  # where the bottom of each box can be
var _size: Vector3
var _has_lid: bool
var _is_bare: bool  # no boxes: the food is right on the shelves
var _boxes := {}  # good -> its boxes
var _out := {}  # good -> how far its boxes are pulled out


func _init(places: Array, size: Vector3, has_lid := true, is_bare := false) -> void:
	_places = places
	_size = size
	_has_lid = has_lid
	_is_bare = is_bare


## `plan`: for each food, the numbers of its places. Without it, all have as many.
func fill(goods: Array, plan := []) -> void:
	for box in get_children():
		remove_child(box)
		box.queue_free()
	_boxes.clear()
	for i in goods.size():
		_boxes[goods[i]] = []
		var each := int(_places.size() / float(goods.size()))
		for number: int in plan[i] if not plan.is_empty() else range(i * each, (i + 1) * each):
			var box: FoodBox = ShelfFood.new() if _is_bare else OpenCrate.new() if goods[i] in OpenCrate.Crate.VEGETABLES else FoodBox.new()
			box.position = _places[number]
			add_child(box)
			if _is_bare:
				box.is_lowest = _places.all(func(place): return place.y >= box.position.y - 0.01)
			box.build(goods[i], _size, _has_lid)
			box.set_meta("place", box.position)
			_boxes[goods[i]].append(box)


## The first box stays, even empty, with the number on it.
func show_left(good: String, n: int) -> void:
	var room: int = _boxes[good][0].room()
	for i: int in _boxes[good].size():
		var left := clampi(n - i * room, 0, room)
		_boxes[good][i].visible = i == 0 or left > 0
		_boxes[good][i].show_left(left, n if i == 0 else -1)


func boxes_of(good: String) -> Array:
	return _boxes.get(good, []).filter(func(box): return box.visible)


## The middle of each box that shows, in the room.
func places_of(good: String) -> Array:
	return boxes_of(good).map(func(box): return box.global_transform * Vector3(0, _size.y / 2.0, 0))


## The boxes of `good` come toward the cook, the others go back. Those seen from above come up.
func pull(good: String, far: float, delta: float) -> void:
	for each: String in _boxes:
		var before: float = _out.get(each, 0.0)
		var now := move_toward(before, 1.0 if each == good else 0.0, delta * 8.0)
		if now != before:
			_out[each] = now
			for box: Node3D in _boxes[each]:
				box.position = box.get_meta("place") + (Vector3.FORWARD if _has_lid else Vector3.UP) * far * smoothstep(0.0, 1.0, now)

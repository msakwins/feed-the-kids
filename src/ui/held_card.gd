extends PanelContainer
## What the cook holds: its picture, with how many there are on it,
## its name, and how it is. For a plate, the foods on it as well.

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Items = preload("res://src/game/items.gd")

const PICTURE := 66.0
const OUT := 26  # how much of it sticks out
const ROOM := Vector2(56, 40)  # what the picture takes of the card: the rest sticks out above
const FOOD := 26.0

var _picture: Icon
var _badge: PanelContainer
var _count: Label
var _name: Label
var _state: Label
var _foods: HBoxContainer
var _shown := []


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var around := StyleBoxEmpty.new()
	around.content_margin_top = OUT
	add_theme_stylebox_override("panel", around)
	var card := Kit.chunky(self, Kit.CREAM, 20, Vector2(10, 5))
	card.get_theme_stylebox("panel").content_margin_right = 18
	var row := Kit.row(card, 10)
	var place := Control.new()
	place.custom_minimum_size = ROOM
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(place)
	_picture = Icon.new("tray", PICTURE)
	_picture.position = Vector2((ROOM.x - PICTURE) / 2.0 - 4.0, ROOM.y - PICTURE + 6.0)
	_picture.size = Vector2.ONE * PICTURE
	_picture.pivot_offset = _picture.size / 2.0
	place.add_child(_picture)
	_badge = Kit.inset(place, Kit.CORAL, 15, Vector2(9, 1))
	_badge.position = Vector2(ROOM.x - 20.0, ROOM.y - 23.0)
	_count = Kit.title(_badge, "", 17, Color.WHITE)
	var words := Kit.column(row, -3)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name = Kit.title(words, "", 16)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_state = Kit.label(words, "", 13, Kit.SOFT_INK)
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_foods = Kit.row(row, 5)


func show_hand(hand) -> void:
	visible = hand != null
	var now: Array = [] if hand == null else Items.card(hand) + ([hand.on.duplicate()] if Items.is_meal(hand) else [])
	if now == _shown:
		return
	var is_other: bool = now.is_empty() or _shown.is_empty() or now[0] != _shown[0]
	_shown = now
	if hand == null:
		return
	_picture.show_picture(now[0])
	_name.text = now[1]
	_state.text = now[2]
	_state.visible = now[2] != ""
	_count.text = str(now[3])
	_badge.visible = now[3] > 0
	_badge.reset_size()
	_badge.position.x = ROOM.x + 6.0 - _badge.size.x  # never over the words
	_show_foods(hand)
	_hop(_picture if is_other or not _badge.visible else _badge)


func _show_foods(hand: Dictionary) -> void:
	for c in _foods.get_children():
		_foods.remove_child(c)
		c.queue_free()
	_foods.visible = Items.is_meal(hand) and not hand.on.is_empty()
	if _foods.visible:
		for food: String in hand.on:
			_foods.add_child(Icon.new(Items.icon_of_food(food), FOOD))


func _hop(what: Control) -> void:
	what.pivot_offset = what.size / 2.0
	what.scale = Vector2.ONE * 0.6
	create_tween().tween_property(what, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

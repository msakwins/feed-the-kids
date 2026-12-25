extends CanvasLayer
## After a day that got its first star: what it brings (gifts.gd), with its picture. Each cook closes it alone.

signal closed

const Kit = preload("res://src/ui/kit.gd")
const Controls = preload("res://src/game/controls.gd")
const Gifts = preload("res://src/game/gifts.gd")
const Items = preload("res://src/game/items.gd")
const Settings = preload("res://src/game/settings.gd")

const CARD := Vector2(400, 440)
const PICTURE := Vector2(320, 230)

var game: Node
var _gift := []  # not shown yet
var _asked := 0  # an offer that waits is forgotten when another comes


func _ready() -> void:
	layer = 8  # in front of the days, the summary and the next machine
	visible = false


## Host: every cook gets it.
func win(gift: Array) -> void:
	_win(gift)
	if game.network.online:
		_win.rpc(gift)


@rpc("authority", "reliable")
func _win(gift: Array) -> void:
	_gift = gift
	if gift[0] in Gifts.TO_WEAR:
		Settings.win(gift[0], gift[1])


func is_waiting() -> bool:
	return visible or not _gift.is_empty()


## Shows it in a moment, if there is one.
func offer(after: float) -> void:
	_asked += 1
	var asked := _asked
	if after > 0.0:
		await get_tree().create_timer(after).timeout
	if asked == _asked and not visible and not _gift.is_empty():
		_show(_gift)
		_gift = []


func close() -> void:
	_asked += 1
	_gift = []
	if visible:
		visible = false
		if not game.on_a_screen():
			Controls.capture_mouse()
		closed.emit()


func _show(gift: Array) -> void:
	for c in get_children():
		c.queue_free()
	visible = true
	Controls.free_mouse()
	var column := Kit.pop_up(self, CARD)
	Kit.title(column, Gifts.name_of(gift), 34)
	if gift[0] == "recipe":
		Kit.drawing(column, Items.icon_of_food(gift[1]), PICTURE)
	else:
		Kit.photo(column, Gifts.picture_of(gift), PICTURE)
	var button := Kit.button(column, "Continuer", Kit.MAIN, close, 270.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.grab_focus.call_deferred()
	game.sounds.play("ding")

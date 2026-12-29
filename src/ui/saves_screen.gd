extends CanvasLayer
## Three canteens to choose from, each with its own days, money and kitchen. An empty card starts a new one, once its difficulty is chosen
## on a page of its own.

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Config = preload("res://src/game/config.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Progress = preload("res://src/game/progress.gd")

const CARD := Vector2(320, 370)
const HEAD := 82
const COLORS := [Kit.DAYS[0], Kit.MAIN, Kit.DAYS[1]]
const LEVEL_CARD := Vector2(300, 352)
const LEVEL_HEAD := 78
const DOTS := 3
const EMPTY := Color(0.93, 0.87, 0.75)
const EMPTY_INK := Color(0.73, 0.6, 0.45)

var game: Node
var _then: Callable  # what follows: play alone, or with friends
var _ask: CanvasLayer  # before erasing anything
var _to_erase := 0
var _back: Callable  # from this page


func _ready() -> void:
	layer = 11
	visible = false


## A computer that has no canteen yet goes straight to the difficulty.
func open(then: Callable) -> void:
	_then = then
	if Progress.SLOTS.all(func(slot): return Progress.new(slot).is_empty()):
		_choose_level(Progress.SLOTS[0], close)
		return
	_show()


func close() -> void:
	visible = false
	_clear()


func _clear() -> void:
	for part in get_children():
		remove_child(part)
		part.queue_free()


func _show() -> void:
	_clear()
	visible = true
	_back = close
	var column := Kit.screen(self, 26, false)
	Kit.screen_title(column, "Parties", 44)
	var cards := Kit.row(column, 26)
	for slot: int in Progress.SLOTS:
		var save := Progress.new(slot)
		if save.is_empty():
			_empty_card(cards, slot)
		else:
			_card(cards, slot, save)
	Kit.button(Kit.row(column), "Retour", Kit.PLAIN, close, 190.0, "return")
	_build_ask()


func _card(parent: Node, slot: int, save: Progress) -> void:
	var page := Kit.named_card(parent, "Cantine %d" % slot, COLORS[slot - 1], CARD, HEAD)
	var day := Calendar.day(save.next_day())
	Kit.title(page, "Semaine %d, %s" % [day.week, day.day.to_lower()], 21)
	var counts := Kit.row(page, 8)
	for count: Array in [["star", save.stars()], ["coin", save.savings]]:
		counts.add_child(Icon.new(count[0], 30))
		Kit.title(counts, str(count[1]), 21)
	var machines := Kit.row(page, 6)
	machines.custom_minimum_size.y = 52
	for kind: String in ["grill"] + save.owned:
		machines.add_child(Icon.new("at_" + kind, 44))
	var buttons := Kit.row(page, 10)
	Kit.button(buttons, "Jouer", Kit.MAIN, _play.bind(slot), 170.0)
	var erase := Kit.button(buttons, "", Kit.PLAIN, func():
		_to_erase = slot
		_ask.visible = true, 60.0, "bin")
	erase.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _empty_card(parent: Node, slot: int) -> void:
	var card := Kit.inset(parent, EMPTY, 24, Vector2.ZERO)
	card.custom_minimum_size = CARD
	var page := Kit.column(card, 14)
	Kit.title(page, "+", 90, EMPTY_INK)
	Kit.title(page, "Nouvelle partie", 21)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Kit.Soft.pressable(card)
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_choose_level.call_deferred(slot, _show))


## Before a new canteen: how many kids, how long they wait and how fast food burns, in dots. `back`: where its button goes.
func _choose_level(slot: int, back: Callable) -> void:
	_clear()
	visible = true
	_ask = null
	_back = back
	var column := Kit.screen(self, 26, false)
	Kit.screen_title(column, "Difficulté", 44)
	var cards := Kit.row(column, 26)
	for i in Config.DIFFICULTIES.size():
		var page := Kit.named_card(cards, Config.DIFFICULTIES[i].name, Kit.DAYS[0], LEVEL_CARD, LEVEL_HEAD)
		for what: Array in [["kid", i + 1], ["clock", DOTS - i], ["fire", i + 1]]:
			_dots(page, what[0], what[1])
		var button := Kit.button(page, "Jouer", Kit.MAIN, _start.bind(slot, i), 170.0)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if i == Config.NORMAL:
			button.grab_focus.call_deferred()
	Kit.button(Kit.row(column), "Retour", Kit.PLAIN, back, 190.0, "return")


func _dots(parent: Node, icon: String, n: int) -> void:
	var row := Kit.row(parent, 8)
	row.add_child(Icon.new(icon, 40))
	for i in DOTS:
		var dot := Kit.inset(row, Kit.INK if i < n else Kit.TRACK, 7, Vector2.ZERO)
		dot.custom_minimum_size = Vector2.ONE * 14.0
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _start(slot: int, difficulty: int) -> void:
	Progress.new(slot).choose_difficulty(difficulty)
	_play(slot)


func _play(slot: int) -> void:
	close()
	game.load_save(slot)
	_then.call()


func _build_ask() -> void:
	_ask = CanvasLayer.new()
	_ask.layer = layer + 1
	_ask.visible = false
	add_child(_ask)
	var parts := Kit.headed(Kit.overlay(_ask), Kit.CORAL, 500.0)
	Kit.on_color(Kit.title(parts[1], "Effacer la partie", 34))
	var card := Kit.column(Kit.inset(parts[2], Color.TRANSPARENT, 0, Vector2(12, 8)), 18)
	Kit.label(card, "Étoiles, pièces et achats seront perdus", 19)
	var buttons := Kit.row(card, 14)
	Kit.button(buttons, "Retour", Kit.PLAIN, func(): _ask.visible = false, 190.0, "return")
	Kit.button(buttons, "Effacer", Kit.RED, func():
		Progress.erase(_to_erase)
		_show(), 190.0, "bin")


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if _ask != null and _ask.visible:
			_ask.visible = false
		else:
			_back.call()
		get_viewport().set_input_as_handled()

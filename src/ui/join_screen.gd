extends CanvasLayer
## Entering a friend's kitchen: a place for the short code they gave.

const Kit = preload("res://src/ui/kit.gd")
const Mailbox = preload("res://src/game/mailbox.gd")
const CodeBoxes = preload("res://src/ui/code_boxes.gd")

const WIDTH := 520.0
const LONGEST := 40  # a long code or an address can be typed too

var game: Node
var _boxes: CodeBoxes
var _typed: LineEdit  # what the boxes show
var _long: Label  # what doesn't fit in them
var _news: Label
var _join: Button


func _ready() -> void:
	layer = 25
	visible = false
	var card := Kit.card(Kit.overlay(self), Kit.CREAM, 28, Vector2(40, 30))
	card.custom_minimum_size.x = WIDTH
	var column := Kit.column(card, 20)
	Kit.screen_title(column, "Rejoindre un ami", 34)
	var place := MarginContainer.new()
	column.add_child(place)
	_boxes = CodeBoxes.new(Mailbox.LENGTH)
	place.add_child(_boxes)
	_long = Kit.title(place, "", 24)
	_typed = Kit.field(place, "", 0.0)
	_typed.modulate.a = 0.0
	_typed.max_length = LONGEST
	_typed.context_menu_enabled = false
	_typed.text_changed.connect(func(_text: String): _refresh())
	_typed.text_submitted.connect(func(_text: String): _go())
	_news = Kit.label(column, "", 18)
	var row := Kit.row(column, 14)
	Kit.button(row, "Retour", Kit.PLAIN, leave, 190, "return")
	_join = Kit.button(row, "Rejoindre", Kit.MAIN, _go, 290, "go")
	game.network.status_changed.connect(func(text: String): _news.text = text)
	game.network.entered.connect(func(): visible = false)


func open() -> void:
	_typed.text = ""
	_news.text = ""
	visible = true
	_refresh()
	_typed.grab_focus()


func _process(_delta: float) -> void:
	if visible:
		_news.visible = _news.text != ""
		_typed.editable = not game.network.is_knocking()
		_join.disabled = not _can_go()


## A short code as it should be written, or what was typed when it is something longer.
func _code() -> String:
	var code := Mailbox.clean(_typed.text)
	return code if code != "" and code.length() <= Mailbox.LENGTH else _typed.text.strip_edges()


func _refresh() -> void:
	var code := _code()
	var is_short := code == "" or Mailbox.clean(code) == code and code.length() <= Mailbox.LENGTH
	_boxes.modulate.a = 1.0 if is_short else 0.0
	_long.text = "" if is_short else code
	_boxes.show_code(code if is_short else "", true)
	_news.text = ""


func _can_go() -> bool:
	return not game.network.is_knocking() and _code().length() >= Mailbox.LENGTH


func _go() -> void:
	if _can_go():
		game.network.join(_code())


func leave() -> void:
	visible = false
	if game.network.is_knocking():
		game.network.give_up()

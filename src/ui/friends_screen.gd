extends CanvasLayer
## Playing together over the internet: the short code to give to friends, and who is there.
## When the notice board can't be reached, friends swap long codes instead.

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Controls = preload("res://src/game/controls.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const Mailbox = preload("res://src/game/mailbox.gd")
const CodeBoxes = preload("res://src/ui/code_boxes.gd")

const WIDTH := 520.0
const INSIDE := 494.0

var game: Node
var _head: Label
var _boxes: CodeBoxes
var _long: Label
var _friend_part: VBoxContainer
var _friend: LineEdit
var _cooks: HBoxContainer
var _seen := []  # the cooks that are shown
var _news: Label
var _copy: Button
var _leave: Button


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var frame := Kit.card(Kit.overlay(self), Kit.CREAM, 28, Vector2(40, 30))
	frame.custom_minimum_size.x = WIDTH
	var card := Kit.column(frame, 20)
	_head = Kit.screen_title(card, "", 34)
	_boxes = CodeBoxes.new(Mailbox.LENGTH)
	card.add_child(_boxes)
	_long = Kit.title(card, "", 27)
	_friend_part = Kit.column(card, 8)
	Kit.label(_friend_part, "Code d'un ami", 18, Kit.SOFT_INK)
	var row := Kit.row(_friend_part)
	_friend = Kit.field(row, "", INSIDE - 150.0)
	_friend.text_submitted.connect(func(_text: String): _let_in())
	Kit.button(row, "Valider", Kit.PLAIN, _let_in, 140.0)
	_cooks = Kit.row(card, 12)
	_news = Kit.label(card, "", 18)
	var foot := Kit.row(card, 14)
	_copy = Kit.button(foot, "Copier", Kit.PLAIN, _copy_code, 190.0)
	_leave = Kit.button(foot, "", Kit.MAIN, leave, 290.0)
	game.network.status_changed.connect(func(text: String): _news.text = text)
	game.network.code_ready.connect(func(_code: String): _show_code())
	game.network.entered.connect(_on_entered)


## In the corner of the pages between two days: friends can come one after the other.
func add_button(page: Node) -> void:
	if not game.network.is_host() or not game.network.online:
		return
	var corner := Kit.row(page)
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -30
	corner.offset_top = 24
	Kit.button(corner, "Inviter un ami", Kit.PLAIN, open, 270.0, "friends").focus_mode = Control.FOCUS_NONE


## Shown by the host, and by a friend with a long code who waits to be let in.
func open() -> void:
	var hosting: bool = _is_hosting()
	_head.text = "Inviter un ami" if hosting else "Code pour l'hôte"
	_cooks.visible = hosting
	_leave.text = "Continuer" if hosting else "Annuler"
	_friend.text = ""
	_news.text = ""
	_show_code()
	visible = true
	Controls.free_mouse()


func _is_hosting() -> bool:
	return game.network.is_host() and not game.network.is_knocking()


func _show_code() -> void:
	var code: String = game.network.code
	var is_long := code.length() > Mailbox.LENGTH or not _is_hosting()
	_boxes.visible = not is_long
	_boxes.show_code(code)
	_long.visible = is_long
	_long.text = code if code != "" else "…"
	_friend_part.visible = is_long and _is_hosting()
	_copy.text = "Copier"
	_copy.disabled = code == ""


func _process(_delta: float) -> void:
	if not visible:
		return
	_news.visible = _news.text != ""
	var players: Dictionary = game.network.players
	var looks := players.keys().map(func(id): return [id, players[id].clothes.color])
	if looks != _seen:
		_seen = looks
		_show_cooks()


## One place for each cook, with a hat in the colour of their clothes.
func _show_cooks() -> void:
	for old in _cooks.get_children():
		_cooks.remove_child(old)
		old.queue_free()
	for i in game.Config.MAX_PLAYERS:
		var is_there: bool = i < _seen.size()
		var place := Kit.inset(_cooks, Color.WHITE if is_there else Kit.PALE, 16, Vector2(8, 8))
		place.custom_minimum_size = Vector2(114, 88)
		if is_there:
			var hat := Icon.new("cook", 54)
			hat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			hat.modulate = CookLook.COLORS[_seen[i][1]].darkened(0.15)
			place.add_child(hat)


func _copy_code() -> void:
	DisplayServer.clipboard_set(game.network.code)
	_copy.text = "Copié"


func _let_in() -> void:
	if game.network.let_in(_friend.text):
		_friend.text = ""


## The host goes on with the game, a friend gives up.
func leave() -> void:
	visible = false
	if game.network.is_knocking():
		game.network.give_up()
	elif not game.level_screen.visible and not game.day_intro.visible:
		Controls.capture_mouse()


func _on_entered() -> void:
	if not game.network.is_host():
		visible = false

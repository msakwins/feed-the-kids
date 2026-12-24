extends CanvasLayer
## Playing together over the internet: the code of this game to give, and for the
## host, the place for the code a friend gives back.

const Kit = preload("res://src/ui/kit.gd")
const Controls = preload("res://src/game/controls.gd")

const WIDTH := 430.0

var game: Node
var _head: Label
var _code: Label
var _copy: Button
var _friend_part: VBoxContainer
var _friend: LineEdit
var _cooks: Label
var _news: Label
var _leave: Button


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var parts := Kit.headed(Kit.overlay(self), Kit.CORAL, WIDTH + 70.0)
	_head = Kit.title(parts[1], "", 32)
	Kit.on_color(_head)
	var card := Kit.column(Kit.inset(parts[2], Color.TRANSPARENT, 0, Vector2(12, 8)), 14)
	var frame := Kit.inset(card, Kit.PALE, 16, Vector2(14, 12))
	frame.size_flags_horizontal = Control.SIZE_FILL
	_code = Kit.title(frame, "", 27)
	_copy = Kit.button(card, "Copier", Kit.MAIN, _copy_code, WIDTH)
	_friend_part = Kit.column(card, 8)
	Kit.label(_friend_part, "Code d'un ami", 18, Kit.SOFT_INK)
	var row := Kit.row(_friend_part)
	_friend = Kit.field(row, "", WIDTH - 150.0)
	_friend.text_submitted.connect(func(_text: String): _let_in())
	Kit.button(row, "Valider", Kit.MAIN, _let_in, 140.0)
	_cooks = Kit.label(card, "", 18)
	_news = Kit.label(card, "", 18)
	_leave = Kit.button(card, "", Kit.PLAIN, _on_leave, WIDTH)
	game.network.status_changed.connect(func(text: String): _news.text = text)
	game.network.code_ready.connect(func(code: String):
		_code.text = code if code != "" else "…"
		_copy.disabled = code == "")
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


## Shown by the host, and by a friend who waits to be let in.
func open() -> void:
	var hosting: bool = game.network.is_host() and not game.network.is_knocking()
	_head.text = "Code de la partie" if hosting else "Code pour l'hôte"
	_friend_part.visible = hosting
	_cooks.visible = hosting
	_leave.text = "Continuer" if hosting else "Annuler"
	_code.text = game.network.code if game.network.code != "" else "…"
	_copy.text = "Copier"
	_copy.disabled = game.network.code == ""
	_friend.text = ""
	_news.text = ""
	visible = true
	Controls.free_mouse()


func _process(_delta: float) -> void:
	if visible:
		_cooks.text = "Cuisiniers · %d / %d" % [game.network.players.size(), game.Config.MAX_PLAYERS]


func _copy_code() -> void:
	DisplayServer.clipboard_set(game.network.code)
	_copy.text = "Copié"


func _let_in() -> void:
	if game.network.let_in(_friend.text):
		_friend.text = ""


## The host goes on with the game, a friend gives up.
func _on_leave() -> void:
	visible = false
	if game.network.is_knocking():
		game.network.give_up()
	elif not game.level_screen.visible and not game.day_intro.visible:
		Controls.capture_mouse()


func _on_entered() -> void:
	if not game.network.is_host():
		visible = false

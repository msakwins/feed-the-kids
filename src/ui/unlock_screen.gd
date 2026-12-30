extends CanvasLayer
## Between two days, when there are enough stars for one of Config.UNLOCKS: those to choose from, each with the dishes it brings.
## The stars can also be kept: the page opens again after the next stars, or from the days (level_screen.gd). Any cook can choose; every cook sees it.

signal closed

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Steps = preload("res://src/game/steps.gd")

const CARD := Vector2(400, 412)
const PICTURE := 150.0
const DISH := 62.0
const DISH_WIDE := 112.0
const DISHES := 3  # on a card
const GAPS := {1: 34, 2: 34, 3: 18}  # between as many cards
const FADE := 0.25  # what was not chosen
const ENJOY := 1.6  # how long the chosen one stays

var game: Node
var _kept := []  # the save, its stars and its school, when cooks kept them
var _cards := {}  # machine -> its card
var _buttons: Array[Button] = []
var _stars: Label
var _is_done := false


func _ready() -> void:
	layer = 6  # in front of the days and the summary
	visible = false
	multiplayer.peer_connected.connect(func(id: int):  # a friend who comes while the others choose
		if game.network.is_host() and visible and not _is_done:
			_show.rpc_id(id, game.progress.choices(), game.progress.owned, game.progress.stars_left()))


## Host: shows it if there is something to unlock. Not twice for the same stars, unless cooks ask for it.
func offer() -> void:
	if _kept != _savings():
		open()


## Host.
func open() -> void:
	if visible or not can_open():
		return
	var progress: RefCounted = game.progress
	_show(progress.choices(), progress.owned, progress.stars_left())
	if game.network.online:
		_show.rpc(progress.choices(), progress.owned, progress.stars_left())


func close() -> void:
	if visible:
		visible = false
		if not game.on_a_screen():
			Controls.capture_mouse()
		closed.emit()


func can_open() -> bool:
	return game.network.is_host() and not game.service.all_machines and game.level_screen.visible and game.progress.can_unlock() and game.progress.choices().any(game.layout.has_room_for.bind(game.progress.owned))


func _savings() -> Array:
	return [game.progress.slot, game.progress.stars(), game.layout.school]


@rpc("authority", "reliable")
func _show(choices: Array, owned: Array, stars: int) -> void:
	for c in get_children():
		c.queue_free()
	_cards.clear()
	_buttons.clear()
	_is_done = false
	visible = true
	Controls.free_mouse()
	var column := Kit.screen(self, 22, false)
	Kit.screen_title(column, "Nouvelle machine", 44)
	var total := Kit.row(Kit.inset(column, Kit.CREAM.lightened(0.5), 24, Vector2(20, 6)), 8)
	total.add_child(Icon.new("star", 38))
	_stars = Kit.title(total, str(stars), 28)
	var row := Kit.row(column, GAPS[choices.size()])
	for machine: String in choices:
		_cards[machine] = _card(row, machine, owned)
	_buttons.append(Kit.button(Kit.row(column), "Garder mes étoiles", Kit.PLAIN, _keep, 290.0))
	_buttons[_buttons.find_custom(func(button): return not button.disabled)].grab_focus.call_deferred()


func _card(parent: Node, machine: String, owned: Array) -> PanelContainer:
	var card := Kit.card(parent, Kit.CREAM.lightened(0.5), 24, Vector2(20, 18))
	card.custom_minimum_size = CARD
	var inside := Kit.column(card, 14)
	Kit.title(inside, Config.machine_name(machine), 34)
	var picture := Icon.new("at_" + machine, PICTURE)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inside.add_child(picture)
	var dishes := Kit.row(inside, 6)
	for name_of: Array in [["8 assiettes d'un coup", "clean"]] if machine == "dishwasher" else Steps.brings(machine, owned, DISHES).map(Steps.name_of):
		var one := Kit.column(dishes, 2)
		one.alignment = BoxContainer.ALIGNMENT_BEGIN
		one.custom_minimum_size = Vector2(DISH_WIDE, DISH + 42.0)
		var icon := Icon.new(name_of[1], DISH)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		one.add_child(icon)
		Kit.label(one, name_of[0], 15, Kit.INK, true).add_theme_constant_override("line_spacing", -3)
	var button := Kit.button(inside, "", Kit.MAIN, _press.bind(machine), 170.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var has_room: bool = game.layout.has_room_for(machine, owned)
	button.disabled = not has_room
	if has_room:
		button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))  # it keeps its blue while it fades
	var words := Kit.row(button, 9)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_bottom = -5  # the button is thicker below
	if has_room:
		words.add_child(Icon.new("star", 32))
		Kit.title(words, str(Config.STARS_FOR_ONE), 24, Color.WHITE)
	else:  # a bigger one first
		words.add_child(Icon.new("lock", 24))
		words.add_child(Icon.new("school", 34))
	_buttons.append(button)
	return card


## For all when the host does, else for this cook only.
func _keep() -> void:
	if _is_done:
		return
	if game.network.is_host():
		_kept = _savings()
		if game.network.online:
			_close.rpc()
	close()


@rpc("authority", "reliable")
func _close() -> void:
	close()


func _press(machine: String) -> void:
	if game.network.is_host():
		_unlock(machine)
	else:
		_ask.rpc_id(1, machine)


@rpc("any_peer", "reliable")
func _ask(machine: String) -> void:
	if game.network.is_host():
		_unlock(machine)


## Host: two cooks may choose together, the first one is heard.
func _unlock(machine: String) -> void:
	if not visible or not game.layout.unlock(machine):
		return
	_celebrate(machine, game.progress.stars_left())
	if game.network.online:
		_celebrate.rpc(machine, game.progress.stars_left())
		game.layout.share()  # friends know what comes


## The others fade, the chosen one swells.
@rpc("authority", "reliable")
func _celebrate(machine: String, stars_left: int) -> void:
	if not visible or not _cards.has(machine):
		return
	_is_done = true
	_stars.text = str(stars_left)
	game.sounds.play("coin")
	for button in _buttons:
		button.disabled = true
	for other: String in _cards:
		if other != machine:
			_fade(_cards[other])
	for button in _buttons:
		_fade(button)
	var card: Control = _cards[machine]
	card.pivot_offset = card.size / 2.0
	var tween := card.create_tween()
	tween.tween_interval(FADE)
	tween.tween_callback(func(): game.sounds.play("ding"))
	tween.tween_property(card, "scale", Vector2.ONE * 1.08, 0.14).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(ENJOY)
	tween.tween_callback(close)


func _fade(it: Control) -> void:
	it.create_tween().tween_property(it, "modulate:a", 0.0, FADE)

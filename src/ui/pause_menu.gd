extends CanvasLayer
## Escape menu, on every page once in a kitchen: resume, restart, pick another service, options, the first screen, quit.
## Alone, the game stops, even when friends could still come; with them the others keep playing, so it only covers this screen.

const Kit = preload("res://src/ui/kit.gd")
const Controls = preload("res://src/game/controls.gd")

const WIDTH := 340.0

var game: Node
var _restart: Button
var _levels: Button
var _invite: Button


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var parts := Kit.headed(Kit.overlay(self), Kit.CORAL, WIDTH + 70.0)
	Kit.on_color(Kit.title(parts[1], "Pause", 40))
	var card := Kit.column(Kit.inset(parts[2], Color.TRANSPARENT, 0, Vector2(12, 8)), 12)
	Kit.button(card, "Reprendre", Kit.MAIN, close, WIDTH, "go")
	_restart = Kit.button(card, "Recommencer", Kit.PLAIN, func():
		close()
		game.service.start(game.service.level), WIDTH, "again")
	_levels = Kit.button(card, "Changer de jour", Kit.PLAIN, func():
		close()
		game.hall_choice.close()
		game.show_level_screen(), WIDTH, "calendar")
	_invite = Kit.button(card, "Inviter un ami", Kit.PLAIN, func():
		close()
		game.friends_screen.open(), WIDTH, "friends")
	Kit.button(card, "Options", Kit.PLAIN, func(): game.options_screen.open(), WIDTH, "settings")
	Kit.button(card, "Menu principal", Kit.PLAIN, func(): game.back_to_menu(), WIDTH, "return")
	Kit.button(card, "Quitter le jeu", Kit.PLAIN, func(): get_tree().quit(), WIDTH, "leave")


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		close()
	elif game.join_screen.visible:
		game.join_screen.leave()
	elif game.friends_screen.visible and not game.in_game:
		game.friends_screen.leave()
	elif game.in_game:
		game.friends_screen.visible = false
		open()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	# Only the host (or solo) chooses the next service.
	_restart.visible = game.network.is_host() and game.service.started
	_levels.visible = game.network.is_host() and not game.level_screen.visible
	_invite.visible = game.network.is_host() and game.network.online
	get_tree().paused = game.network.is_alone()
	get_viewport().gui_release_focus()  # Enter must not press a button of the page behind
	Controls.free_mouse()


## A friend can come or leave meanwhile.
func _process(_delta: float) -> void:
	if visible:
		get_tree().paused = game.network.is_alone()


func close() -> void:
	visible = false
	get_tree().paused = false
	if game.day_intro.visible:
		game.day_intro.focus()
	if not game.on_a_screen():
		Controls.capture_mouse()

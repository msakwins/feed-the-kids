extends CanvasLayer
## The options: sound, keys, mouse and screen, a tab each, and the difficulty for the host of a canteen. Opened from the first
## screen and from the Escape menu. Everything applies at once.

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Controls = preload("res://src/game/controls.gd")
const Settings = preload("res://src/game/settings.gd")
const Config = preload("res://src/game/config.gd")

const PAGE := Vector2(700, 268)
const TABS_WIDTH := 700.0
const TABS_GAP := 12
const GAME := "Partie"
const KEY_WIDTH := 124.0
const VOLUME_ICONS := {"Général": "sound", "Musique": "music", "Sons": "bell"}

const LANGUAGES := {"fr": "Français", "en": "English"}

var game: Node
var _tabs := {"Son": ["volume", _sound_page], "Clavier": ["keyboard", _keys_page], "Souris": ["mouse", _mouse_page], "Écran": ["display", _screen_page], GAME: ["school", _game_page]}
var _tab := "Son"
var _content: VBoxContainer
var _waiting := ""  # the action whose new key is awaited


func _ready() -> void:
	layer = 25  # above the Escape menu
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var column := Kit.screen(self, 18)
	Kit.screen_title(column, "Options", 52)
	_content = Kit.column(Kit.chunky(column, Kit.CREAM, 28, Vector2(24, 22)), 18)
	Kit.button(column, "Retour", Kit.PLAIN, close, 220.0, "return").size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func open() -> void:
	visible = true
	_show(_tab if _tab in _tabs_there() else "Son")


func close() -> void:
	visible = false
	_waiting = ""
	Settings.save()
	game.hud.show_keys()


## Before everything else on screen: a key being chosen must do nothing else.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.is_action("ui_cancel"):
		if _waiting == "":
			close()
		else:
			_wait_for("")
	elif _waiting == "":
		return
	elif Controls.change(_waiting, event.physical_keycode):
		_wait_for("")
	get_viewport().set_input_as_handled()


func _show(tab: String) -> void:
	var is_other := tab != _tab
	_tab = tab
	_waiting = ""
	_build()
	for part in _content.get_children().slice(1) if is_other else []:  # below the tabs
		Kit.Soft.appear(part)


func _wait_for(action: String) -> void:
	_waiting = action
	_build()


func _build() -> void:
	for old in _content.get_children():
		_content.remove_child(old)
		old.queue_free()
	var row := Kit.row(_content, TABS_GAP)
	var there := _tabs_there()
	for tab: String in there:
		var button := Kit.button(row, tab, Kit.MAIN if tab == _tab else Kit.PLAIN, _show.bind(tab), (TABS_WIDTH + TABS_GAP) / there.size() - TABS_GAP, _tabs[tab][0])
		button.focus_mode = Control.FOCUS_NONE
		if there.size() == _tabs.size():
			button.add_theme_font_size_override("font_size", 20)
			button.add_theme_constant_override("h_separation", 7)
	var page := Kit.column(_content, 10)
	page.alignment = BoxContainer.ALIGNMENT_BEGIN
	page.custom_minimum_size = PAGE
	_tabs[_tab][1].call(page)


func _tabs_there() -> Array:
	return _tabs.keys().filter(func(tab): return tab != GAME or game.in_game and game.network.is_host())


# --- The pages ---

func _game_page(page: Node) -> void:
	Kit.choice(_line(page, "Difficulté"), Config.DIFFICULTIES.map(func(it): return it.name), game.progress.difficulty, func(n: int):
		game.progress.choose_difficulty(n)
		game.service.difficulty = n)


func _sound_page(page: Node) -> void:
	for bus: String in game.sounds.volumes:
		var slider := _slider(page, bus, game.sounds.volumes[bus], func(value: float): game.sounds.set_volume(bus, value), VOLUME_ICONS[bus])
		if bus != "Musique":
			slider.drag_ended.connect(func(_changed: bool): game.sounds.play("take"))  # to hear how loud it is


func _keys_page(page: Node) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 2)
	page.add_child(grid)
	for action: String in Controls.CHANGEABLE:
		var waits := action == _waiting
		var cap := Kit.button(_line(grid, Controls.CHANGEABLE[action]), "…" if waits else Controls.name_of(action),
			Kit.MAIN if waits else Kit.PLAIN, _wait_for.bind("" if waits else action), KEY_WIDTH)
		_make_small(cap)
	var reset := Kit.button(page, "Touches d'origine", Kit.PLAIN, func():
		Controls.setup()
		_wait_for(""), 240.0, "again")
	reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_make_small(reset)


func _mouse_page(page: Node) -> void:
	_slider(page, "Sensibilité", Settings.look_speed, func(value: float): Settings.look_speed = value)
	_switch(page, "Inverser haut et bas", Settings.look_inverted, func(on: bool): Settings.look_inverted = on)


func _screen_page(page: Node) -> void:
	Kit.choice(_line(page, "Langue"), LANGUAGES.values(), LANGUAGES.keys().find(Settings.language), func(n: int):
		Settings.language = LANGUAGES.keys()[n]
		Settings.show_language())
	_switch(page, "Plein écran", Settings.fullscreen, func(on: bool):
		Settings.fullscreen = on
		Settings.show_fullscreen())
	_slider(page, "Champ de vision", Settings.wide_view, func(value: float): Settings.wide_view = value)
	_switch(page, "Afficher les touches", Settings.show_keys, func(on: bool): Settings.show_keys = on)
	_switch(page, "Décor de Noël", Settings.christmas, func(on: bool):
		Settings.christmas = on
		game.season_decor.refresh())


# --- What they are made of ---

## A white line with a name; what changes it goes at its end.
func _line(parent: Node, text: String, icon := "") -> HBoxContainer:
	var tag := Kit.inset(parent, Color.WHITE, 16, Vector2(16, 5))
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := Kit.row(tag, 12)
	row.custom_minimum_size.y = 40
	if icon != "":
		row.add_child(Icon.new(icon, 32))
	var words := Kit.label(row, text, 18)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


func _slider(page: Node, text: String, value: float, on_change: Callable, icon := "") -> HSlider:
	var slider := Kit.slider(_line(page, text, icon), value, 340.0)
	slider.value_changed.connect(on_change)
	return slider


func _switch(page: Node, text: String, on: bool, on_change: Callable) -> void:
	Kit.switch(_line(page, text), on).toggled.connect(on_change)


func _make_small(button: Button) -> void:
	button.custom_minimum_size.y = 40
	button.add_theme_font_size_override("font_size", 17)
	button.focus_mode = Control.FOCUS_NONE

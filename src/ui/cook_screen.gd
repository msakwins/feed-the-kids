extends CanvasLayer
## Dressing the cook: they stand in the dining hall, the choices are on the right.
## Everything is worn at once; friends see it too.

const Kit = preload("res://src/ui/kit.gd")
const Palette = preload("res://src/art/palette.gd")
const Settings = preload("res://src/game/settings.gd")
const Controls = preload("res://src/game/controls.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const CookBody = preload("res://src/actors/cook_body.gd")
const WalkCycle = preload("res://src/actors/walk_cycle.gd")

const PLACE := Vector3(-4.6, 0.004, -7.6)
const EYE := Vector3(0.95, 1.2, 4.0)  # from there
const LOOKS_AT := Vector3(0.95, 0.88, 0)
const FACING := PI + 0.2
const NAME_WIDTH := 112.0
const CHOICE_WIDTH := 420.0
const TILE := 43.0  # what is worn is chosen from small pictures
const CHOSEN := Color(1.0, 0.84, 0.47)
const TILES := ["hat", "outfit"]
const PARTS := [["hat", "Chapeau"], ["hair", "Coiffure"], ["face", "Visage"], ["outfit", "Tenue"], ["apron", "Tablier"]]
const SHADES := [["color", "Couleur", CookLook.COLORS], ["hair_color", "Cheveux", Palette.HAIR], ["skin", "Peau", Palette.SKINS]]

var game: Node
var _names := {}  # what -> the label with its name
var _apron: Control  # its line
var _tiles := {}  # what -> where its pictures are
var _dots := {}  # what -> its round buttons
var _cook: CookBody
var _walk: WalkCycle
var _camera: Camera3D
var _before: Camera3D  # whose view it was
var _hidden := []  # what would stand in the picture


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_camera = Camera3D.new()
	_camera.fov = 34.0
	add_child(_camera)
	_camera.look_at_from_position(PLACE + EYE, PLACE + LOOKS_AT)
	var catcher := Control.new()  # drag to turn the cook
	catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catcher.gui_input.connect(_turn)
	add_child(catcher)
	var right := Control.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right.anchor_left = 0.46
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right)
	var middle := Kit.centered(right, 0)
	middle.get_parent().mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := Kit.column(Kit.card(middle, Kit.CREAM, 26, Vector2(30, 22)), 8)
	Kit.screen_title(card, "Cuisinier", 34)
	for part: Array in PARTS:
		var row := _row(card, part[1])
		if part[0] in TILES:
			_tiles[part[0]] = HFlowContainer.new()
			_tiles[part[0]].custom_minimum_size.x = CHOICE_WIDTH
			for gap: String in ["h_separation", "v_separation"]:
				_tiles[part[0]].add_theme_constant_override(gap, 3)
			row.add_child(_tiles[part[0]])
			continue
		_arrow(row, part[0], -1, "left")
		_names[part[0]] = Kit.title(row, "", 20)
		_names[part[0]].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_arrow(row, part[0], 1, "right")
		if part[0] == "apron":
			_apron = row.get_parent()
	for shade: Array in SHADES:
		var row := _row(card, shade[1])
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		_dots[shade[0]] = []
		for i in shade[2].size():
			_dots[shade[0]].append(_dot(row, shade[0], i, shade[2][i]))
	Kit.button(card, "Valider", Kit.MAIN, close, NAME_WIDTH + CHOICE_WIDTH + 10.0)


func _row(card: Node, text: String) -> HBoxContainer:
	var row := Kit.row(card, 10)
	var words := Kit.label(row, text, 18, Kit.SOFT_INK)
	words.custom_minimum_size.x = NAME_WIDTH
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var choice := Kit.row(row, 7)
	choice.custom_minimum_size = Vector2(CHOICE_WIDTH, 40)
	return choice


func _arrow(row: Node, what: String, way: int, icon: String) -> void:
	var b := Kit.button(row, "", Kit.PLAIN, func(): _choose(what, posmod(Settings.cook[what] + way, CookLook.CHOICES[what])), 52.0, icon)
	b.custom_minimum_size.y = 40
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _dot(row: Node, what: String, i: int, color: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(35, 35)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta("color", color)
	b.pressed.connect(_choose.bind(what, i))
	row.add_child(b)
	return b


func open() -> void:
	visible = true
	Controls.free_mouse()
	_before = get_viewport().get_camera_3d()
	_camera.make_current()
	_hidden = [game.kids, game.decor, game.hud, game.main_menu, game.level_screen]
	_hidden.append_array(game.network.players.values())
	_hidden.append_array(game.layout.hall_tables())
	_hidden = _hidden.filter(func(node): return node.visible)
	for node: Node in _hidden:
		node.visible = false
	_show_choices()
	_wear()
	_cook.rotation.y = FACING


func close() -> void:
	visible = false
	for node: Node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_cook.queue_free()
	_cook = null
	_camera.clear_current(false)
	if is_instance_valid(_before) and _before != null:
		_before.make_current()
	Settings.save()
	game.network.dress()
	if not game.main_menu.visible:  # opened at the mirror
		Controls.capture_mouse()


func _choose(what: String, n: int) -> void:
	Settings.cook[what] = n
	_show_choices()
	_wear()


func _show_choices() -> void:
	for what: String in _tiles:
		_show_tiles(what)
	for what: String in _names:
		_names[what].text = CookLook.NAMES[what][Settings.cook[what]]
	_apron.modulate.a = 1.0 if Settings.cook.outfit == 0 else 0.35  # only with the jacket
	for what: String in _dots:
		for i: int in _dots[what].size():
			var b: Button = _dots[what][i]
			var look := Kit.flat(b.get_meta("color"), 18)
			if i == Settings.cook[what]:
				look.set_border_width_all(4)
				look.border_color = Kit.INK
			for state: String in ["normal", "hover", "pressed", "focus"]:
				b.add_theme_stylebox_override(state, look)


## What the days brought so far, and what everyone starts with.
func _show_tiles(what: String) -> void:
	for tile in _tiles[what].get_children():
		tile.queue_free()
	for n: int in CookLook.CHOICES[what]:
		var is_worn: bool = n == Settings.cook[what]
		if not is_worn and (not Settings.can_wear(what, n) or n in CookLook.CHRISTMAS[what] and not Settings.christmas):
			continue
		var tile := Button.new()
		tile.custom_minimum_size = Vector2.ONE * TILE
		tile.icon = load("res://assets/pictures/%s_%d.png" % [what, n])
		tile.expand_icon = true
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tile.tooltip_text = CookLook.NAMES[what][n]
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed"]:
			var look := Kit.flat(CHOSEN if is_worn else Kit.PALE.darkened(0.04 if state == "hover" else 0.0), 11)
			look.set_content_margin_all(2)
			tile.add_theme_stylebox_override(state, look)
		tile.pressed.connect(_choose.bind(what, n))
		_tiles[what].add_child(tile)


func _wear() -> void:
	var facing := FACING
	if _cook != null:
		facing = _cook.rotation.y
		_cook.free()
	_cook = CookBody.new()
	_cook.position = PLACE
	add_child(_cook)
	_cook.build(Settings.cook)
	_cook.rotation.y = facing
	_walk = WalkCycle.new(PLACE, 1.0)


func _process(delta: float) -> void:
	if visible and _cook != null:
		_cook.animate(delta, _walk, 0.0, 0.0)


func _turn(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_cook.rotation.y += event.relative.x * 0.01


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		if game.in_game:
			game.pause_menu.open()
		get_viewport().set_input_as_handled()

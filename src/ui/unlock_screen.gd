extends CanvasLayer
## Between two days, when there are enough stars for a new machine: a card with the machine in grey, and a button that
## spends the stars. Then the colours rise in it. Any cook can press it; every cook sees it.

signal closed

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")

const CARD := Vector2(400, 440)
const PICTURE := 210.0  # one machine
const PICTURE_OF_TWO := 160.0
const RISE := 1.1  # how long the colours take
const ENJOY := 1.4  # and how long they stay
## Grey under `fill`, with only a little of its own light and shade; its colours above.
const COLOURS := "shader_type canvas_item;
uniform float fill = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 shade = mix(vec3(0.79, 0.77, 0.76), vec3(dot(c.rgb, vec3(0.3, 0.59, 0.11))), 0.14);
	float line = 1.0 - fill + sin(UV.x * 9.0) * 0.025 * step(0.001, fill);
	COLOR = vec4(mix(shade, c.rgb, smoothstep(line - 0.02, line + 0.02, UV.y)), c.a);
}"

var game: Node
var _asked := 0  # an offer that waits is forgotten when another comes
var _pictures: HBoxContainer
var _button: Button
var _look: ShaderMaterial


func _ready() -> void:
	layer = 6  # in front of the days and the summary
	visible = false


## Host: shows it in a moment, if there is something to unlock.
func offer(after: float) -> void:
	_asked += 1
	var asked := _asked
	if after > 0.0:
		await get_tree().create_timer(after).timeout
	if asked != _asked or visible or not _can_open():
		return
	_show(game.progress.unlocked + 1)
	if game.network.online:
		_show.rpc(game.progress.unlocked + 1)


func close() -> void:
	_asked += 1
	if visible:
		visible = false
		if not game.on_a_screen():
			Controls.capture_mouse()
		closed.emit()


func _can_open() -> bool:
	return game.network.is_host() and not game.service.all_machines and game.level_screen.visible and game.progress.can_unlock()


@rpc("authority", "reliable")
func _show(tier: int) -> void:
	for c in get_children():
		c.queue_free()
	var machine: Dictionary = Config.MACHINES[tier]
	visible = true
	Controls.free_mouse()
	var card := Kit.chunky(Kit.overlay(self), Kit.CREAM.lightened(0.5), 30, Vector2(28, 26))
	card.custom_minimum_size = CARD
	var column := Kit.column(card, 22)
	Kit.title(column, machine.get("title", machine.name), 38 if machine.shown.size() == 1 else 27)
	_look = ShaderMaterial.new()
	_look.shader = Shader.new()
	_look.shader.code = COLOURS
	_pictures = Kit.row(column, 14)
	for kind: String in machine.shown:
		var picture := Icon.new("at_" + kind, PICTURE if machine.shown.size() == 1 else PICTURE_OF_TWO)
		picture.material = _look
		_pictures.add_child(picture)
	_button = Kit.button(column, "", Kit.MAIN, _press, 270.0)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.add_theme_stylebox_override("disabled", _button.get_theme_stylebox("normal"))  # it keeps its blue while it fades
	var words := Kit.row(_button, 9)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_bottom = -5  # the button is thicker below
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.title(words, "Débloquer", 24, Color.WHITE)
	words.add_child(Icon.new("star", 32))
	Kit.title(words, str(Config.price_of(tier)), 24, Color.WHITE)
	_button.grab_focus.call_deferred()
	await get_tree().process_frame  # once everything has its size
	if is_instance_valid(card):
		card.pivot_offset = card.size / 2.0
		card.scale = Vector2.ONE * 0.8
		card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _press() -> void:
	if game.network.is_host():
		_unlock()
	else:
		_ask.rpc_id(1)


@rpc("any_peer", "reliable")
func _ask() -> void:
	if game.network.is_host():
		_unlock()


## Host: two cooks may press together, it is paid once.
func _unlock() -> void:
	if not visible or not game.progress.unlock():
		return
	_colour()
	if game.network.online:
		_colour.rpc()


@rpc("authority", "reliable")
func _colour() -> void:
	if not visible or _look == null:
		return
	_button.disabled = true
	_button.create_tween().tween_property(_button, "modulate:a", 0.0, 0.2)
	game.sounds.play("coin")
	_pictures.pivot_offset = _pictures.size / 2.0
	var tween := _pictures.create_tween()
	tween.tween_method(func(to: float): _look.set_shader_parameter("fill", to), 0.0, 1.05, RISE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_pictures, "scale", Vector2.ONE * 0.94, RISE)
	tween.tween_callback(func(): game.sounds.play("ding"))
	tween.tween_property(_pictures, "scale", Vector2.ONE * 1.12, 0.14).set_ease(Tween.EASE_OUT)
	tween.tween_property(_pictures, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(ENJOY)
	tween.tween_callback(close)

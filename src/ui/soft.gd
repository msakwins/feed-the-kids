extends RefCounted
## Soft moves for the menus: pages glide in, buttons sink under the finger and spring back. All of it is
## short, and nothing waits for it.

const GLIDE := 30.0  # pixels a page comes from
const ENTERS := 0.26  # seconds
const LEAVES := 0.3  # for the paper, when the kitchen shows again
const OVER := 1.035  # a button under the mouse
const DOWN := 0.94  # …and pressed
const ABOVE := 27  # the layer of the paper that fades away

static var _papers: Array[CanvasLayer] = []  # the pages on squared paper


## A page of its own. `paper`: what is behind it, `inside`: what it shows. From one page to the next only what they
## show moves: the paper stays.
static func page(parent: Node, paper: Control, inside: Control) -> void:
	if not parent is CanvasLayer:
		return
	if not parent in _papers:
		_papers = _papers.filter(is_instance_valid)
		_papers.append(parent)
		parent.visibility_changed.connect(_turn.bind(parent))
		parent.tree_exiting.connect(func(): _papers.erase(parent))
	parent.set_meta("paper", weakref(paper))
	parent.set_meta("inside", weakref(inside))
	if parent.visible:  # filled again, or filled once shown
		_enter.call_deferred(parent)


## A card over the kitchen, or over a page.
static func card(parent: Node, veil: Control, inside: Control) -> void:
	if parent is CanvasLayer:
		parent.visibility_changed.connect(func():
			if parent.visible and inside.is_inside_tree():
				_fade(veil, "self_modulate:a", ENTERS * 0.7)
				glide(inside, 0.6))


static func _turn(parent: CanvasLayer) -> void:
	if parent.visible:
		_enter.call_deferred(parent)
	elif parent.is_inside_tree():
		_leave.call_deferred(parent)


static func _enter(parent: CanvasLayer) -> void:
	if not is_instance_valid(parent) or not parent.visible or not parent.has_meta("inside"):
		return
	var inside: Control = parent.get_meta("inside").get_ref()
	var paper: Control = parent.get_meta("paper").get_ref()
	if inside == null or paper == null or not inside.is_inside_tree() or inside.has_meta("came") and inside.get_meta("came") == Engine.get_process_frames():
		return
	inside.set_meta("came", Engine.get_process_frames())
	glide(inside)


## The last page closes: its paper fades over the kitchen. Below another page there is nothing to see.
static func _leave(parent: CanvasLayer) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	for other in _papers:
		if is_instance_valid(other) and other.is_inside_tree() and other.visible:
			var inside: Control = other.get_meta("inside").get_ref() if other.has_meta("inside") else null
			if inside != null and other.layer < parent.layer:  # it was there all along, under the one that closes
				glide(inside, -0.6)
			return
	var layer := CanvasLayer.new()
	layer.layer = ABOVE
	var sheet: Control = load("res://src/ui/backdrop.gd").new(false)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(sheet)
	parent.get_tree().root.add_child(layer)
	var tween := sheet.create_tween()
	tween.tween_property(sheet, "modulate:a", 0.0, LEAVES).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(layer.queue_free)


## Up into its place; from above for a negative `share`. A page that was just filled made this picture and the
## next one late: it would be there before it was seen moving.
static func glide(it: Control, share := 1.0) -> void:
	_stop(it, "soft_glide")
	it.modulate.a = 0.0
	_lower(GLIDE * share, it)
	for i in 2:
		await it.get_tree().process_frame
		if not is_instance_valid(it) or not it.is_inside_tree():
			return
	var tween := _new_tween(it, "glide").set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(it, "modulate:a", 1.0, ENTERS * 0.8)
	tween.tween_method(_lower.bind(it), GLIDE * share, 0.0, ENTERS)


## `it` fills the screen. Its place can't be set instead: it would keep the size it had before its first layout, and what
## it shows would stand too low.
static func _lower(by: float, it: Control) -> void:
	it.offset_top = by
	it.offset_bottom = by


## For what is in a list, which can't move: another tab, another day.
static func appear(it: CanvasItem) -> void:
	_fade(it, "modulate:a", 0.16)


static func _fade(it: CanvasItem, what: String, seconds: float) -> void:
	it.set_indexed(what, 0.0)
	_new_tween(it, "fade").tween_property(it, what, 1.0, seconds)


static func button(b: Button) -> void:
	b.mouse_entered.connect(func(): _size(b, OVER, 0.1))
	b.mouse_exited.connect(func(): _size(b, 1.0, 0.1))
	b.button_down.connect(func(): _size(b, DOWN, 0.06))
	b.button_up.connect(func(): _size(b, OVER if b.is_hovered() else 1.0, 0.22, true))


## The same for a tab or a card one can click.
static func pressable(it: Control) -> void:
	it.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_size(it, 0.965 if event.pressed else 1.0, 0.06 if event.pressed else 0.22, not event.pressed))


static func _size(it: Control, to: float, seconds: float, springs := false) -> void:
	if not it.is_inside_tree():
		return
	it.pivot_offset = it.size / 2.0
	if it is Button and it.disabled:
		to = 1.0
	_new_tween(it, "size").tween_property(it, "scale", Vector2.ONE * to, seconds).set_trans(Tween.TRANS_BACK if springs else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Only one of each kind at a time.
static func _new_tween(it: CanvasItem, kind: String) -> Tween:
	kind = "soft_" + kind
	_stop(it, kind)
	var tween := it.create_tween()
	it.set_meta(kind, tween)
	return tween


static func _stop(it: CanvasItem, kind: String) -> void:
	if it.has_meta(kind) and it.get_meta(kind).is_valid():
		it.get_meta(kind).kill()

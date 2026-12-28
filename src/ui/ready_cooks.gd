extends HBoxContainer
## Who is ready, with friends: a hat for each cook, in the colour of their clothes, and a tick once they are.
## The hat of the cook of this game comes last; it hops while others wait for them.

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const CookLook = preload("res://src/game/cook_look.gd")

const HOPS_EVERY := 1.6  # seconds

var game: Node
var place := 44.0  # how wide each one is
var on := true
var also: Control  # hops too: the button to press
var _seen := []
var _mine: Control
var _hops_in := 0.0


func _init(px := 44.0) -> void:
	place = px
	add_theme_constant_override("separation", roundi(px * 0.16))
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	var cooks: Array = game.everyone.cooks()
	visible = on and cooks.size() > 1
	if cooks != _seen:
		_seen = cooks
		_lay_out()
	_hops_in -= delta
	if game.everyone.is_awaited() and is_visible_in_tree() and _hops_in <= 0.0:
		_hops_in = HOPS_EVERY
		for it: Control in [_mine, also]:
			if it != null:
				_hop(it)


func _lay_out() -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	_mine = null
	for cook: Array in _seen:
		var it := Kit.inset(self, Color.WHITE if cook[1] else Kit.PALE, roundi(place / 2.0), Vector2.ZERO)
		it.custom_minimum_size = Vector2.ONE * place
		it.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hat := Icon.new("cook", place * 0.62)
		hat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		hat.modulate = CookLook.COLORS[cook[0]].darkened(0.15) if cook[1] else Color(Kit.SOFT_INK, 0.45)
		it.add_child(hat)
		if cook[1]:
			var over := Control.new()  # the tick, on the edge
			over.mouse_filter = Control.MOUSE_FILTER_IGNORE
			it.add_child(over)
			var round := Kit.inset(over, Kit.GREEN, roundi(place * 0.21), Vector2.ZERO)
			round.size = Vector2.ONE * place * 0.42
			round.custom_minimum_size = round.size
			round.position = Vector2.ONE * place * 0.64
			var tick := Icon.new("tick", place * 0.28)
			tick.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			round.add_child(tick)
		if cook[2]:
			_mine = it


func _hop(it: Control) -> void:
	it.pivot_offset = it.size / 2.0
	var tween := it.create_tween()
	tween.tween_property(it, "scale", Vector2.ONE * (1.22 if it == _mine else 1.05), 0.12).set_trans(Tween.TRANS_SINE)
	tween.tween_property(it, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

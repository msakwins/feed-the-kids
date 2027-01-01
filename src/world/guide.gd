extends Node3D
## A bubble over the one place where what this cook holds goes, with what it is: the machine it is for, the bin for leftovers,
## then the dishwasher or the sink, then the plates' stand. Only one card at a time: where a list is shown already, the list points.

const FloatCard = preload("res://src/stations/float_card.gd")
const Items = preload("res://src/game/items.gd")
const Pointer = preload("res://src/game/pointer.gd")

const ABOVE := 0.2
const ABOVE_DROP := 0.34
const BOUNCE := 0.02
const STORAGE := ["fridge", "pantry", "pantry_2", "pantry_3", "pantry_4", "drop_off", "truck", "dolly", "cart"]
const ICONS := {"bin": "at_bin", "sink": "at_wash", "dishwasher": "at_dishwasher", "plates": "at_plates", "carafes": "carafe", "yard_bins": "rubbish"}

var game: Node
var pointer: Pointer
var _bubble: FloatCard
var _list: FloatCard  # the one that points
var _place: Node3D  # it stays there until something else is held
var _held := ""
var _clock := 0.0


func _ready() -> void:
	_bubble = FloatCard.new()
	add_child(_bubble)


func _process(delta: float) -> void:
	if not game.is_loaded:
		return
	if is_instance_valid(_list):
		_list.points = false
	_list = null
	_bubble.visible = false
	var cook: Node3D = game.network.local_player
	var hand = game.hands.of(game.network.my_id())
	if cook == null or hand == null or not game.service.started or game.layout.editing:
		_place = null
		_held = ""
		return
	var now := "%s %s" % [hand.t, hand.get("good", "")]
	var icon := ""
	var first := _goal(hand)
	if first != "":
		_place = game.stations.get(first)
		icon = ICONS[first]
	elif hand.has("n"):
		var goals := pointer.goals()
		if now != _held or not is_instance_valid(_place) or not _place in goals:
			_place = _best(goals, cook.global_position, hand.t == "crate")
		icon = Items.icon_of(hand.good if hand.t == "crate" else hand.get("of", hand.t))
	else:
		_place = null
	_held = now
	if _place == null or not _place.is_visible_in_tree() or not ResourceLoader.exists("res://assets/icons/%s.svg" % icon):
		return
	var is_drop: bool = not _place in game.stations.values()
	_list = game.hands.list_card() if is_drop else _place.list_card()
	if _list != null:
		_list.points = true
		return
	_clock += delta
	_bubble.show_icon(icon)
	_bubble.points = true
	_bubble.zoom = clampf(_place.global_position.distance_to(cook.global_position) / 2.0, 1.0, 2.0)  # it can be read from the other end of the kitchen
	_bubble.position = _place.global_position + Vector3(0, (ABOVE_DROP if is_drop else _place.top + (_place.sign_above if "sign_above" in _place else 0.0) + ABOVE) + BOUNCE * sin(_clock * 3.0), 0)


## What is already there and waits for it, then the closest machine, then where it is kept. `is_crate`: it is put away first.
func _best(goals: Array, from: Vector3, is_crate: bool) -> Node3D:
	var best: Node3D = null
	var least := INF
	for it in goals:
		if not is_instance_valid(it):
			continue
		var kind := str(game.stations.find_key(it)) if it in game.stations.values() else ""
		var far: float = it.global_position.distance_to(from)
		if (kind in STORAGE) != (is_crate and game.service.preparing):
			far += 200.0
		elif kind != "":
			far += 100.0
		if far < least:
			least = far
			best = it
	return best


func _goal(hand: Dictionary) -> String:
	if hand.t in Items.TRAY_CARTS:
		var trays: Node3D = game.stations[hand.t]
		return "bin" if trays.to_scrape() > 0 else game.layout.washer() if trays.count > 0 else ""
	if Items.is_unscraped(hand):
		return "bin"
	if Items.is_type(hand, "dirty"):
		return game.layout.washer()
	if hand.t in Items.CARAFES:
		return "sink" if hand.t == "used_carafe" else "carafes"
	if Items.is_type(hand, "rubbish"):
		return "yard_bins"
	return "plates" if Items.is_type(hand, "clean") else ""

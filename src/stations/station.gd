extends StaticBody3D
## Something a cook uses with E. Every machine and dish extends this.
## Only the host changes a station; friends' games get its state in snapshots.
##
## A new station overrides: _build (its look), prompt (the text under the
## crosshair), _use (what E does) and, if needed, reset and _update_look.
## _on_used plays the movement (a door that opens…) in every game.
## Stations face -z.

const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Food = preload("res://src/art/food.gd")
const Tableware = preload("res://src/art/tableware.gd")
const Steps = preload("res://src/game/steps.gd")
const Fittings = preload("res://src/art/fittings.gd")
const Settle = preload("res://src/art/settle.gd")
const Job = preload("res://src/actors/job.gd")
const HandView = preload("res://src/actors/hand_view.gd")

const SEAM := Fittings.SEAM
const READS := 3.2  # how close a cook reads a card over it
const OPEN_TIME := 1.1  # seconds a door stays open

signal used  # a cook just did something here, in every game

var kind := ""
var asked := ""  # host: the thing a cook is after, while they use it
var takes := []  # the trolleys a cook can bring here
var game: Node
var accent := Palette.TERRACOTTA  # bands, handles and knobs: the colour of its zone
var size := Vector3.ONE
var state := "idle"  # cookers: idle, cooking, ready, burnt
var timer := 0.0
var count := 0
var top := 0.5  # height of the top, from the middle of the station
var front := -0.5  # where the front face is
var units: Array[Node3D] = []  # one piece of food or tableware per unit of `count`

var from_crates := 0  # how much of one a cook puts in at once; 0 = nothing goes from a crate to it

var _uses := 0  # goes up each time something happened here
var _uses_seen := 0
var _jobs_seen := {}  # cook -> the last thing they did here
var _awaited := 0  # hands on their way here: until then, nothing changes to the eye
var _round := 0  # goes up at each reset
var _shown := []
var _swings := {}  # hinge -> its movement


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	kind = station_kind
	name = station_kind
	game = the_game
	size = box
	top = size.y / 2.0
	front = -size.z / 2.0


func _ready() -> void:
	_build()
	_improve()
	Settle.still(self)
	reset()


## What floats over it now: the list of a dish, or the time left. See guide.gd.
func list_card() -> Node3D:
	return null


## What the shop will change to its look.
func _improve() -> void:
	pass


## Its room moved along x, and it with the room.
func move_home(by: float) -> void:
	position.x += by


## Back to how a service starts.
func reset() -> void:
	state = "idle"
	timer = 0.0
	count = 0
	_awaited = 0
	_round += 1
	refresh()


## The shop improved it, or brought more.
func equip() -> void:
	refresh()


## Host only: cook `peer` presses E here.
func use(peer: int) -> void:
	var hand = game.hands.of(peer)
	var before := [hand, snapshot()].duplicate(true)
	if _opens(hand):
		_use_crate(peer, hand)
	else:
		_use(peer, hand)
	if before != [game.hands.of(peer), snapshot()]:
		_uses += 1
		game.hands.did(peer, job(before[0], game.hands.of(peer), before[1][0]), kind, job_at())
	refresh()


## Updates the look, only when something visible changed.
func refresh() -> void:
	visible = used_today()
	collision_layer = 1 if visible else 0
	collision_mask = collision_layer
	if _uses != _uses_seen:
		_uses_seen = _uses
		var late := _hands_take()
		if late > 0.0:
			_awaited += 1
			get_tree().create_timer(late, false).timeout.connect(_hands_are_there.bind(_round))
			return
		_show_look()
		_on_used()
		used.emit()
		return
	if _awaited == 0:
		_show_look()


func _show_look() -> void:
	var now := _look()
	if now != _shown:
		_shown = now
		_update_look()


## What was brought is there.
func _hands_are_there(since: int) -> void:
	if since != _round:
		return
	_awaited -= 1
	if _awaited == 0:
		_show_look()
	_on_used()
	used.emit()


## Seconds before the hands of who just used it are there.
func _hands_take() -> float:
	for peer: int in game.hands.jobs:
		var news: Array = game.hands.jobs[peer]
		if news[2] == kind and news[0] != _jobs_seen.get(peer, 0):
			_jobs_seen[peer] = news[0]
			return Job.GOES if news[1] == "lay" else 0.0
	return 0.0


func snapshot() -> Array:
	return [state, timer, count, _uses]


func apply_snapshot(data: Array) -> void:
	state = data[0]
	timer = data[1]
	count = data[2]
	_uses = data[3]


func tell(peer: int, text: String) -> void:
	game.network.tell(peer, text)


# --- What comes from the truck ---

## The text under the crosshair, for a crate too.
func prompt_for(hand) -> String:
	return prompt(_unpacked(hand) if _opens(hand) else hand)


## Does what is in the crate they hold go straight in here?
func _opens(hand) -> bool:
	return from_crates > 0 and Items.is_type(hand, "crate")


func _unpacked(crate: Dictionary) -> Dictionary:
	return {"t": crate.good, "n": mini(crate.n, from_crates)}


## What does not fit stays in the crate.
func _use_crate(peer: int, crate: Dictionary) -> void:
	var some := _unpacked(crate)
	var n: int = some.n
	game.hands.give(peer, some)
	_use(peer, some)
	var left: int = crate.n - n + (some.n if game.hands.of(peer) != null else 0)
	if left > 0:
		game.hands.give(peer, {"t": "crate", "good": crate.good, "n": left})
	else:
		game.hands.empty(peer)


# --- For each station to fill in ---

## How many turns of the wrench it needs, for machines that break down.
func broken_turns() -> int:
	return 0


## Machines come with the first day that needs them, then stay.
func used_today() -> bool:
	if kind in Config.MORE_MACHINES:  # it was bought, and is not in the inventory
		return game.layout != null and game.layout.owns(kind) and not game.layout.is_away(kind)
	return not kind in Steps.UNLOCKED or kind in game.service.machines and (game.layout == null or not game.layout.is_away(kind))


## What gets the line of who looks here (pointer.gd).
func outlined() -> Array:
	return [self]


## The text under the crosshair. `hand` = what the cook holds (null = nothing).
func prompt(_hand) -> String:
	return ""


func _use(_peer: int, _hand) -> void:
	pass


func _build() -> void:
	pass


## Something was just taken or put here.
func _on_used() -> void:
	pass


## Is the cook of this game close enough to read a card over it?
func is_cook_near() -> bool:
	var cook: Node3D = game.network.local_player
	return cook != null and cook.global_position.distance_to(global_position) < READS


## What the hands of who used it do (job.gd), from what they held before and after: put, take, press…
## or "" = nothing. `was`: its state before.
func job(before, after, _was: String) -> String:
	for hand in [before, after]:
		if hand != null and hand.t in Items.CARTS:
			return ""  # they stay on the bar
	if before == null and after == null:
		return "press"
	if after == null or before != null and before.t == after.t:
		return "nudge" if after != null else "put_one" if HandView.ONE_HAND.has(before.t) else "put"
	return "take_one" if HandView.ONE_HAND.has(after.t) else "take"


## Host: where in the world that is, when only the cook who did it knows.
func job_at() -> Vector3:
	return Vector3.ZERO


## How far a friend's cook bends over it. Not towards something tall: their head would go in.
func bends_most() -> float:
	return 0.0 if top + position.y > 1.3 else 0.16


## How much closer a friend's cook comes, at most: their chin must stay out of it.
func steps_most() -> float:
	return 0.4


## Seconds to lay what was brought (Job "lay").
func lets_go() -> float:
	return 0.0


## Where the middle of what they carry goes for that, in the world. `item`: a hand_view.gd.
func lands(_now: Job, _item: HandView) -> Vector3:
	return global_position


## What they do with it once it is there, `share` from 0 to 1. Returns where each hand is, if not on it: [place, thumb, is it open?] or null.
func gesture(_now: Job, _item: HandView, _share: float) -> Array:
	return [null, null]


## Where the tool goes that is used on it.
func tool_at(_what: String) -> Vector3:
	return to_global(Vector3(0, top + 0.05, front + 0.1))


## What the look depends on.
func _look() -> Array:
	return [state, count]


func _update_look() -> void:
	show_units(count)


func show_units(n: int) -> void:
	for i in units.size():
		units[i].visible = i < n


# --- Shared pieces of kitchen machines ---

## A towel rail along the front of a cooker, on two brackets.
func _rail(y: float, width: float) -> void:
	Shapes.cylinder(self, 0.014, width, Vector3(0, y, front - 0.06), Palette.STEEL.lightened(0.2)).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.025, 0.03, 0.07), Vector3(side * (width / 2.0 - 0.03), y, front - 0.03), Palette.STEEL_DARK, 0.008)


## A recessed dark kick plate and two little feet.
func _feet() -> void:
	Shapes.rbox(self, Vector3(size.x - 0.04, 0.08, 0.02), Vector3(0, -top + 0.05, front - 0.006), Palette.DARK, 0.006)
	for side: float in [-1.0, 1.0]:
		Fittings.foot(self, Vector3(side * (size.x / 2.0 - 0.08), -top, front - 0.03))


## Pressed sides and steel front edges, up to `high`.
func _dress_body(high: float, color := Palette.CREAM) -> void:
	Fittings.side_panels(self, size, -top + 0.14, high - 0.05, color)


## The dark plinth under a fridge or a freezer.
func _plinth() -> void:
	Shapes.rbox(self, Vector3(size.x + 0.02, 0.08, size.z + 0.02), Vector3(0, -top + 0.04, 0), Palette.DARK, 0.01)


## The body of a small machine that stands on a counter: pale and rounded, on four little feet.
func _small_body() -> void:
	const FOOT := 0.022
	Shapes.rbox(self, Vector3(size.x, size.y - FOOT, size.z), Vector3(0, FOOT / 2.0, 0), Palette.CREAM, 0.04, "enamel")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			Shapes.cylinder(self, 0.035, FOOT * 2.0, Vector3(x * (size.x / 2.0 - 0.08), -top + FOOT, z * (size.z / 2.0 - 0.08)), Palette.DARK)


## Louvres, in the machine's own colour.
func _vent(at: Vector3, width: float, slots := 5, color := Palette.CREAM) -> void:
	Fittings.vent(self, at, width, slots, color)


## A panelled door on the front.
func _door(at: Vector2, door: Vector2) -> void:
	Fittings.door(self, Vector3(at.x, at.y, front), door, Palette.CREAM.lightened(0.25))


## A handle on the frame of the door above: across its top, or down one side.
func _door_handle(at: Vector2, door: Vector2, length: float, side := 0.0) -> void:
	var inset := Fittings.DOOR_FRAME / 2.0
	var on_door := Vector2(0, door.y / 2.0 - inset) if side == 0.0 else Vector2(side * (door.x / 2.0 - inset), 0)
	Fittings.handle(self, Vector3(at.x + on_door.x, at.y + on_door.y, front - Fittings.DOOR_DEEP), length, side != 0.0, accent, 0.014)


## Opens a door or a lid (a node on its hinge), then closes it, or leaves it at `after`.
func _swing_open(hinge: Node3D, axis: String, angle: float, after := 0.0, stays := OPEN_TIME) -> Tween:
	if _swings.has(hinge):
		_swings[hinge].kill()
	var tween := create_tween()
	_swings[hinge] = tween
	tween.tween_property(hinge, "rotation:" + axis, angle, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(stays)
	tween.tween_property(hinge, "rotation:" + axis, after, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return tween


## How far a door comes out now, in front of a cook who stands at `x` along it.
func sticks_out(_x: float) -> float:
	return 0.0


## The same for a door of this length, turned by `angle`, for who stands `along` it from its hinge.
static func swept(length: float, angle: float, along: float) -> float:
	const HALF := 0.27  # of a cook
	var tip := length * cos(angle)
	if angle <= 0.0 or tip <= along - HALF or along + HALF < 0.0:
		return 0.0
	return minf(along + HALF, tip) * tan(angle) if tip > 0.01 else length


## One less, for who helps themselves. True when there was one to take.
func take_one() -> bool:
	if count == 0:
		return false
	count -= 1
	refresh()
	return true


## Is it for food that is ready to go in, so that what is missing should be said?
func cooks_or_serves() -> bool:
	return false

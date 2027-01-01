extends RefCounted
## What a cook's hands do at the few things worth seeing: sprinkling cheese, repairing, healing,
## sweeping. What cuts, stirs, washes or grills moves alone (see the stations). All the rest happens at once, with a small move of what they
## hold (hand_view.gd). The host says who did what (hands.gd). The same for the local cook and for friends.

const SHOWN := ["lay", "fix", "heal", "sweep", "push"]
const DOWN := Vector3(0.3, 0.72, -0.14)  # from the cook's feet: a hand with nothing to do
const GOES := 0.2  # seconds to bring something where it goes…
const BACK := 0.16  # …and for empty hands to come back
const CHANGES := 0.12  # from one thing to hold to another
const SIDESTEP := 0.24  # a friend's cook goes this far aside with what they carry
const LEANS_BACK := 0.28  # one's own eyes, to see the knob a wrench turns: they stay over the feet
const LEFT_IT := 0.55  # who goes this far stops working…
const TURNED := 0.15  # …and so does who looks elsewhere
const HIGHEST := 0.16  # of its own height, over how far it is
const CLOSE := 0.45  # one's own eyes come this near the work
const SHOULDER := 0.86  # of a friend's cook: how high…
const APART := 0.2  # …how far from their middle…
const FORWARD := 0.1
const ARM := 0.51  # …and how far from there to their hand
const NEEDS := {"fix": "wrench", "heal": "medikit", "sweep": "broom", "push": "broom"}  # it stops when they no longer hold that
const PUSH_HITS := 0.42  # of its time: the brush is on the other cook
const PUSH_FAR := 0.2
const BELLY := 0.28  # from the middle of a cook to the brush that pushes them
const PAST_FACE := 0.2  # the stick comes upright again in front of them
const PUSH_STOPS := 1.3  # from the other cook
const PUSH_STEP := 3.2  # how fast they step to them
const TOOLS := {"fix": 0.9, "sweep": 0.6, "heal": 0.7, "push": 0.55}  # what is held moves, for so long

var what := ""
var t := 0.0
var open := [false, false]  # hands that lie flat
var view: Camera3D  # the cook's own eyes, if it is them
var lean := 0.0  # 0 to 1: how far the cook bends over it
var _cook: Node3D
var _station: Node3D
var _at := Vector3.ZERO  # in the world, when it is not a station
var _began := Vector3.ZERO
var _places := []
var _thumbs := []
var _seen := []  # hands the job needs; the other one stays down
var _goals := [Vector3.ZERO, Vector3.ZERO]
var _step := 0.0
var had = null  # what is put down: it stays in their hands until it is there
var _carries := false
var _does := 0.0  # seconds to put it down, or pour it
var _far := 0.0
var _delta := 0.0
var _holds := [&"", &""]  # what each hand is on…
var _from := []  # …where it was before…
var _since := [0.0, 0.0]  # …and for how long


## `news`: [number, what, station or "", place], see hands.gd. `held`: where the hands are now, if they hold something.
## `puts`: what they had and have no more.
func _init(cook: Node3D, news: Array, held: Array, thumbs: Array, puts = null) -> void:
	_cook = cook
	what = news[1]
	_station = cook.game.stations.get(news[2])
	_at = news[3]
	_began = cook.global_position
	for i in 2:
		var holds: bool = held.size() == 2 and held[i] != null
		_places.append(held[i] if holds else _down(i))
		_thumbs.append(thumbs[i] if holds else -_cook.global_basis.z)
	_from = _places.duplicate()
	had = puts if what == "lay" else null
	_carries = had != null
	if _carries:
		_does = _station.lets_go()


## For the stations: which way their right is.
func aside() -> Vector3:
	return _cook.global_basis.x


# --- For the cook ---

## False once it is over.
func step(delta: float) -> bool:
	t += delta
	_delta = delta
	if _carries:
		return _step_carrying(delta)
	if not TOOLS.has(what):
		return false
	lean = sin(PI * clampf(t / TOOLS[what], 0.0, 1.0)) if what != "fix" else _stays(t / TOOLS[what])
	return t < TOOLS[what]


func _left() -> bool:
	return _cook.global_position.distance_to(_began) > LEFT_IT or t > 0.25 and _looks_away()


## How much closer a friend's cook comes (less than 0: farther), whose arms are short: as far as they
## reach at that height, and no closer, or their head would be in it.
func steps_in() -> float:
	if not moves_tool() and true in _seen:
		_step = -1.0
		for i in 2:
			if _seen[i]:
				var goal := _cook.to_local(_goals[i])
				var up := goal.y - SHOULDER
				var aside := maxf(0.0, absf(goal.x) - APART)
				_step = maxf(_step, -goal.z - clampf(FORWARD + sqrt(maxf(0.04, ARM * ARM - up * up - aside * aside)), 0.32 if aside > 0.1 else 0.38, 0.46))
	return clampf(_step, -0.25, _station.steps_most() if _station != null else 0.4) * lean if not moves_tool() else 0.0


func bends_most() -> float:
	return _station.bends_most() if _station != null else 0.16


## How far aside a friend's cook goes, to stay in front of what they do.
func steps_aside() -> float:
	if not _carries:
		return 0.0
	var middle := (_cook.to_local(_goals[0]).x + _cook.to_local(_goals[1]).x) / 2.0
	return clampf(middle, -SIDESTEP, SIDESTEP) * lean if _seen == [true, true] else 0.0


## Is what they hold out of the way of their belly, over what is in front?
func holds_out() -> bool:
	return _carries and t > 0.08


## Is it only what they hold that moves, and not the cook?
func moves_tool() -> bool:
	return TOOLS.has(what) and what != "fix"


## Does what they hold have to stay in reach?
func keeps_hold() -> bool:
	return holds_on() or what in ["fix", "heal", "sweep", "push"]


## Do hands go somewhere without what they hold?
func has_hands() -> bool:
	return _carries


## In the world, no farther than `far` from `eye`: seen from there, it is the same place. `grips`: where
## what they hold is held.
func places(eye: Vector3, far: float, grips: Array) -> Array:
	return _places if _carries else grips


## As seen from `eye`, but near it, and for one's own eyes never higher than the middle of the view, or arms look long.
func _near(place: Vector3, eye: Vector3, far: float) -> Vector3:
	place = eye + (place - eye).limit_length(far)
	if view == null:
		return place
	var seen := view.to_local(place)
	seen.y = minf(seen.y, HIGHEST * absf(seen.z))
	return view.to_global(seen)


## How far one's own eyes go forward to have the work close, or arms look long.
func leans_in() -> float:
	if what == "fix":
		return -LEANS_BACK * lean
	if not has_hands() or not true in _seen:
		return 0.0
	var far := 0.0
	for i in 2:
		if _seen[i]:
			far = maxf(far, -_cook.to_local(_goals[i]).z - CLOSE)
	_far = far if _far == 0.0 else lerpf(_far, far, minf(1.0, _delta * 6.0))
	return clampf(_far, 0.0, 0.45) * lean


func thumbs() -> Array:
	return _thumbs


## What is held comes from where it was taken, or does its work.
func move_item(item: Node3D, eye: Vector3, far: float) -> void:
	if _carries:
		_carry(item, eye, far)
		return
	if not TOOLS.has(what):
		return
	var there: Vector3 = _at if _station == null else _station.tool_at(what)
	there = eye + (there - eye).limit_length(far)
	var beat := t / float(TOOLS[what])
	match what:
		"fix":  # the wrench is put on it, and turns it twice
			item.wrench_on(there, -_station.global_basis.z, 0.62 - 0.36 * cos((beat - 0.22) / 0.58 * TAU * 2.0) if beat > 0.22 and beat < 0.8 else 0.26, _stays(beat))
			_goals[1] = item.grips()[1]
			_seen = [false, true]
		"heal":
			item.global_position += _cook.global_basis * Vector3(0, -0.02, -0.2) * _stays(beat)
			item.rotation.x -= 0.25 * _stays(beat)
		"push":  # a step back, then straight ahead with the brush up
			var ahead := smoothstep(0.2, PUSH_HITS, beat) * (1.0 - smoothstep(0.6, 1.0, beat))
			var back := smoothstep(0.0, 0.2, beat) * (1.0 - smoothstep(0.2, PUSH_HITS, beat))
			var holds: Array = item.grips()
			var around: Vector3 = holds[0].lerp(holds[1], 0.5)
			var up := smoothstep(0.0, 0.3, beat) * (1.0 - smoothstep(0.65, 1.0, beat))
			var points: Vector3 = item.stick_points()
			var goal := (_cook.global_basis * Vector3(0.0, -0.12 if view == null else -0.4, -1.0)).normalized()
			item.global_basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(points, goal), up)) * item.global_basis
			holds = item.grips()
			item.global_position += around - holds[0].lerp(holds[1], 0.5) + _cook.global_basis * Vector3(-0.04 * ahead, 0.03 * ahead, 0.1 * back - PUSH_FAR * ahead - PAST_FACE * smoothstep(0.6, 0.8, beat) * (1.0 - smoothstep(0.9, 1.0, beat)))
			var way := ((_at - _cook.global_position) * Vector3(1, 0, 1)).normalized()
			item.global_position -= way * maxf(0.0, BELLY - (_at - item.brush_at()).dot(way))  # on them, not in them
		"sweep":  # there and back again, around their hands
			var held: Array = item.grips()
			var middle: Vector3 = held[0].lerp(held[1], 0.5)
			item.rotation.y += 0.3 * sin(beat * TAU * 1.5)
			held = item.grips()
			item.global_position += middle - held[0].lerp(held[1], 0.5) + _cook.global_basis.x * 0.05 * sin(beat * TAU * 1.5)


## 0 to 1: there for most of the time, and slowly there and back.
static func _stays(beat: float) -> float:
	return smoothstep(0.0, 0.22, beat) * (1.0 - smoothstep(0.8, 1.0, beat))


# --- Laying: from their hands to its place ---

## Is what they lay still in their hands?
func holds_on() -> bool:
	return _carries and t < GOES + _does


func _step_carrying(delta: float) -> bool:
	if _left():
		return false
	lean = move_toward(lean, 1.0 if holds_on() else 0.0, delta * 6.0)
	return t < GOES + _does + BACK


## Moves what is held, then both hands: on it, at work, or down.
func _carry(item: Node3D, eye: Vector3, far: float) -> void:
	var rest := item.global_transform
	var size := rest.basis.get_scale()
	var to: Vector3 = _station.lands(self, item)
	var there := Transform3D(Basis(Vector3.UP, _cook.global_rotation.y).scaled(size), _near(to, eye, far))
	var gone := smoothstep(0.0, 1.0, clampf(t / GOES, 0.0, 1.0))
	var turned := Basis(rest.basis.get_rotation_quaternion().slerp(there.basis.get_rotation_quaternion(), gone)).scaled(size)
	item.global_transform = Transform3D(turned, rest.origin.lerp(there.origin, gone) + Vector3(0, 0.04 * sin(gone * PI), 0))
	var busy := [null, null]
	if holds_on() and gone >= 1.0:
		busy = _station.gesture(self, item, clampf((t - GOES) / _does, 0.0, 1.0))
	var grips: Array = item.grips()
	if grips.is_empty():
		grips = [null, null]
	var ways: Array = item.thumbs()
	for i in 2:
		_goals[i] = to if grips[i] == null else grips[i] + (to - there.origin) * gone
		if not holds_on() or busy[i] == null and grips[i] == null:
			_move_hand(i, &"down", _down(i), -_cook.global_basis.z, true, BACK)
		elif busy[i] != null:
			_move_hand(i, &"busy", _near(busy[i][0], eye, far), busy[i][1], busy[i][2])
		else:
			_move_hand(i, &"item", grips[i], ways[i], false)
	_seen = range(2).map(func(i): return grips[i] != null)


## From what it was on to something else, then with it.
func _move_hand(i: int, on: StringName, place: Vector3, thumb: Vector3, is_open: bool, time := CHANGES) -> void:
	if _holds[i] != on:
		if not (_holds[i] == &"" and had != null and on == &"item"):  # they hold it already
			_from[i] = _cook.to_local(_places[i])
			_since[i] = 0.0
		else:
			_since[i] = 9.0
		_holds[i] = on
	_since[i] += _delta
	var share := smoothstep(0.0, 1.0, minf(1.0, _since[i] / time))
	var from := _cook.to_global(_from[i])
	_places[i] = from.lerp(place, share) if share < 1.0 else place
	_thumbs[i] = _thumbs[i].slerp(thumb.normalized(), minf(1.0, 14.0 * _delta)).normalized() if share < 1.0 and absf(_thumbs[i].dot(thumb)) < 0.95 and _thumbs[i].is_normalized() else thumb
	open[i] = is_open


func _down(i: int) -> Vector3:
	return _cook.global_transform * (DOWN * Vector3(-1.0 if i == 0 else 1.0, 1, 1))


func _looks_away() -> bool:
	var goal: Vector3 = _station.global_position if _station != null else _at
	var way := (goal - _cook.global_position) * Vector3(1, 0, 1)
	return way.length() > 0.5 and -_cook.global_basis.z.dot(way.normalized()) < TURNED


## How far back a friend's cook stands to push: the whole stick is between the two.
func pushes_from() -> float:
	return clampf(PUSH_STOPS - ((_at - _cook.global_position) * Vector3(1, 0, 1)).length(), 0.0, 0.45)


## How they step to the cook they push, in the world, until the brush is on them.
func lunge() -> Vector3:
	var way := (_at - _cook.global_position) * Vector3(1, 0, 1)
	return way.normalized() * PUSH_STEP if what == "push" and t < TOOLS.push * PUSH_HITS and way.length() > PUSH_STOPS else Vector3.ZERO

extends RefCounted
## What a cook's hands do once something was used: they go to the handle, the knob or the knife, stay on it
## while it moves, then come back, with what they took. The host says who did what (hands.gd); each
## station says where its handles are (station.gd, `work`) and where things go (`lands`). The same for the local cook and for friends.

const DOWN := Vector3(0.3, 0.72, -0.14)  # from the cook's feet: a hand with nothing to do
const QUICK := 11.0  # how fast hands go where they have to be
const HOLDS := 90.0  # …and once they are there: they stay on what moves
const GOES := 0.42  # seconds to bring something where it goes, or to reach what is taken…
const BRINGS := 0.42  # …to have it back in front of oneself…
const BACK := 0.36  # …and for empty hands to come back
const CHANGES := 0.2  # from one thing to hold to another
const HOVERS := 0.05  # how far above its place something is before it is put down
const PULLS := 0.18
const SIDESTEP := 0.24  # a friend's cook goes this far aside with what they carry
const LETS := 0.2  # seconds to put it down
const NOT_CARRIED := ["throw", "give", "sweep", "serve"]
## To serve: seconds until the tool is over the dish, in it, out of it, over the plate, empty, and away.
const SERVES := [0.3, 0.46, 0.62, 0.92, 1.06, 1.36]
const HANDLE := Vector3(0.5, 0.42, 0.76)  # which way its handle goes, seen by the cook
const REACH := 0.5  # seconds in it, for what has no movement of its own
const AHEAD := Vector3(0, 0.98, -0.85)  # where a cook works when nothing says better
const LEANS_BACK := 0.28  # one's own eyes, to see the knob a wrench turns: they stay over the feet
const UP_FIRST := 0.35  # of the way, over the side of something deep
const LEFT_IT := 0.55  # who goes this far stops working…
const TURNED := 0.15  # …and so does who looks elsewhere
const HIGHEST := 0.16  # of its own height, over how far it is
const CLOSE := 0.45  # one's own eyes come this near the work
const EASY := 0.26  # hands go this much higher without it
const HIGH_UP := 1.2
const LOOKS_UP := 0.5
const TOES := 0.14
const FOLLOWS := 0.18  # one's own hand goes this much farther with a handle that moves away
const SHOULDER := 0.86  # of a friend's cook on tiptoe: how high…
const APART := 0.2  # …how far from their middle…
const FORWARD := 0.1
const ARM := 0.51  # …and how far from there to their hand
const NEEDS := {"serve": "plate", "fix": "wrench", "heal": "medikit", "sweep": "broom"}  # it stops when they no longer hold that
const TOOLS := {"fix": 1.7, "sweep": 1.0, "nudge": 0.6, "tip": 1.0, "heal": 1.2}  # what is held moves, for so long

var what := ""
var t := 0.0
var open := [false, false]  # hands that lie flat, or are about to take something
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
var _toes := 0.0
var _step := 0.0
var _there := [0.0, 0.0]  # for how long each hand has been where it goes
var had = null  # what is put down: it stays in their hands until it is there
var serves := ""  # the food that goes on the plate…
var plate = null  # …as it was without it
var _carries := false
var _door := 0.0  # seconds to open what it goes in, or comes out of
var _does := 0.0  # seconds to put it down, or pour it
var _far := 0.0
var _over := false  # hands go over a side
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
	had = puts if not what in NOT_CARRIED else null
	_carries = takes() or had != null
	if _carries and _station != null:
		_door = _station.door_time()
		_does = _station.lets_go(had.t if had != null else "")
	elif had != null:
		_does = LETS


# --- For the stations ---

## Seconds since it began, once `since` is over.
func after(since: float) -> float:
	return t - since


## Both hands around a place in the world, on the left and right of the cook; flat when `closed` is false.
func both(point: Vector3, apart := 0.15, closed := false) -> Array:
	var aside := _cook.global_basis.x * apart
	return [[point - aside, Vector3.UP, not closed], [point + aside, Vector3.UP, not closed]]


## Only the right hand, around a thing that lies along `thumb`.
func right(point: Vector3, thumb := Vector3.UP, closed := true) -> Array:
	return [null, [point, thumb, not closed]]


## A place in front of the cook.
func ahead() -> Vector3:
	return _cook.global_transform * AHEAD


func aside() -> Vector3:
	return _cook.global_basis.x


## What the host said, or zero.
func place() -> Vector3:
	return _at


func takes() -> bool:
	return what.begins_with("take")


func is_one_handed() -> bool:
	return what.ends_with("_one")


# --- For the cook ---

## False once it is over.
func step(delta: float) -> bool:
	t += delta
	_delta = delta
	if _carries:
		return _step_carrying(delta)
	if TOOLS.has(what):
		lean = sin(PI * clampf(t / TOOLS[what], 0.0, 1.0)) if what != "fix" else _stays(t / TOOLS[what])
		return t < TOOLS[what]
	if what == "serve":
		lean = move_toward(lean, 1.0 if t < SERVES[3] else 0.0, delta * 4.0)
		return t < SERVES[5] and not _left()
	if _left():
		return false
	var hands := _hands()
	if hands.is_empty():
		return false
	lean = move_toward(lean, 1.0, delta * 6.0)
	_seen = hands.map(func(hand): return hand != null)
	for i in 2:
		var goal: Array = hands[i] if hands[i] != null else [_down(i), -_cook.global_basis.z, true]
		_there[i] = _there[i] + delta if _places[i].distance_to(goal[0]) < (0.07 if _there[i] < 0.1 else 0.3) else maxf(0.0, _there[i] - delta * 3.0)
		var soon := 1.0 - exp(-lerpf(QUICK, HOLDS, smoothstep(0.0, 0.12, _there[i])) * delta)
		_goals[i] = goal[0]
		_places[i] = _places[i].lerp(goal[0], soon)
		_thumbs[i] = _thumbs[i].lerp(goal[1], soon).normalized() if _thumbs[i].dot(goal[1]) > -0.95 else goal[1]
		open[i] = goal[2]
	return true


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
	return clampf(_step, -0.25, _station.steps_most() if _station != null else 0.4) * (pow(lean, 4.0) if _over else lean) if not moves_tool() else 0.0


func bends_most() -> float:
	return _station.bends_most() if _station != null else 0.16


## How far aside a friend's cook goes, to stay in front of what they do.
func steps_aside() -> float:
	if not _carries:
		return _station.stands_aside(self) * lean if _station != null and view == null else 0.0
	var middle := (_cook.to_local(_goals[0]).x + _cook.to_local(_goals[1]).x) / 2.0
	return clampf(middle, -SIDESTEP, SIDESTEP) * lean if _seen == [true, true] else 0.0


## Is what they hold out of the way of their belly, over what is in front?
func holds_out() -> bool:
	return _carries and t > _door + 0.12


## How much higher a friend's cook stands on their toes, for hands that go high.
func on_toes(delta: float) -> float:
	if has_hands() and true in _seen:
		var high := 0.0
		for i in 2:
			if _seen[i]:
				high = maxf(high, _cook.to_local(_goals[i]).y)
		_toes = lerpf(_toes, clampf(high - SHOULDER - EASY, 0.0, TOES), 1.0 - exp(-14.0 * delta))
	return _toes * lean


## A knob higher than their eyes: they look at it, and get closer.
func looks_up() -> float:
	return LOOKS_UP if not _carries and has_hands() and range(2).any(func(i): return _seen[i] and _cook.to_local(_goals[i]).y > HIGH_UP) else 0.0


## Is it only what they hold that moves, and not the cook?
func moves_tool() -> bool:
	return TOOLS.has(what) and what != "fix"


## Does what they hold have to stay in reach?
func keeps_hold() -> bool:
	return holds_on() or what in ["fix", "heal", "sweep"]


## Do hands go somewhere without what they hold?
func has_hands() -> bool:
	return _carries or not TOOLS.has(what)


## In the world, no farther than `far` from `eye`: seen from there, it is the same place. `grips`: where
## what they hold is held.
func places(eye: Vector3, far: float, grips: Array) -> Array:
	if _carries or what == "serve":
		return _places
	return grips if TOOLS.has(what) else _places.map(func(place): return _near(place, eye, far + (FOLLOWS if view != null else 0.0)))


## As seen from `eye`, but near it, and for one's own eyes never higher than the middle of the view, or arms look long.
func _near(place: Vector3, eye: Vector3, far: float) -> Vector3:
	place = eye + (place - eye).limit_length(far)
	if view == null:
		return place
	var seen := view.to_local(place)
	seen.y = minf(seen.y, (0.08 if takes() else HIGHEST) * absf(seen.z))
	return view.to_global(seen)


## The way the right forearm lies, in the world; zero = as it likes.
func along() -> Vector3:
	return _station.arm_along(self) if _station != null and lean > 0.0 else Vector3.ZERO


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
	_far = far if _far == 0.0 else lerpf(_far, far, minf(1.0, _delta * (6.0 if _carries else 1.5)))  # eyes don't go back and forth with a tool
	return clampf(_far, 0.0, 0.45 if _carries or _station == null else _station.leans_most()) * lean


func thumbs() -> Array:
	return _thumbs


## What is held comes from where it was taken, or does its work.
func move_item(item: Node3D, eye: Vector3, far: float) -> void:
	if _carries:
		_carry(item, eye, far)
		return
	if what == "serve":
		_serve(item, eye, far)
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
		"sweep":  # there and back again, around their hands
			var held: Array = item.grips()
			var middle: Vector3 = held[0].lerp(held[1], 0.5)
			item.rotation.y += 0.3 * sin(beat * TAU * 1.5)
			held = item.grips()
			item.global_position += middle - held[0].lerp(held[1], 0.5) + _cook.global_basis.x * 0.05 * sin(beat * TAU * 1.5)
		"tip":  # what lies on it slides off
			item.global_position = item.global_position.lerp(there + Vector3(0, 0.12, 0), 0.5 * lean)
			item.rotation.x -= 0.9 * lean
		_:
			item.global_position = item.global_position.lerp(there, 0.45 * lean)


## 0 to 1: there for most of the time, and slowly there and back.
static func _stays(beat: float) -> float:
	return smoothstep(0.0, 0.22, beat) * (1.0 - smoothstep(0.8, 1.0, beat))


# --- Carrying: from their hands to its place, or back ---

## Is what they put down still in their hands?
func holds_on() -> bool:
	return _carries and had != null and t < _door + GOES + _does


## Is what they take still where it was?
func reaches_for_it() -> bool:
	return _carries and had == null and t < _door + GOES


func is_at(point: Vector3) -> bool:
	return _station == null and _at.distance_to(point) < 0.05


func _step_carrying(delta: float) -> bool:
	if _left():
		return false
	var there := _door + GOES + (_does if had != null else 0.0)
	lean = move_toward(lean, 1.0 if t < there else 0.0, delta * (4.0 if t < there else 2.6))
	if had == null:
		return t < there + BRINGS
	if t >= there and what != "put" and what != "put_one":  # now they work on it
		_carries = false
		had = null
		t = 0.0
		return true
	return t < there + BACK


## Moves what is held, then both hands: on a door, on what they carry, on their way, or down.
func _carry(item: Node3D, eye: Vector3, far: float) -> void:
	var rest := item.global_transform
	var size := rest.basis.get_scale()
	var to: Vector3 = _station.lands(self, item) if _station != null else _at + Vector3(0, item.low() * size.y, 0)
	var grows: float = _station.grows(item.what()) if _station != null else 1.0
	if grows > 0.0:
		to.y += item.low() * (grows - size.y)
	var was := to
	_over = view == null and _station != null and _station.rim() > 0.0
	if _over:  # short arms go over the side, not through it
		to.y = maxf(to.y, _station.global_position.y + _station.rim())
	var there := Transform3D(Basis(Vector3.UP, _cook.global_rotation.y).scaled(size), _near(to, eye, far))
	var gone := (t - _door) / GOES if had != null else 1.0 - (t - _door - GOES) / BRINGS
	gone = smoothstep(0.0, 1.0, clampf(gone, 0.0, 1.0))
	if grows > 0.0:  # as big as what is there, for eyes that see it from there
		var closer := there.origin.distance_to(eye) / maxf(0.1, to.distance_to(eye)) if view != null else 1.0
		size *= lerpf(1.0, grows / size.x * closer, gone)
	var work := clampf((t - _door - GOES) / maxf(_does, 0.01), 0.0, 1.0) if had != null else 0.0
	var turned := Basis(rest.basis.get_rotation_quaternion().slerp(there.basis.get_rotation_quaternion(), gone)).scaled(size)
	item.visible = not reaches_for_it()
	var at := rest.origin.lerp(there.origin + Vector3(0, HOVERS * (1.0 - smoothstep(0.0, 1.0, work)) if had != null else 0.0, 0), gone) + Vector3(0, 0.04 * sin(gone * PI), 0)
	if _over:
		at.y = lerpf(rest.origin.y, there.origin.y, smoothstep(0.0, UP_FIRST, gone))
	item.global_transform = Transform3D(turned, at)
	var busy := [null, null]
	if _station != null and holds_on() and gone >= 1.0:
		busy = _station.gesture(self, item, work)
	if holds_on():  # what is bigger over there looks as big as it will, from their eyes
		_cook.let_go_at = item.global_position if view == null or grows <= 0.0 else to
	var short := gone if had != null or reaches_for_it() else 1.0 - smoothstep(0.0, PULLS, t - _door - GOES)
	var grips: Array = item.grips()
	for i in 2:
		_goals[i] = to if grips.is_empty() or grips[i] == null else grips[i] + (to - there.origin) * short
	var ways: Array = item.thumbs()
	if grips.is_empty():
		grips = [null, null]
	var door: Array = _station._door_hands(self) if t < _door else []
	if door.is_empty():
		door = [null, null]
	for i in 2:
		if door[i] != null and (had == null or i == 1 or grips[i] == null):
			_move_hand(i, &"door", _near(door[i][0], eye, far), door[i][1], door[i][2])
		elif had != null and not holds_on() or had == null and t < _door:
			_move_hand(i, &"down", _down(i), -_cook.global_basis.z, true, BACK)
		elif busy[i] != null:
			_move_hand(i, &"busy", _near(busy[i][0], eye, far), busy[i][1], busy[i][2])
		elif grips[i] != null:
			_move_hand(i, &"item", grips[i], ways[i], t < _door + GOES - 0.08 and had == null, GOES if had == null else CHANGES)
		else:
			_move_hand(i, &"down", _down(i), -_cook.global_basis.z, true, BACK)
	_seen = range(2).map(func(i): return grips[i] != null or door[i] != null)
	if had == null and item.visible and (view == null or grows <= 0.0):  # it slides from where it was to their hands
		item.global_position += (was - there.origin) * short


## Is the food still in the dish, or on the spoon?
func is_on_its_way() -> bool:
	return plate != null and t < SERVES[4] - 0.05


## The left hand keeps the plate, the right one brings food on it with a tool.
func _serve(item: Node3D, eye: Vector3, far: float) -> void:
	var away := _cook.global_transform * Vector3(0.42, 0.62, -0.3)
	var dish := _near(_station.serves_from(_cook.global_position), eye, far)
	var on := item.global_position + Vector3(0, 0.05, 0)
	var above := Vector3(0, 0.1, 0)
	var path := [away, dish + above, dish, dish + above, on + above * 0.7, on, away]
	var k := 0
	while k < SERVES.size() - 1 and t > SERVES[k]:
		k += 1
	var since: float = SERVES[k - 1] if k > 0 else 0.0
	var share := smoothstep(0.0, 1.0, clampf((t - since) / (SERVES[k] - since), 0.0, 1.0))
	var way := _cook.global_basis * HANDLE
	if k == 4:  # it tips the food off
		way += Vector3(0, 0.35 * share, 0)
	item.serve_with(serves, path[k].lerp(path[k + 1], share), way, t > SERVES[1] - 0.04 and is_on_its_way())
	var grips: Array = item.grips()
	var thumbs: Array = item.thumbs()
	var hold: Array = item.tool_grip()
	_places = [grips[0], hold[0]]
	_thumbs = [thumbs[0], hold[1]]
	_goals = _places.duplicate()
	open = [false, false]
	_seen = [false, true]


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
	if _over and share < 1.0:  # up, then ahead; back, then down
		_places[i].y = lerpf(from.y, place.y, smoothstep(0.0, UP_FIRST, share) if place.y > from.y else smoothstep(1.0 - UP_FIRST, 1.0, share))
	_thumbs[i] = _thumbs[i].slerp(thumb.normalized(), minf(1.0, 14.0 * _delta)).normalized() if share < 1.0 and absf(_thumbs[i].dot(thumb)) < 0.95 and _thumbs[i].is_normalized() else thumb
	open[i] = is_open


func _down(i: int) -> Vector3:
	return _cook.global_transform * (DOWN * Vector3(-1.0 if i == 0 else 1.0, 1, 1))


func _looks_away() -> bool:
	var goal: Vector3 = _station.global_position if _station != null else _at
	var way := (goal - _cook.global_position) * Vector3(1, 0, 1)
	return way.length() > 0.5 and -_cook.global_basis.z.dot(way.normalized()) < TURNED


## Where each hand has to be now: [place, where its thumb points, is it open?], or null for one that stays down; [] = done.
func _hands() -> Array:
	if _station != null:
		return _station.work(self)
	match what:
		"calm":  # on both shoulders
			return both(_at + Vector3(0, 0.86, 0), 0.16) if t < 0.6 else []
		"throw":
			return both(_cook.global_transform * Vector3(0, 1.3, -0.75), 0.15) if t < 0.2 else []
		"give":
			return both(_at + Vector3(0, 0.95, 0)) if t < REACH else []
	return (right(_at + Vector3(0, 0.05, 0)) if is_one_handed() else both(_at + Vector3(0, 0.05, 0))) if t < REACH else []

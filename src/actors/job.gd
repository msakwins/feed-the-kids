extends RefCounted
## What a cook's hands do once something was used: they go to the handle, the knob or the knife, stay on it
## while it moves, then come back, with what they took. The host says who did what (hands.gd); each
## station says where its handles are (station.gd, `work`). The same for the local cook and for friends.

const DOWN := Vector3(0.3, 0.72, -0.14)  # from the cook's feet: a hand with nothing to do
const QUICK := 17.0  # how fast hands go where they have to be
const HOLDS := 90.0  # …and once they are there: they stay on what moves
const BRINGS := 0.34  # seconds to bring what was taken
const REACH := 0.34  # seconds in it, for what has no movement of its own
const AHEAD := Vector3(0, 0.98, -0.85)  # where a cook works when nothing says better
const LEFT_IT := 0.55  # who goes this far stops working…
const TURNED := 0.15  # …and so does who looks elsewhere
const HIGHEST := 0.16  # of its own height, over how far it is
const CLOSE := 0.45  # one's own eyes come this near the work
const EASY := 0.26  # hands go this much higher without it
const TOES := 0.14
const SHOULDER := 0.86  # of a friend's cook on tiptoe: how high…
const APART := 0.2  # …how far from their middle…
const FORWARD := 0.1
const ARM := 0.51  # …and how far from there to their hand
const TOOLS := {"fix": 0.55, "sweep": 0.75, "nudge": 0.4, "tip": 0.7, "heal": 0.7}  # what is held moves, for so long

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
var _brought := 0.0  # 0 = still there, 1 = in the cook's hands


## `news`: [number, what, station or "", place], see hands.gd. `held`: where the hands are now, if they hold something.
func _init(cook: Node3D, news: Array, held: Array, thumbs: Array) -> void:
	_cook = cook
	what = news[1]
	_station = cook.game.stations.get(news[2])
	_at = news[3]
	_began = cook.global_position
	for i in 2:
		var holds: bool = held.size() == 2 and held[i] != null
		_places.append(held[i] if holds else _down(i))
		_thumbs.append(thumbs[i] if holds else -_cook.global_basis.z)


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
	if TOOLS.has(what):
		lean = sin(PI * clampf(t / TOOLS[what], 0.0, 1.0))
		return t < TOOLS[what]
	if _cook.global_position.distance_to(_began) > LEFT_IT or t > 0.25 and _looks_away():
		_brought = 1.0
		return false
	var hands := _hands()
	if hands.is_empty():
		_brought = move_toward(_brought, 1.0, delta / BRINGS)
		lean = 1.0 - _brought
		return takes() and _brought < 1.0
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


## Is what was taken still where it was?
func hides_item() -> bool:
	return takes() and _brought == 0.0


## How much closer a friend's cook comes (less than 0: farther), whose arms are short: as far as they
## reach at that height, and no closer, or their head would be in it.
func steps_in() -> float:
	if has_hands() and true in _seen:
		_step = -1.0
		for i in 2:
			if _seen[i]:
				var goal := _cook.to_local(_goals[i])
				var up := goal.y - SHOULDER
				var aside := maxf(0.0, absf(goal.x) - APART)
				_step = maxf(_step, -goal.z - clampf(FORWARD + sqrt(maxf(0.04, ARM * ARM - up * up - aside * aside)), 0.32 if aside > 0.1 else 0.38, 0.46))
	return clampf(_step, -0.25, 0.4) * lean if not TOOLS.has(what) else 0.0


## How much higher a friend's cook stands on their toes, for hands that go high.
func on_toes(delta: float) -> float:
	if has_hands() and true in _seen:
		var high := 0.0
		for i in 2:
			if _seen[i]:
				high = maxf(high, _cook.to_local(_goals[i]).y)
		_toes = lerpf(_toes, clampf(high - SHOULDER - EASY, 0.0, TOES), 1.0 - exp(-14.0 * delta))
	return _toes * lean


func moves_tool() -> bool:
	return TOOLS.has(what)


## Do hands go somewhere without what they hold?
func has_hands() -> bool:
	return not TOOLS.has(what) and _brought == 0.0


## In the world, no farther than `far` from `eye`: seen from there, it is the same place. `grips`: where
## what they hold is held, and where hands end when they bring it.
func places(eye: Vector3, far: float, grips: Array) -> Array:
	if TOOLS.has(what):
		return grips
	var near := _places.map(func(place): return _near(place, eye, far))
	if _brought == 0.0 or grips.is_empty():
		return near
	var share := smoothstep(0.0, 0.7, _brought)
	return range(2).map(func(i): return near[i].lerp(grips[i], share) if grips[i] != null else null)


## As seen from `eye`, but near it, and for one's own eyes never higher than the middle of the view, or arms look long.
func _near(place: Vector3, eye: Vector3, far: float) -> Vector3:
	place = eye + (place - eye).limit_length(far)
	if view == null:
		return place
	var seen := view.to_local(place)
	seen.y = minf(seen.y, (-0.05 if takes() else HIGHEST) * absf(seen.z))
	return view.to_global(seen)


## How far one's own eyes go forward to have the work close, or arms look long.
func leans_in() -> float:
	if not has_hands() or not true in _seen:
		return 0.0
	var far := 0.0
	for i in 2:
		if _seen[i]:
			far = maxf(far, -_cook.to_local(_goals[i]).z - CLOSE)
	return clampf(far, 0.0, 0.45) * lean


func thumbs() -> Array:
	return _thumbs


## What is held comes from where it was taken, or does its work.
func move_item(item: Node3D, eye: Vector3, far: float) -> void:
	item.visible = not hides_item()
	if takes():
		var from: Vector3 = (_places[0] + _places[1]) / 2.0 if not is_one_handed() else _places[1]
		var share := smoothstep(0.0, 1.0, _brought)
		item.global_position = _near(from, eye, far).lerp(item.global_position, share)
		return
	if not TOOLS.has(what):
		return
	var there: Vector3 = _at if _station == null else _station.tool_at(what)
	there = eye + (there - eye).limit_length(far)
	var beat := t / float(TOOLS[what])
	match what:
		"fix":  # two turns
			item.global_position = item.global_position.lerp(there, 0.75 * lean)
			item.rotation.z += 0.75 * sin(beat * TAU * 2.0) * lean
		"sweep":  # there and back again
			item.position += item.transform.basis.x.normalized() * 0.2 * sin(beat * TAU * 1.5)
			item.rotation.y += 0.28 * sin(beat * TAU * 1.5)
		"tip":  # what lies on it slides off
			item.global_position = item.global_position.lerp(there + Vector3(0, 0.12, 0), 0.5 * lean)
			item.rotation.x -= 0.9 * lean
		_:
			item.global_position = item.global_position.lerp(there, 0.45 * lean)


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

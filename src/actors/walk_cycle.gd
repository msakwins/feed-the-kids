extends RefCounted
## The rhythm of someone's steps, from how fast they really move. It works the
## same for kids, for cooks and for those seen over the network.

const RUNNING := 6.6  # faster than this, steps become a run
const FAST := 8.4  # m/s
const GROUND := Vector2(0.4, 0.16)  # the share of the time a foot is down, very slow and at FAST

var amount := 0.0  # 0 standing, 1 moving: eases in and out
var run := 0.0  # 0 walking, 1 running
var heading := 0.0  # which way they go
var ground := 0.4  # the share of the time a foot is down
## How far a foot goes back while it is down, in metres: with it, steps are as quick as it takes for feet
## not to slide. 0 = always the same stride.
var travel := 0.0
var _stride := 4.5  # how quick the steps are for the speed
var _phase := 0.0
var _speed := 0.0
var _last := Vector3.ZERO


func _init(start: Vector3, stride: float) -> void:
	_last = start
	_stride = stride


## Carried by something else: the steps start again from there.
func stand(position: Vector3) -> void:
	_last = position


func update(position: Vector3, delta: float) -> void:
	var moved := position - _last
	moved.y = 0.0
	_last = position
	_speed = lerpf(_speed, moved.length() / maxf(delta, 0.0001), minf(1.0, 14.0 * delta))
	amount = move_toward(amount, 1.0 if is_walking() else 0.0, delta * 5.0)
	run = move_toward(run, 1.0 if _speed > RUNNING else 0.0, delta * 4.0)
	if travel > 0.0:
		ground = lerpf(GROUND.x, GROUND.y, pow(clampf(_speed / FAST, 0.0, 1.0), 0.6))
		_phase += delta * _speed * ground * TAU / travel
	else:
		_phase += delta * _speed * _stride * (1.0 - 0.2 * run)  # longer steps when running
	if is_walking() and moved.length() > 0.0001:
		heading = atan2(moved.x, moved.z)


## In m/s, smoothed.
func speed() -> float:
	return _speed


func is_walking() -> bool:
	return _speed > 0.3


## Where the steps are, in radians: a full turn is two steps.
func phase() -> float:
	return _phase


## The path of a foot: x = 1 in front to -1 behind, y = how high it is lifted
## (0 to 1), z = how much the toes point up. It stays flat on the ground while the
## body passes over it, then swings back to the front. `side`: -1 or 1. `down`: the share of
## the time it is on the ground; below a half, there is a little flight between two steps.
func foot(side: float, down := 0.5) -> Vector3:
	var u := fposmod(_phase / TAU + (0.0 if side < 0.0 else 0.5), 1.0)
	if u < down:
		var landing := 1.0 - smoothstep(0.0, 0.12, u)
		var leaving := smoothstep(down * 0.68, down, u)
		return Vector3(1.0 - 2.0 * u / down, 0.0, 0.4 * landing - 0.6 * leaving)
	var v := (u - down) / (1.0 - down)
	return Vector3(-cos(v * PI), sin(v * PI), lerpf(-0.6, 0.4, smoothstep(0.1, 0.8, v)))


## A leg from the hip: forward (> 0), then back. `side`: 1 or -1, for each leg.
func swing(side := 1.0) -> float:
	return side * sin(_phase) * lerpf(0.6, 0.95, run) * amount


## The body is highest when one leg passes the other, lowest at each landing…
func bob() -> float:
	return (0.5 + 0.5 * cos(2.0 * _phase)) * lerpf(0.045, 0.08, run) * amount


## …and leans from side to side.
func sway() -> float:
	return sin(_phase) * 0.05 * amount

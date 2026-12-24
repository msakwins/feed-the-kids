extends Node3D
## What moves in the aquarium: three fish that swim to and fro, and a few bubbles.

const Shapes = preload("res://src/art/shapes.gd")
const Bits = preload("res://src/stations/bits.gd")

const FAR := 0.3  # how far from the middle they turn back
const ORANGE := Color(0.95, 0.52, 0.2)
const YELLOW := Color(0.95, 0.72, 0.22)
## For each: colour, height, depth, speed, where it starts
const FISH := [[ORANGE, 0.9, 0.08, 0.5, 0.0], [YELLOW, 0.81, -0.03, 0.36, 2.0], [ORANGE, 0.99, 0.02, 0.43, 4.1]]

var _fish: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _clock := 0.0


func _ready() -> void:
	for it: Array in FISH:
		var one := Shapes.pivot(self)
		Shapes.sphere(one, 0.5, 1.0, Vector3.ZERO, it[0], "smooth").scale = Vector3(0.12, 0.075, 0.04)
		var tail := Shapes.pivot(one, Vector3(-0.05, 0, 0))
		Shapes.sphere(tail, 0.5, 1.0, Vector3(-0.025, 0, 0), it[0].darkened(0.1), "smooth").scale = Vector3(0.055, 0.07, 0.015)
		_fish.append(one)
		_tails.append(tail)
	var bubbles := Bits.new(Bits.ball(0.008), Color(0.92, 0.98, 1.0), Vector2(0.03, 0.03), 5, 1.9, 0.17)
	bubbles.position = Vector3(-0.2, 0.7, -0.05)
	add_child(bubbles)
	bubbles.emitting = true


func _process(delta: float) -> void:
	_clock += delta
	for i in _fish.size():
		var it: Array = FISH[i]
		var turn: float = _clock * it[3] + it[4]
		_fish[i].position = Vector3(sin(turn) * FAR, it[1] + 0.018 * sin(_clock * 0.8 + it[4]), it[2])
		_fish[i].rotation.y = PI * smoothstep(0.35, -0.35, cos(turn))  # it turns around at each end
		_tails[i].rotation.y = 0.5 * sin(_clock * 7.0 + i * 2.0)

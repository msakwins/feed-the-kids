extends RefCounted
## What the toilets run out of: paper and soap.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const SOAP := Color(0.93, 0.62, 0.6)


## A roll standing up, with its cardboard and a loose end.
static func roll(parent: Node3D, at: Vector3, turn: float) -> Node3D:
	var one := Shapes.pivot(parent, at)
	one.rotation.y = turn
	var paper := Shapes.lathe(PackedVector2Array([Vector2(0.022, 0.11), Vector2(0.026, 0.115), Vector2(0.054, 0.115), Vector2(0.062, 0.108), Vector2(0.062, 0.007), Vector2(0.055, 0.0), Vector2(0.022, 0.0)]), 48)
	Shapes.part(one, paper, Vector3.ZERO, Palette.COTTON, "fabric")
	var tube := Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.018, 0.03), Vector2(0.018, 0.112), Vector2(0.023, 0.112), Vector2(0.023, 0.0), Vector2(0, 0.0)]), 32)
	Shapes.part(one, tube, Vector3.ZERO, Palette.CARDBOARD.darkened(0.12))
	return one


## A round bottle with a pump, and a drop on its label.
static func bottle(parent: Node3D, at: Vector3) -> Node3D:
	var it := Shapes.pivot(parent, at)
	var side := PackedVector2Array([Vector2(0, 0.176), Vector2(0.021, 0.176), Vector2(0.023, 0.168)])
	for i in 13:  # its shoulder
		var a := PI / 2.0 * i / 12.0
		side.append(Vector2(0.023 + 0.041 * sin(a), 0.112 + 0.05 * cos(a)))
	for i in 7:  # its foot
		var a := PI / 2.0 * i / 6.0
		side.append(Vector2(0.052 + 0.012 * cos(a), 0.012 - 0.012 * sin(a)))
	side.append(Vector2(0, 0.0))
	Shapes.part(it, Shapes.lathe(side, 64), Vector3.ZERO, SOAP, "smooth")
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.205), Vector2(0.021, 0.205), Vector2(0.025, 0.2035), Vector2(0.027, 0.2), Vector2(0.027, 0.174), Vector2(0, 0.174)]), 48), Vector3.ZERO, Palette.COTTON, "smooth")
	Shapes.cylinder(it, 0.008, 0.04, Vector3(0, 0.222, 0), Palette.COTTON, "smooth")
	Shapes.rbox(it, Vector3(0.08, 0.018, 0.034), Vector3(-0.021, 0.246, 0), Palette.COTTON, 0.009, "smooth")
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.104), Vector2(0.0645, 0.104), Vector2(0.0651, 0.1034), Vector2(0.0651, 0.0286), Vector2(0.0645, 0.028), Vector2(0.0, 0.028)]), 64), Vector3.ZERO, Palette.COTTON, "smooth")
	var drop := PackedVector2Array([Vector2(0, 0.028)])
	for i in 25:  # round below, a point on top
		var a := PI * (0.18 + 0.82 * i / 24.0)
		drop.append(Vector2(0.0165 * sin(a), 0.0165 * cos(a) - 0.004))
	Shapes.part(it, Shapes.lathe(drop, 48), Vector3(0, 0.063, 0.0642), SOAP, "smooth").scale.z = 0.3
	return it


## Paper on the floor: a long strip and three balls.
static func litter(parent: Node3D) -> void:
	for at: Vector3 in [Vector3(-0.17, 0.02, 0.12), Vector3(0.2, 0.02, 0.14), Vector3(0.05, 0.02, -0.18)]:
		var ball := Shapes.pivot(parent, at)
		ball.rotation = Vector3(at.x * 9.0, at.z * 7.0, 0)
		Shapes.part(ball, Shapes.lathe(PackedVector2Array([Vector2(0, 0.042), Vector2(0.03, 0.034), Vector2(0.046, 0.004), Vector2(0.034, -0.03), Vector2(0, -0.04)]), 48, 7, 0.16), Vector3.ZERO, Palette.CHINA, "fabric")
	var line := []
	for i in 12:
		var t := i / 11.0
		line.append([Vector3(-0.3 + t * 0.6, 0.002 + 0.018 * absf(sin(t * 9.0)), 0.06 * sin(t * 6.0)), Vector3(0, 0, 0.055), Vector3(0, 0.0025, 0)])
	Shapes.part(parent, Shapes.loft("paper_strip", line, 3, 10), Vector3.ZERO, Palette.CHINA, "fabric")

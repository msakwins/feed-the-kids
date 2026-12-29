extends Node3D
## A water carafe: on each table of the hall, or in a kid's hands.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Config = preload("res://src/game/config.gd")

const TALL := 0.17  # of the water when it is full
const UP := 0.004  # its glass is a little above what it stands on: never at the same height, or they flicker
const FOOT := 0.012  # how thick the bottom is

var _water: MeshInstance3D


func _init() -> void:
	_water = Shapes.cylinder(self, 0.056, TALL, Vector3(0, TALL / 2.0, 0), Color(0.42, 0.7, 0.96, 0.7))
	var glass := Shapes.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.062, 0.0), Vector2(0.071, 0.012), Vector2(0.071, 0.14), Vector2(0.06, 0.18),
		Vector2(0.047, 0.205), Vector2(0.05, 0.235), Vector2(0.056, 0.245)]))
	Shapes.part(self, glass, Vector3(0, UP, 0), Color(0.8, 0.93, 1.0, 0.5))
	Shapes.ring(self, 0.046, 0.058, Vector3(0, 0.243, 0), Palette.BLUE)
	var handle := Shapes.pivot(self, Vector3(0.068, 0, 0))
	for part: Array in [[0.02, 0.185, 0.05, PI / 2.0], [0.045, 0.125, 0.13, 0.0], [0.02, 0.065, 0.05, PI / 2.0]]:  # over, down, back
		var bar := Shapes.rbox(handle, Vector3(0.013, part[2], 0.018), Vector3(part[0], part[1], 0), Palette.BLUE, 0.006)
		bar.rotation.z = part[3]
	show_water(0)


## `n` = glasses left in it.
func show_water(n: int) -> void:
	var share := clampf(n / float(Config.CARAFE), 0.0, 1.0)
	_water.visible = share > 0.0
	_water.scale.y = maxf(share, 0.02)
	_water.position.y = UP + FOOT + TALL * share / 2.0

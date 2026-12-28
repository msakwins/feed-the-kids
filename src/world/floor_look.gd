extends Node3D
## A floor cooks choose while they build: that of the dining hall and that of the playground.
## The material stays the same and its drawing changes, so it does not matter which pieces wear it.

const HALL := [
	{"look": preload("res://src/art/floors/planks.gdshader"), "dots": [Color(0.86, 0.68, 0.47), Color(0.74, 0.55, 0.36)]},
	{"look": preload("res://src/art/floors/squares.gdshader"), "dots": [Color(0.93, 0.88, 0.8), Color(0.86, 0.79, 0.69)]},
	{"look": preload("res://src/art/floors/terracotta.gdshader"), "dots": [Color(0.84, 0.56, 0.42), Color(0.76, 0.47, 0.34)]},
]
const PLAYGROUND := [
	{"look": preload("res://src/art/floors/asphalt.gdshader"), "dots": [Color(0.7, 0.68, 0.66), Color(0.55, 0.68, 0.78)]},
	{"look": preload("res://src/art/floors/sand.gdshader"), "dots": [Color(0.88, 0.77, 0.6), Color(0.56, 0.7, 0.45)]},
	{"look": preload("res://src/art/floors/stones.gdshader"), "dots": [Color(0.88, 0.81, 0.71), Color(0.72, 0.62, 0.5)]},
]
const PIECE := "floor"  # on the body the crosshair meets: the name of its floor

var STYLES: Array
var material := ShaderMaterial.new()


func _init(styles: Array) -> void:
	STYLES = styles
	set_style(0)


func set_style(style: int) -> void:
	material.shader = STYLES[style].look


## The playground: how far it goes, and whether the ground is painted for the roundabout and for the goal.
func show_area(area: Rect2, has_ring: bool, has_goal: bool) -> void:
	material.set_shader_parameter("yard", Vector4(area.position.x, area.position.y, area.end.x, area.end.y))
	material.set_shader_parameter("has_ring", has_ring)
	material.set_shader_parameter("has_goal", has_goal)


func show_snow(is_there: bool) -> void:
	material.set_shader_parameter("snow", 1.0 if is_there else 0.0)

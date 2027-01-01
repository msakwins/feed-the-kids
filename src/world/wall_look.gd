extends Node3D
## The walls of the kitchen or of the dining hall, in a look cooks choose while they build, like a floor (floor_look.gd).
## The material stays the same and its colours change, so it does not matter which walls wear it.

const Shapes = preload("res://src/art/shapes.gd")
const Blocks = preload("res://src/world/blocks.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const Lighting = preload("res://src/world/lighting.gd")
const TILED := preload("res://src/art/kitchen_wall.gdshader")
const DRAWN := preload("res://src/art/hall_wall.gdshader")

# `kind` in kitchen_wall.gdshader
const SQUARES := 0
const BRICKS := 1
const SMALL := 2
const IVORY := Color(0.87, 0.85, 0.8)
const BLUE := Color(0.66, 0.79, 0.86)
## The first one is there from the start. `dots`: the two colours that stand for it.
const KITCHEN := [
	{"kind": SQUARES, "paint": BLUE, "one": IVORY, "two": Color(0.66, 0.8, 0.88), "joint": Color(0.8, 0.782, 0.736), "dots": [BLUE, Color(0.56, 0.72, 0.83)]},
	{"kind": BRICKS, "paint": BLUE, "one": IVORY, "two": Color(0.835, 0.816, 0.768), "joint": Color(0.6, 0.74, 0.82), "dots": [BLUE, Color(0.93, 0.91, 0.87)]},
	{"kind": BRICKS, "paint": Color(0.89, 0.79, 0.54), "one": IVORY, "two": Color(0.835, 0.816, 0.768), "joint": Color(0.82, 0.74, 0.55), "dots": [Color(0.94, 0.83, 0.55), Color(0.93, 0.91, 0.87)]},
	{"kind": BRICKS, "paint": Color(0.88, 0.85, 0.76), "one": Color(0.87, 0.77, 0.52), "two": Color(0.84, 0.73, 0.48), "joint": Color(0.9, 0.86, 0.74), "dots": [Color(0.93, 0.9, 0.8), Color(0.91, 0.79, 0.5)]},
	{"kind": SMALL, "paint": Color(0.9, 0.74, 0.6), "one": IVORY, "two": Color(0.87, 0.62, 0.46), "joint": Color(0.783, 0.765, 0.72), "dots": [Color(0.95, 0.78, 0.63), Color(0.87, 0.62, 0.46)]},
]
## `kind` in hall_wall.gdshader
const HALL := [
	{"kind": 0, "base": Color(0.9, 0.74, 0.5), "band": Color(0.27, 0.49, 0.71), "more": IVORY, "dots": [Color(0.96, 0.8, 0.52), Color(0.27, 0.49, 0.71)]},
	{"kind": 1, "base": Color(0.88, 0.82, 0.71), "band": Color(0.8, 0.56, 0.44), "more": Color(0.87, 0.69, 0.5), "dots": [Color(0.95, 0.89, 0.77), Color(0.88, 0.62, 0.48)]},
	{"kind": 2, "base": Color(0.86, 0.82, 0.74), "band": Color(0.42, 0.57, 0.71), "more": Color(0.92, 0.9, 0.85), "dots": [Color(0.94, 0.9, 0.81), Color(0.46, 0.63, 0.78)]},
	{"kind": 3, "base": Color(0.87, 0.82, 0.72), "band": Color(0.84, 0.66, 0.42), "more": Color(0.8, 0.58, 0.46), "dots": [Color(0.92, 0.72, 0.45), Color(0.88, 0.64, 0.5)]},
	{"kind": 4, "base": Color(0.66, 0.76, 0.83), "band": Color(0.82, 0.64, 0.44), "more": Color(0.87, 0.71, 0.51), "dots": [Color(0.72, 0.83, 0.9), Color(0.86, 0.67, 0.45)]},
	{"kind": 5, "base": Color(0.87, 0.82, 0.73), "band": Color(0.45, 0.6, 0.75), "more": Color(0.88, 0.86, 0.81), "dots": [Color(0.95, 0.92, 0.86), Color(0.55, 0.71, 0.86)]},
]

var STYLES: Array
var piece := ""  # its name in layout.gd
var material := ShaderMaterial.new()


func _init(called: String, look: Shader, styles: Array) -> void:
	piece = called
	STYLES = styles
	material.shader = look
	set_style(0)


func set_style(style: int) -> void:
	for part: String in STYLES[style].keys().filter(func(key): return key != "dots"):
		material.set_shader_parameter(part, STYLES[style][part])


## A wall, or part of one.
func wall(room: Node3D, size: Vector3, pos: Vector3) -> void:
	Blocks.shape(solid(room, pos), size)
	face(room, size, pos)


## What stops a cook, without its shape: the crosshair finds the wall there.
func solid(room: Node3D, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.set_meta(FloorLook.PIECE, piece)
	room.add_child(body)
	return body


## Only what is seen of it.
func face(room: Node3D, size: Vector3, pos: Vector3) -> void:
	var flat := BoxMesh.new()
	flat.size = size
	var it := Shapes.part(room, flat, pos, Color.WHITE)
	it.material_override = material
	if size.x > size.z and absf(pos.z - Lighting.WALL_LINE) < 0.2:
		it.set_meta(Lighting.IS_BETWEEN, true)

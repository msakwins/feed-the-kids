extends Node3D
## A floor cooks choose while they build: that of the dining hall, of the playground, and of each room where they work.
## The material stays the same and its drawing changes, so it does not matter which pieces wear it.

const Shapes = preload("res://src/art/shapes.gd")
const Blocks = preload("res://src/world/blocks.gd")

const WOOD := {"look": preload("res://src/art/floors/planks.gdshader"), "dots": [Color(0.86, 0.68, 0.47), Color(0.74, 0.55, 0.36)]}
const CREAM := {"look": preload("res://src/art/floors/cream_tiles.gdshader"), "dots": [Color(0.93, 0.88, 0.78), Color(0.78, 0.72, 0.62)]}
const CREAM_AND_BLUE := {"look": preload("res://src/art/floors/cream_and_blue.gdshader"), "dots": [Color(0.93, 0.89, 0.8), Color(0.45, 0.68, 0.85)]}
# The first one of each is there from the start.
const KITCHEN := [CREAM, CREAM_AND_BLUE, WOOD]
const STOCK := [CREAM_AND_BLUE, WOOD, CREAM]
const POWER := [WOOD, CREAM, CREAM_AND_BLUE]
const HALL := [
	{"look": preload("res://src/art/floors/wide_planks.gdshader"), "dots": WOOD.dots},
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


## The floor of a room. `piece`: its name in layout.gd.
func lay(room: Node3D, size: Vector3, pos: Vector3, piece: String) -> void:
	var body := Blocks.barrier(room, size, pos)
	body.set_meta(PIECE, piece)
	var flat := BoxMesh.new()
	flat.size = size
	Shapes.part(body, flat, Vector3.ZERO, Color.WHITE).material_override = material


## The playground: how far it goes, and whether the ground is painted for the roundabout and for the goal.
func show_area(area: Rect2, has_ring: bool, has_goal: bool) -> void:
	material.set_shader_parameter("yard", Vector4(area.position.x, area.position.y, area.end.x, area.end.y))
	material.set_shader_parameter("has_ring", has_ring)
	material.set_shader_parameter("has_goal", has_goal)


func show_snow(is_there: bool) -> void:
	material.set_shader_parameter("snow", 1.0 if is_there else 0.0)

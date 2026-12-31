extends Node3D
## A wooden table for four with two benches, glasses and a carafe. Cooks buy more
## of them with their savings and place them (layout.gd).

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Tableware = preload("res://src/art/tableware.gd")
const Config = preload("res://src/game/config.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Woodwork = preload("res://src/art/woodwork.gd")
const Lighting = preload("res://src/world/lighting.gd")
const STYLES := Woodwork.STYLES
const Carafe = preload("res://src/world/carafe.gd")

const TOP := Vector2(1.8, 0.94)
const SIZE := Vector3(TOP.x, 0.75, Config.BENCH_Z * 2.0 + 0.4)  # with its benches
const BENCH_HEIGHT := 0.48

var carafe := Carafe.new()
var _wood: Node3D


func build() -> void:
	var y := Config.TABLE_TOP
	Shapes.shadow(self, Vector2(SIZE.x, SIZE.z), Vector3(0, Blocks.HALL_FLOOR + 0.003, 0), 0.35, 0.3)
	Blocks.barrier(self, Vector3(TOP.x, 0.06, TOP.y), Vector3(0, y - 0.03, 0))
	for x: float in [-TOP.x / 2.0 + 0.17, TOP.x / 2.0 - 0.17]:
		Blocks.barrier(self, Vector3(0.09, 0.68, TOP.y - 0.2), Vector3(x, 0.34, 0))
	for z: float in [-Config.BENCH_Z, Config.BENCH_Z]:
		Blocks.barrier(self, Vector3(TOP.x - 0.2, BENCH_HEIGHT, 0.38), Vector3(0, BENCH_HEIGHT / 2.0, z))
	set_style(0)
	for i in 2:
		var side := i * 2 - 1
		Tableware.glass(self, Vector3((TOP.x / 2.0 - 0.09) * side, y + 0.045, -0.05 * side))
		Tableware.glass(self, Vector3(0.02 * side, y + 0.045, 0.17 * side))
	Shapes.shadow(self, Vector2(0.12, 0.12), Vector3(0, y + 0.002, 0), 0.04, 0.35, true)
	Shapes.cylinder(self, 0.06, 0.03, Vector3(0, y + 0.015, 0), Palette.CHINA)
	carafe.position.y = y
	add_child(carafe)


## One of those in woodwork.gd.
func set_style(style: int) -> void:
	if _wood != null:
		_wood.free()
	_wood = Shapes.pivot(self)
	Woodwork.table(_wood, style, TOP, Config.TABLE_TOP, BENCH_HEIGHT, Config.BENCH_Z)
	Lighting.belongs_to_hall(_wood)

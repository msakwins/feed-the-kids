extends Node3D
## The clean trays at the start of the line, as many as are left.

const Tableware = preload("res://src/art/tableware.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Config = preload("res://src/game/config.gd")

const SIZE := Vector3(0.44, 0.02, 0.3)
const LOOK_EVERY := 0.2

var game: Node
var _trays: Array[Node3D] = []
var _wait := 0.0


func _ready() -> void:
	var ware: Dictionary = Config.WARES.trays
	for i in ware.count + ware.more * ware.levels.size():
		_trays.append(Tableware.tray(Shapes.pivot(self, Vector3(0, i * Tableware.TRAY_STEP, 0)), SIZE, Vector3.ZERO))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOK_EVERY
	var left: int = game.kids.trays_left() if game.service.started else game.layout.how_many("trays")
	for i in _trays.size():
		_trays[i].visible = i < left

extends Node3D
## The changing room, next to the back door: lockers, a bench and a tall mirror (a station).
## The mirror is an opening in the wall: behind it stands the same room the other way
## round, with the cooks who are here. It costs much less than a second camera.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Fittings = preload("res://src/art/fittings.gd")
const Blocks = preload("res://src/world/blocks.gd")
const FloorLook = preload("res://src/world/floor_look.gd")
const Lighting = preload("res://src/world/lighting.gd")
const DeliveryBay = preload("res://src/world/delivery_bay.gd")
const CookBody = preload("res://src/actors/cook_body.gd")
const CookHead = preload("res://src/actors/cook_head.gd")
const WalkCycle = preload("res://src/actors/walk_cycle.gd")

const LEFT := DeliveryBay.LEFT
const RIGHT := -7.31
const FRONT := DeliveryBay.FRONT - 0.3  # along z: the wall of the delivery bay
const BACK := -1.15  # where the mirror is
const MIRROR := Vector2(1.0, 2.0)
const MIRROR_AT := Vector3(-9.75, 1.12, BACK + 0.02)
const LOCKER := Vector3(0.42, 1.85, 0.42)
const LOCKERS := 4  # one for each cook
const LOCKERS_AT := -8.24  # x of their middle
const BENCH := Vector3(1.3, 0.05, 0.32)
const BENCH_AT := Vector3(-9.75, 0.45, FRONT - 0.18)  # across from the mirror
const BEYOND := 1.85  # what the mirror shows through the doorway
const STRIDE := 4.5

var floor_look: FloorLook  # its floor
var game: Node
var _reflection: Node3D
var behind_mirror: Array = []  # what is really there: not seen while the mirror is
var _twins := {}  # peer -> [their body in the mirror, what it wears, its steps]


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = 100  # after the stations: they show themselves when they change
	_furnish(self)
	_walls()
	_doorway()
	_reflection = Shapes.pivot(self, Vector3(0, 0, 2.0 * BACK))
	_reflection.scale.z = -1.0
	_furnish(_reflection)
	_flat(_reflection, Vector3(RIGHT - LEFT, 3, 0.1), Vector3((LEFT + RIGHT) / 2.0, 1.5, FRONT + BEYOND), Palette.HALL_WALL)
	Lighting.lamp(self, Vector3((LEFT + RIGHT) / 2.0, 2.4, (FRONT + BACK) / 2.0), 0.3, 3.8, Lighting.WARM)
	Lighting.lamp(self, Vector3((LEFT + RIGHT) / 2.0, 2.4, 2.0 * BACK - (FRONT + BACK) / 2.0), 0.3, 3.8, Lighting.WARM)


## What is seen both in the room and in the mirror.
func _furnish(room: Node3D) -> void:
	var middle := Vector3((LEFT + RIGHT) / 2.0, 0, (FRONT + BACK) / 2.0)
	var deep := FRONT - BACK + (0.0 if room == self else BEYOND)
	var along := BACK + deep / 2.0
	_flat(room, Vector3(RIGHT - LEFT, 0.02, deep), Vector3(middle.x, 0.01, along), Color.WHITE).material_override = floor_look.material
	_flat(room, Vector3(RIGHT - LEFT, 0.1, deep), Vector3(middle.x, 3.05, along), Palette.CEILING)
	for x: float in [LEFT - 0.05, RIGHT + 0.05]:
		_flat(room, Vector3(0.1, 3, deep), Vector3(x, 1.5, along), Palette.HALL_WALL)
		Shapes.shadow(room, Vector2(0.1, deep - 0.1), Vector3(x + signf(middle.x - x) * 0.1, Blocks.KITCHEN_FLOOR, along), 0.4, 0.3)
	Lighting.ceiling_panel(room, Vector3(middle.x, 2.97, middle.z))
	_lockers(room)
	_bench(room)


func _flat(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var wall := Shapes.part(parent, box, at, color)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return wall


func _lockers(room: Node3D) -> void:
	var row := Shapes.pivot(room, Vector3(LOCKERS_AT, 0, BACK + LOCKER.z / 2.0 + 0.01))
	Shapes.shadow(row, Vector2(LOCKER.x * LOCKERS, LOCKER.z), Vector3(0, Blocks.KITCHEN_FLOOR, 0), 0.25, 0.55)
	var whole := Shapes.pivot(row)
	for i in LOCKERS:
		var at := Vector3((i - (LOCKERS - 1) / 2.0) * (LOCKER.x + 0.01), LOCKER.y / 2.0 + 0.09, 0)
		Shapes.rbox(whole, LOCKER, at, Palette.COUNTER_BLUE, 0.025, "enamel")
		Shapes.rbox(whole, Vector3(LOCKER.x - 0.06, LOCKER.y - 0.08, 0.03), at + Vector3(0, 0, LOCKER.z / 2.0), Palette.COUNTER_BLUE.lightened(0.12), 0.014, "enamel")
		for k in 3:
			Shapes.rbox(whole, Vector3(0.2, 0.02, 0.01), at + Vector3(0, LOCKER.y * 0.36 - k * 0.055, LOCKER.z / 2.0 + 0.014), Palette.COUNTER_BLUE.darkened(0.3), 0.004)
		Shapes.rbox(whole, Vector3(0.028, 0.2, 0.035), at + Vector3(0.13, 0.02, LOCKER.z / 2.0 + 0.025), Palette.CREAM, 0.012, "enamel")
	Shapes.rbox(whole, Vector3(LOCKER.x * LOCKERS, 0.1, LOCKER.z - 0.05), Vector3(0, 0.06, 0), Palette.DARK, 0.01)
	Shapes.merge(whole, "lockers")
	for x: float in [-0.645, 0.645]:
		var hat := Shapes.pivot(row, Vector3(x, LOCKER.y + 0.05, 0))
		hat.scale = Vector3.ONE * 0.45
		CookHead.toque(hat, Palette.DEEP_BLUE)


func _bench(room: Node3D) -> void:
	var bench := Shapes.pivot(room, Vector3(BENCH_AT.x, 0, BENCH_AT.z))
	Shapes.shadow(bench, Vector2(BENCH.x, BENCH.z), Vector3(0, Blocks.KITCHEN_FLOOR, 0), 0.15, 0.45)
	var whole := Shapes.pivot(bench)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(whole, Vector3(BENCH.x, BENCH.y, BENCH.z / 2.0 - 0.01), Vector3(0, BENCH_AT.y, side * BENCH.z / 4.0), Palette.WOOD, 0.018, "wood")
		Shapes.rbox(whole, Vector3(0.06, BENCH_AT.y - 0.03, BENCH.z - 0.06), Vector3(side * (BENCH.x / 2.0 - 0.14), BENCH_AT.y / 2.0, 0), Palette.WOOD.darkened(0.12), 0.015, "wood")
	Shapes.merge(whole, "changing_bench")


func _walls() -> void:
	var wide := RIGHT - LEFT
	var middle := Vector3((LEFT + RIGHT) / 2.0, 0, (FRONT + BACK) / 2.0)
	Blocks.barrier(self, Vector3(wide, 0.2, FRONT - BACK), middle + Vector3(0, -0.08, 0))
	Blocks.barrier(self, Vector3(wide, 3, 0.3), Vector3(middle.x, 1.5, BACK - 0.15))
	Blocks.barrier(self, Vector3(0.3, 3, FRONT - BACK + 0.3), Vector3(LEFT - 0.15, 1.5, middle.z))
	Blocks.barrier(self, Vector3(LOCKER.x * LOCKERS, LOCKER.y + 0.1, LOCKER.z), Vector3(LOCKERS_AT, LOCKER.y / 2.0 + 0.05, BACK + LOCKER.z / 2.0))
	Blocks.barrier(self, Vector3(BENCH.x, BENCH_AT.y, BENCH.z), Vector3(BENCH_AT.x, BENCH_AT.y / 2.0, BENCH_AT.z))
	# The wall around the mirror.
	var from := MIRROR_AT.x - MIRROR.x / 2.0 + 0.03
	var to := MIRROR_AT.x + MIRROR.x / 2.0 - 0.03
	var low := MIRROR_AT.y - MIRROR.y / 2.0 + 0.03
	var high := MIRROR_AT.y + MIRROR.y / 2.0 - 0.03
	for part: Array in [[LEFT, from, 0.0, 3.0], [to, RIGHT, 0.0, 3.0], [from, to, 0.0, low], [from, to, high, 3.0]]:
		_flat(self, Vector3(part[1] - part[0], part[3] - part[2], 0.02), Vector3((part[0] + part[1]) / 2.0, (part[2] + part[3]) / 2.0, BACK), Palette.HALL_WALL)
	Shapes.shadow(self, Vector2(wide - 0.1, 0.1), Vector3(middle.x, Blocks.KITCHEN_FLOOR, BACK + 0.05), 0.4, 0.3)


## A wooden frame, always open, and a cook's hat over it. Over the way from the kitchen to the delivery bay: a truck. The wall is the delivery bay's.
func _doorway() -> void:
	var door := DeliveryBay.CHANGING
	var z := DeliveryBay.FRONT - 0.15
	Blocks.barrier(self, Vector3(door.y, 0.2, 0.34), Vector3(door.x, -0.08, z))
	_flat(self, Vector3(door.y, 0.02, 0.3), Vector3(door.x, 0.01, z), Palette.WOOD)
	for side: float in [-1.0, 1.0]:
		Blocks.look(self, Vector3(0.09, DeliveryBay.DOOR_HEIGHT, 0.36), Vector3(door.x + side * (door.y / 2.0 - 0.04), DeliveryBay.DOOR_HEIGHT / 2.0, z), Palette.WOOD)
	Blocks.look(self, Vector3(door.y, 0.09, 0.36), Vector3(door.x, DeliveryBay.DOOR_HEIGHT, z), Palette.WOOD)
	_sign(Vector3(door.x, 2.74, DeliveryBay.FRONT + 0.015), PI)
	_sign(Vector3(-6.985, 2.74, DeliveryBay.DOORWAY.x), -PI / 2.0, "deliveries")


func _sign(at: Vector3, turned: float, icon := "cook") -> void:
	var plate := Shapes.pivot(self, at)
	plate.rotation.y = turned
	Shapes.rbox(plate, Vector3(0.34, 0.34, 0.02), Vector3.ZERO, Palette.COUNTER_BLUE, 0.05, "enamel")
	Fittings.picture(plate, icon, Vector3(0, 0, -0.014), 0.27)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	_reflection.visible = eye != null and eye.global_position.x < RIGHT + 0.3 and eye.global_position.z < DeliveryBay.BACK and eye.global_position.z > BACK
	for it: Node3D in behind_mirror:
		it.visible = not _reflection.visible
	if not _reflection.visible:
		return
	var here: Array = game.network.players.keys().filter(func(id): return _is_here(game.network.players[id].global_position))
	for id: int in _twins.keys():
		if not id in here:
			_twins[id][0].queue_free()
			_twins.erase(id)
	for id: int in here:
		_show_twin(id, game.network.players[id], delta)


func _is_here(at: Vector3) -> bool:
	return at.x < RIGHT and at.z < DeliveryBay.FRONT and at.z > BACK


func _show_twin(id: int, cook: Node3D, delta: float) -> void:
	if _twins.has(id) and _twins[id][1] != cook.clothes:
		_twins[id][0].free()
		_twins.erase(id)
	if not _twins.has(id):
		var body := CookBody.new()
		_reflection.add_child(body)
		body.build(cook.clothes)
		_twins[id] = [body, cook.clothes.duplicate(), WalkCycle.new(cook.position, STRIDE)]
		_twins[id][2].travel = CookBody.TRAVEL
	var twin: Array = _twins[id]
	twin[0].position = cook.seen()
	twin[0].rotation.y = cook.rotation.y
	twin[2].update(cook.seen(), delta)
	twin[0].animate(delta, twin[2], 0.0, cook.height())

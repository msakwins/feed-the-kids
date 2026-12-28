extends "res://src/playground/toy.gd"
## The wooden tower with its toboggan: up the ladder, then down. Up to four cooks follow each other.

const LOG := Color(0.72, 0.52, 0.34)
const DECK := 1.35
const LADDER := Vector2(1.25, 0.7)  # its foot and its top, from the middle
const BED := [Vector2(0.62, DECK + 0.05), Vector2(0.9, DECK + 0.02), Vector2(1.25, DECK - 0.23), Vector2(2.25, 0.42), Vector2(2.6, 0.24), Vector2(3.05, 0.2)]  # how far, how high
## The way of a cook: where their feet are, and when, in seconds.
const WAY := [[Vector3(1.62, 0.0, 0), 0.0], [Vector3(1.32, 0.35, 0), 0.4], [Vector3(1.02, DECK - 0.1, 0), 1.5], [Vector3(0.55, DECK + 0.07, 0), 1.9], [Vector3(0, DECK + 0.07, 0.35), 2.4],
	[Vector3(0, DECK + 0.1, 0.75), 2.7], [Vector3(0, DECK - 0.18, 1.25), 3.0], [Vector3(0, 0.47, 2.25), 3.45], [Vector3(0, 0.29, 2.6), 3.65], [Vector3(0, 0.24, 3.05), 4.0]]
const SITS_FROM := 0.5  # this far along, they sit
const DOWN := 2.4  # seconds before the slide
const TURNS := 5.0

var _since := 0.0


func _init() -> void:
	holds = 4
	words = "grimper"


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	_block(Vector3(0.75, 1.3, 2.4), Vector3(0, 0.65, 1.9))


func _build_toy(on: Node3D) -> void:
	Shapes.shadow(on, Vector2(1.6, 1.6), Vector3(0, 0.035, 0), 0.25)
	for x: float in [-0.65, 0.65]:
		for z: float in [-0.65, 0.65]:
			Shapes.rod(on, Vector3(x, 0, z), Vector3(x, 3.25, z), 0.085, LOG)
	Shapes.rbox(on, Vector3(1.42, 0.1, 1.42), Vector3(0, DECK, 0), Palette.WOOD, 0.03, "wood")
	for side: Array in [[Vector3(-0.65, 0, 0), 0.0], [Vector3(0, 0, -0.65), PI / 2.0]]:
		var rail := Shapes.pivot(on, side[0])
		rail.rotation.y = side[1]
		for i in 5:
			Shapes.rod(rail, Vector3(0, DECK + 0.05, -0.46 + i * 0.23), Vector3(0, DECK + 0.68, -0.46 + i * 0.23), 0.045, LOG.lightened(0.08))
	var roof := Shapes.part(on, Shapes.lathe(PackedVector2Array([Vector2(0, 0.78), Vector2(0.06, 0.76), Vector2(1.16, 0.05), Vector2(1.18, 0.0), Vector2(1.12, -0.02), Vector2(0, -0.02)]), 4), Vector3(0, 3.2, 0), Palette.GREEN.darkened(0.15), "smooth")
	roof.rotation.y = PI / 4.0
	for z: float in [-0.27, 0.27]:
		Shapes.rod(on, Vector3(LADDER.x, 0, z), Vector3(LADDER.y, DECK + 0.75, z), 0.036, LOG)
	for i in 5:
		var up := (i + 1) / 6.0 * 0.72
		var x := lerpf(LADDER.x, LADDER.y, up)
		Shapes.rod(on, Vector3(x, up * (DECK + 0.75), -0.27), Vector3(x, up * (DECK + 0.75), 0.27), 0.028, LOG.lightened(0.1))
	_build_bed(on)


func _build_bed(on: Node3D) -> void:
	for i in BED.size() - 1:
		var a: Vector2 = BED[i]
		var b: Vector2 = BED[i + 1]
		var mid := (a + b) / 2.0
		var tilt := -atan2(b.y - a.y, b.x - a.x)
		Shapes.rbox(on, Vector3(0.6, 0.05, a.distance_to(b) + 0.03), Vector3(0, mid.y, mid.x), Palette.YELLOW, 0.02, "smooth").rotation.x = tilt
		for x: float in [-0.31, 0.31]:
			Shapes.rod(on, Vector3(x, a.y + 0.1, a.x), Vector3(x, b.y + 0.1, b.x), 0.045, Palette.YELLOW)
			Shapes.sphere(on, 0.045, 0.09, Vector3(x, b.y + 0.1, b.x), Palette.YELLOW, "smooth")
			Shapes.rbox(on, Vector3(0.04, 0.12, a.distance_to(b)), Vector3(x, mid.y + 0.05, mid.x), Palette.YELLOW, 0.01, "smooth").rotation.x = tilt
	for x: float in [-0.26, 0.26]:
		Shapes.rod(on, Vector3(x, 0, 2.85), Vector3(x, 0.2, 2.85), 0.03, Palette.STEEL)
	Shapes.shadow(on, Vector2(0.7, 2.2), Vector3(0, 0.036, 1.9), 0.2)


func begin(_cook: Node3D) -> void:
	_since = 0.0


func carry(cook: Node3D, delta: float, _way: Vector2) -> bool:
	_since += delta
	var to: Vector3 = WAY.back()[0]
	for i in WAY.size() - 1:
		if _since < WAY[i + 1][1]:
			to = (WAY[i][0] as Vector3).lerp(WAY[i + 1][0], inverse_lerp(WAY[i][1], WAY[i + 1][1], _since))
			break
	cook.position = look.to_global(to)
	if _since < DOWN + 0.3:  # they face the ladder, then the way down; after that they look where they want
		cook.rotation.y = lerp_angle(cook.rotation.y, global_rotation.y + (PI / 2.0 if _since < 1.6 else PI), 1.0 - exp(-TURNS * delta))
	return _since < WAY.back()[1]


func way_off(cook: Node3D) -> Vector3:
	if _since >= DOWN:
		return look.to_global(Vector3(0, 0.05, 3.55))
	return look.to_global(Vector3(1.7, 0.05, 0)) if cook.position.y < DECK + 0.3 else cook.position


func pose_at(place: Vector3) -> int:
	return SEAT if look.to_local(place).z > SITS_FROM else FEET


## Toward the ladder, then leaning back on the way down.
func facing(cook: Node3D) -> Variant:
	var at := look.to_local(cook.global_position)
	if at.x > 0.8:
		return Quaternion(Vector3.UP, global_rotation.y + PI / 2.0)
	return Quaternion(Vector3.UP, global_rotation.y + PI) * Quaternion(Vector3.RIGHT, 0.3 * smoothstep(0.9, 1.3, at.z) * (1.0 - smoothstep(2.3, 2.7, at.z))) if at.z > 0.2 else null


## On the ladder.
func grips(cook: Node3D) -> Array:
	var at := look.to_local(cook.global_position)
	if at.x < 0.8 or at.y > DECK - 0.05:
		return []
	var high := minf(at.y + 0.85, DECK + 0.7)
	var x := lerpf(LADDER.x, LADDER.y, high / (DECK + 0.75))
	return [look.to_global(Vector3(x, high, 0.25)), look.to_global(Vector3(x, high + 0.08, -0.25))]

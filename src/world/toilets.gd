extends Node3D
## The kids' toilets, behind the right wall of the dining hall, next to the stock room: two cabins, and a cupboard with
## two sinks. After their meal, some kids go there (kids.gd). The paper, the soap and the shelves with more of both are stations.
## Built along x from the way in, at x = 0 and to the left; canteen.gd turns it round and moves it with the wall.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Textures = preload("res://src/art/textures.gd")
const Decor = preload("res://src/art/decor.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")
const RoundMirrors = preload("res://src/world/round_mirrors.gd")
const Washroom = preload("res://src/art/washroom.gd")

const AT_Z := -8.4  # in the canteen: next to the playground
const NEAR := -0.3
const FAR := -6.2
const FRONT := 0.0
const BACK := 4.3
const CEILING := 2.93
const DOOR := Vector2(1.05, 1.5)  # middle and width, along z
const WAY_IN := Vector2(AT_Z - DOOR.x - DOOR.y / 2.0, AT_Z - DOOR.x + DOOR.y / 2.0)  # the same in the canteen, from z to z
const DOOR_HIGH := 2.45
const SIGN := 0.03  # z of the sign, beside the door
const TILES := 1.14  # how high
const CABIN := 1.66
const CABINS := FAR + 1.8  # x of their doors
const DOOR_WIDE := 1.6
const STANDS := 0.72  # how far a kid is behind the door: the peak of a cap stays inside
const BESIDE := 0.01  # they walk a little away from the open door
const TOILET := 1.12  # how big one is
const CABIN_HIGH := 1.96  # over the heads of kids, and over the eyes of cooks
const GAP := 0.1  # under the doors
const OPEN := PI / 2.0
const AHEAD := 1.87  # how far from a cabin kids turn: past its door
const SWINGS := 8.0  # radians a second
const COOK := 0.39  # from the middle of a cook to a door that stops against them…
const STEPS_BACK := 2.6  # …and how fast they step back from one that opens, in metres a second
const COMES := 2.13  # how far from its cabin a kid is when its door opens…
const CLEAR := 0.55  # …and how far past it, when it shuts again
const SINKS := -2.0  # x of the cupboard
const APART := 0.45  # each sink, from its middle
const BENCH := -2.1  # x of its middle…
const BENCH_LONG := 1.2  # …and its length: past the door of the first cabin when it is open
const PLANT := Vector3(-3.5, 0, 3.92)
const SHELF := 2.75  # z of the middle of the shelves, next to the way in
## Its stations: where, and which way they face.
const STATIONS := {
	"paper_1": [Vector3(FAR + 0.74, 0.62, CABIN - 0.08), 0.0], "paper_2": [Vector3(FAR + 0.74, 0.62, CABIN * 2.0 - 0.08), 0.0],
	"soap": [Vector3(SINKS, 0.92, BACK - 0.08), 0.0],
	"rolls": [Vector3(NEAR - 0.195, 0.896, SHELF + 0.22), PI / 2.0], "soaps": [Vector3(NEAR - 0.195, 0.847, SHELF - 0.23), PI / 2.0],
}

## What stands on its floor, x and z: the sinks, the bench, the shelves, the plant, the way in, and where kids wash their hands.
const TAKEN := [Rect2(SINKS - 0.93, BACK - 0.54, 1.86, 0.54), Rect2(BENCH - BENCH_LONG / 2.0 - 0.03, 0, BENCH_LONG + 0.06, 0.46), Rect2(NEAR - 0.36, SHELF - 0.5, 0.36, 1.0), Rect2(-3.75, 3.67, 0.5, 0.5), Rect2(-0.87, 0.3, 0.87, 1.5), Rect2(SINKS - 0.9, BACK - 1.1, 1.8, 0.6)]

var game: Node
var _doors: Array[Node3D] = []
var _was_in: Array[int] = [0, 0]  # the last kid who was in each: the other door stays shut when they pass by
var _keeps_out: Array[StaticBody3D] = []  # in front of each door: the hats of cooks stay out of it while a kid is inside


const FLOOR_TILES := [Color(0.86, 0.77, 0.64), Color(0.79, 0.69, 0.55)]  # painted beforehand: tools/bake_textures.gd
const WALL_TILES := [Color(0.97, 0.95, 0.9), Color(0.94, 0.915, 0.86)]


## See dining_hall.gd.
func parts() -> Array[Callable]:
	return [_shell, _make_solid, _cabin.bind(FRONT + 0.02), _cabin.bind(FRONT + 0.02 + CABIN), _furnish, _trough, _shelf, _decorate]


func _decorate() -> void:
	var drawings := Shapes.pivot(self, Vector3(NEAR - 0.03, 1.72, SHELF))
	drawings.rotation.y = -PI / 2.0
	drawings.scale = Vector3.ONE * 0.78
	Decor.build("drawings", drawings)
	var lamps := Shapes.pivot(self, Vector3(-2.2, CEILING, 2.2))
	lamps.rotation.y = PI / 2.0
	lamps.scale = Vector3.ONE * 0.85
	Decor.build("lamps_glass", lamps)
	var plant := Shapes.pivot(self, PLANT + Vector3(0, 0.02, 0))
	plant.scale = Vector3.ONE * 0.85
	Decor.build("ficus", plant)
	Lighting.lamp(self, Vector3(-2.4, 2.3, 2.2), 0.6, 7.5, Lighting.WARM)


func _door(i: int) -> Node3D:
	return game.stations.get("cabin_%d" % (i + 1))


## `right`: x of the wall it is behind.
func place(right: float) -> void:
	transform = Transform3D(Basis(Vector3.UP, PI), Vector3(right, 0, AT_Z))
	for kind: String in STATIONS if game.stations.has("soaps") else {}:
		var home: Array = STATIONS[kind]
		game.stations[kind].transform = transform * Transform3D(Basis(Vector3.UP, home[1]), home[0])
		game.stations[kind].refresh()


## Is this place in it?
func holds(at: Vector3) -> bool:
	var it := transform.affine_inverse() * at
	return it.x < NEAR / 2.0 and it.x > FAR and it.z > FRONT and it.z < BACK


## Its floor, x and z.
func floor_area() -> Rect2:
	var from := transform * Vector3(FAR, 0, FRONT)
	var to := transform * Vector3(NEAR, 0, BACK)
	return Rect2(from.x, from.z, to.x - from.x, to.z - from.z).abs()


## Where the doors of the cabins never come.
func is_before_cabins(at: Vector3) -> bool:
	return holds(at) and (transform.affine_inverse() * at).x > CABINS + DOOR_WIDE + 0.2


## In the way in, through the wall of the hall?
func is_way_in(at: Vector3) -> bool:
	var it := transform.affine_inverse() * at
	return it.x >= NEAR / 2.0 and it.x <= 0.05 and absf(it.z - DOOR.x) < DOOR.y / 2.0


## Can something stand on this floor, x and z, away from the furniture, the cabins and the way in?
func has_room_for(area: Rect2) -> bool:
	var from := transform.affine_inverse() * Vector3(area.position.x, 0, area.position.y)
	var to := transform.affine_inverse() * Vector3(area.end.x, 0, area.end.y)
	var it := Rect2(from.x, from.z, to.x - from.x, to.z - from.z).abs()
	return Rect2(CABINS + DOOR_WIDE + 0.15, FRONT, NEAR - CABINS - DOOR_WIDE - 0.15, BACK - FRONT).grow(0.03).encloses(it) and not TAKEN.any(it.intersects)


## Where nothing can stand, in the canteen: the cabins with their open doors, and the rest of `TAKEN`.
func taken() -> Array:
	return ([Rect2(FAR, FRONT, CABINS + DOOR_WIDE + 0.15 - FAR, BACK - FRONT)] + TAKEN).map(func(area):
		var from := transform * Vector3(area.position.x, 0, area.position.y)
		var to := transform * Vector3(area.end.x, 0, area.end.y)
		return Rect2(from.x, from.z, to.x - from.x, to.z - from.z).abs())


## Where the robot waits: in the corner, beside the sinks, and turned toward the cabins.
func robot_place() -> Transform3D:
	return transform * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-0.67, 0, 3.9))


# --- Where kids stand ---

## Where the cleaning robot waits: between the bench and the way in.
func sweeper_place() -> Transform3D:
	return transform * Transform3D(Basis.IDENTITY, Vector3(-1.18, 0, 0.36))


func outside() -> Vector3:
	return transform * Vector3(0.45, 0, DOOR.x)


func inside() -> Vector3:
	return transform * Vector3(-0.75, 0, DOOR.x)


## From the way in to a cabin.
func to_cabin(i: int) -> Array[Vector3]:
	return [transform * Vector3(CABINS + AHEAD, 0, _middle(i) + BESIDE), in_cabin(i)]


## In front of its door, out of the way of it.
func before_cabin(i: int) -> Vector3:
	return to_cabin(i)[0]


func in_cabin(i: int) -> Vector3:
	return transform * Vector3(CABINS - STANDS, 0, _middle(i) + BESIDE)


## From a cabin to the sink across from it.
func to_sink(i: int) -> Array[Vector3]:
	return [transform * Vector3(CABINS + AHEAD, 0, _middle(i) + BESIDE), transform * Vector3(SINKS + APART * (i * 2 - 1), 0, BACK - 0.72)]


## Next to the sinks: something for the floor there.
func by_sink() -> Vector3:
	return transform * Vector3(SINKS + randf_range(-0.55, 0.55), 0, randf_range(2.3, 2.7))


## Past its door: the robot cleans there too.
func by_cabin(i: int) -> Vector3:
	return transform * Vector3(CABINS + DOOR_WIDE + randf_range(0.35, 0.65), 0, _middle(i) + randf_range(0.0, 0.2))


func _middle(i: int) -> float:
	return FRONT + 0.02 + (i + 0.5) * CABIN


func _process(delta: float) -> void:
	for i in _doors.size():
		var door := _door(i)
		if door == null:
			return
		var kid := who_is_in(i)
		if kid != null:
			_was_in[i] = kid.kid_id
			if game.network.is_host():
				door.state = "idle"  # they shut it, and leave it shut
		_keeps_out[i].collision_layer = 1 if kid != null else 0
		_swing(i, OPEN if kid == null and (door.state == "open" or _lets_by(i)) else 0.0, delta)
		door.transform = transform * _doors[i].transform * Transform3D(Basis.IDENTITY, _door_middle())


## Does a kid open it, to go in or to come out?
func _lets_by(i: int) -> bool:
	var home := transform.affine_inverse()
	return game.kids.get_children().any(func(kid):
		var at: Vector3 = home * kid.position
		if kid.state == "to_toilets":
			return at.x < CABINS + COMES and at.x > FAR and absf(at.z - _middle(i)) < CABIN / 2.0
		return kid.state == "to_sink" and kid.kid_id == _was_in[i] and at.z < _middle(i) + CABIN / 2.0 + CLEAR)


## A door never goes through a cook: it stops against them, and who is in the way of one that opens steps back.
func _swing(i: int, to: float, delta: float) -> void:
	var from: float = _doors[i].rotation.y
	if from == to:
		return
	var next := move_toward(from, to, SWINGS * delta)
	for cook: Node3D in game.network.players.values():
		var at: Vector3 = transform.affine_inverse() * cook.position - _doors[i].position
		var far := Vector2(at.x, at.z).length()
		if far > DOOR_WIDE + COOK:
			continue
		var there := atan2(at.x, at.z)
		var half := asin(minf(1.0, COOK / maxf(far, 0.01)))
		if to > from and there > from and there - half < next:
			next = maxf(from, there - half)
			if cook == game.network.local_player:
				cook.move_and_collide(transform.basis * Vector3(STEPS_BACK * delta, 0, 0))
		elif to < from and there < from and there + half > next:
			next = minf(from, there + half)
	_doors[i].rotation.y = next


func _door_middle() -> Vector3:
	return Vector3(0, GAP + (CABIN_HIGH - GAP - 0.05) / 2.0, DOOR_WIDE / 2.0)


## The kid in a cabin, or null. In every game.
func who_is_in(i: int) -> Node3D:
	var there := in_cabin(i)
	for kid in game.kids.get_children():
		if kid.state == "in_toilets" and absf(kid.position.x - there.x) + absf(kid.position.z - there.z) < 0.2:
			return kid
	return null


# --- Its look ---

func _make_solid() -> void:
	var mid := Vector3((NEAR + FAR) / 2.0, 0, (FRONT + BACK) / 2.0)
	Blocks.barrier(self, Vector3(-FAR, 0.2, BACK - FRONT), Vector3(FAR / 2.0, -0.08, mid.z))
	Blocks.barrier(self, Vector3(0.2, 3, BACK - FRONT), Vector3(FAR - 0.075, 1.5, mid.z))
	for z: float in [FRONT - 0.075, BACK + 0.075]:
		Blocks.barrier(self, Vector3(NEAR - FAR, 3, 0.2), Vector3(mid.x, 1.5, z))
	Blocks.barrier(self, Vector3(0.3, 1.2, 0.3), PLANT + Vector3(0, 0.6, 0))
	Blocks.barrier(self, Vector3(BENCH_LONG, 0.4, 0.38), Vector3(BENCH, 0.2, 0.22))


## Square tiles that stay square on any box.
func _tiled(colors: Array, per_metre: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Textures.tiles(colors)
	m.roughness = 0.85
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * per_metre
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _shell() -> void:
	var mid := Vector3((NEAR + FAR) / 2.0, 0, (FRONT + BACK) / 2.0)
	var wide := NEAR - FAR
	var deep := BACK - FRONT
	Blocks.slab(self, Vector3(wide, 0.2, deep), mid + Vector3(0, -0.1, 0), Palette.HALL_FLOOR)
	Blocks.slab(self, Vector3(wide + 0.3, 0.02, deep), mid + Vector3(0.15, 0.01, 0), Color.WHITE).material_override = _tiled(FLOOR_TILES, 1.25)
	Blocks.slab(self, Vector3(wide, 0.2, deep), mid + Vector3(0, CEILING + 0.1, 0), Palette.CEILING).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Blocks.look(self, Vector3(0.1, 3, deep), Vector3(FAR - 0.05, 1.5, mid.z), Palette.HALL_WALL)
	Blocks.look(self, Vector3(wide, 3, 0.1), Vector3(mid.x, 1.5, FRONT - 0.05), Palette.HALL_WALL)
	Blocks.look(self, Vector3(wide, 3, 0.1), Vector3(mid.x, 1.5, BACK + 0.05), Palette.HALL_WALL)
	var white := _tiled(WALL_TILES, 2.6)
	var from_door := DOOR.x + DOOR.y / 2.0 + 0.045
	var to_door := DOOR.x - DOOR.y / 2.0 - 0.045
	for part: Array in [[Vector3(0.05, TILES, deep), Vector3(FAR, 0, mid.z)], [Vector3(wide, TILES, 0.05), Vector3(mid.x, 0, FRONT)], [Vector3(wide, TILES, 0.05), Vector3(mid.x, 0, BACK)],
			[Vector3(0.05, TILES, BACK - from_door), Vector3(NEAR, 0, (BACK + from_door) / 2.0)], [Vector3(0.05, TILES, to_door - FRONT), Vector3(NEAR, 0, (FRONT + to_door) / 2.0)]]:
		var size: Vector3 = part[0]
		var at: Vector3 = part[1]
		Blocks.look(self, size, at + Vector3(0, TILES / 2.0, 0), Color.WHITE).material_override = white
		var more := Vector3(0.035 if size.x < 0.1 else 0.0, 0, 0.035 if size.z < 0.1 else 0.0)
		Shapes.rbox(self, Vector3(size.x, 0.05, size.z) + more, at + Vector3(0, TILES + 0.015, 0), Palette.COUNTER_BLUE, 0.02, "enamel")
		Shapes.rbox(self, Vector3(size.x, 0.09, size.z) + more * 0.6, at + Vector3(0, 0.06, 0), Palette.COUNTER_BLUE, 0.015, "enamel")
	for edge: float in [DOOR.x - DOOR.y / 2.0, DOOR.x + DOOR.y / 2.0]:
		Blocks.look(self, Vector3(0.38, DOOR_HIGH, 0.09), Vector3(-0.15, DOOR_HIGH / 2.0, edge), Palette.WOOD)
	Blocks.look(self, Vector3(0.38, 0.09, DOOR.y + 0.09), Vector3(-0.15, DOOR_HIGH, DOOR.x), Palette.WOOD)
	var plate := Shapes.pivot(self, Vector3(0.015, 1.72, SIGN))
	plate.rotation.y = PI / 2.0
	plate.scale = Vector3.ONE * 0.8
	Shapes.rbox(plate, Vector3(0.34, 0.34, 0.03), Vector3.ZERO, Palette.COUNTER_BLUE, 0.05, "enamel")
	_sign_picture(plate)


## A board with round corners at the top, standing at y = 0. `corners`: radius at the left and at the right.
func _board(key: String, size: Vector2, corners: Vector2, thick: float) -> ArrayMesh:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0)])
	for i in 13:
		var a := PI / 2.0 * i / 12.0
		line.append(Vector2(size.x - corners.y + corners.y * cos(a), size.y - corners.y + corners.y * sin(a)))
	for i in 13:
		var a := PI / 2.0 * i / 12.0
		line.append(Vector2(corners.x - corners.x * sin(a), size.y - corners.x + corners.x * cos(a)))
	return Shapes.slab("wc_%s%s" % [key, size], line, thick, 0.012)


## Two panels, a toilet, and a door. The paper is a station.
func _cabin(z: float) -> void:
	for side: float in [z, z + CABIN]:
		if side > FRONT + 0.1:
			Shapes.part(self, _board("side", Vector2(CABINS - FAR, CABIN_HIGH - GAP - 0.03), Vector2(0.02, 0.03), 0.045), Vector3(FAR, GAP, side), Palette.COTTON, "enamel")
			Shapes.cylinder(self, 0.022, 0.12, Vector3(FAR + 0.25, 0.06, side), Palette.STEEL, "enamel")
			Blocks.barrier(self, Vector3(CABINS - FAR, CABIN_HIGH, 0.06), Vector3((FAR + CABINS) / 2.0, CABIN_HIGH / 2.0, side))
		Shapes.rbox(self, Vector3(0.065, CABIN_HIGH, 0.065), Vector3(CABINS - 0.01, CABIN_HIGH / 2.0, side), Palette.WOOD, 0.02, "wood")
	_doors.append(Shapes.pivot(self, Vector3(CABINS + 0.03, 0, z + 0.03)))
	_keeps_out.append(Blocks.barrier(self, Vector3(0.36, CABIN_HIGH, CABIN), Vector3(CABINS + 0.18, CABIN_HIGH / 2.0, z + CABIN / 2.0)))
	_toilet(Vector3(FAR + 0.05, 0.02, z + CABIN / 2.0))
	Blocks.barrier(self, Vector3(0.67, 0.8, 0.42), Vector3(FAR + 0.39, 0.4, z + CABIN / 2.0))


## What cabin_door.gd shows: its middle is at 0.
func build_door(to: Node3D) -> void:
	var hinge := Shapes.pivot(to, -_door_middle())
	var door := Shapes.part(hinge, _board("door", Vector2(DOOR_WIDE, CABIN_HIGH - GAP - 0.05), Vector2(0.05, 0.22), 0.04), Vector3(0, GAP, 0), Palette.COUNTER_BLUE, "enamel")
	door.rotation.y = -PI / 2.0
	for y: float in [0.32, 1.42]:
		Shapes.cylinder(hinge, 0.018, 0.07, Vector3(0, y, 0.0), Palette.STEEL, "enamel")
	for face: float in [-1.0, 1.0]:
		Shapes.sphere(hinge, 0.024, 0.048, Vector3(face * 0.036, 0.72, DOOR_WIDE - 0.09), Palette.COTTON, "smooth")


func _toilet(at: Vector3) -> void:
	var it := Shapes.pivot(self, at)
	it.scale = Vector3.ONE * TOILET
	Shapes.shadow(it, Vector2(0.3, 0.2), Vector3(0.32, 0.003, 0), 0.14, 0.5, true)
	var bowl := Shapes.lathe(PackedVector2Array([Vector2(0, 0.2), Vector2(0.07, 0.21), Vector2(0.12, 0.28), Vector2(0.135, 0.325), Vector2(0.17, 0.33), Vector2(0.178, 0.315),
		Vector2(0.165, 0.27), Vector2(0.11, 0.17), Vector2(0.1, 0.1), Vector2(0.115, 0.03), Vector2(0.122, 0.0), Vector2(0, 0.0)]), 48)
	var china := Shapes.part(it, bowl, Vector3(0.36, 0, 0), Palette.CHINA, "enamel")
	china.scale = Vector3(1.22, 1, 1)
	Shapes.cylinder(it, 0.095, 0.004, Vector3(0.36, 0.25, 0), Color(0.62, 0.8, 0.9), "enamel").scale.x = 1.2
	var seat := Shapes.lathe(PackedVector2Array([Vector2(0.115, 0.335), Vector2(0.125, 0.35), Vector2(0.16, 0.353), Vector2(0.182, 0.343), Vector2(0.18, 0.332), Vector2(0.12, 0.33), Vector2(0.115, 0.335)]), 48)
	Shapes.part(it, seat, Vector3(0.36, 0, 0), Palette.COUNTER_BLUE, "enamel").scale = Vector3(1.22, 1, 1)
	var disc := PackedVector2Array([Vector2(0, 0.012)])
	for i in 9:
		var a := PI * i / 8.0
		disc.append(Vector2(0.158 + 0.012 * sin(a), 0.012 * cos(a)))
	disc.append(Vector2(0, -0.012))
	var lid := Shapes.part(it, Shapes.lathe(disc, 64), Vector3(0.2, 0.51, 0), Palette.COUNTER_BLUE, "enamel")  # up, against the tank
	lid.basis = Basis(Vector3.BACK, PI / 2.0 + 0.1) * Basis.from_scale(Vector3(1.15, 1, 1))
	Shapes.rbox(it, Vector3(0.16, 0.34, 0.38), Vector3(0.08, 0.5, 0), Palette.CHINA, 0.045, "enamel")
	Shapes.rbox(it, Vector3(0.18, 0.045, 0.4), Vector3(0.08, 0.685, 0), Palette.CHINA, 0.018, "enamel")
	Shapes.cylinder(it, 0.028, 0.02, Vector3(0.08, 0.715, 0), Palette.STEEL, "enamel")
	Shapes.rbox(it, Vector3(0.2, 0.2, 0.17), Vector3(0.1, 0.2, 0), Palette.CHINA, 0.05, "enamel")


## A blue cupboard with an oak top at the height of kids, two white bowls, two taps, two round mirrors.
func _trough() -> void:
	var at := Shapes.pivot(self, Vector3(SINKS, 0, BACK - 0.03))
	Shapes.rbox(at, Vector3(1.7, 0.08, 0.36), Vector3(0, 0.06, -0.2), Palette.DARK, 0.01)
	Shapes.rbox(at, Vector3(1.74, 0.4, 0.42), Vector3(0, 0.3, -0.21), Palette.COUNTER_BLUE, 0.025, "enamel")
	for i in 4:
		Shapes.rbox(at, Vector3(0.395, 0.34, 0.02), Vector3((i - 1.5) * 0.425, 0.3, -0.425), Palette.COUNTER_BLUE.lightened(0.18), 0.009, "enamel")
		Shapes.sphere(at, 0.017, 0.034, Vector3((i - 1.5) * 0.425 + (0.15 if i % 2 == 0 else -0.15), 0.4, -0.445), Palette.WOOD, "wood")
	Shapes.shadow(at, Vector2(1.74, 0.42), Vector3(0, 0.024, -0.21), 0.12, 0.45)
	Shapes.rbox(at, Vector3(1.82, 0.05, 0.5), Vector3(0, 0.525, -0.235), Palette.WOOD, 0.018, "wood")
	for side: float in [-1.0, 1.0]:
		var x := side * APART
		_bowl(at, Vector3(x, 0.55, -0.265))
		_tap(at, Vector3(x, 0.55, -0.06))
		_mirror(at, Vector3(x, 1.08, -0.016))
	_add_mirrors()
	Blocks.barrier(at, Vector3(1.8, 0.62, 0.46), Vector3(0, 0.31, -0.23))


func _add_mirrors() -> void:
	if not Shapes.is_drawn():
		return
	var mirrors := RoundMirrors.new()
	mirrors.game = game
	mirrors.radius = 0.27 * 0.88
	mirrors.position.z = BACK
	for side: float in [-1.0, 1.0]:
		mirrors.places.append(Vector3(SINKS + side * APART, 1.08, -0.0605))
	add_child(mirrors)


## A bench with baskets under it and towels over it.
func _furnish() -> void:
	var it := Shapes.pivot(self, Vector3(BENCH, 0.02, 0.03))
	Shapes.shadow(it, Vector2(BENCH_LONG, 0.36), Vector3(0, 0.004, 0.2), 0.1, 0.45)
	Shapes.rbox(it, Vector3(BENCH_LONG, 0.055, 0.36), Vector3(0, 0.36, 0.21), Palette.WOOD, 0.02, "wood")
	for x: float in [-0.54, 0.0, 0.54]:
		Shapes.rbox(it, Vector3(0.05, 0.35, 0.32), Vector3(x, 0.175, 0.2), Palette.WOOD, 0.014, "wood")
	Shapes.rbox(it, Vector3(BENCH_LONG, 0.1, 0.035), Vector3(0, 1.3, 0.02), Palette.WOOD, 0.014, "wood")
	var tints := [Palette.YELLOW, Palette.COUNTER_BLUE, Palette.COTTON, Palette.YELLOW, Palette.COUNTER_BLUE]
	for i in 5:
		var x := -0.48 + i * 0.24
		Shapes.sphere(it, 0.022, 0.044, Vector3(x, 1.3, 0.055), Palette.COTTON, "smooth")
		Shapes.rbox(it, Vector3(0.19, 0.4, 0.035), Vector3(x, 1.08, 0.06), tints[i], 0.016, "fabric")
	for i in 2:
		var basket := Shapes.pivot(it, Vector3(-0.27 + i * 0.54, 0.0, 0.2))
		Shapes.rbox(basket, Vector3(0.44, 0.2, 0.28), Vector3(0, 0.11, 0), [Palette.COUNTER_BLUE, Palette.YELLOW][i], 0.03, "smooth")


## Oak shelves: two baskets, towels, and on top the paper and the soap to take, which are stations.
func _shelf() -> void:
	var it := Shapes.pivot(self, Vector3(NEAR - 0.045, 0.02, SHELF))
	it.rotation.y = -PI / 2.0  # its back to the wall
	Blocks.barrier(it, Vector3(0.94, 0.7, 0.3), Vector3(0, 0.35, 0.15))
	for y: float in [0.05, 0.36, 0.67]:
		Shapes.rbox(it, Vector3(0.92, 0.035, 0.3), Vector3(0, y, 0.15), Palette.WOOD, 0.01, "wood")
	for x: float in [-0.45, 0.45]:
		Shapes.rbox(it, Vector3(0.035, 0.69, 0.3), Vector3(x, 0.345, 0.15), Palette.WOOD, 0.012, "wood")
	Shapes.shadow(it, Vector2(0.92, 0.3), Vector3(0, 0.004, 0.15), 0.1, 0.45)
	for i in 2:
		var basket := Shapes.pivot(it, Vector3(-0.215 + i * 0.43, 0.068, 0.155))
		var side := Shapes.shell(Vector2(0.36, 0.23), 0.04, PackedVector2Array([Vector2(9, 0.02), Vector2(0.03, 0.02), Vector2(0.018, 0.17), Vector2(0.014, 0.182), Vector2(0.004, 0.182), Vector2(0.0, 0.17), Vector2(0.014, 0.01), Vector2(0.03, 0.0), Vector2(9, 0.0)]))
		Shapes.part(basket, side, Vector3.ZERO, [Palette.YELLOW, Palette.COUNTER_BLUE][i], "smooth")
		for k in 3:
			Washroom.roll(basket, Vector3((k - 1) * 0.112, 0.055, 0.0), k * 1.4).scale = Vector3(0.85, 1, 0.85)
	var towels := [Palette.COTTON, Palette.COUNTER_BLUE.lightened(0.3), Palette.COTTON, Palette.YELLOW]
	for pile: float in [-0.22, 0.2]:
		for k in 4 if pile < 0.0 else 3:
			Shapes.rbox(it, Vector3(0.3, 0.048, 0.22), Vector3(pile + 0.006 * sin(k * 2.0), 0.403 + k * 0.05, 0.15), towels[(k + (1 if pile > 0.0 else 0)) % 4], 0.022, "fabric")


func _bowl(parent: Node3D, at: Vector3) -> void:
	var line := PackedVector2Array([Vector2(0, 0.022), Vector2(0.05, 0.022)])
	for i in 11:  # the hollow
		var a := PI / 2.0 * i / 10.0
		line.append(Vector2(0.05 + 0.105 * sin(a), 0.104 - 0.082 * cos(a)))
	line.append_array(PackedVector2Array([Vector2(0.158, 0.111), Vector2(0.164, 0.114), Vector2(0.171, 0.112), Vector2(0.174, 0.105)]))
	for i in 11:
		var a := PI / 2.0 * i / 10.0
		line.append(Vector2(0.09 + 0.084 * cos(a), 0.092 - 0.088 * sin(a)))
	line.append(Vector2(0, 0.002))
	var bowl := Shapes.part(parent, Shapes.lathe(line, 72), at, Palette.COTTON, "smooth")
	bowl.scale = Vector3(1.25, 1, 0.95)
	Shapes.cylinder(parent, 0.018, 0.004, at + Vector3(0, 0.024, 0), Palette.STEEL_DARK, "smooth")
	Shapes.shadow(parent, Vector2(0.24, 0.18), at + Vector3(0, 0.002, 0), 0.08, 0.35, true)


## Up, then over in a curve.
func _tap(parent: Node3D, at: Vector3) -> void:
	var rings := []
	for i in 4:
		rings.append([Vector3(0, i * 0.05, 0), Vector3(0.015, 0, 0), Vector3(0, 0, 0.015)])
	for i in range(1, 15):
		var a := PI * 0.95 * i / 14.0
		rings.append([Vector3(0, 0.15 + 0.062 * sin(a), -0.062 + 0.062 * cos(a)), Vector3(0.015, 0, 0), Vector3(0, 0.015 * sin(a), 0.015 * cos(a))])
	Shapes.part(parent, Shapes.loft("wc_tap", rings, 2, 20), at, Palette.STEEL, "smooth")
	Shapes.cylinder(parent, 0.027, 0.018, at + Vector3(0, 0.009, 0), Palette.STEEL, "smooth")
	Shapes.rod(parent, at + Vector3(0.012, 0.075, 0), at + Vector3(0.055, 0.085, 0), 0.008, Palette.STEEL)
	Shapes.sphere(parent, 0.016, 0.032, at + Vector3(0.06, 0.086, 0), Palette.COUNTER_BLUE, "smooth")


## Its frame: the glass is in round_mirrors.gd.
func _mirror(parent: Node3D, at: Vector3) -> void:
	var it := Shapes.pivot(parent, at)
	it.rotation.x = -PI / 2.0  # its face to the room
	it.scale = Vector3.ONE * 0.88
	var rim := PackedVector2Array([Vector2(0.262, 0.012)])
	for i in 9:
		var a := PI * i / 8.0
		rim.append(Vector2(0.278 - 0.018 * cos(a), 0.014 + 0.018 * sin(a)))
	rim.append(Vector2(0.296, 0.0))
	Shapes.part(it, Shapes.lathe(rim, 72), Vector3.ZERO, Palette.WOOD, "wood")


## A boy and a girl, simple and white.
func _sign_picture(on: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var one := Shapes.pivot(on, Vector3(side * 0.068, -0.01, 0.018))
		Shapes.sphere(one, 0.5, 1.0, Vector3(0, 0.082, 0), Palette.COTTON, "enamel").scale = Vector3(0.05, 0.05, 0.012)
		if side < 0.0:
			Shapes.rbox(one, Vector3(0.062, 0.085, 0.01), Vector3(0, 0.008, 0), Palette.COTTON, 0.02, "enamel")
		else:
			var dress := Shapes.lathe(PackedVector2Array([Vector2(0, 0.05), Vector2(0.024, 0.048), Vector2(0.05, -0.034), Vector2(0.046, -0.04), Vector2(0, -0.04)]), 24)
			Shapes.part(one, dress, Vector3.ZERO, Palette.COTTON, "enamel").scale.z = 0.12
		for leg: float in [-0.015, 0.015]:
			Shapes.rbox(one, Vector3(0.022, 0.07, 0.01), Vector3(leg, -0.065, 0), Palette.COTTON, 0.009, "enamel")

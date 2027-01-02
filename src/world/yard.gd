extends Node3D
## The yard behind the back door: where the truck stops, and the bins for the rubbish. It is only drawn
## while the door is open or someone is outside.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Trees = preload("res://src/art/trees.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Materials = preload("res://src/art/materials.gd")
const Snowfall = preload("res://src/art/snowfall.gd")
const Surroundings = preload("res://src/art/surroundings.gd")
const Lighting = preload("res://src/world/lighting.gd")
const Settle = preload("res://src/art/settle.gd")
const SchoolRoof = preload("res://src/art/school_roof.gd")

const WALL := -10.9  # x of the building, seen from outside
const SHED := Rect2(-11.8, -4.75, 0.83, 3.6)  # the electrical room, which goes farther out: x and z
const MIDDLE := Vector3(-14.95, 0, 3.15)
const AREA := Rect2(-19.2, 0.55, 8.3, 5.7)  # where cooks can go: x and z
const LANE := 2.65  # z of the truck
const DOOR := Vector2(2.6, 2.7)  # the one of the delivery bay, in front of it: how wide, how high
const ROAD := Color(0.55, 0.55, 0.57)
const STONE := Color(0.8, 0.74, 0.66)
const PAVING := Color(0.7, 0.65, 0.58)
const TREES := [[-9.0, 2.6], [-6.4, 2.7], [-3.8, 3.4], [-1.2, 2.6], [1.4, 2.7]]  # along the back: x, how tall
const HOUSES := [[-3.6, 11.0], [-10.4, 11.6], [-17.4, 10.4], [2.6, 12.4], [-13.0, -8.2], [-20.0, -7.6], [-27.0, -8.0], [-26.0, 9.0]]  # x and z
const LIGHT := [Color(1, 0.98, 0.95), Color(1, 0.96, 0.86), Color(1, 0.88, 0.72), Color(0.95, 0.97, 1)]
const OUTSIDE := 4  # the layer its own lamp lights, so that it does not shine through the walls

var _season := -1
var _around: Node3D
var _lamp: OmniLight3D


func _ready() -> void:
	Blocks.barrier(self, Vector3(AREA.size.x + 1.0, 0.2, AREA.size.y + 1.0), Vector3(AREA.get_center().x, -0.076, AREA.get_center().y))
	for side: float in [-1.0, 1.0]:
		Blocks.barrier(self, Vector3(AREA.size.x + 1.0, 4, 0.3), Vector3(AREA.get_center().x, 2, AREA.get_center().y + side * (AREA.size.y + 0.3) / 2.0))
	Blocks.barrier(self, Vector3(0.3, 4, AREA.size.y + 1.0), Vector3(AREA.position.x - 0.15, 2, AREA.get_center().y))  # the gate is for the truck
	Blocks.barrier(self, Vector3(0.3, 4, 2.2), Vector3(WALL + 0.15, 2, 5.5))  # the building goes farther than the delivery bay behind it, where there is no floor
	_lamp = OmniLight3D.new()
	_lamp.position = MIDDLE + Vector3(0, 5.5, 1.0)
	_lamp.omni_range = 16.0
	_lamp.omni_attenuation = 0.5
	_lamp.light_energy = 0.34
	_lamp.light_cull_mask = OUTSIDE
	add_child(_lamp)
	var near := OmniLight3D.new()  # for the truck, the cooks and what they hold
	near.position = MIDDLE + Vector3(-0.3, 5.0, 0.6)
	near.omni_range = 9.0
	near.omni_attenuation = 0.5
	near.light_energy = 0.34
	near.light_cull_mask = Lighting.KITCHEN + Lighting.EVEN + Lighting.HANDS + Lighting.HELD
	add_child(near)
	add_to_group(Seasons.SHOWS_SEASONS)
	show_season(Seasons.now)


func show_season(season: int) -> void:
	if season == _season:
		return
	_season = season
	if _around != null:
		_around.free()  # now, or its pieces would settle with the new ones
	_around = Shapes.pivot(self, MIDDLE)
	_lamp.light_color = LIGHT[season]
	_ground(season)
	_building(season)
	_walls(season)
	_shelter(season)
	_street_lamp()
	_plants(season)
	_village(season)
	Settle.still(self)
	for piece: GeometryInstance3D in _around.find_children("*", "GeometryInstance3D", true, false):
		if piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:  # a twin made for the lamps that cast shadows: none here
			piece.visible = false
			continue
		piece.layers = OUTSIDE
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _box(size: Vector3, at: Vector3, color: Color, round_by := 0.02, surface := "smooth") -> MeshInstance3D:
	return Shapes.rbox(_around, size, at, color, round_by, surface)


## Too big to be round.
func _slab(size: Vector3, at: Vector3, color: Color, surface := "") -> void:
	var flat := BoxMesh.new()
	flat.size = size
	Shapes.part(_around, flat, at, color, surface)


func _ground(season: int) -> void:
	var snowy := season == Seasons.WINTER
	_slab(Vector3(40, 0.1, 44), Vector3(4.05 - 20.0, -0.06, 0), Seasons.GRASS[season])
	_slab(Vector3(30, 0.02, 2.7), Vector3(4.0 - 15.0, 0.012, LANE - MIDDLE.z), ROAD.lightened(0.12) if snowy else ROAD)
	if snowy:
		_around.add_child(Snowfall.new(Rect2(AREA.position - Vector2(MIDDLE.x, MIDDLE.z), AREA.size)))
		for x: float in [-0.95, 0.95]:  # what the wheels leave
			_slab(Vector3(30, 0.012, 0.3), Vector3(-11.0, 0.018, LANE - MIDDLE.z + x), ROAD)
	_slab(Vector3(8.2, 0.03, 2.35), Vector3(-0.1, 0.004, 2.0), PAVING.darkened(0.14))
	for i in 11:
		for j in 3:
			_box(Vector3(0.72, 0.02, 0.7), Vector3(-3.8 + i * 0.75, 0.02, 1.26 + j * 0.74), PAVING.darkened(0.05 * ((i * 3 + j * 5) % 3)))
	for i in 5:
		var hill := Seasons.ball(_around, 0.5, 1.0, Vector3(-28.0, 0, -14.0 + i * 7.0), Seasons.FAR[season].darkened(0.07 * (i % 2)))
		hill.scale = Vector3(4, 4.0 + i % 2, 10)
		if i < 3:
			hill = Seasons.ball(_around, 0.5, 1.0, Vector3(-20.0 + i * 8.0, 0, -15.0), Seasons.FAR[season].darkened(0.07 * (i % 2)))
			hill.scale = Vector3(10, 3.6 + i % 2, 4)


## The canteen from outside, and what covers the rooms behind.
func _building(season: int) -> void:
	var x := WALL - MIDDLE.x - 0.12  # clear of the rooms behind
	var door := [LANE - MIDDLE.z - DOOR.x / 2.0, LANE - MIDDLE.z + DOOR.x / 2.0]
	var shed := Rect2(SHED.position - Vector2(MIDDLE.x, MIDDLE.z), SHED.size)
	for part: Array in [[-34.0, shed.position.y, 0.0], [shed.end.y, door[0], 0.0], [door[1], 20.0, 0.0], [door[0], door[1], DOOR.y]]:  # along z, and from which height
		_slab(Vector3(0.1, 3.3 - part[2], part[1] - part[0]), Vector3(x, (3.3 + part[2]) / 2.0, (part[0] + part[1]) / 2.0), Palette.HALL_WALL, "plaster")
	var middle := shed.get_center()
	_slab(Vector3(0.1, 3.3, shed.size.y), Vector3(shed.position.x + 0.05, 1.65, middle.y), Palette.HALL_WALL, "plaster")
	for z: float in [shed.position.y + 0.05, shed.end.y - 0.05]:
		_slab(Vector3(shed.size.x - 0.1, 3.3, 0.1), Vector3(middle.x + 0.05, 1.65, z), Palette.HALL_WALL, "plaster")
	SchoolRoof.side(_around, Vector3(x - 0.3, 3.36, 20.1), PI / 2.0, 36.0, 4.2, 2.5, season)
	SchoolRoof.side(_around, Vector3(shed.position.x - 0.3, 3.36, shed.end.y + 0.2), PI / 2.0, shed.size.y + 0.4, 1.9, 0.62, season)


func _walls(season: int) -> void:
	var cap: Color = Seasons.SNOW if season == Seasons.WINTER else STONE.darkened(0.12)
	for wall: Array in [[Vector3(8.6, 0.9, 0.26), Vector3(-0.3, 0.45, -2.75)], [Vector3(8.6, 0.9, 0.26), Vector3(-0.3, 0.45, 3.27)], [Vector3(0.26, 0.9, 2.2), Vector3(-4.47, 0.45, 2.1)]]:
		_box(wall[0], wall[1], STONE, 0.04, "plaster")
		_box(Vector3(wall[0].x + 0.1, 0.1, wall[0].z + 0.1), wall[1] + Vector3(0, 0.48, 0), cap, 0.045)


## A roof over the bins.
func _shelter(season: int) -> void:
	for z: float in [1.07, 3.02]:
		_box(Vector3(0.08, 1.8, 0.08), Vector3(2.55, 0.9, z), Palette.WOOD.darkened(0.15), 0.014, "wood")
	var roof := Shapes.pivot(_around, Vector3(3.2, 1.95, 2.04))
	roof.rotation.z = 0.16
	for i in 7:
		Shapes.rbox(roof, Vector3(1.65, 0.045, 0.31), Vector3(0, 0.006 * (i % 2), -0.97 + i * 0.323), Palette.WOOD.darkened(0.04 * (i % 2)), 0.014, "wood")
	if season == Seasons.WINTER:
		Shapes.rbox(roof, Vector3(1.6, 0.09, 2.2), Vector3(0, 0.07, 0), Seasons.SNOW, 0.045, "smooth")


## Beside the way of the truck, turned toward the bench.
func _street_lamp() -> void:
	var at := Vector3(0.25, 0, 1.45)
	var color := Palette.COUNTER_BLUE
	Shapes.cylinder(_around, 0.12, 0.12, at + Vector3(0, 0.06, 0), color, "enamel")
	Shapes.rod(_around, at, at + Vector3(0, 2.75, 0), 0.05, color, "enamel")
	var was := at + Vector3(0, 2.75, 0)
	for i in range(1, 17):
		var a := PI * i / 16.0
		var to := at + Vector3(-0.38 + 0.38 * cos(a), 2.75 + 0.38 * sin(a), 0)
		Shapes.rod(_around, was, to, 0.045, color, "enamel")
		Shapes.sphere(_around, 0.045, 0.09, to, color, "enamel")
		was = to
	Shapes.part(_around, Shapes.lathe(PackedVector2Array([Vector2(0, 0.2), Vector2(0.07, 0.2), Vector2(0.13, 0.13), Vector2(0.27, 0.0), Vector2(0.25, 0.0), Vector2(0.1, 0.12), Vector2(0, 0.14)])), was + Vector3(0, -0.2, 0), Palette.YELLOW, "enamel")
	Shapes.sphere(_around, 0.11, 0.22, was + Vector3(0, -0.17, 0), Color.WHITE).material_override = Materials.glowing(Color(1, 0.95, 0.8), Color(1, 0.86, 0.55), 0.5)
	Blocks.barrier(_around, Vector3(0.24, 2.6, 0.24), at + Vector3(0, 1.3, 0))


func _plants(season: int) -> void:
	for i in TREES.size():
		var at := Vector3(TREES[i][0], -0.05, -5.4 - 0.7 * (i % 2))
		if i % 3 == 1 or season == Seasons.WINTER and i % 2 == 0:
			Seasons.fir(_around, at, TREES[i][1] - 0.2, season)
		else:
			Trees.tree(_around, at, TREES[i][1], season, i)
	for i in 4:
		Trees.tree(_around, Vector3(-8.5 - 2.6 * (i % 2), -0.05, 3.2 + i * 2.0 if i > 0 else -3.4), 3.0, season, i + 1)
	for i in 3:  # a bench
		_box(Vector3(1.5, 0.05, 0.13), Vector3(-2.0, 0.48, 2.45 + i * 0.15), Palette.WOOD, 0.016, "wood")
	for x: float in [-0.6, 0.6]:
		_box(Vector3(0.07, 0.44, 0.4), Vector3(-2.0 + x, 0.25, 2.6), Palette.DARK, 0.016)
	Seasons.pot(_around, Vector3(-0.85, 0.03, 2.7), season, 1.1)
	if season == Seasons.WINTER:
		Seasons.fir(_around, Vector3(-3.75, 0, 2.45), 1.7, season)
	else:
		Trees.tree(_around, Vector3(-3.75, 0, 2.45), 2.1, season, 2)
	Seasons.fallen(_around, Rect2(-4.0, 1.1, 5.6, 1.9), 40, season, 0.036)
	Seasons.fallen(_around, Rect2(-4.4, -2.4, 7.0, 0.9), 16, season, 0.03)
	Blocks.barrier(_around, Vector3(1.5, 0.5, 0.45), Vector3(-2.0, 0.25, 2.6))
	Blocks.barrier(_around, Vector3(0.5, 2.0, 0.5), Vector3(-3.75, 1.0, 2.45))


## Houses, hedges and the sky, wherever a cook looks.
func _village(season: int) -> void:
	for wall: Array in [[Vector3(110, 50, 0.1), Vector3(-10, 12, 38)], [Vector3(0.1, 50, 90), Vector3(-44, 12, 0)], [Vector3(70, 50, 0.1), Vector3(-30, 12, -34)], [Vector3(110, 0.1, 110), Vector3(-10, 25, 0)],
			[Vector3(0.1, 24, 52), Vector3(8.0, 17.4, 10.85)]]:  # the last one over the canteen
		Surroundings.sky(_around, wall[0], wall[1], season)
	_slab(Vector3(90, 0.08, 90), Vector3(-10, -0.12, 0), Seasons.GRASS[season])
	for i in 7:
		var hill := Seasons.ball(_around, 0.5, 1.0, Vector3(-34.0 + i * 8.0, 0, 30.0 - (i % 2) * 2.0), Seasons.FAR[season].darkened(0.07 * (i % 2)))
		hill.scale = Vector3(13, 6.0 + 1.5 * (i % 2), 5)
	for i in HOUSES.size():
		var at: Array = HOUSES[i]
		Surroundings.house(_around, Vector3(at[0], 0, at[1]), PI if at[1] > 0.0 else 0.0, Vector3(5.2, 4.6 if i % 3 == 0 else 3.2, 4.2), i, season)
	Surroundings.hedge(_around, Vector3(-9.0, 0, 5.6), Vector3(4.0, 0, 5.6), 1.1, season)
	Surroundings.hedge(_around, Vector3(-30.0, 0, -3.4), Vector3(-7.0, 0, -3.4), 0.9, season)


## Is this place outside?
static func holds(at: Vector3) -> bool:
	return at.x < WALL

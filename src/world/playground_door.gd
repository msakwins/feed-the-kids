extends Node3D
## The glass doors in the far wall of the dining hall, and the playground behind them. Kids come in and
## leave this way: the doors swing out when one of them comes near.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Config = preload("res://src/game/config.gd")
const Lighting = preload("res://src/world/lighting.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Settle = preload("res://src/art/settle.gd")

const WALL := -12.0  # z of its inner face
const THICK := 0.3
const MIDDLE: float = Config.ENTRANCE.x
const WIDE := 1.5
const HIGH := 2.25
const LEAF := WIDE / 2.0 - 0.07
const OPENS_AT := 1.25  # how close a kid comes before the doors open
const FRAME := Palette.HALL_BAND
const COURT := Color(0.68, 0.66, 0.66)
const HOPSCOTCH := [Vector2(0, 0), Vector2(0, 1), Vector2(-0.5, 2), Vector2(0.5, 2), Vector2(0, 3), Vector2(-0.5, 4), Vector2(0.5, 4)]

var game: Node
var _doors: Array[Node3D] = []
var _open := 0.0
var _playground: Node3D


func _ready() -> void:
	_build_wall()
	_build_frame()
	for side: float in [-1.0, 1.0]:
		_build_door(side)
	add_to_group(Seasons.SHOWS_SEASONS)
	show_season(Seasons.now)


## The far wall, with a way through.
func _build_wall() -> void:
	var from := MIDDLE - WIDE / 2.0
	var to := MIDDLE + WIDE / 2.0
	var z := WALL - THICK / 2.0
	Blocks.solid(self, Vector3(from + 7.3, 3, THICK), Vector3((from - 7.3) / 2.0, 1.5, z), Palette.HALL_WALL)
	Blocks.solid(self, Vector3(7.0 - to, 3, THICK), Vector3((7.0 + to) / 2.0, 1.5, z), Palette.HALL_WALL)
	_flat(self, Vector3(WIDE, 3.0 - HIGH, THICK), Vector3(MIDDLE, (3.0 + HIGH) / 2.0, z), Palette.HALL_WALL)
	Blocks.barrier(self, Vector3(WIDE, 3, THICK), Vector3(MIDDLE, 1.5, z - 0.1))  # for cooks only: kids walk through
	Blocks.look(self, Vector3(from + 6.98, 1.0, 0.05), Vector3((from - 6.98) / 2.0, 0.5, WALL + 0.02), Palette.HALL_BAND)
	Blocks.look(self, Vector3(6.8 - to, 1.0, 0.05), Vector3((6.8 + to) / 2.0, 0.5, WALL + 0.02), Palette.HALL_BAND)


func _build_frame() -> void:
	var z := WALL - THICK / 2.0
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.09, HIGH, THICK + 0.1), Vector3(MIDDLE + side * (WIDE / 2.0 - 0.02), HIGH / 2.0, z), FRAME, 0.02, "enamel")
	Shapes.rbox(self, Vector3(WIDE + 0.05, 0.1, THICK + 0.1), Vector3(MIDDLE, HIGH, z), FRAME, 0.02, "enamel")
	Shapes.rbox(self, Vector3(WIDE, 0.012, THICK + 0.06), Vector3(MIDDLE, 0.004, z), Palette.STEEL_DARK, 0.004)


func _build_door(side: float) -> void:
	var hinge := Shapes.pivot(self, Vector3(MIDDLE + side * LEAF, 0, WALL - 0.1))
	var still := Shapes.pivot(hinge)
	var x := -side * LEAF / 2.0
	var color := FRAME.darkened(0.14)
	var tall := HIGH - 0.07
	for edge: float in [-1.0, 1.0]:
		Shapes.rbox(still, Vector3(0.085, tall, 0.05), Vector3(x + edge * (LEAF / 2.0 - 0.045), tall / 2.0 + 0.012, 0), color, 0.014, "enamel")
	for part: Array in [[tall - 0.04, 0.09], [0.32, 0.6]]:
		Shapes.rbox(still, Vector3(LEAF - 0.01, part[1], 0.05), Vector3(x, part[0], 0), color, 0.014, "enamel")
	for face: float in [-1.0, 1.0]:
		Shapes.rbox(still, Vector3(0.028, 0.3, 0.03), Vector3(-side * (LEAF - 0.05), 1.0, face * 0.05), Palette.MUSTARD, 0.012, "enamel")
	Shapes.merge(still)
	var glass := Shapes.rbox(hinge, Vector3(LEAF - 0.17, tall - 0.7, 0.012), Vector3(x, (tall + 0.54) / 2.0, 0), Color(0.8, 0.93, 0.97, 0.22), 0.003)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_doors.append(hinge)


func _process(delta: float) -> void:
	var near: bool = game != null and game.kids.get_children().any(func(kid):
		return absf(kid.position.x - MIDDLE) < 1.0 and absf(kid.position.z - WALL) < OPENS_AT)
	var was := _open
	_open = move_toward(_open, 1.0 if near else 0.0, delta * (4.0 if near else 1.8))
	if _open != was:
		var turned := smoothstep(0.0, 1.0, _open) * 1.75
		_doors[0].rotation.y = turned
		_doors[1].rotation.y = -turned


## What can be seen from inside: the court with its hopscotch, a hedge, trees, hills and the sky.
func show_season(season: int) -> void:
	if _playground != null:
		_playground.free()  # now, or its pieces would settle with the new ones
	var out := Shapes.pivot(self, Vector3(MIDDLE, 0, WALL - THICK))
	_playground = out
	var snowy := season == Seasons.WINTER
	_flat(out, Vector3(16, 0.1, 9), Vector3(0, -0.055, -4.5), Seasons.GRASS[season])
	Seasons.glow(_flat(out, Vector3(26, 12, 0.1), Vector3(0, 4, -9), Color.WHITE), Seasons.SKIES[season], 0.45)
	for hill: Array in [[-4.2, 6.5, 2.6, 0.0], [2.6, 8.0, 3.2, 0.06], [7.5, 6.0, 2.3, 0.02]]:
		Seasons.ball(out, 0.5, 1.0, Vector3(hill[0], 0, -8.3), Seasons.FAR[season].darkened(hill[3])).scale = Vector3(hill[1], hill[2], 1.2)
	Shapes.rbox(out, Vector3(5.2, 0.02, 4.0), Vector3(-0.4, -0.004, -2.0), Seasons.SNOW.darkened(0.05) if snowy else COURT, 0.008, "smooth")
	for i in 9:
		var bush := Seasons.ball(out, 0.5, 1.0, Vector3(-5.6 + i * 1.4, 0.35, -6.6 + 0.12 * (i % 2)), Seasons.HEDGES[season].darkened(0.05 * (i % 3)), "fabric")
		bush.scale = Vector3(1.75, 1.15, 0.95)
		if snowy:
			Seasons.ball(out, 0.5, 1.0, bush.position + Vector3(0, 0.3, 0.02), Seasons.SNOW).scale = Vector3(1.6, 0.66, 0.9)
		elif season == Seasons.SPRING:
			for k in 4:
				Seasons.ball(out, 0.07, 0.14, bush.position + Vector3(-0.5 + k * 0.34, 0.25 + 0.12 * (k % 2), 0.45), [Seasons.PINK, Seasons.IVORY][k % 2])
	Seasons.leafy(out, Vector3(1.75, 0, -4.4), 3.0, season, 4)
	Seasons.leafy(out, Vector3(-3.3, 0, -5.2), 2.8, season, 1)
	Shapes.rbox(out, Vector3(1.3, 0.05, 0.34), Vector3(-1.75, 0.42, -4.2), Palette.WOOD, 0.016, "wood")
	for x: float in [-0.5, 0.5]:
		Shapes.rbox(out, Vector3(0.06, 0.4, 0.3), Vector3(-1.75 + x, 0.2, -4.2), Palette.DARK, 0.016, "smooth")
	if snowy:
		_snowman(Shapes.pivot(out, Vector3(-0.75, 0, -3.2)))
	else:
		for i in HOPSCOTCH.size():
			var at: Vector2 = HOPSCOTCH[i] * 0.4
			Shapes.rbox(out, Vector3(0.36, 0.008, 0.36), Vector3(0.05 + at.x, 0.01, -1.0 - at.y), [Seasons.YELLOW, Palette.BLUE, Palette.RED][i % 3], 0.003, "smooth")
		Seasons.ball(out, 0.16, 0.32, Vector3(0.95, 0.16, -2.6), Palette.RED)
		Seasons.fallen(out, Rect2(-2.8, -5.0, 6.0, 4.6), 50, season, 0.012)
		if season == Seasons.SUMMER:
			Seasons.pot(out, Vector3(1.45, 0, -1.1), season, 1.2)
	Settle.still(self)
	for piece: GeometryInstance3D in out.find_children("*", "GeometryInstance3D", true, false):
		piece.layers = Lighting.HALL
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _snowman(man: Node3D) -> void:
	for ball: Vector2 in [Vector2(0.3, 0.25), Vector2(0.22, 0.62), Vector2(0.16, 0.91)]:  # how big, how high
		Seasons.ball(man, ball.x, ball.x * 1.9, Vector3(0, ball.y, 0), Seasons.SNOW.lightened(0.3))
	Shapes.cylinder(man, 0.13, 0.06, Vector3(0, 0.79, 0), Palette.RED, "fabric")
	Shapes.cylinder(man, 0.12, 0.13, Vector3(0, 1.1, 0), Seasons.BLUE, "fabric")
	Shapes.rod(man, Vector3(0, 0.91, 0.13), Vector3(0, 0.89, 0.27), 0.022, Palette.ORANGE)
	for x: float in [-0.055, 0.055]:
		Seasons.ball(man, 0.016, 0.032, Vector3(x, 0.96, 0.145), Palette.DARK)


func _flat(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var it := Shapes.part(parent, box, at, color)
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it

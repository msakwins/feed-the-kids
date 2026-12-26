extends RefCounted
## What is around the school: the village, its hedges and the sky.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Seasons = preload("res://src/art/seasons.gd")

const WALLS := [Color(0.93, 0.87, 0.76), Color(0.88, 0.8, 0.7), Color(0.9, 0.86, 0.8), Color(0.85, 0.78, 0.68)]
const ROOFS := [Color(0.72, 0.42, 0.33), Color(0.5, 0.48, 0.52), Color(0.66, 0.4, 0.32)]
const FRAME := Color(0.95, 0.93, 0.88)
const GLASS := Color(0.42, 0.56, 0.64)
const SKY := preload("res://src/art/sky.gdshader")
const LEAVES := Color(0.45, 0.62, 0.36)


## `number`: which wall and roof it has. Its front is toward +z.
static func house(on: Node3D, at: Vector3, turn: float, size: Vector3, number: int, season: int) -> void:
	var it := Shapes.pivot(on, at)
	it.rotation.y = turn
	var body := BoxMesh.new()
	body.size = size
	Shapes.part(it, body, Vector3(0, size.y / 2.0, 0), WALLS[number % WALLS.size()], "plaster")
	var top := PrismMesh.new()
	top.size = Vector3(size.z + 0.7, size.y * 0.55, size.x + 0.5)
	Shapes.part(it, top, Vector3(0, size.y * 1.275, 0), Seasons.SNOW if season == Seasons.WINTER else ROOFS[number % ROOFS.size()], "smooth").rotation.y = PI / 2.0
	Shapes.rbox(it, Vector3(0.5, 1.3, 0.5), Vector3(size.x * 0.28, size.y * 1.5, 0), Palette.BRICK, 0.03, "smooth")
	var front := size.z / 2.0
	for x: float in [-0.3, 0.3]:
		for y: float in ([0.3, 0.74] if size.y > 4.0 else [0.52]):
			Shapes.rbox(it, Vector3(0.95, 1.1, 0.1), Vector3(x * size.x, y * size.y, front), FRAME, 0.03, "smooth")
			Shapes.rbox(it, Vector3(0.75, 0.9, 0.06), Vector3(x * size.x, y * size.y, front + 0.04), GLASS, 0.02, "smooth")
	Shapes.rbox(it, Vector3(0.95, 1.9, 0.1), Vector3(0, 0.95, front), Palette.WOOD.darkened(0.2), 0.03, "wood")


static func hedge(on: Node3D, from: Vector3, to: Vector3, high: float, season: int) -> void:
	var n := int(from.distance_to(to) / 0.9)
	for i in n + 1:
		var color := LEAVES.lerp(Seasons.SNOW, 0.75 if season == Seasons.WINTER else 0.0).darkened(0.05 * (i % 3))
		Seasons.ball(on, 0.5, 1.0, from.lerp(to, i / float(n)) + Vector3(0, high * 0.4, 0), color).scale = Vector3(1.35, high * (1.12 + 0.1 * (i % 2)), 1.35)


static var _skies := {}  # season -> its material


static func sky(on: Node3D, size: Vector3, at: Vector3, season: int) -> void:
	var flat := BoxMesh.new()
	flat.size = size
	Shapes.part(on, flat, at, Color.WHITE, "smooth").material_override = sky_look(season)


## The same whatever shines on it, and wherever the walls it is on stand.
static func sky_look(season: int) -> ShaderMaterial:
	if not _skies.has(season):
		var it := ShaderMaterial.new()
		it.shader = SKY
		var color: Color = Seasons.SKIES[season]
		var low := color.lightened(0.5)
		var high := color.darkened(0.12)
		it.set_shader_parameter("low", Vector3(low.r, low.g, low.b))
		it.set_shader_parameter("high", Vector3(high.r, high.g, high.b))
		_skies[season] = it
	return _skies[season]

extends Node3D
## A window with a wooden frame. Outside: two trees on hills, as they are in this season; in winter it snows lightly.
## It looks at +z, with its back on the wall.

const Shapes = preload("res://src/art/shapes.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Trees = preload("res://src/art/trees.gd")
const Particles = preload("res://src/stations/particles.gd")

const SIZE := Vector2(1.6, 1.1)
const SNOW := Color(0.97, 0.98, 1.0)
const FAR_SNOW := Color(0.88, 0.94, 1.0)
const FIR := Color(0.2, 0.44, 0.31)
const WOOD := Color(0.84, 0.65, 0.44)
const HILLS := [[-0.5, 0.75, 0.38, true], [0.55, 0.7, 0.32, true], [0.0, 1.5, 0.2, false]]  # where, how wide, how high, whether it is far
const FIRS := [Vector3(-0.52, 0.16, 0.4), Vector3(-0.27, 0.18, 0.28)]  # z: how tall
const SUN := Color(1, 0.86, 0.45)
const FALLS := 0.16  # metres each second

var _view: Node3D


func _ready() -> void:
	add_to_group(Seasons.SHOWS_SEASONS)
	show_season(Seasons.now)


func show_season(season: int) -> void:
	if _view != null:
		_view.free()  # now, or its pieces would settle with the new ones
	_view = Shapes.pivot(self)
	var still := Shapes.pivot(_view)
	_build_view(still, season)
	_build_frame(still)
	Shapes.merge(still, "window_%d" % season)
	if season == Seasons.WINTER:
		_build_snow(_view)


func _build_view(to: Node3D, season: int) -> void:
	var snowy := season == Seasons.WINTER
	Seasons.glow(Shapes.rbox(to, Vector3(SIZE.x, SIZE.y, 0.01), Vector3(0, 0, 0.005), Seasons.SKIES[season], 0.002), Seasons.SKIES[season], 0.45 if snowy else 0.3)
	var ground := Shapes.pivot(to, Vector3(0, -SIZE.y / 2.0, 0.012))
	var edge := SIZE.x / 2.0 - 0.01
	for hill: Array in HILLS:
		var line := PackedVector2Array([Vector2(clampf(hill[0] + hill[1], -edge, edge), 0.0)])
		for i in 25:
			var a := i * PI / 24.0
			line.append(Vector2(clampf(hill[0] + cos(a) * hill[1], -edge, edge), maxf(sin(a) * hill[2], 0.0)))
		var color: Color = FAR_SNOW if snowy else Seasons.FAR[season].lightened(0.25)
		if not hill[3]:
			color = SNOW if snowy else Seasons.GRASS[season]
		Seasons.glow(Shapes.part(ground, Shapes.slab("hill%s" % hill[0], line, 0.006, 0.001), Vector3(0, 0, 0.004 if hill[3] else 0.012), color), color, 0.35 if snowy else 0.25)
	for it: Vector3 in FIRS:
		if snowy:
			_fir(ground, Vector3(it.x, it.y, 0.03), it.z)
			continue
		var tree := Shapes.pivot(ground, Vector3(it.x, it.y, 0.03))
		tree.scale.z = 0.05
		Trees.tree(tree, Vector3.ZERO, it.z * 1.25, season, 4)
	match season:
		Seasons.SPRING:
			for i in 7:
				Seasons.ball(ground, 0.014, 0.028, Vector3(0.12 + i * 0.09, 0.1 + 0.05 * (i % 2), 0.03), [Seasons.PINK, Seasons.YELLOW, Seasons.IVORY][i % 3])
		Seasons.SUMMER:
			var sun := Shapes.cylinder(to, 0.1, 0.004, Vector3(0.45, 0.33, 0.014), SUN)
			sun.rotation.x = PI / 2.0
			Seasons.glow(sun, SUN, 0.5)
		Seasons.AUTUMN:
			for i in 9:
				Seasons.leaf(to, 0.032, Vector3(-0.6 + Seasons.scattered(i) * 1.25, -0.25 + Seasons.scattered(i + 40) * 0.65, 0.04), Seasons.LEAVES[i % 3]).rotation.z = i * 1.1


func _fir(to: Node3D, at: Vector3, h: float) -> void:
	var tree := Shapes.pivot(to, at)
	tree.scale.z = 0.05
	Shapes.cylinder(tree, h * 0.05, h * 0.2, Vector3(0, h * 0.08, 0), WOOD.darkened(0.45))
	for i in 4:
		var r := h * (0.34 - i * 0.07)
		var y := h * (0.14 + i * 0.2)
		Shapes.part(tree, Shapes.folded([Vector3(0, y + h * 0.3, 0), Vector3(r * 0.35, y + h * 0.19, 0.4), Vector3(r * 0.95, y + h * 0.02, 1), Vector3(r, y, 1),
			Vector3(r * 0.85, y - h * 0.005, 0.8), Vector3(0, y + h * 0.02, 0)], 9, 0.13), Vector3.ZERO, FIR.lightened(0.05 * i), "fabric")
		Shapes.part(tree, Shapes.folded([Vector3(0, y + h * 0.31, 0), Vector3(r * 0.36, y + h * 0.2, 0.4), Vector3(r * 0.66, y + h * 0.115, 1)], 9, 0.13), Vector3.ZERO, SNOW)


func _build_frame(to: Node3D) -> void:
	var w := SIZE.x
	var h := SIZE.y
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(to, Vector3(0.075, h - 0.03, 0.066), Vector3(side * w / 2.0, 0, 0.04), WOOD, 0.016, "smooth")
		Shapes.rbox(to, Vector3(w + 0.15, 0.075, 0.07), Vector3(0, side * h / 2.0, 0.04), WOOD, 0.016, "smooth")
	Shapes.rbox(to, Vector3(0.03, h, 0.04), Vector3(0, 0, 0.045), WOOD, 0.01, "smooth")
	Shapes.rbox(to, Vector3(w + 0.24, 0.05, 0.17), Vector3(0, -h / 2.0 - 0.05, 0.07), WOOD, 0.016, "smooth")


## Flakes that come down between the glass and the view.
func _build_snow(to: Node3D) -> void:
	var snow := Particles.new()
	var flake := SphereMesh.new()
	flake.radius = 0.006
	flake.height = 0.012
	flake.radial_segments = 8
	flake.rings = 4
	snow.mesh = flake
	Seasons.glow(snow, SNOW, 0.6)
	snow.amount = 26
	snow.lifetime = (SIZE.y - 0.12) / FALLS
	snow.preprocess = snow.lifetime
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(SIZE.x / 2.0 - 0.07, 0.001, 0.001)
	snow.position = Vector3(0, SIZE.y / 2.0 - 0.05, 0.05)
	snow.direction = Vector3.DOWN
	snow.spread = 0.0
	snow.gravity = Vector3.ZERO
	snow.initial_velocity_min = FALLS * 0.7
	snow.initial_velocity_max = FALLS
	snow.scale_amount_min = 0.5
	snow.scale_amount_max = 1.1
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(snow)

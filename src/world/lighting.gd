extends Node3D
## Soft warm light: one big lamp in the middle of each room casts the
## shadows, weaker ones only fill in the corners. Each lamp that casts shadows has everything
## it lights drawn once more, so it does that in its own room only: a twin without shadows lights the other. All go out in a power cut:
## then only the blue daylight of the windows is left.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Seasons = preload("res://src/art/seasons.gd")

const ROOMS := [1.6, -7.4]  # the middle of the kitchen and of the hall, along z
const WARM := Color(1.0, 0.94, 0.82)
const DAY := [Color(1.0, 0.96, 0.9), 0.66]  # what lights everything a little: with power…
const DARK := [Color(0.5, 0.6, 0.95), 0.36]  # …and without
const SUN := [0.4, 0.28]  # the same
const TOWARD := 0.6  # the light from the eyes on what is carried: all lamps are above, its near side would stay dull
const TWIN := 1.3  # how much stronger: light without shadows is drawn a little weaker
const KITCHEN := 1  # layers, for the lamps: everything is in the kitchen's…
const EVEN := 16  # what cooks carry and put down: the same light everywhere, no shadow of theirs or on them
const HANDS := 8  # of the cook who plays: the same as EVEN, without the light from the eyes
const HALL := 2  # …until `belongs_to_hall`
const HALL_LINE := -2.4  # z: what is beyond is in the hall
const LAMPS := "lamps"  # groups: what gives light, and what glows
const GLOWS := "glows"

var game: Node
var _environment: Environment
var _by_the_back: Node3D  # the last row of lamps of the kitchen
var _sun: DirectionalLight3D
var _from_eyes: DirectionalLight3D  # only on EVEN
var _power := 1.0  # 0 = dark
var _flicker := 0.0  # seconds left


func _ready() -> void:
	_add_environment()
	_add_sun()
	_from_eyes = DirectionalLight3D.new()
	_from_eyes.light_cull_mask = EVEN
	_from_eyes.light_color = Color(1.0, 0.97, 0.92)
	_from_eyes.light_energy = TOWARD
	add_child(_from_eyes)
	for z: float in ROOMS:
		var center := lamp(self, Vector3(0, 2.75, z), 0.31, 9.5, WARM)
		center.omni_attenuation = 0.4
		center.shadow_enabled = true
		center.shadow_blur = 1.2
		center.shadow_opacity = 0.6
		center.light_size = 0.12
		var own := HALL if z < HALL_LINE else KITCHEN
		center.light_cull_mask = own
		var twin := lamp(self, center.position, center.light_energy * TWIN, center.omni_range, WARM)
		twin.omni_attenuation = center.omni_attenuation
		twin.light_size = center.light_size
		twin.light_cull_mask = HALL + KITCHEN + EVEN + HANDS - own
		for x: float in [-4.6, 4.6]:
			lamp(self, Vector3(x, 2.5, z), 0.2, 6.0, WARM)
	_add_ceiling_lamps()
	game.service.power_changed.connect(func(_on: bool): _flicker = 0.7)


## Lamps stutter when the power goes and when it comes back.
func _process(delta: float) -> void:
	var eyes := get_viewport().get_camera_3d()
	if eyes != null:
		_from_eyes.global_rotation = Vector3(-0.5, eyes.global_rotation.y, 0)
	var goal := 1.0 if game.service.powered else 0.0
	if _power == goal and _flicker <= 0.0:
		return
	_flicker -= delta
	_power = goal if _flicker <= 0.0 else float(sin(_flicker * 40.0) + sin(_flicker * 23.0) > 0.0) * 0.8
	for light: OmniLight3D in get_tree().get_nodes_in_group(LAMPS):
		light.light_energy = light.get_meta("full") * _power
	for mesh: MeshInstance3D in get_tree().get_nodes_in_group(GLOWS):
		var look: StandardMaterial3D = mesh.material_override
		look.emission_energy_multiplier = mesh.get_meta("full") * _power
		look.albedo_color = (mesh.get_meta("color") as Color).darkened(0.35 * (1.0 - _power))
	_environment.ambient_light_color = (DARK[0] as Color).lerp(DAY[0], _power)
	_environment.ambient_light_energy = lerpf(DARK[1], DAY[1], _power)
	_sun.light_energy = lerpf(SUN[1], SUN[0], _power)
	_from_eyes.light_energy = TOWARD * _power


## The hall's lamp casts the shadows there.
static func belongs_to_hall(node: Node) -> void:
	if node is VisualInstance3D and not node is Light3D:
		node.layers = HALL
	for child in node.get_children():
		belongs_to_hall(child)


## What stands beyond the counter belongs to the hall; the rest is left as it is.
static func sort_rooms(node: Node) -> void:
	if node is GeometryInstance3D and (node.global_transform * node.get_aabb()).end.z < HALL_LINE:
		node.layers = HALL
	for child in node.get_children():
		sort_rooms(child)


## All of `node` is lit by the lamps of one room.
static func put_in(node: Node, room: int) -> void:
	if node is GeometryInstance3D:
		node.layers = room
	for child in node.get_children():
		put_in(child, room)


## For what is carried: a tray keeps its colour in hands, on a counter and in every room.
static func light_evenly(node: Node) -> void:
	if node is GeometryInstance3D:
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:  # a twin made for the lamps: none here
			node.layers = 0
		else:
			node.layers = EVEN
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		light_evenly(child)


## A mesh that glows as long as there is power.
static func electric(mesh: MeshInstance3D) -> void:
	mesh.set_meta("full", mesh.material_override.emission_energy_multiplier)
	mesh.set_meta("color", mesh.material_override.albedo_color)
	mesh.add_to_group(GLOWS)


static func lamp(parent: Node, pos: Vector3, energy: float, reach: float, color: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_energy = energy
	light.omni_range = reach
	light.light_color = color
	light.set_meta("full", energy)
	light.add_to_group(LAMPS)
	parent.add_child(light)
	return light


func _add_environment() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = DAY[0]
	e.ambient_light_energy = DAY[1]
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.88
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.03
	e.glow_enabled = true
	e.glow_intensity = 0.12
	_environment = e
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	add_to_group(Seasons.SHOWS_SEASONS)
	show_season(Seasons.now)


func show_season(season: int) -> void:
	_environment.background_color = Seasons.SKIES[season]


## Faint, from almost straight above. It casts no shadow: too faint to be worth drawing everything again.
func _add_sun() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-78, 25, 0)
	sun.light_energy = SUN[0]
	sun.light_color = Color(1.0, 0.97, 0.92)
	add_child(sun)
	_sun = sun


## `back`: z of the back wall of the kitchen.
func fit(back: float) -> void:
	_by_the_back.position.z = 0.0 if back > 4.0 else -1.1


func _add_ceiling_lamps() -> void:
	_by_the_back = Shapes.pivot(self)
	for x: float in [-4.0, 0.0, 4.0]:
		for z: float in [0.0, -6.0, -10.0]:
			ceiling_panel(self, Vector3(x, 2.97, z))
		ceiling_panel(_by_the_back, Vector3(x, 2.97, 3.5))


## A flat lamp on the ceiling. Only its look: `lamp` gives the light.
static func ceiling_panel(parent: Node, pos: Vector3) -> void:
	var around := Shapes.rbox(parent, Vector3(1.32, 0.05, 0.52), pos + Vector3(0, 0.015, 0), Palette.STEEL)
	var panel := Shapes.rbox(parent, Vector3(1.2, 0.04, 0.4), pos - Vector3(0, 0.005, 0), Color.WHITE)
	panel.material_override = Materials.glowing(Color(1, 0.96, 0.86), Color(1.0, 0.92, 0.76), 0.6)
	electric(panel)
	for piece: MeshInstance3D in [around, panel]:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

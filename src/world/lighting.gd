extends Node3D
## Soft warm light: one big lamp in the middle of each room casts the
## shadows, weaker ones only fill in the corners. All go out in a power cut:
## then only the blue daylight of the windows is left.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")

const ROOMS := [1.6, -7.4]  # the middle of the kitchen and of the hall, along z
const WARM := Color(1.0, 0.94, 0.82)
const DAY := [Color(1.0, 0.96, 0.9), 0.56]  # what lights everything a little: with power…
const DARK := [Color(0.5, 0.6, 0.95), 0.36]  # …and without
const LAMPS := "lamps"  # groups: what gives light, and what glows
const GLOWS := "glows"

var game: Node
var _environment: Environment
var _power := 1.0  # 0 = dark
var _flicker := 0.0  # seconds left


func _ready() -> void:
	_add_environment()
	_add_sun()
	for z: float in ROOMS:
		var center := lamp(self, Vector3(0, 2.75, z), 0.31, 9.5, WARM)
		center.omni_attenuation = 0.4
		center.shadow_enabled = true
		center.shadow_blur = 1.2
		center.shadow_opacity = 0.6
		center.light_size = 0.12
		for x: float in [-4.6, 4.6]:
			lamp(self, Vector3(x, 2.5, z), 0.2, 6.0, WARM)
	_add_ceiling_lamps()
	game.service.power_changed.connect(func(_on: bool): _flicker = 0.7)


## Lamps stutter when the power goes and when it comes back.
func _process(delta: float) -> void:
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
	e.background_color = Color(0.62, 0.78, 0.92)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = DAY[0]
	e.ambient_light_energy = DAY[1]
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.86
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.03
	e.glow_enabled = true
	e.glow_intensity = 0.12
	_environment = e
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)


## Faint, from almost straight above: small shadows under everything.
func _add_sun() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-78, 25, 0)
	sun.light_energy = 0.1
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.shadow_enabled = true
	sun.shadow_blur = 2.5
	sun.light_angular_distance = 3.0
	sun.shadow_opacity = 0.55
	sun.directional_shadow_max_distance = 25.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL  # drawn once, not four times: indoors that is sharp enough
	add_child(sun)


func _add_ceiling_lamps() -> void:
	for x: float in [-4.0, 0.0, 4.0]:
		for z: float in [3.5, 0.0, -6.0, -10.0]:
			ceiling_panel(self, Vector3(x, 2.97, z))


## A flat lamp on the ceiling. Only its look: `lamp` gives the light.
static func ceiling_panel(parent: Node, pos: Vector3) -> void:
	var around := Shapes.rbox(parent, Vector3(1.32, 0.05, 0.52), pos + Vector3(0, 0.015, 0), Palette.STEEL)
	var panel := Shapes.rbox(parent, Vector3(1.2, 0.04, 0.4), pos - Vector3(0, 0.005, 0), Color.WHITE)
	panel.material_override = Materials.glowing(Color(1, 0.96, 0.86), Color(1.0, 0.92, 0.76), 0.6)
	electric(panel)
	for piece: MeshInstance3D in [around, panel]:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

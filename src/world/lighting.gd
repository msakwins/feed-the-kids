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
const HELD := 128  # what that cook carries: the same as EVEN, with a light from the eyes that tilts with them
const BUBBLE := 32  # the food over the heads of kids: as clear in a power cut as before it
const IN_BUBBLE := [0.36, 0.95]  # how strong its light is, with power and without: there is less around then
const LEVEL := 0.35  # how far down they look when what they carry is flat
const HALL := 2  # …until `belongs_to_hall`
const BETWEEN := 64  # the wall between both: each side is lit by the lamp of its own room
const HALL_LINE := -2.4  # z: what is beyond is in the hall…
const WALL_LINE := -3.05  # …if its middle is past the wall
const IS_BETWEEN := "between"  # a note on the pieces of that wall
const CEILING := 256  # lit evenly: those lights are right under it, they would leave a bright spot where no lamp hangs
const IS_CEILING := "ceiling"  # a note on it
const UPWARD := 0.3  # what lights it
const LEAST := 0.72  # how strong the light is in a room without any ceiling lamp…
const MOST := 1.15  # …and with twice as many as at the start
const FOLLOWS := 0.7  # how much it moves with them
const LAMPS := "lamps"  # groups: what gives light, and what glows
const GLOWS := "glows"

var game: Node
var _environment: Environment
var _follow := []  # [a light of the kitchen or of the hall, its room, its place and its strength with the lamps of the start, which side: -1, 0, 1]
var _sun: DirectionalLight3D
var _from_eyes: DirectionalLight3D  # only on EVEN
var _on_held: DirectionalLight3D  # only on HELD
var _on_bubbles: DirectionalLight3D  # only on BUBBLE, from the eyes too
var _on_ceiling: DirectionalLight3D  # only on CEILING, from below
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
	_on_held = _from_eyes.duplicate()
	_on_held.light_cull_mask = HELD
	add_child(_on_held)
	_on_bubbles = _from_eyes.duplicate()
	_on_bubbles.light_cull_mask = BUBBLE
	_on_bubbles.light_energy = IN_BUBBLE[0]
	add_child(_on_bubbles)
	_on_ceiling = _from_eyes.duplicate()
	_on_ceiling.light_cull_mask = CEILING
	_on_ceiling.light_color = WARM
	_on_ceiling.light_energy = UPWARD
	_on_ceiling.light_specular = 0.0
	_on_ceiling.rotation.x = PI / 2.0
	add_child(_on_ceiling)
	for z: float in ROOMS:
		var center := lamp(self, Vector3(0, 2.75, z), 0.31, 9.5, WARM)
		center.omni_attenuation = 0.4
		center.shadow_enabled = true
		center.shadow_blur = 1.2
		center.shadow_opacity = 0.6
		center.light_size = 0.12
		var own := HALL if z < HALL_LINE else KITCHEN
		center.light_cull_mask = own + BETWEEN
		var twin := lamp(self, center.position, center.light_energy * TWIN, center.omni_range, WARM)
		twin.omni_attenuation = center.omni_attenuation
		twin.light_size = center.light_size
		twin.light_cull_mask = HALL + KITCHEN + EVEN + HANDS + HELD - own
		_follow += [[center, own == HALL, center.position, center.light_energy, 0], [twin, own == HALL, twin.position, twin.light_energy, 0]]
		for x: float in [-4.6, 4.6]:
			var side := lamp(self, Vector3(x, 2.5, z), 0.2, 6.0, WARM)
			_follow.append([side, z < HALL_LINE, side.position, side.light_energy, signf(x)])
	game.service.power_changed.connect(func(_on: bool): _flicker = 0.7)


## Lamps stutter when the power goes and when it comes back.
func _process(delta: float) -> void:
	var eyes := get_viewport().get_camera_3d()
	if eyes != null:
		_from_eyes.global_rotation = Vector3(-0.5, eyes.global_rotation.y, 0)
		_on_bubbles.global_rotation = _from_eyes.global_rotation
		var tilt := eyes.global_rotation.x + LEVEL
		_on_held.global_rotation = Vector3(-0.5 + tilt, eyes.global_rotation.y, 0)
		_on_held.light_energy = TOWARD * _power * (1.0 + 0.4 * tilt * tilt)  # the lamps above give less to what is not flat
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
	_on_ceiling.light_energy = UPWARD * _power
	_on_bubbles.light_energy = lerpf(IN_BUBBLE[1], IN_BUBBLE[0], _power)


## The hall's lamp casts the shadows there.
static func belongs_to_hall(node: Node) -> void:
	if node is VisualInstance3D and not node is Light3D:
		node.layers = HALL
	for child in node.get_children():
		belongs_to_hall(child)


## What stands beyond the counter belongs to the hall; the rest is left as it is.
static func sort_rooms(node: Node) -> void:
	if node.has_meta(IS_BETWEEN):
		node.layers = BETWEEN
	elif node.has_meta(IS_CEILING):
		node.layers = CEILING
	elif node is GeometryInstance3D:
		var box: AABB = node.global_transform * node.get_aabb()
		if box.end.z < HALL_LINE and box.get_center().z < WALL_LINE:  # not what hangs on the wall of the kitchen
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
static func light_evenly(node: Node, layer := EVEN) -> void:
	if node is GeometryInstance3D:
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:  # a twin made for the lamps: none here
			node.layers = 0
		else:
			node.layers = layer
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		light_evenly(child, layer)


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
	light.light_cull_mask &= ~CEILING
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


## The light of a room comes from where its lamps hang, and there is a little more of it with more of them. Never much less.
func follow_lamps() -> void:
	for each: Array in _follow:
		var now: Array = game.decor.lamps(each[1])
		var first: Array = game.decor.first_spots(each[1])
		var share := clampf(float(now.size()) / first.size(), 0.0, 2.0)
		var strength := lerpf(LEAST, 1.0, share) if share < 1.0 else lerpf(1.0, MOST, share - 1.0)
		var moved := Vector2.ZERO if now.is_empty() else (_middle(now) - _middle(first)) * FOLLOWS
		if each[4] != 0:  # those on one side: more light where there are more lamps
			strength *= clampf(1.0 + each[4] * moved.x * 0.2, 0.6, 1.4)
		each[0].position = each[2] + Vector3(moved.x if each[4] == 0 else 0.0, 0, moved.y)
		each[0].set_meta("full", each[3] * strength)
		each[0].light_energy = each[3] * strength * _power


func _middle(spots: Array) -> Vector2:
	return spots.reduce(func(sum, spot): return sum + spot, Vector2.ZERO) / spots.size()


## A flat lamp on the ceiling. Only its look: `lamp` gives the light.
static func ceiling_panel(parent: Node, pos: Vector3) -> void:
	var around := Shapes.rbox(parent, Vector3(1.32, 0.05, 0.52), pos + Vector3(0, 0.015, 0), Palette.STEEL)
	var panel := Shapes.rbox(parent, Vector3(1.2, 0.04, 0.4), pos - Vector3(0, 0.005, 0), Color.WHITE)
	panel.material_override = Materials.glowing(Color(1, 0.96, 0.86), Color(1.0, 0.92, 0.76), 0.6)
	electric(panel)
	for piece: MeshInstance3D in [around, panel]:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

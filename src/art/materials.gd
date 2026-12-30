extends RefCounted
## Materials: matte, textured, and shared between everything of the same colour.

const Palette = preload("res://src/art/palette.gd")
const Textures = preload("res://src/art/textures.gd")
const Themes = preload("res://src/art/themes.gd")

## surface -> [texture repeats per metre, roughness]. Repeats 0 = wrapped
## around the shape (spheres and lathes) instead of projected from the sides.
const SURFACES := {
	"smooth": [0.0, 0.8],  # clean paint, no texture
	"knob": [0.0, 0.8],  # small and round: a shadow would cut it in two
	"clean": [0.0, 0.75],  # the same on food, which keeps its colours
	"steel": [2.0, 0.75], "wood": [1.2, 0.85], "plaster": [0.7, 0.92], "ceiling": [1.0, 0.95],
	"lino": [0.6, 0.88], "enamel": [1.6, 0.8], "grain": [3.0, 0.85], "cardboard": [3.0, 0.95],
	"jute": [5.0, 0.95], "bread": [5.0, 0.9],
	"fabric": [5.0, 0.95], "fleece": [4.0, 0.95], "denim": [5.0, 0.95], "knit": [3.2, 0.95], "gingham": [4.0, 0.95],
	"breaded": [1.3, 0.95], "cheese": [1.4, 0.85],  # on foods built at size 1, then scaled
	"hair": [2.0, 0.95], "face": [0.0, 0.85], "face_freckles": [0.0, 0.85],
	"potato": [0.0, 0.85], "peeled": [0.0, 0.85],
}

## Clean paint, without a texture: machines, metal and plastic.
const SMOOTH := ["enamel", "steel", "grain"]

const NEARER := 0.4  # how far what is held is drawn, as a share of how far it is

## These follow the kitchen's set of colours; wood, fabric and food keep their own.
const THEMED := ["smooth", "knob", "enamel", "grain", "plaster", "lino"]

static var _tiles := []  # [material, "wall"]
static var _made := {}
static var _painted_like := {}  # see painted_like()


## The shared material for a colour. `surface` "" = whatever the palette says.
static func of(color: Color, surface := "") -> StandardMaterial3D:
	if surface == "":
		surface = Palette.surfaces.get(color, "grain")
	var key := "%s|%s" % [color, surface]
	if not _made.has(key):
		var m := _make(_now(color, surface), surface)
		m.set_meta("color", color)
		m.set_meta("surface", surface)
		_made[key] = m
	return _made[key]


static func _now(color: Color, surface: String) -> Color:
	return Themes.now(color) if surface in THEMED and color.a == 1.0 else color


## Another set of colours: everything already there changes at once.
static func repaint(set_of_colors: int) -> void:
	Themes.chosen = posmod(set_of_colors, Themes.ALL.size())
	for m: Material in _made.values():
		if m.has_meta("paint") or not m.has_meta("color"):
			continue
		m.albedo_color = _now(m.get_meta("color"), m.get_meta("surface"))
	for it: Array in _tiles:
		it[0].albedo_texture = Textures.tiles(Themes.tiles(it[1]))


## A material of its own that glows: lamps, screens, windows.
static func glowing(color: Color, glow: Color, energy := 1.0) -> StandardMaterial3D:
	var m := _make(color, "grain")
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = energy
	return m


## A picture from the icons, in ink.
static func printed(icon: String) -> StandardMaterial3D:
	if not _made.has(icon):
		var m := _make(Color.WHITE, "smooth")
		m.albedo_texture = load("res://assets/icons/%s.svg" % icon)
		_made[icon] = m
	return _made[icon]


## A soft cartoon edge light on everything under `node`, for people.
static func add_rim(node: Node) -> void:
	for child in node.get_children():
		add_rim(child)
	if not node is MeshInstance3D or not node.material_override is StandardMaterial3D:
		return
	var plain: StandardMaterial3D = node.material_override
	if plain.rim_enabled or plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	if not _made.has(plain):
		var m: StandardMaterial3D = plain.duplicate()
		m.rim_enabled = true
		m.rim = 0.25
		m.rim_tint = 0.6
		_made[plain] = m
	node.material_override = _made[plain]


## For what the cook of this game holds: drawn a little nearer than it is, so that it never sinks into
## a machine or a counter they stand against.
static func hold_near(node: Node) -> void:
	for child in node.get_children():
		hold_near(child)
	if node is Sprite3D:
		node.no_depth_test = true
	elif node is MultiMeshInstance3D and node.material_override == null:  # a heap of food
		node.material_override = _nearer(node.multimesh.mesh.surface_get_material(0))
	elif node is GeometryInstance3D and node.material_override != null:
		node.material_override = _nearer(node.material_override)
	elif node is MeshInstance3D and node.mesh != null:
		for i in node.mesh.get_surface_count():
			node.set_surface_override_material(i, _nearer(node.get_active_material(i)))


static func _nearer(m: Material) -> Material:
	if m == null:
		return null
	if m is ShaderMaterial and m.shader.resource_path.get_file() in ["liquid.gdshader", "burnt.gdshader"]:  # each has its own already
		m.set_shader_parameter("nearer", NEARER)
		return m
	var key := "near|%d" % m.get_instance_id()
	if not _made.has(key):
		var near: Material = m.duplicate()
		if near is ShaderMaterial:
			near.set_shader_parameter("nearer", NEARER)
		else:
			near.use_z_clip_scale = true
			near.z_clip_scale = NEARER
		_made[key] = near
	return _made[key]


## Gives everything under `node` a colour of its own; null = back to the kitchen's.
static func paint(node: Node, color) -> void:
	for child in node.get_children():
		paint(child, color)
	if not node is MeshInstance3D or node.mesh == null:
		return
	if node.material_override != null:
		node.material_override = _repainted(node.material_override, color)
		return
	for i in node.mesh.get_surface_count():
		node.set_surface_override_material(i, _repainted(node.get_active_material(i), color))


static func _repainted(m: Material, color) -> Material:
	if m == null or not m.has_meta("color") or not Themes.takes_paint(m.get_meta("color")):
		return m
	var plain: Color = m.get_meta("color")
	var surface: String = m.get_meta("surface")
	if color == null:
		return of(plain, surface)
	var key := "%s|%s|%s" % [plain, surface, color]
	if not _made.has(key):
		var painted := _make(Themes.painted(plain, color), surface)
		painted.set_meta("color", plain)
		painted.set_meta("surface", surface)
		painted.set_meta("paint", color)
		_made[key] = painted
	return _made[key]


## The same as `m`, but its colour comes from the points of the mesh: one for many colours.
static func painted_like(m: StandardMaterial3D) -> StandardMaterial3D:
	var key := "%s|%s" % [m.get_meta("surface"), m.rim_enabled]
	if not _painted_like.has(key):
		var it: StandardMaterial3D = m.duplicate()
		it.albedo_color = Color.WHITE
		it.vertex_color_is_srgb = true
		_painted_like[key] = it
	return _painted_like[key]


## Checkered tiles for a "wall", projected in world space so they stay square on any box.
static func tiles(what: String, per_metre: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Textures.tiles(Themes.tiles(what))
	_tiles.append([m, what])
	m.roughness = 0.8
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * per_metre
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## `color`, a touch lighter (shade < 0) or darker (shade > 0).
static func shaded(color: Color, shade: float) -> Color:
	return color.darkened(shade) if shade > 0.0 else color.lightened(-shade)


## Snapped colours, so food browning slowly reuses a few materials.
static func snapped_color(c: Color) -> Color:
	return Color(snappedf(c.r, 0.03), snappedf(c.g, 0.03), snappedf(c.b, 0.03))


static func _make(color: Color, surface: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true  # painted shading; meshes without colours count as white
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.7
		return m
	var look: Array = SURFACES[surface]
	if surface == "knob":
		m.disable_receive_shadows = true
	if surface in ["smooth", "knob"]:
		return m
	m.roughness = look[1]
	if surface in SMOOTH or surface == "clean":
		return m
	if surface.begins_with("face"):  # light wraps softly around it: a hard edge across a face looks dirty
		m.disable_receive_shadows = true
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.albedo_texture = Textures.surface(surface)
	if Textures.RELIEFS.has(surface):
		m.normal_enabled = true
		m.normal_texture = Textures.relief(surface)
	if look[0] > 0.0:
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * look[0]
	return m

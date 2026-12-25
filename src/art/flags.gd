extends RefCounted
## The flags of the countries whose dishes are on the menu, for the garlands of the hall.

const Shapes = preload("res://src/art/shapes.gd")

const PICTURES := "res://assets/flags/%s.svg"
const HIGH := 0.21
const LONGEST := 0.37
const FOLDS := 10
const WAVE := 0.012  # how deep the folds of the cloth are

static var _looks := {}
static var _cloths := {}


## Hung by its upper edge at `at`, seen from both sides.
static func build(parent: Node, country: String, at: Vector3) -> MeshInstance3D:
	var picture: Texture2D = load(PICTURES % country)
	if not _looks.has(country):
		var look := StandardMaterial3D.new()
		look.albedo_texture = picture
		look.roughness = 1.0
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
		look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_looks[country] = look
	var wide := minf(LONGEST, HIGH * picture.get_width() / picture.get_height())
	var it := MeshInstance3D.new()
	it.mesh = _cloth(Vector2(wide, wide * picture.get_height() / picture.get_width()))
	it.material_override = _looks[country]
	it.position = at
	parent.add_child(it)
	return it


static func _cloth(size: Vector2) -> ArrayMesh:
	if _cloths.has(size):
		return _cloths[size]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in FOLDS:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var u := (i + corner.x) / FOLDS
			st.set_uv(Vector2(u, corner.y))
			st.set_normal(Vector3(-WAVE * TAU * 1.5 / size.x * cos(u * TAU * 1.5) * corner.y, 0, 1).normalized())
			st.add_vertex(Vector3((u - 0.5) * size.x, -corner.y * size.y, WAVE * sin(u * TAU * 1.5) * corner.y))
	_cloths[size] = Shapes.shared(st)
	return _cloths[size]

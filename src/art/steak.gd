extends RefCounted
## Steaks hachés: rough minced beef (made by tools/bake_steak.gd).

const SteakShader := preload("res://src/art/steak.gdshader")
const Baked := preload("res://assets/steaks.res")

const STEPS := 12.0  # different colours from raw to grilled

static var _materials := {}


## `which`: any number, there are a few different ones.
static func build(parent: Node3D, radius: float, which: int) -> MeshInstance3D:
	var steaks: Array = Baked.get_meta("steaks")
	which = which % steaks.size()
	var it := MeshInstance3D.new()
	it.mesh = steaks[which].mesh
	it.scale = Vector3.ONE * radius
	it.set_meta("which", which)
	parent.add_child(it)
	return it


## `done`: 0 = raw, 1 = grilled.
static func cook(steak: MeshInstance3D, done: float, burnt: bool) -> void:
	steak.material_override = _material(steak.get_meta("which"), snappedf(clampf(done, 0.0, 1.0), 1.0 / STEPS), burnt)


static func _material(which: int, done: float, burnt: bool) -> ShaderMaterial:
	var key := "%d %.3f %s" % [which, done, burnt]
	if not _materials.has(key):
		var pictures: Dictionary = Baked.get_meta("steaks")[which]
		var m := ShaderMaterial.new()
		m.shader = SteakShader
		m.set_shader_parameter("raw", pictures.raw)
		m.set_shader_parameter("grilled", pictures.done)
		m.set_shader_parameter("raw_facing", pictures.raw_facing)
		m.set_shader_parameter("grilled_facing", pictures.done_facing)
		m.set_shader_parameter("done", done)
		m.set_shader_parameter("burnt", 1.0 if burnt else 0.0)
		_materials[key] = m
	return _materials[key]

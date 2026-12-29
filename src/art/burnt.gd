extends RefCounted
## Food that was forgotten on the heat: it keeps its shape and what is left of its colours, under soft
## black patches and a little ash (burnt.gdshaderinc).

const LOOK := preload("res://src/art/burnt.gdshader")
const Steak = preload("res://src/art/steak.gd")
const NEVER := ["enamel", "steel"]  # the dish it is in
const IS := "is_burnt"
const WAS := "before_it_burnt"  # the material a piece had


## Burns `food` and everything under it. The patches go by where it lies: two of the same differ, and
## they run on from one slice to the next.
static func burn(food: Node3D) -> void:
	if food.has_meta(IS):
		return
	food.set_meta(IS, true)
	var under := food.get_parent_node_3d()
	var size := under.global_basis.get_scale() if under != null and under.is_inside_tree() else Vector3.ONE
	_burn(food, Transform3D(Basis.from_scale(size)) * food.transform)


## The next one, in the same place, is fresh.
static func undo(food: Node) -> void:
	for child in food.get_children():
		undo(child)
	if food.has_meta(IS):
		food.remove_meta(IS)
	if food.has_meta(WAS):
		var was: Array = food.get_meta(WAS)
		food.material_override = was[0]
		for i in was.size() - 1:
			food.set_surface_override_material(i, was[i + 1])
		food.remove_meta(WAS)


## `at`: where it is on the food.
static func _burn(piece: Node3D, at: Transform3D) -> void:
	for child in piece.get_children():
		if child is Node3D:
			_burn(child, at * child.transform)
	if piece is MeshInstance3D and piece.has_meta("which"):
		Steak.cook(piece, 1.0, true)
	elif piece is MultiMeshInstance3D and piece.multimesh != null:  # a heap
		_change(piece, piece.material_override if piece.material_override != null else piece.multimesh.mesh.surface_get_material(0), at)
	elif piece is MeshInstance3D and piece.mesh != null:
		if piece.material_override != null or piece.mesh.get_surface_count() == 1:
			_change(piece, piece.get_active_material(0), at)
		elif not piece.has_meta(WAS):  # put together with its shadow (settle.gd)
			var was: Array = [null]
			for i: int in piece.mesh.get_surface_count():
				was.append(piece.get_surface_override_material(i))
				if _can_burn(piece.get_active_material(i)):
					piece.set_surface_override_material(i, _burnt(piece.get_active_material(i), at))
			piece.set_meta(WAS, was)


static func _can_burn(m: Material) -> bool:
	return m is StandardMaterial3D and not m.get_meta("surface", "") in NEVER  # the others are shadows


static func _change(piece: GeometryInstance3D, m: Material, at: Transform3D) -> void:
	if not _can_burn(m) or piece.has_meta(WAS):
		return
	piece.set_meta(WAS, [piece.material_override])  # in a list: a meta can't be nothing
	piece.material_override = _burnt(m, at)


static func _burnt(m: StandardMaterial3D, at: Transform3D) -> ShaderMaterial:
	var burnt := ShaderMaterial.new()
	burnt.shader = LOOK
	burnt.set_shader_parameter("color", m.albedo_color)
	burnt.set_shader_parameter("points_are_srgb", m.vertex_color_is_srgb)
	burnt.set_shader_parameter("at", Projection(at))
	return burnt

extends RefCounted
## Makes the canteen light to draw. Machines and rooms are built from hundreds of small
## pieces; those that never move apart are put together here, once they are built.
##
## What a script keeps in a variable may move, hide or change: it stays on its own, and
## so does what is in a group, has notes (meta), is see-through (but soft shadows) or is hidden. A node with
## the note APART is left as it is, for code that goes through its children.

const Shapes = preload("res://src/art/shapes.gd")
const Materials = preload("res://src/art/materials.gd")

const APART := "apart"
const CELL := 5.0  # metres: rooms are put together in blocks, so that each has its own lamps
const STRETCHED := 1.3  # a texture on a piece that is scaled more than this would change

## Putting pieces together takes long: tools/bake_meshes.gd does it once for the canteen, and saves it
## with the other shapes. What is missing there is made on the spot.
static var baked := {}  # what the pieces are -> [what is seen, its shadow, where each material comes from]
static var saved := {}  # what the pieces are -> the same with numbers of Shapes.store, -1 = no shadow
static var missed := 0
static var _made := {}  # key -> see _join
static var _apart := {}  # key -> a node with what could not be put together: heaps, what is see-through


## Everything under `root`. `also`: others whose variables hold nodes of it.
static func still(root: Node3D, also: Array = []) -> void:
	if not Shapes.is_drawn():
		return
	var kept := {}
	for it: Object in also:
		_keep_all(it, kept)
	_keep_under(root, kept)
	_settle(root, kept)


## For what is made many times the same way: true if `key` was made before, and now is in `node`.
static func again(node: Node3D, key: String) -> bool:
	if not _made.has(key):
		return false
	_show(node, _made[key])
	if _apart.has(key):
		for piece: Node in _apart[key].get_children():
			node.add_child(piece.duplicate())
	return true


## One of many alike, at `at`: `put` makes the first one, under the node it is given. The next ones cost nothing.
static func copy(parent: Node, at: Vector3, key: String, put: Callable) -> Node3D:
	var it := Shapes.pivot(parent, at)
	if not again(it, key):
		put.call(it)
		whole(it, key)
	return it


## All that is under `node` in one piece, whatever holds it, with as few materials as possible:
## colours are painted on the points. For people and food, which keep their colours.
static func whole(node: Node3D, key := "") -> void:
	if not Shapes.is_drawn():
		return
	var pieces := []
	_collect(node, Transform3D.IDENTITY, null, pieces, [])
	var made := _join(pieces, true)
	_clear(pieces, node)
	if key != "":
		_made[key] = made
		if node.get_child_count() > 0:
			_apart[key] = Node3D.new()
			for piece in node.get_children():
				_apart[key].add_child(piece.duplicate())
	_show(node, made)


static func _keep_under(node: Node, kept: Dictionary) -> void:
	if node.get_script() != null:
		_keep_all(node, kept)
	for child in node.get_children():
		_keep_under(child, kept)


static func _keep_all(it: Object, kept: Dictionary) -> void:
	for property: Dictionary in it.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_keep(it.get(property.name), kept)


static func _keep(value, kept: Dictionary) -> void:
	if value is Array:
		for one in value:
			_keep(one, kept)
	elif value is Dictionary:
		for key in value:
			_keep(key, kept)
			_keep(value[key], kept)
	elif typeof(value) == TYPE_OBJECT and is_instance_valid(value) and value is Node3D:
		kept[value] = true


static func _settle(root: Node3D, kept: Dictionary) -> void:
	if root.has_meta(APART):
		return
	var pieces := []
	var joints := []
	_collect(root, Transform3D.IDENTITY, kept, pieces, joints)
	var blocks := {}
	for piece: Array in pieces:
		var box: AABB = piece[1] * piece[0].get_aabb()
		var big := box.get_longest_axis_size() > CELL
		var block = piece[0] if big else Vector3i((box.get_center() / CELL).round())
		blocks.get_or_add(block, []).append(piece)
	for block: Array in blocks.values():
		if block.size() > 1:
			var made := _join(block, false)
			_clear(block, root)
			_show(root, made)
	for joint: Node3D in joints:
		_settle(joint, kept)


## `kept`: null = everything that shows. `pieces`: [mesh instance, its place under the root]. `joints`: what may move on its own.
static func _collect(node: Node3D, at: Transform3D, kept, pieces: Array, joints: Array) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		if not child.visible or kept != null and (kept.has(child) or child.get_script() != null or not child.get_groups().is_empty() or not child.get_meta_list().is_empty()):
			joints.append(child)
			continue
		var there: Transform3D = at * child.transform
		if child is MeshInstance3D and _can_join(child, there):
			pieces.append([child, there])
		_collect(child, there, kept, pieces, joints)


static func _can_join(piece: MeshInstance3D, at: Transform3D) -> bool:
	if piece.mesh == null or at.basis.determinant() <= 0.0:
		return false
	var scaled := at.basis.get_scale()
	var stretched := scaled[scaled.max_axis_index()] > STRETCHED or scaled[scaled.min_axis_index()] < 1.0 / STRETCHED
	for i in piece.mesh.get_surface_count():
		if piece.get_active_material(i) == Shapes.soft_shadow():
			continue
		var look := piece.get_active_material(i) as StandardMaterial3D
		if look == null or look.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or stretched and look.uv1_triplanar and not look.uv1_world_triplanar:
			return false
	return true


## [the mesh that is seen, the one that casts its shadow or null, the materials of the first]
static func _join(pieces: Array, painted: bool) -> Array:
	var what := _describe(pieces, painted)
	if not baked.has(what):
		if saved.has(what):
			var from: Array = saved[what]
			baked[what] = [Shapes.store.mesh(from[0]), Shapes.store.mesh(from[1]) if from[1] >= 0 else null, from[2]]
		else:
			missed += 1
			baked[what] = _build(pieces, painted)
	var it: Array = baked[what]
	return [it[0], it[1], it[2].map(func(from): return _look(pieces, from, painted))]


## Those nothing shows any more: another school, another season. They are still saved.
static func forget_unused() -> void:
	for what: int in baked.keys():
		if saved.has(what) and baked[what][0].get_reference_count() == 1:
			baked.erase(what)


static func _look(pieces: Array, from: Vector2i, painted: bool) -> Material:
	var look: Material = pieces[from.x][0].get_active_material(from.y)
	return Materials.painted_like(look) if painted and look.has_meta("surface") else look


## The same pieces at the same places give the same words.
static func _describe(pieces: Array, painted: bool) -> int:
	var all := [painted]
	var looks := []
	for piece: Array in pieces:
		var it: MeshInstance3D = piece[0]
		var at: Transform3D = piece[1]
		var box := it.mesh.get_aabb()
		for part: Vector3 in [at.origin, at.basis.x, at.basis.y, at.basis.z, box.position, box.size]:
			all.append(Vector3i((part * 1913.0 + Vector3.ONE * 0.317).round()))
		all.append(it.cast_shadow)
		for i in it.mesh.get_surface_count():
			var look := it.get_active_material(i)
			if painted and look.has_meta("surface"):
				all.append(look.get_meta("surface"))
				all.append(look.albedo_color.to_html())
			else:  # only which ones are alike
				if not look in looks:
					looks.append(look)
				all.append(looks.find(look))
	return all.hash()


static func _build(pieces: Array, painted: bool) -> Array:
	var from: Array[Vector2i] = []
	var tools := {}  # material -> SurfaceTool
	var dark: SurfaceTool = null
	for n in pieces.size():
		var piece: Array = pieces[n]
		var it: MeshInstance3D = piece[0]
		for i in it.mesh.get_surface_count():
			var look: Material = it.get_active_material(i)
			var arrays := it.mesh.surface_get_arrays(i)
			var paint := Color.WHITE
			if painted and look.has_meta("surface"):
				paint = look.albedo_color
				look = Materials.painted_like(look)
			_paint(arrays, paint)
			if arrays[Mesh.ARRAY_INDEX] == null:  # added to others that have one, it would not be drawn
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(arrays[Mesh.ARRAY_VERTEX].size()))
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			if not tools.has(look):
				tools[look] = SurfaceTool.new()
				from.append(Vector2i(n, i))
				tools[look].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[look].append_from(one, 0, piece[1])
			if it.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				if dark == null:
					dark = SurfaceTool.new()
					dark.begin(Mesh.PRIMITIVE_TRIANGLES)
				dark.append_from(one, 0, piece[1])
	var seen := ArrayMesh.new()
	for look: Material in tools:
		tools[look].index()
		tools[look].commit(seen)
	if dark == null:
		return [seen, null, from]
	var points := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var all := dark.commit_to_arrays()
	arrays[Mesh.ARRAY_VERTEX] = all[Mesh.ARRAY_VERTEX]
	arrays[Mesh.ARRAY_INDEX] = all[Mesh.ARRAY_INDEX]
	points.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	dark.clear()
	dark.create_from(points, 0)
	dark.deindex()
	dark.index()
	return [seen, dark.commit(), from]


## Gives every point a colour: some pieces have shading painted on them, others none.
static func _paint(arrays: Array, color: Color) -> void:
	var points: int = arrays[Mesh.ARRAY_VERTEX].size()
	var colors := PackedColorArray()
	if arrays[Mesh.ARRAY_COLOR] == null:
		colors.resize(points)
		colors.fill(color)
	elif color == Color.WHITE:
		return
	else:
		var last := Color.WHITE
		var last_out := color
		for shade: Color in arrays[Mesh.ARRAY_COLOR]:
			if shade != last:
				last = shade
				last_out = color * shade.linear_to_srgb()
			colors.append(last_out)
	arrays[Mesh.ARRAY_COLOR] = colors


static func _clear(pieces: Array, root: Node3D) -> void:
	for i in range(pieces.size() - 1, -1, -1):
		var piece: Node = pieces[i][0]
		piece.mesh = null
		while piece != root and piece.get_child_count() == 0 and piece.get_class() in ["Node3D", "MeshInstance3D"] and piece.get_script() == null:
			var above := piece.get_parent()
			above.remove_child(piece)
			piece.queue_free()
			piece = above
			if piece is MeshInstance3D and piece.mesh != null:
				break


static func _show(root: Node3D, made: Array) -> void:
	var seen := MeshInstance3D.new()
	seen.mesh = made[0]
	for i in made[2].size():
		seen.set_surface_override_material(i, made[2][i])
	seen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(seen)
	if made[1] != null:
		var dark := MeshInstance3D.new()
		dark.mesh = made[1]
		dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		root.add_child(dark)

extends RefCounted
## Building blocks for everything in the game: rounded boxes, balls, tubes,
## lathe-turned shapes and soft painted shadows. Meshes are cached and shared.

const Materials = preload("res://src/art/materials.gd")
const ShadowShader = preload("res://src/art/shadow.gdshader")
const ShapeStore = preload("res://src/art/shape_store.gd")

## Meshes take long to make: those of the canteen are made once by tools/bake_meshes.gd.
## A missing one is made on the spot.
const BAKED := "res://assets/meshes.res"

static var baking := false  # while tools/bake_meshes.gd saves the shapes
static var store: ShapeStore  # the saved ones, null = none
static var _saved := {}  # name -> its number in the store
static var _meshes := {}
static var _merged := {}  # see merge()
static var _shadows := {}
static var _soft: ShaderMaterial
static var _drawn := DisplayServer.get_name() != "headless"


const TINY := 0.06  # screws, marks: too small for their shadow to be seen


## False on a server without a screen: putting pieces together would only take time.
static func is_drawn() -> bool:
	return baking or _drawn


## A shape made elsewhere, once.
static func kept(key: String, make: Callable) -> Mesh:
	if not _has(key):
		_meshes[key] = make.call()
	return _meshes[key]


## What `keep_meshes` saved: [the store, name -> number, see settle.gd]. Not on the main thread.
static func read_meshes() -> Array:
	var baked: Resource = load(BAKED)
	var names: Array = baked.get_meta("names")
	var numbers := {}
	for i in names.size():
		numbers[names[i]] = i
	return [ShapeStore.new(baked.get_meta("blocks")), numbers, baked.get_meta("together")]


static func use_meshes(read: Array) -> void:
	store = read[0]
	_saved = read[1]


## Whether it is made, or saved: then it is taken from there.
static func _has(key) -> bool:
	if _meshes.has(key):
		return true
	if not _saved.has(key):
		return false
	_meshes[key] = store.mesh(_saved[key])
	return true


## Those nothing shows any more, once they were put together. They are still saved.
static func forget_unused() -> void:
	for key in _meshes.keys():
		if _saved.has(key) and _meshes[key].get_reference_count() == 1:
			_meshes.erase(key)


## `together`: see settle.gd.
static func keep_meshes(together: Dictionary) -> void:
	var all := _meshes.values()
	var places := {}
	for key: int in together:
		var it: Array = together[key]
		places[key] = [all.size(), all.size() + 1 if it[1] != null else -1, it[2]]
		all.append_array(it.slice(0, 2) if it[1] != null else [it[0]])
	if not all.all(ShapeStore.can_pack):
		push_error("Only meshes made of points, without a material, can be saved")
		return
	var baked := Resource.new()
	baked.set_meta("names", _meshes.keys())
	baked.set_meta("together", places)
	baked.set_meta("blocks", ShapeStore.pack(all))
	ResourceSaver.save(baked, BAKED)


## A coloured piece. Its surface follows its colour, unless `surface` says otherwise.
static func part(parent: Node, mesh: Mesh, pos: Vector3, color: Color, surface := "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.material_override = Materials.of(color, surface)
	if mesh.get_aabb().get_longest_axis_size() < TINY:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


static func rbox(parent: Node, size: Vector3, pos: Vector3, color: Color, radius := -1.0, surface := "") -> MeshInstance3D:
	return part(parent, rounded_box(size, radius), pos, color, surface)


## A round stick from `a` to `b`.
static func rod(parent: Node, a: Vector3, b: Vector3, radius: float, color: Color, surface := "smooth") -> MeshInstance3D:
	var it := cylinder(parent, radius, a.distance_to(b), (a + b) / 2.0, color, surface)
	it.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return it


static func sphere(parent: Node, radius: float, height: float, pos: Vector3, color: Color, surface := "") -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = height
	var around := 12 if radius < 0.02 else 20 if radius < 0.06 else 36 if radius < 0.16 else 64
	s.radial_segments = around
	s.rings = around / 2
	return part(parent, s, pos, color, surface)


static func cylinder(parent: Node, radius: float, height: float, pos: Vector3, color: Color, surface := "") -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 24 if radius < 0.06 else 64
	return part(parent, c, pos, color, surface)


## A ring lying flat.
static func ring(parent: Node, inner: float, outer: float, pos: Vector3, color: Color, surface := "") -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 48
	t.ring_segments = 10
	return part(parent, t, pos, color, surface)


## An empty node to turn or move several pieces together.
## Where the piece `i` of `n` lies, 1 = from one to the next: two rows, never four in a line. Up to four fill what they lie on; of
## eight, the first four are in the middle.
static func in_rows(i: int, n: int) -> Vector2:
	if n <= 4:
		return Vector2((i % 2 - 0.5) * 2.0, int(i / 2.0) - 0.5)
	return Vector2([-0.5, 0.5][i % 2] * (1.0 if i < 4 else 3.0), int(i / 2.0) % 2 - 0.5)


## The same on a tray for eight that cooks carry or serve from: the left half is filled first, and four leave the right one empty.
static func from_left(i: int) -> Vector2:
	return Vector2(i % 2 - 1.5 + 2.0 * int(i / 4.0), int(i / 2.0) % 2 - 0.5)


static func pivot(parent: Node, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## The room taken by all there is under `node`, seen from it.
static func bounds(node: Node3D, at := Transform3D.IDENTITY) -> AABB:
	var out := AABB()
	for piece in node.get_children():
		if not piece is Node3D or piece.is_queued_for_deletion():
			continue
		var there: Transform3D = at * piece.transform
		var its := bounds(piece, there)
		if piece is MeshInstance3D and piece.mesh != null:
			var own: AABB = there * piece.mesh.get_aabb()
			its = own if its.size == Vector3.ZERO else its.merge(own)
		if its.size != Vector3.ZERO:
			out = its if out.size == Vector3.ZERO else out.merge(its)
	return out


## A raised rim around a rectangular top at height `y`.
static func frame(parent: Node, size: Vector2, y: float, width: float, height: float, color: Color) -> void:
	for s in [-1.0, 1.0]:
		rbox(parent, Vector3(size.x, height, width), Vector3(0, y + height / 2.0, s * (size.y - width) / 2.0), color, minf(width, height) * 0.4)
		rbox(parent, Vector3(width, height, size.y - width), Vector3(s * (size.x - width) / 2.0, y + height / 2.0, 0), color, minf(width, height) * 0.4)


## A soft shadow painted on the surface under (or behind) an object.
## `size` is the object's footprint; the shadow fades out over `spread` around it.
static func shadow(parent: Node, size: Vector2, pos: Vector3, spread := 0.1, strength := 0.4, round := false) -> MeshInstance3D:
	var key := "%s|%.3f|%.2f|%s" % [size, spread, strength, round]
	if not _shadows.has(key):
		_shadows[key] = _shadow_mesh(size / 2.0, spread, strength, round)
	var m := MeshInstance3D.new()
	m.mesh = _shadows[key]
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## See shadow.gdshader for what each point says.
static func _shadow_mesh(half: Vector2, spread: float, strength: float, round: bool) -> ArrayMesh:
	var short := minf(half.x, half.y)
	var corner := short if round else short * 0.25
	var far := half + Vector2.ONE * spread
	var eighths := clampf(corner / spread * 8.0, 0.0, 255.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_color(Color(floorf(eighths) / 255.0, fposmod(eighths, 1.0), strength))
		st.set_uv(way * far / spread)
		st.set_uv2((half - Vector2.ONE * corner) / spread)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(way.x * far.x, 0, way.y * far.y))
	var mesh := shared(st)
	mesh.surface_set_material(0, soft_shadow())
	return mesh


static func soft_shadow() -> ShaderMaterial:
	if _soft == null:
		_soft = ShaderMaterial.new()
		_soft.shader = ShadowShader
		_soft.render_priority = -1
	return _soft


## The same, standing up on a wall that faces z.
static func wall_shadow(parent: Node, size: Vector2, pos: Vector3, spread := 0.1, strength := 0.4, round := false) -> MeshInstance3D:
	var m := shadow(parent, size, pos, spread, strength, round)
	m.rotation.x = PI / 2.0
	return m


## Turns the still pieces under `node` into one, with a surface for each material:
## much less to draw. Pieces can't move apart any more.
## `key`: a name for what is made many times the same way; it is then put together only once.
static func merge(node: Node3D, key := "") -> void:
	if not is_drawn():
		return
	if _merged.has(key):
		_replace(node, _merged[key])
		return
	var tools := {}  # [material, painted or not] -> SurfaceTool
	_gather(node, Transform3D.IDENTITY, tools)
	var mesh := ArrayMesh.new()
	for look: Array in tools:
		tools[look].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, look[0])
	if key != "":
		_merged[key] = mesh
	_replace(node, mesh)


static func _replace(node: Node3D, mesh: ArrayMesh) -> void:
	for piece in node.get_children():
		node.remove_child(piece)
		piece.free()
	var whole := MeshInstance3D.new()
	whole.mesh = mesh
	node.add_child(whole)


static func _gather(node: Node3D, at: Transform3D, tools: Dictionary) -> void:
	for piece: Node3D in node.get_children():
		var there := at * piece.transform
		if piece is MeshInstance3D:
			var key := [piece.material_override, piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != null]
			if not tools.has(key):
				tools[key] = SurfaceTool.new()
				tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key].append_from(piece.mesh, 0, there)
		_gather(piece, there, tools)


# --- Meshes ---

## Points used by several triangles are kept only once.
static func shared(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return st.commit()

## A box with rounded edges and corners. radius < 0 = picked from the size.
static func rounded_box(size: Vector3, radius := -1.0, seg := 0) -> ArrayMesh:
	var h := size / 2.0
	var r := radius
	if r < 0.0:
		r = clampf(minf(minf(size.x, size.y), size.z) * 0.16, 0.004, 0.06)
	r = minf(r, minf(minf(h.x, h.y), h.z) * 0.98)
	if seg == 0:  # tiny edges need fewer steps to look round
		seg = 2 if r < 0.006 else (3 if r < 0.013 else (4 if r < 0.03 else 6))
	var key := "%s|%.4f|%d" % [size, r, seg]
	if _has(key):
		return _meshes[key]

	var inner := h - Vector3.ONE * r
	# Along each axis: points bunched near the edges, where the rounding is.
	var samples := [[], [], []]
	for a in 3:
		var ii: float = inner[a]
		for i in seg + 1:
			samples[a].append(-ii - r * cos(PI / 2.0 * i / seg))
		for i in seg + 1:
			samples[a].append(ii + r * sin(PI / 2.0 * i / seg))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var su: Array = samples[u]
		var sv: Array = samples[v]
		for sgn in [-1.0, 1.0]:
			var face_n := Vector3.ZERO
			face_n[axis] = sgn
			for iu in su.size() - 1:
				for iv in sv.size() - 1:
					var c := []
					for uv in [[iu, iv], [iu + 1, iv], [iu + 1, iv + 1], [iu, iv + 1]]:
						var p := Vector3.ZERO
						p[axis] = sgn * h[axis]
						p[u] = su[uv[0]]
						p[v] = sv[uv[1]]
						c.append(_round(p, inner, r, face_n))
					_tri(st, c[0], c[1], c[2], h.y)
					_tri(st, c[0], c[2], c[3], h.y)
	var mesh := shared(st)
	_meshes[key] = mesh
	return mesh


static func _round(p: Vector3, inner: Vector3, r: float, face_n: Vector3) -> Array:
	var q := p.clamp(-inner, inner)
	var d := p - q
	var n := face_n if d.length() < 0.000001 else d.normalized()
	return [q + n * r, n]


## Godot draws clockwise triangles as front faces: order them so the
## outward normal faces the viewer.
## Boxes get a little darker toward the bottom, like soft shading painted on.
static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array, half_height: float) -> void:
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var pc: Vector3 = c[0]
	var n: Vector3 = a[1] + b[1] + c[1]
	if (pb - pa).cross(pc - pa).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for x in [a, b, c]:
		var k := 1.0
		if half_height > 0.03:
			var at: Vector3 = x[0]
			k = lerpf(0.8, 1.0, clampf((at.y / half_height + 1.0) / 2.0, 0.0, 1.0))
		st.set_color(Color(k, k, k))
		st.set_normal(x[1])
		st.add_vertex(x[0])


## A round object turned on a lathe: the profile is a list of (radius, height)
## points from the top centre down to the bottom centre. Smooth, many segments.
## UVs: u goes around, v follows the profile (like a sphere's).
## `lobes`: ribs all around, `depth` = how strong, as a share of the radius.
static func lathe(profile: PackedVector2Array, segments := 72, lobes := 0, depth := 0.0) -> ArrayMesh:
	var key := "lathe|%s|%d|%d|%.3f" % [profile, segments, lobes, depth]
	if _has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var count := profile.size()
	for i in count - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var va := i / float(count - 1)
		var vb := (i + 1) / float(count - 1)
		for s in segments:
			var t0 := TAU * s / segments
			var t1 := TAU * (s + 1) / segments
			var r0 := 1.0 + depth * cos(lobes * t0)
			var r1 := 1.0 + depth * cos(lobes * t1)
			var p00 := Vector3(cos(t0) * a.x * r0, a.y, sin(t0) * a.x * r0)
			var p01 := Vector3(cos(t1) * a.x * r1, a.y, sin(t1) * a.x * r1)
			var p10 := Vector3(cos(t0) * b.x * r0, b.y, sin(t0) * b.x * r0)
			var p11 := Vector3(cos(t1) * b.x * r1, b.y, sin(t1) * b.x * r1)
			var u0 := s / float(segments)
			var u1 := (s + 1) / float(segments)
			for v in [[p00, u0, va], [p11, u1, vb], [p01, u1, va], [p00, u0, va], [p10, u0, vb], [p11, u1, vb]]:
				st.set_uv(Vector2(v[1], v[2]))
				st.add_vertex(v[0])
	st.generate_normals()
	var mesh := shared(st)
	_meshes[key] = mesh
	return mesh


## Something round, its outline smooth. `points`: from the middle of the top to the middle of the bottom.
static func turned(points: Array, lobes := 0) -> ArrayMesh:
	const BETWEEN := 4
	var out := PackedVector2Array()
	for i in points.size() - 1:
		for k in BETWEEN:
			var at: Vector2 = points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], k / float(BETWEEN))
			out.append(Vector2(maxf(at.x, 0.0), at.y))
	out.append(points.back())
	return lathe(out, 72, lobes, 0.06 if lobes > 0 else 0.0)


## A flat oval laid around an upright cylinder, on its +z side.
static func printed(around: float, half: Vector2, turn := 0.0) -> ArrayMesh:
	var key := "printed|%.4f|%s|%.2f" % [around, half, turn]
	if _has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(ring: int, s: int) -> void:
		var flat := (Vector2.from_angle(TAU * s / 40.0) * half * (ring / 6.0)).rotated(turn)
		var way := Vector3(sin(flat.x / around), 0, cos(flat.x / around))
		st.set_normal(way)
		st.add_vertex(way * around + Vector3(0, flat.y, 0))
	for ring in 6:
		for s in 40:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				at.call(ring + corner.x, s + corner.y)
	var mesh := shared(st)
	_meshes[key] = mesh
	return mesh


## Something soft or folded: `levels` are [height, half its width, half its depth] from the
## bottom up. `square`: 2 = round, more = boxier. `creased`: how much its sides wrinkle.
static func sack(key: String, levels: Array, square: float, creased := 0.0) -> ArrayMesh:
	key = "sack|" + key
	if _has(key):
		return _meshes[key]
	const AROUND := 72
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var low: float = levels[0][0]
	var high: float = levels[-1][0]
	var at := func(level: Array, s: int) -> Vector3:
		var t := TAU * s / AROUND
		var c := cos(t)
		var n := sin(t)
		var away := pow(pow(absf(c), square) + pow(absf(n), square), -1.0 / square)
		var end := absf(2.0 * (level[0] - low) / (high - low) - 1.0)
		var fold := 1.0 + creased * end * end * sin(c * 13.0) * sin(c * 5.0 + level[0] * 9.0)
		return Vector3(c * away * level[1], level[0], n * away * level[2] * fold)
	for i in levels.size() - 1:
		for s in AROUND:
			var a: Vector3 = at.call(levels[i], s)
			var b: Vector3 = at.call(levels[i], s + 1)
			var c: Vector3 = at.call(levels[i + 1], s)
			var d: Vector3 = at.call(levels[i + 1], s + 1)
			for p: Vector3 in [a, b, d, a, d, c]:
				var k := lerpf(0.84, 1.0, (p.y - low) / (high - low))
				st.set_color(Color(k, k, k))
				st.add_vertex(p)
	st.generate_normals()
	var mesh := shared(st)
	_meshes[key] = mesh
	return mesh


## An open basket of thin wires, `step` apart, all in one mesh.
static func wire_basket(size: Vector3, step: float) -> ArrayMesh:
	var key := "wires|%s|%.3f" % [size, step]
	if _has(key):
		return _meshes[key]
	const WIRE := 0.006
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size / 2.0
	var add := func(bar: Vector3, at: Vector3) -> void:
		var box := BoxMesh.new()
		box.size = bar.max(Vector3.ONE * WIRE)
		st.append_from(box, 0, Transform3D(Basis.IDENTITY, at))
	for i in roundi(size.x / step) + 1:
		var x := lerpf(-h.x, h.x, i / float(roundi(size.x / step)))
		add.call(Vector3(0, 0, size.z), Vector3(x, -h.y, 0))
		for side: float in [-1.0, 1.0]:
			add.call(Vector3(0, size.y, 0), Vector3(x, 0, side * h.z))
	for i in roundi(size.z / step) + 1:
		var z := lerpf(-h.z, h.z, i / float(roundi(size.z / step)))
		add.call(Vector3(size.x, 0, 0), Vector3(0, -h.y, z))
		for side: float in [-1.0, 1.0]:
			add.call(Vector3(0, size.y, 0), Vector3(side * h.x, 0, z))
	for i in roundi(size.y / step):
		var y := -h.y + (i + 1) * step
		for side: float in [-1.0, 1.0]:
			add.call(Vector3(size.x, 0, 0), Vector3(0, y, side * h.z))
			add.call(Vector3(0, 0, size.z), Vector3(side * h.x, y, 0))
	_meshes[key] = shared(st)
	return _meshes[key]


## A slice of a disc lying flat, its point at the origin, spreading toward +z.
static func wedge(radius: float, angle: float, height: float) -> ArrayMesh:
	var key := "wedge|%.4f|%.3f|%.4f" % [radius, angle, height]
	if _has(key):
		return _meshes[key]
	const STEPS := 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP * height
	var rim: Array[Vector3] = []
	for i in STEPS + 1:
		var a := angle * (i / float(STEPS) - 0.5)
		rim.append(Vector3(sin(a), 0, cos(a)) * radius)
	for i in STEPS:
		_tri(st, [up, Vector3.UP], [rim[i] + up, Vector3.UP], [rim[i + 1] + up, Vector3.UP], 0.0)
		_wall(st, rim[i], rim[i + 1], up, (rim[i] + rim[i + 1]).normalized())
	_wall(st, Vector3.ZERO, rim[0], up, Vector3(-cos(angle / 2.0), 0, -sin(angle / 2.0)))
	_wall(st, Vector3.ZERO, rim[STEPS], up, Vector3(cos(angle / 2.0), 0, -sin(angle / 2.0)))
	_meshes[key] = shared(st)
	return _meshes[key]


## A flat shape with a thickness, its corners and edges rounded. `outline` in x and y, on both sides of z = 0.
static func slab(key: String, outline: PackedVector2Array, thick: float, bevel: float) -> ArrayMesh:
	key = "slab|" + key
	if _has(key):
		return _meshes[key]
	const BIG := 1000.0  # offsets of small shapes come out rough
	const STEPS := 5
	var p := _scaled(outline, BIG)
	for grow: float in [-1.0, 1.0, 1.0, -1.0]:
		p = Geometry2D.offset_polygon(p, grow * bevel * 1.3 * BIG, Geometry2D.JOIN_ROUND)[0]
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	var cap := _scaled(Geometry2D.offset_polygon(p, -bevel * 0.98 * BIG, Geometry2D.JOIN_ROUND)[0], 1.0 / BIG)
	var edge := PackedVector2Array()
	for at in _scaled(p, 1.0 / BIG):
		if edge.is_empty() or edge[-1].distance_to(at) > 0.0012:
			edge.append(at)
	if edge[0].distance_to(edge[-1]) < 0.0012:
		edge.remove_at(edge.size() - 1)
	var n := edge.size()
	var out := PackedVector2Array()
	for i in n:
		out.append(((edge[i] - edge[i - 1]).normalized() + (edge[(i + 1) % n] - edge[i]).normalized()).normalized().rotated(-PI / 2.0))
	var angles := []
	for i in STEPS + 1:
		angles.append([-1.0, PI / 2.0 * (1.0 - i / float(STEPS))])
	for i in STEPS + 1:
		angles.append([1.0, PI / 2.0 * i / float(STEPS)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in angles.size() - 1:
		for i in n:
			var quad := []
			for corner: Array in [[r, i], [r, (i + 1) % n], [r + 1, (i + 1) % n], [r + 1, i]]:
				var side: float = angles[corner[0]][0]
				var a: float = angles[corner[0]][1]
				var way := out[corner[1]]
				var at := edge[corner[1]] - way * bevel * (1.0 - cos(a))
				quad.append([Vector3(at.x, at.y, side * (thick / 2.0 - bevel + bevel * sin(a))), Vector3(way.x * cos(a), way.y * cos(a), side * sin(a))])
			_tri(st, quad[0], quad[1], quad[2], 0.0)
			_tri(st, quad[0], quad[2], quad[3], 0.0)
	var triangles := Geometry2D.triangulate_polygon(cap)
	for side: float in [-1.0, 1.0]:
		for i in range(0, triangles.size(), 3):
			var corners := []
			for k in 3:
				corners.append([Vector3(cap[triangles[i + k]].x, cap[triangles[i + k]].y, side * thick / 2.0), Vector3(0, 0, side)])
			_tri(st, corners[0], corners[1], corners[2], 0.0)
	_meshes[key] = shared(st)
	return _meshes[key]


static func _scaled(outline: PackedVector2Array, by: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2.ONE * by, 0.0, Vector2.ZERO) * outline


static func _wall(st: SurfaceTool, a: Vector3, b: Vector3, up: Vector3, normal: Vector3) -> void:
	_tri(st, [a, normal], [b, normal], [b + up, normal], 0.0)
	_tri(st, [a, normal], [b + up, normal], [a + up, normal], 0.0)


## One smooth skin stretched over a row of ovals. Each ring is [centre, right,
## up]: the two half axes of its oval. `between`: extra rings, to round it off.
static func loft(key: String, rings: Array, between := 3, segments := 20) -> ArrayMesh:
	key = "loft|" + key
	if _has(key):
		return _meshes[key]
	var all := []
	for i in rings.size() - 1:
		var before: Array = rings[maxi(i - 1, 0)]
		var after: Array = rings[mini(i + 2, rings.size() - 1)]
		for step in between:
			var t := step / float(between)
			all.append(range(3).map(func(k): return (rings[i][k] as Vector3).cubic_interpolate(rings[i + 1][k], before[k], after[k], t)))
	all.append(rings.back())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in all.size() - 1:
		for s in segments:
			var a := _on_ring(all[i], s, segments)
			var b := _on_ring(all[i], s + 1, segments)
			var c := _on_ring(all[i + 1], s + 1, segments)
			var d := _on_ring(all[i + 1], s, segments)
			var out: Vector3 = (a + b + c + d) / 4.0 - (all[i][0] + all[i + 1][0]) / 2.0
			for tri: Array in [[a, b, c], [a, c, d]]:
				if (tri[1] - tri[0]).cross(tri[2] - tri[0]).length() < 1e-12:
					continue
				if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(out) > 0.0:
					tri.reverse()
				for point: Vector3 in tri:
					st.add_vertex(point)
	st.generate_normals()
	_meshes[key] = shared(st)
	return _meshes[key]


static func _on_ring(ring: Array, s: int, segments: int) -> Vector3:
	var a := TAU * (s % segments) / segments
	return ring[0] + ring[1] * cos(a) + ring[2] * sin(a)


## Cloth in soft folds, turned around y. `line`: points (radius, height, how folded, 0 to 1) from the top down.
static func folded(line: Array, folds: int, deep: float) -> ArrayMesh:
	const AROUND := 182
	const STEPS := 5
	var key := "folded|%s|%d|%.3f" % [line, folds, deep]
	if _has(key):
		return _meshes[key]
	var rings: Array[Vector3] = []
	for i in line.size() - 1:
		for k in STEPS:
			rings.append((line[i] as Vector3).cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], k / float(STEPS)))
	rings.append(line[-1])
	var points := []
	var tones := []
	for ring in rings:
		var row := PackedVector3Array()
		var shades := PackedColorArray()
		for c in AROUND:
			var turn := TAU * c / AROUND
			var hollow := ring.z * (1.0 - pow(absf(sin(turn * folds / 2.0)), 0.6))
			var wide := maxf(0.0, ring.x) * (1.0 - deep * hollow)
			row.append(Vector3(sin(turn) * wide, ring.y - deep * 0.12 * hollow, cos(turn) * wide))
			var tone := 1.0 - 0.16 * hollow
			shades.append(Color(tone, tone * 0.985, tone * 0.97))
		points.append(row)
		tones.append(shades)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for r in rings.size() - 1:
		for c in AROUND:
			var d := (c + 1) % AROUND
			for at: Array in [[r, c], [r, d], [r + 1, d], [r, c], [r + 1, d], [r + 1, c]]:
				st.set_color(tones[at[0]][at[1]])
				st.add_vertex(points[at[0]][at[1]])
	st.generate_normals()
	_meshes[key] = shared(st)
	return _meshes[key]


## A smooth surface: `place` and `shade` say where each point is and its colour, for u and v from 0 to 1.
static func sheet(key: String, across: int, along: int, place: Callable, shade: Callable) -> ArrayMesh:
	key = "sheet|" + key
	if _has(key):
		return _meshes[key]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var corners := PackedInt32Array()
	const E := 0.004
	for i in across + 1:
		for j in along + 1:
			var u := i / float(across)
			var v := j / float(along)
			var w := clampf(u, 0.02, 1.0 - E)
			points.append(place.call(u, v))
			colors.append(shade.call(u, v))
			var out: Vector3 = (place.call(w, v + E) - place.call(w, v - E)).cross(place.call(w + E, v) - place.call(w - E, v))
			normals.append(-out.normalized() if out.y < 0.0 else out.normalized())
			if i < across and j < along:
				var at := i * (along + 1) + j
				corners.append_array([at, at + along + 2, at + along + 1, at, at + 1, at + along + 2])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_COLOR] = colors
	parts[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_meshes[key] = mesh
	return mesh


## The two cut sides of a slice whose point is at the origin. `heights`: from where to where, at a distance from 0 to 1.
static func walls(key: String, angle: float, steps: int, heights: Callable) -> ArrayMesh:
	key = "walls|" + key
	if _has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var way := Vector3(sin(side * angle / 2.0), 0, cos(angle / 2.0)) * 0.965
		var out := Vector3(side * cos(angle / 2.0), 0, -sin(angle / 2.0))
		for i in steps:
			var near := 1.0 - pow(1.0 - i / float(steps), 1.8)
			var far := 1.0 - pow(1.0 - (i + 1) / float(steps), 1.8)
			var a: Vector2 = heights.call(near)
			var b: Vector2 = heights.call(far)
			var corners := [way * near + Vector3.UP * a.x, way * far + Vector3.UP * b.x, way * far + Vector3.UP * b.y, way * near + Vector3.UP * a.y]
			for three: Array in [[0, 1, 2], [0, 2, 3]]:
				_tri(st, [corners[three[0]], out], [corners[three[1]], out], [corners[three[2]], out], 0.0)
	_meshes[key] = shared(st)
	return _meshes[key]


## A copy of a mesh with shading painted on it: `shade` gives each point its colour.
static func painted(key: String, mesh: Mesh, shade: Callable) -> ArrayMesh:
	key = "painted|" + key
	if not _has(key):
		var arrays := mesh.surface_get_arrays(0)
		var colors := PackedColorArray()
		for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			colors.append(shade.call(point))
		arrays[Mesh.ARRAY_COLOR] = colors
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_meshes[key] = out
	return _meshes[key]


## A hollow box with rounded corners, such as a sink or a tray. The profile is a list of (distance from
## the edge, height), from the middle of the top to the middle of the bottom. Hollows are painted darker.
static func shell(size: Vector2, corner: float, profile: PackedVector2Array) -> ArrayMesh:
	const STEPS := 8  # around each corner
	var key := "shell|%s|%.3f|%s" % [size, corner, profile]
	if _has(key):
		return _meshes[key]
	var highest := -INF
	for p in profile:
		highest = maxf(highest, p.y)
	var rings := []
	for p in profile:
		var half := (size / 2.0 - Vector2.ONE * p.x).max(Vector2.ZERO)
		var r := minf(maxf(corner - p.x, 0.004), minf(half.x, half.y))
		var ring: Array[Vector3] = []
		for k in 4:
			var middle := Vector2(half.x - r, half.y - r) * Vector2([1, -1, -1, 1][k], [1, 1, -1, -1][k])
			for i in STEPS + 1:
				var a := (k + i / float(STEPS)) * PI / 2.0
				ring.append(Vector3(middle.x + cos(a) * r, p.y, middle.y + sin(a) * r))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n: int = rings[0].size()
	for i in profile.size() - 1:
		var shades: Array[Color] = []
		for j in 2:
			var deep := clampf((highest - profile[i + j].y) / 0.05, 0.0, 1.0)
			shades.append(Color.WHITE.darkened(0.2 * deep))
		for s in n:
			var t := (s + 1) % n
			for v in [[i, s], [i + 1, t], [i, t], [i, s], [i + 1, s], [i + 1, t]]:
				st.set_color(shades[v[0] - i])
				st.set_uv(Vector2.ZERO)
				st.add_vertex(rings[v[0]][v[1]])
	st.generate_normals()
	var mesh := shared(st)
	_meshes[key] = mesh
	return mesh

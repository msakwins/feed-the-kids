extends RefCounted
## The cap with a peak: a round top in six panels, with their seams.

const Shapes = preload("res://src/art/shapes.gd")

const PANELS := 6
const RADIUS := 0.382
const HIGH := 0.43
const EDGE := 0.13  # height of the bottom of the round part
const ROUND := 16  # steps from the top to the edge
const LONG := 0.27  # how far the peak goes in front…
const WIDE := 1.02  # …half its angle…
const DROP := 0.07  # …and how much its sides bend down
const ACROSS := 40
const AROUND := 14


static func build(hat: Node3D, color: Color) -> void:
	var dark := color.darkened(0.14)
	var line := PackedVector2Array()
	for i in ROUND + 1:
		var a := PI / 2.0 * i / ROUND
		line.append(Vector2(RADIUS * pow(sin(a), 0.86), EDGE + (HIGH - EDGE) * pow(cos(a), 0.8)))
	line.append_array([Vector2(RADIUS, 0.122), Vector2(0.374, 0.116), Vector2(0.33, 0.118), Vector2(0.28, 0.135)])
	Shapes.part(hat, Shapes.lathe(line, 96), Vector3.ZERO, color, "fabric")
	for k in PANELS:
		var turn := TAU * (k + 0.5) / PANELS
		var out := Vector3(sin(turn), 0, cos(turn))
		for i in range(1, ROUND):
			Shapes.rod(hat, out * line[i].x + Vector3(0, line[i].y, 0), out * line[i + 1].x + Vector3(0, line[i + 1].y, 0), 0.0035, color.darkened(0.16))
	Shapes.part(hat, _peak(0), Vector3.ZERO, dark, "fabric")
	Shapes.part(hat, _peak(1), Vector3.ZERO, color.darkened(0.34), "fabric")
	Shapes.sphere(hat, 0.028, 0.03, Vector3(0, HIGH + 0.002, 0), dark, "fabric")


## `side`: 0 = its top, 1 = what is under it.
static func _peak(side: int) -> ArrayMesh:
	var key := "cap_peak_%d" % side
	if not Shapes._has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in ACROSS:
			for j in range(side * AROUND / 2, (side + 1) * AROUND / 2):
				var c := [_at(i, j), _at(i + 1, j), _at(i + 1, j + 1), _at(i, j + 1)]
				for p: Vector3 in [c[0], c[2], c[1], c[0], c[3], c[2]]:
					st.add_vertex(p)
		st.index()
		st.generate_normals()
		Shapes._meshes[key] = st.commit()
	return Shapes._meshes[key]


## `i`: from one side to the other; `j`: over the top to the edge, then back under it.
static func _at(i: int, j: int) -> Vector3:
	var u := i / float(ACROSS) * 2.0 - 1.0
	var turn := u * WIDE
	var t := j / float(AROUND) * 2.0
	var share := t if t <= 1.0 else 2.0 - t
	var reach := pow(maxf(0.0, 1.0 - u * u), 0.72)
	var thick := 0.011 * smoothstep(0.0, 0.25, 1.0 - absf(u)) * sqrt(maxf(0.0, 1.0 - pow(share, 6.0)))
	var out := Vector3(sin(turn) * 0.37, 0.116 + 0.013 * u * u, cos(turn) * 0.37) + Vector3(sin(turn) * 0.45, 0, 1.0).normalized() * LONG * reach * share
	out.y -= share * reach * (DROP * pow(absf(out.x) / 0.32, 2.0) + 0.04 * share + 0.012)
	out.y += thick if t <= 1.0 else -thick
	return out

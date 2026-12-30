extends Node3D
## A window of the dining hall, that cooks hang on one of its sides (decor.gd). On the left they see what is around the truck, on the right what
## is around the playground, in this season. It looks at +z, with its back on the wall.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Surroundings = preload("res://src/art/surroundings.gd")
const Lighting = preload("res://src/world/lighting.gd")
const VIEW := preload("res://src/art/view.gdshader")

const SIZE := Vector2(1.6, 1.1)
const VIEWS := ["yard", "play"]  # assets/views
const WOOD := Color(0.84, 0.65, 0.44)
const IVORY := Color(0.98, 0.95, 0.89)
const CLOTH := Color(0.75, 0.88, 0.95)
const SNOWY := Color(0.95, 0.97, 1.0)
const ROD := Vector2(0.92, 0.66)  # half its length, how high

static var _looks := {}  # [view, season] -> what is seen through the glass

var _view := -1  # one of VIEWS
var _built: Node3D


func _ready() -> void:
	add_to_group(Seasons.SHOWS_SEASONS)
	set_notify_transform(true)
	_look_out()


## Moved to the other side, it shows something else.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_look_out.call_deferred()  # what it is made of can't change while things move


func _look_out() -> void:
	var view := 0 if global_position.x < 0.0 else 1
	if view != _view:
		_view = view
		show_season(Seasons.now)


func show_season(season: int) -> void:
	if _built != null:
		_built.free()  # now, or its pieces would settle with the new ones
	_built = Shapes.pivot(self)
	var glass := QuadMesh.new()
	glass.size = SIZE
	var pane := Shapes.part(_built, glass, Vector3(0, 0, 0.012), Color.WHITE)
	pane.material_override = _look(_view, season)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var still := Shapes.pivot(_built)
	_build_frame(still, [IVORY, WOOD][_view])
	if _view == 0:
		_build_curtains(still)
	else:
		_build_flowers(still, season)
	Shapes.merge(still, "window_%d_%d" % [_view, season if _view == 1 else 0])
	for piece: GeometryInstance3D in _built.find_children("*", "GeometryInstance3D", true, false):
		piece.layers = Lighting.HALL


static func _look(view: int, season: int) -> ShaderMaterial:
	if not _looks.has([view, season]):
		var it: ShaderMaterial = Surroundings.sky_look(season).duplicate()
		it.shader = VIEW
		for part: String in ["near", "far"]:
			it.set_shader_parameter(part, load("res://assets/views/%s_%s_%d.png" % [VIEWS[view], part, season]))
		it.set_shader_parameter("grass", Seasons.GRASS[season].lightened(0.12))
		it.set_shader_parameter("hills", Seasons.FAR[season].lightened(0.12))
		it.set_shader_parameter("snow", 1.0 if season == Seasons.WINTER else 0.0)
		_looks[[view, season]] = it
	return _looks[[view, season]]


func _build_frame(to: Node3D, color: Color) -> void:
	var w := SIZE.x
	var h := SIZE.y
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(to, Vector3(0.09, h + 0.09, 0.08), Vector3(side * w / 2.0, 0, 0.035), color, 0.022, "smooth")
		Shapes.rbox(to, Vector3(w + 0.09, 0.09, 0.08), Vector3(0, side * h / 2.0, 0.035), color, 0.022, "smooth")
	Shapes.rbox(to, Vector3(0.05, h, 0.05), Vector3(0, 0, 0.03), color, 0.016, "smooth")
	var deep := 0.14 if _view == 0 else 0.24
	Shapes.rbox(to, Vector3(w + 0.22, 0.05, deep), Vector3(0, -h / 2.0 - 0.06, deep / 2.0), color, 0.02, "smooth")


## A rod, and a curtain drawn to each side.
func _build_curtains(to: Node3D) -> void:
	Shapes.rod(to, Vector3(-ROD.x, ROD.y, 0.13), Vector3(ROD.x, ROD.y, 0.13), 0.014, WOOD, "smooth")
	for side: float in [-1.0, 1.0]:
		Shapes.sphere(to, 0.027, 0.054, Vector3(side * ROD.x, ROD.y, 0.13), WOOD, "smooth")
		Shapes.rod(to, Vector3(side * 0.86, ROD.y, 0), Vector3(side * 0.86, ROD.y, 0.13), 0.01, WOOD, "smooth")
		var place := func(u: float, v: float) -> Vector3:
			return Vector3(side * (0.9 - u * lerpf(0.26, 0.31, v)), 0.012 - v * 1.3, 0.026 * sin(u * TAU * 5.0) * lerpf(0.75, 1.15, v))
		var cloth := _hanging(place)
		Shapes.part(to, cloth, Vector3(0, ROD.y, 0.13), CLOTH, "smooth")


## Cloth, seen from the front only.
func _hanging(place: Callable) -> ArrayMesh:
	const ACROSS := 50
	const DOWN := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var is_left: bool = place.call(1.0, 0.0).x > place.call(0.0, 0.0).x
	for i in ACROSS:
		for j in DOWN:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := (i + corner.x) / float(ACROSS)
				st.add_vertex(place.call(u if is_left else 1.0 - u, (j + corner.y) / float(DOWN)))
	st.generate_normals()
	return st.commit()


## A box of flowers on the sill.
func _build_flowers(to: Node3D, season: int) -> void:
	var is_snowy := season == Seasons.WINTER
	var box := Shapes.pivot(to, Vector3(0, -SIZE.y / 2.0 + 0.045, 0.145))
	Shapes.rbox(box, Vector3(1.4, 0.15, 0.17), Vector3(0, 0.01, 0), Palette.TERRACOTTA.lightened(0.15), 0.03, "smooth")
	for i in 15:
		var x := -0.63 + i * 0.09
		var leaves := Color(0.36, 0.55, 0.42) if is_snowy else Color(0.45, 0.66, 0.36).darkened(0.08 * (i % 3))
		Seasons.ball(box, 0.065, 0.12, Vector3(x, 0.1, 0.025 * sin(i * 2.0)), SNOWY if is_snowy and i % 2 == 1 else leaves)
		if is_snowy:
			continue
		var heart := Vector3(x, 0.17 + 0.05 * Seasons.scattered(i + 3), 0.03 + 0.03 * cos(i * 1.7))
		var petals: Color = Seasons.LEAVES[i % 3] if season == Seasons.AUTUMN else [Seasons.PINK, Seasons.IVORY, Seasons.PINK, Seasons.YELLOW][i % 4]
		for k in 5:
			var a := TAU * k / 5.0
			Seasons.ball(box, 0.022, 0.03, heart + Vector3(cos(a), sin(a), 0) * 0.026, petals)
		Seasons.ball(box, 0.015, 0.03, heart + Vector3(0, 0, 0.008), Seasons.IVORY if petals == Seasons.YELLOW else Seasons.YELLOW)

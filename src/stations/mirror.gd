extends "res://src/stations/station.gd"
## The tall mirror of the changing room: E opens the screen where a cook is dressed
## (src/ui/cook_screen.gd). What is seen in it is in src/world/changing_room.gd.

const FRAME := 0.07


func prompt(_hand) -> String:
	return "E : changer de tenue"


## Called in the game of the cook who presses E, instead of `use`.
func open_screen() -> void:
	game.cook_screen.open()


func _build() -> void:
	var frame := Shapes.pivot(self)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(frame, Vector3(FRAME, size.y, size.z), Vector3(side * (size.x - FRAME) / 2.0, 0, 0), Palette.WOOD, 0.02, "wood")
		Shapes.rbox(frame, Vector3(size.x, FRAME, size.z), Vector3(0, side * (size.y - FRAME) / 2.0, 0), Palette.WOOD, 0.02, "wood")
	Shapes.merge(frame)
	_glass(Vector2(size.x, size.y) - Vector2.ONE * FRAME, Vector3.ZERO, 0.0, 0.1)
	for i in 2:
		_glass(Vector2(0.035, 0.42 - i * 0.16), Vector3(0.24 + i * 0.09, 0.62 - i * 0.12, -0.004), 0.7, 0.16)


func _glass(wide: Vector2, at: Vector3, turned: float, seen: float) -> void:
	var pane := QuadMesh.new()
	pane.size = wide
	var glass := Shapes.part(self, pane, at, Color.WHITE)
	glass.rotation = Vector3(0, PI, turned)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.82, 0.94, 1.0, seen)
	glass.material_override = look
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

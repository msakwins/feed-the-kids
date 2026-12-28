extends Node3D
## The night train, in a gold frame, on the right wall of the dining hall. It faces +z.
## Its picture is drawn by drafts/a.svg.

const Shapes = preload("res://src/art/shapes.gd")
const PICTURE := preload("res://assets/pictures/night_train.png")

const SIZE := Vector2(0.6, 0.45)
const GOLD := Color(0.86, 0.63, 0.28)


func _ready() -> void:
	Shapes.wall_shadow(self, Vector2(0.72, 0.56), Vector3(0, -0.03, -0.012), 0.08, 0.45)
	for end: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.74, 0.07, 0.05), Vector3(0, end * 0.255, 0), GOLD, 0.022, "wood")
		Shapes.rbox(self, Vector3(0.07, 0.58, 0.05), Vector3(end * 0.335, 0, 0), GOLD, 0.022, "wood")
		Shapes.rbox(self, Vector3(0.62, 0.014, 0.04), Vector3(0, end * 0.219, 0.004), GOLD.lightened(0.35), 0.005)
		Shapes.rbox(self, Vector3(0.014, 0.45, 0.04), Vector3(end * 0.297, 0, 0.004), GOLD.lightened(0.35), 0.005)
	var canvas := MeshInstance3D.new()
	canvas.mesh = QuadMesh.new()
	canvas.mesh.size = SIZE
	canvas.position.z = 0.012
	var look := StandardMaterial3D.new()
	look.albedo_texture = PICTURE
	look.roughness = 1.0
	look.metallic_specular = 0.0
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	canvas.material_override = look
	add_child(canvas)

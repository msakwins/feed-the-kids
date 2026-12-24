extends RefCounted
## The big cardboard carton a new machine comes in. It stands on the flat trolley; once the tape
## is off, its flaps go up, the machine comes out, and its sides fold flat inside: cooks stand all around.

const Shapes = preload("res://src/art/shapes.gd")
const Fittings = preload("res://src/art/fittings.gd")

const SIZE := Vector3(0.8, 0.84, 1.08)
const THICK := 0.018
const COLOR := Color(0.82, 0.63, 0.42)
const TAPE := Color(0.93, 0.83, 0.62)
const TAPE_WIDE := 0.09
const PICTURE := 0.36
const PEEL := 0.25  # seconds to take the tape off, then…
const UNFOLD := 0.35  # …for the flaps…
const FALL := 0.4  # …and for the sides…
const EMPTY := 0.35  # …once what was inside is out


## `pictures`: the icons of what is inside. Returns the carton, on its underside. Its children: four sides
## (each one a hinge, with its flap last), then the tape.
static func build(parent: Node, pos: Vector3, pictures: Array) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	for i in 4:
		var is_end := i % 2 == 0
		var wide := SIZE.x if is_end else SIZE.z
		var turned := Shapes.pivot(it)
		turned.rotation.y = i * PI / 2.0
		var side := Shapes.pivot(turned, Vector3(0, 0, -(SIZE.z if is_end else SIZE.x) / 2.0))
		var still := Shapes.pivot(side)
		Shapes.rbox(still, Vector3(wide, SIZE.y, THICK), Vector3(0, SIZE.y / 2.0, 0), COLOR.darkened(0.05 if is_end else 0.0), 0.006, "cardboard")
		Shapes.rbox(still, Vector3(wide - 0.03, 0.006, 0.004), Vector3(0, SIZE.y - 0.03, -THICK / 2.0), COLOR.darkened(0.2), 0.001)  # the fold
		if is_end:
			Shapes.rbox(still, Vector3(TAPE_WIDE, 0.2, 0.004), Vector3(0, SIZE.y - 0.1, -THICK / 2.0 - 0.001), TAPE, 0.001, "smooth")
		Shapes.merge(still)
		for k in pictures.size():
			var px := PICTURE if pictures.size() == 1 else PICTURE * 0.8
			Fittings.picture(side, pictures[k], Vector3((k - (pictures.size() - 1) / 2.0) * px, SIZE.y * 0.42, -THICK / 2.0 - 0.006), px)
		# Those of the ends lie under those of the long sides, which meet in the middle.
		var flap := Shapes.pivot(side, Vector3(0, SIZE.y - (THICK if is_end else 0.0), 0))
		var long := 0.3 if is_end else SIZE.x / 2.0 - 0.003
		Shapes.rbox(flap, Vector3(wide - 0.01, THICK, long), Vector3(0, 0, long / 2.0), COLOR.lightened(0.06), 0.006, "cardboard")
	var tape := Shapes.pivot(it, Vector3(0, SIZE.y + THICK / 2.0 + 0.002, 0))
	Shapes.rbox(tape, Vector3(TAPE_WIDE, 0.004, SIZE.z + THICK), Vector3.ZERO, TAPE, 0.001, "smooth")
	return it


static func open(box: Node3D) -> void:
	var tape: Node3D = box.get_child(4)
	var tween := box.create_tween().set_parallel()
	tween.tween_property(tape, "position", tape.position + Vector3(0.2, 0.7, 0.5), PEEL + 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(tape, "rotation", Vector3(1.1, 0.3, 0.8), PEEL + 0.1)
	tween.tween_property(tape, "scale", Vector3.ONE * 0.01, 0.12).set_delay(PEEL)
	for i in 4:
		var side: Node3D = box.get_child(i).get_child(0)
		var first := PEEL + (0.0 if i % 2 == 1 else 0.12)  # the long flaps are on top
		tween.tween_property(side.get_child(-1), "rotation:x", -PI / 2.0, UNFOLD).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(first)
		var folds := PEEL + UNFOLD + EMPTY + (0.0 if i % 2 == 1 else 0.3)
		tween.tween_property(side, "rotation:x", PI / 2.0, FALL).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(folds)
		tween.tween_property(side.get_child(-1), "rotation:x", -PI, FALL).set_delay(folds)
	tween.chain().tween_property(box, "scale", Vector3.ONE * 0.01, 0.25).set_ease(Tween.EASE_IN).set_delay(0.5)
	tween.chain().tween_callback(box.queue_free)

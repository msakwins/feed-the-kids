extends Node3D
## Behind the loading screen: makes and draws once all that can show up in a day. The first
## time something is seen, the game has to prepare it, and would stop for a moment.

const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")
const HandView = preload("res://src/actors/hand_view.gd")
const KidBody = preload("res://src/actors/kid_body.gd")
const WaitBubble = preload("res://src/actors/wait_bubble.gd")
const Fire = preload("res://src/art/fire.gd")
const FloorLook = preload("res://src/world/floor_look.gd")

const ICONS := "res://assets/icons/"
const AT := Vector3(0, 1.0, -1.5)  # in front of its camera
const A_FRAME := 30  # ms of work between two pictures of the loading screen
const KIDS := 6

static var _kept := []  # pictures stay ready from one use to the next

var _seen_from: Camera3D
var _frame_began := 0


func run() -> void:
	_seen_from = Camera3D.new()
	_seen_from.position = Vector3(0, 1.6, 1.0)
	add_child(_seen_from)
	_seen_from.make_current()
	for file in ResourceLoader.list_directory(ICONS):
		_kept.append(load(ICONS + file))
	_frame_began = Time.get_ticks_msec()
	var fire := Fire.new()
	fire.position = AT
	fire.strength = 1.0
	add_child(fire)
	for floors: Array in [FloorLook.HALL, FloorLook.PLAYGROUND]:  # cooks change them while they build
		for i in floors.size():
			_lay(floors, i)
	for good: String in Menu.GOODS:
		await _hold({"t": "crate", "good": good, "n": 1})
	for what: String in Items.CARDS:
		if not what in Items.CARTS:
			await _hold({"t": what, "n": 8, "w": 8})
	for food: String in Menu.FOODS:
		await _hold({"t": "plate", "on": [food]})
		var bubble := WaitBubble.new()
		add_child(bubble)
		bubble.position = AT
		bubble.ask([food])
		await _breathe()
	for i in KIDS:
		var kid := KidBody.new()
		kid.build(i, AT, "")
		add_child(kid)
		kid.position = AT
		await _breathe()
	for yaw: float in [0.0, 90.0, 180.0, 270.0]:
		_seen_from.rotation_degrees.y = yaw
		await get_tree().process_frame
	queue_free()


func _lay(floors: Array, style: int) -> void:
	var look := FloorLook.new(floors)
	look.set_style(style)
	add_child(look)
	var it := MeshInstance3D.new()
	it.mesh = BoxMesh.new()
	it.mesh.size = Vector3(0.2, 0.02, 0.2)
	it.material_override = look.material
	it.position = AT + Vector3(style * 0.25 - 0.25, -0.3, 0)
	look.add_child(it)


func _hold(hand: Dictionary) -> void:
	var view := HandView.new()
	add_child(view)
	view.position = AT
	view.show_hand(hand)
	await _breathe()


## Shows what was made so far, now and then.
func _breathe() -> void:
	if Time.get_ticks_msec() - _frame_began < A_FRAME:
		return
	await get_tree().process_frame
	for it in get_children():
		if it != _seen_from:
			it.queue_free()
	_frame_began = Time.get_ticks_msec()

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
const OwnHands = preload("res://src/actors/own_hands.gd")
const Jet = preload("res://src/art/jet.gd")
const Bits = preload("res://src/stations/bits.gd")
const Steam = preload("res://src/stations/steam.gd")
const Pointer = preload("res://src/game/pointer.gd")

const PICTURES := ["res://assets/icons/", "res://assets/pictures/"]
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
	_frame_began = Time.get_ticks_msec()
	for folder: String in PICTURES.slice(0, 1 if OS.has_feature("web") else 2):  # a browser has little memory
		for file in ResourceLoader.list_directory(folder):
			_kept.append(load(folder + file))
			await _breathe()
	var fire := Fire.new()
	fire.position = AT
	fire.strength = 1.0
	add_child(fire)
	_show_what_moves()
	for floors: Array in [FloorLook.HALL, FloorLook.KITCHEN, FloorLook.PLAYGROUND]:  # cooks change them while they build
		for i in floors.size():
			_lay(floors, i)
	for good: String in Menu.GOODS:
		await _hold({"t": "crate", "good": good, "n": 1})
	for what: String in Items.CARDS:
		if not what in Items.CARTS:
			await _hold({"t": what, "n": 8, "w": 8})
	await _hold({"t": "burnt", "of": "roast_chicken", "n": 8})
	for food: String in Menu.FOODS:
		await _hold({"t": "plate", "on": [food]})
		await _hold({"t": "bag", "on": [food]})
		var bubble := WaitBubble.new()
		add_child(bubble)
		bubble.position = AT
		bubble.ask([food])
		await _breathe()
	for i in KIDS:
		var kid := KidBody.new()
		kid.build(i, AT)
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


## Put down, then in the hands of this game's cook: it is not drawn the same way.
func _hold(hand: Dictionary) -> void:
	for is_held: bool in [false, true]:
		var view := HandView.new()
		view.animated = is_held
		add_child(view)
		view.position = AT
		view.show_hand(hand)
	await _breathe()


## The cook's arms, what flies out of things, and the line around what they look at.
func _show_what_moves() -> void:
	var arms := OwnHands.new()
	arms.look = {"color": 0, "skin": 0}
	arms.from_eyes = true
	add_child(arms)
	arms.position = AT + Vector3(0, 0, 0.4)
	arms.follow(1.0, [AT + Vector3(-0.2, 0, 0), AT + Vector3(0.2, 0, 0)])
	var bits := Bits.new(Bits.ball(0.02), Color.WHITE, Vector2(0.2, 0.2), 8, 0.5, 0.2)
	var steam := Steam.new(Vector2(0.3, 0.3))
	for it: CPUParticles3D in [bits, steam, Jet.new()]:
		add_child(it)
		it.position = AT
		it.emitting = true
	Pointer.show_line(self, AT)


## Shows what was made so far, now and then.
func _breathe() -> void:
	if Time.get_ticks_msec() - _frame_began < A_FRAME:
		return
	await get_tree().process_frame
	for it in get_children():
		if it != _seen_from:
			it.queue_free()
	_frame_began = Time.get_ticks_msec()

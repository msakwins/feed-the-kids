extends Node3D
## The two mirrors over the sinks of the kids' toilets. A second camera stands behind the wall, where the eyes of the cook
## would be in the mirror, and only sees what goes through both of them. It works only while someone looks at them.
## Their wall is at z = 0, the room toward -z. `game` and `places` are needed before it is built.

const Lighting = preload("res://src/world/lighting.gd")
const CookBody = preload("res://src/actors/cook_body.gd")
const HandView = preload("res://src/actors/hand_view.gd")
const WalkCycle = preload("res://src/actors/walk_cycle.gd")
const Player = preload("res://src/actors/player.gd")
const LOOK := preload("res://src/art/mirror.gdshader")

const TWIN := 512  # the layer of the cook who plays: they only see themselves in there
const GLASS := 1024  # the layer of the glass: it would only see itself
const SHARP := 800  # pixels for a metre
const FAR := 22.0  # how far it sees
const SEEN_FROM := 7.0  # how far from them someone can be
const CROUCHES := 5.0  # as in player.gd

var game: Node
var radius := 0.24
var places: Array[Vector3] = []  # the middle of each
var _area: Rect2  # around both, x and y
var _panes: Array[MeshInstance3D] = []
var _picture: SubViewport
var _eye: Camera3D
var _twin: Node3D
var _body: CookBody
var _hand: Node3D
var _steps: WalkCycle
var _lying := 0.0
var _wears := {}
var _holds = null
var _sorts := 0  # images before what was built is all there


func _ready() -> void:
	_area = Rect2(places[0].x, places[0].y, 0, 0)
	for at in places:
		_area = _area.expand(Vector2(at.x, at.y))
	_area = _area.grow(radius)
	_picture = SubViewport.new()
	_picture.size = Vector2i((_area.size * SHARP).round())
	_picture.msaa_3d = Viewport.MSAA_2X
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_picture.audio_listener_enable_3d = false
	add_child(_picture)
	_eye = Camera3D.new()
	_eye.cull_mask = 0xFFFFF & ~(4 | Lighting.HANDS | Lighting.HELD | GLASS)  # not the yard and the playground behind the walls, nor their own hands
	_picture.add_child(_eye)
	_eye.current = true
	for at in places:
		var pane := MeshInstance3D.new()
		var flat := QuadMesh.new()
		flat.size = Vector2.ONE * radius * 2.0
		pane.mesh = flat
		pane.position = at
		pane.rotation.y = PI
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var look := ShaderMaterial.new()
		look.shader = LOOK
		look.set_shader_parameter("seen", _picture.get_texture())
		look.set_shader_parameter("part", Vector4((at.x - radius - _area.position.x) / _area.size.x, (_area.end.y - at.y - radius) / _area.size.y, radius * 2.0 / _area.size.x, radius * 2.0 / _area.size.y))
		pane.material_override = look
		add_child(pane)
		_panes.append(pane)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var is_seen := camera != null and _is_seen(camera)
	_picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_seen else SubViewport.UPDATE_DISABLED
	if not is_seen:
		if _twin != null:
			_twin.visible = false
		return
	for pane in _panes:
		pane.layers = GLASS  # the rooms are sorted after they are built (lighting.gd)
	var eye := to_local(camera.global_position)
	var away: float = maxf(places[0].z - eye.z, 0.05)
	_eye.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(eye.x, eye.y, places[0].z + away))
	_eye.set_frustum(_area.size.y, _area.get_center() - Vector2(eye.x, eye.y), away, away + FAR)
	_light_like_outside()
	_show_cook(delta)


func _is_seen(camera: Camera3D) -> bool:
	var eye := to_local(camera.global_position)
	if eye.z > places[0].z - 0.04 or eye.length() > SEEN_FROM or not is_visible_in_tree():
		return false
	return places.any(func(at): return [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN].any(func(way): return camera.is_position_in_frustum(to_global(at + way * radius))))


## The screen gives its tones to everything, the mirrors too: not twice.
func _light_like_outside() -> void:
	var there := get_world_3d().environment
	if there == null:
		return
	if _eye.environment == null:
		_eye.environment = there.duplicate()
		_eye.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_eye.environment.tonemap_exposure = 1.0
		_eye.environment.adjustment_enabled = false
	_eye.environment.ambient_light_color = there.ambient_light_color
	_eye.environment.ambient_light_energy = there.ambient_light_energy


## The cook who plays has no body of their own. It moves as a friend's does in player.gd.
func _show_cook(delta: float) -> void:
	var cook: Node3D = game.network.local_player
	if cook == null:
		return
	if _twin == null or _wears != cook.clothes:
		if _twin != null:
			_twin.free()
		_twin = Node3D.new()
		add_child(_twin)
		_twin.top_level = true
		_body = CookBody.new()
		_twin.add_child(_body)
		_body.build(cook.clothes)
		_hand = HandView.new()
		_hand.is_near = false
		_hand.animated = true
		_hand.look = cook.clothes
		_twin.add_child(_hand)
		_wears = cook.clothes.duplicate()
		_holds = null
		_steps = WalkCycle.new(cook.position, Player.BODY_STRIDE)
		_steps.travel = CookBody.TRAVEL
		_sorts = 3
	var held = game.hands.of(cook.peer_id)
	if held != _holds:
		_holds = held.duplicate(true) if held is Dictionary else held
		_hand.show_hand(held)
		_sorts = 3
	if _sorts > 0:
		_sorts -= 1
		_only_in_mirror(_twin)
	_twin.visible = cook.visible
	_twin.global_transform = Transform3D(Basis(Vector3.UP, cook.rotation.y), cook.seen())
	_steps.update(cook.seen(), delta)
	_body.low = move_toward(_body.low, 1.0 if cook.is_low else 0.0, delta * CROUCHES)
	var pushed: Node3D = game.hands.pushed_by(cook.peer_id)
	_body.hold_bar(delta, pushed != null, pushed.grips() if pushed != null else [])
	_body.hold(_hand.grips(), _hand.thumbs())
	_lying = move_toward(_lying, 1.0 if cook.is_down else 0.0, delta * (Player.FALLS if cook.is_down else Player.RISES))
	_body.fall = _lying
	_body.is_falling = cook.is_down
	_body.animate(delta, _steps, _hand.reach, cook.height())
	_hand.position = (Player.HELD_AT + Vector3(0, 0, HandView.NOT_NEAR - _hand.deep) if _hand.with_both() else Player.HAND_AT - _hand.grip()) + Vector3(0, _body.lift(), 0)
	if _hand.what() == "broom" and not cook.is_down:
		_hand.rest_broom(cook.global_position.y - cook.height())
	_body.regrip(_hand.grips(), _hand.thumbs())


func _only_in_mirror(node: Node) -> void:
	if node is GeometryInstance3D:
		node.layers = TWIN
	elif node is Light3D:
		node.visible = false
	for child in node.get_children():
		_only_in_mirror(child)

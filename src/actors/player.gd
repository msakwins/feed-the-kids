extends CharacterBody3D
## A cook. The local one is played in first person; friends' cooks are
## bodies that follow the positions their games send.

const Controls = preload("res://src/game/controls.gd")
const Config = preload("res://src/game/config.gd")
const Settings = preload("res://src/game/settings.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")
const BurgerTray = preload("res://src/game/burger_tray.gd")
const Together = preload("res://src/game/together.gd")
const CookBody = preload("res://src/actors/cook_body.gd")
const HandView = preload("res://src/actors/hand_view.gd")
const RoundMirrors = preload("res://src/world/round_mirrors.gd")
const GlassView = preload("res://src/actors/glass_view.gd")
const OwnHands = preload("res://src/actors/own_hands.gd")
const WorkCounter = preload("res://src/world/work_counter.gd")
const Dolly = preload("res://src/stations/dolly.gd")
const Scooter = preload("res://src/playground/scooter.gd")
const WalkCycle = preload("res://src/actors/walk_cycle.gd")
const Throws = preload("res://src/game/throws.gd")
const Job = preload("res://src/actors/job.gd")

const SPEED := 3.8
const SPRINT := 5.5
const CROUCHED := 1.9
const JUMP := 6.1  # just under a metre: enough for tables and countertops, not for an oven
const FELL := -1.0  # lower than this, they went through the floor
const SAFE := Vector3(-1.5, 0.1, 1.0)  # in the kitchen, with nothing around
const LOW := 0.3  # lower than this, they are on the floor
const FIRM := 0.15  # seconds on their feet before a place counts as safe
const FREE := 0.2  # the room above them that this takes
const WEDGED := 0.5  # seconds neither standing nor falling before they are put back there
const SPRINT_WIDER := 7.0  # degrees added to the view in a run
const ACCELERATION := 30.0  # they get going in a step…
const STOPPING := 40.0  # …and stop a little quicker
const FLOOR_BELOW := 0.1  # what is hit lower than this, and flat, is the floor
const NEAR_FIRE := 0.5  # how close to the flames is good enough, in metres…
const FIRE_REACH := 3.2  # …and from how far
const SPRAY_AGAIN := 0.2  # how often the others hear that the extinguisher still blows
const SPRAYS_AT := 1.7  # metres ahead of the eyes, when there is no fire there
const NOZZLE := Vector3(0.14, -0.22, -0.5)  # from the eyes
const ON_SPILL := 7.0  # the same on food or water on the floor: hard to turn, hard to stop
const IN_SPILL := 0.55  # and slower, in what was spilled in the kitchen
const BIG_FALL := 1.6  # in a big one, even a walk faster than this ends on the floor
const DOWN_TIME := 1.1  # seconds on the floor after slipping in a run
const SLIDES := 0.38  # seconds until they stop, on what they slipped on
const FALLS := 3.2  # how fast they are on their back…
const RISES := 2.6  # …and up again
const LIES_LONG := 1.15  # from their feet to the top of their head, on their back
const PUSHED_FAR := 0.15
const STEADY_TIME := 1.6  # then no slipping again for a moment
const LYING := 0.42  # height of the eyes on the floor
const GRAVITY := 19.0  # stronger than real: a short, lively jump
const FALLING := 1.35  # …that comes down quicker than it goes up
const BENDS_MORE := 0.32
const JUMP_EARLY := 0.12  # seconds: a jump asked just before landing still counts
const SEND_EVERY := 0.05
const GUESS := 0.12  # seconds a friend is thought to go on the same way, until there is news of them
const FOLLOW := 15.0  # how quickly they get where they are thought to be
const TURN := 24.0
const LEAP := 0.8  # farther than this in one tick, they were put there: nothing to smooth
# On the flat trolley.
const HOP_OFF := 3.6
const HOP_UP := 2.9
# Straining pasta.
const TO_SINK := 3.2  # how fast they step in front of it
const LOOKS_IN := -0.6  # and look down
const STRAINS_AT := Vector3(0, 0.92, -0.63)  # friends' cooks, who are small: the pot clears their belly as it leans
const BELLY := 0.27  # a friend's cook, from the middle to the front…
const HEAD := 0.6  # …and up there: the peak of the cap
const BAR_FROM_BELLY := 0.33  # a friend's cook steps back from a trolley that comes closer
const CLEAR := 0.1  # left for the handles and knobs of what is in front
const THIN := 0.045  # nothing solid is thinner than that
const STEPS_BACK := 0.8  # at most, for that
const BROOM_BACK := 0.42  # less with a broom…
const UPRIGHT := -0.72  # …which turns to stand upright
const SITS_LOWER := 0.42  # the eyes of who sits in front
const HOP_OFF_TIME := 0.28
const CLEAR_OF_CART := 0.95
const CLEAR_OF_WALL := 0.52
const COOK := 16  # collision layer of the other cooks, for the crosshair only
const EYES := 1.48
const EYES_LOWER := 0.52  # crouching: level with the fish
const CROUCHES := 5.5  # how fast
const HELD_AT := Vector3(0, 0.62, -0.47)  # by friends' cooks, who are small, at the belly
const HAND_AT := Vector3(0.29, 0.59, -0.27)  # the hand that holds something alone
# How quick the steps are: calm seen from inside, little and lively on short legs.
const VIEW_STRIDE := 1.9
const BODY_STRIDE := 2.9
## What a step does to the view, walking and running, in metres: down when a foot lands, then from side to side.
const STEP_DOWN := Vector2(0.036, 0.058)
const STEP_ASIDE := Vector2(0.018, 0.024)
const STEP_ROLL := 0.0045
const SEES := 2.2  # how far they reach…
const SEES_KID := 3.8  # …to the first kid in line
const NEAR_KID := 0.45  # from the middle of them, a cook aims at them
const ROOM_STEP := 0.05  # how finely they look for room for their trolley…
const ROOM_SPEED := 0.14  # …and how far they step there, 60 times a second
const SEES_OVER := 2.9  # …and over a trolley
const NEAR_TRAYS := Vector2(2.3, 0.8)  # with trays on a trolley: how far from the sink or the dishwasher is close enough, and how much they face it
const HAND_IN_VIEW := Vector3(0.25, -0.27, -0.68)  # with one hand…
const IN_VIEW := 0.75  # what they hold looks smaller, so close
const OWN_STEP := 0.8  # one's own eyes go aside a little less than a friend's cook
const NOSE := 0.4  # eyes stay this far from a machine
const NEAR_EYES := 0.7  # hands at work are no farther than that from the eyes…
const LET_GO := 0.3  # seconds: from there on they start from below
const NEAR_BODY := 0.62  # …or from a friend's chest
const SHOULDERS := 0.78
## What hands hold in their own way (HandView.hold): [where it is, how big, how much it leans toward the eyes].
const HOLDS := {"under": [Vector3(0, -0.31, -0.57), 1.0, 0.3], "sides": [Vector3(0, -0.33, -0.6), 0.8, 0.12], "edge": [Vector3(0, -0.28, -0.57), 0.88, 0.3], "handle": [Vector3(0.13, -0.31, -0.74), 0.9, 0.12]}
const BOTH_IN_VIEW := Vector3(0, -0.4, -0.72)  # …and with both

var peer_id := 1
var is_local := false
var clothes := {}  # see cook_look.gd
var game: Node
var hand_view: Node3D
var glass_view: Node3D  # only for the local cook
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_speed := Vector3.ZERO
var _heard := 0.0  # how old the last news is
var _net_turn := 0.0
var _turning_to := 0.0
var _was := Vector3.ZERO  # where they were one tick earlier
var _safe := Vector3.ZERO  # the last place where they stood well
var _firm := 0.0  # seconds they have stood
var _wedged := 0.0  # seconds they have hung in a gap
var is_down := false  # slipped, and not up again yet
var is_low := false  # crouching
var _low := 0.0  # 0 standing, 1 crouching

var _camera: Camera3D
var _ray: RayCast3D
var _body: Node3D
var _walk: WalkCycle
var _cart_hands: OwnHands  # only for the local cook, like…
var _leaning := 0.0  # over what they work on, in m
var _own_hands: OwnHands  # …those on what they carry
var _job: Job  # what their hands are doing
var _job_seen := 0  # number of the last one
var _hands := [[], [], [false, false]]  # where they are now, see `_work`…
var _held := []  # …and where they last held something
var _held_for := 0.0  # seconds since then
var _tilted := 0.0  # a broom held upright, where there is no room
var _lever_pressed := false  # of the extinguisher
var _sprayed := 0.0  # when the extinguisher was last used
var _jump_asked := 0.0  # seconds left to obey a press on the jump key
var _bends_more := 0.0
var _mount_asked := false  # the key to get on the trolley, or off it
var _trolley: CollisionShape3D  # the one they push is as solid as they are: they step back when it has no room
var _on_cart := 0.0  # 0 on the floor, 1 on the trolley
var _sitting := 0.0
var _cart_yaw := 0.0  # which way the trolley under them was going
var _fits_at := 0.0  # the last way they faced with room for their trolley
var _ride_left := 0.0  # seconds before the trolley answers another hop
var _hop_left := 0.0  # seconds a hop off still carries them
var _toy: Node3D  # what they play on in the playground
var _bumpers := []  # of the scooter they ride
var _through := []  # the trolleys they push, ride or still walk out of
var _send_in := 0.0
var _fall := 0.0  # speed of the current fall
var _down_left := 0.0
var _pushed_in := 0.0  # seconds until the broom of another cook is on them
var _pushed_from := Vector3.ZERO
var _falls_to := INF  # which way they turn as they fall from it: their back goes where there is room
var _steady_left := 0.0
var _stops := 0.0  # how fast they stop once they fell
var _aside := 0.0
var _lying := 0.0  # 0 standing, 1 on the floor
var _back := 0.0  # how far a friend's cook is seen behind their place, to keep clear of what is in front
var _dip := 0.0  # the view dips a little on landing


func _ready() -> void:
	net_pos = position
	_was = position
	process_priority = 1  # after the trolleys: hands hold the bar where it is now
	_walk = WalkCycle.new(position, VIEW_STRIDE if is_local else BODY_STRIDE)
	if not is_local:
		_walk.travel = CookBody.TRAVEL
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)
	if not is_local:
		add_child(Mover.new(self))
	if is_local:
		_bumpers = Scooter.bumpers()
		_bumpers.map(add_child)
		_trolley = CollisionShape3D.new()
		_trolley.shape = BoxShape3D.new()
		_trolley.disabled = true
		add_child(_trolley)
		_add_camera()
	else:  # friends' cooks only follow network positions: they don't push anyone
		collision_layer = 0
		collision_mask = 0
		set_meta("cook", self)
	wear(clothes)


func _add_camera() -> void:
	_camera = Camera3D.new()
	_camera.position.y = EYES
	_camera.fov = Settings.field_of_view()
	_camera.cull_mask &= ~RoundMirrors.TWIN
	add_child(_camera)
	_camera.make_current()
	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -SEES)
	_ray.add_exception(self)
	_ray.collision_mask = 1 | 4 | 8 | COOK  # world, things put down, kids, other cooks
	_camera.add_child(_ray)
	glass_view = GlassView.new()
	_camera.add_child(glass_view)


## Dressed like this from now on.
func wear(new_look: Dictionary) -> void:
	_job = null
	clothes = new_look
	for old: Node3D in [hand_view, _cart_hands, _own_hands, _body]:
		if old != null:
			old.queue_free()
	hand_view = HandView.new()
	hand_view.animated = true
	hand_view.look = clothes
	hand_view.is_near = is_local
	if is_local:
		hand_view.position = HAND_IN_VIEW
		hand_view.scale = Vector3.ONE * IN_VIEW
		_camera.add_child(hand_view)
		_own_hands = OwnHands.new()
		_own_hands.look = clothes
		_own_hands.from_eyes = true
		_camera.add_child(_own_hands)
		_cart_hands = OwnHands.new()
		_cart_hands.look = clothes
		add_child(_cart_hands)
	else:
		_body = CookBody.new()
		_body.build(clothes)
		add_child(_body)
		hand_view.position = HELD_AT
		add_child(hand_view)


# --- Moving ---

func _physics_process(delta: float) -> void:
	if not is_local:
		# The crosshair goes through a friend who has nothing to give or take.
		collision_layer = COOK if game.hands.can_exchange(multiplayer.get_unique_id(), peer_id) else 0
		return
	if position.y < FELL:
		position = SAFE
		velocity = Vector3.ZERO
	_was = position
	var pushed: Node3D = game.hands.pushed_by(peer_id)
	var pushing := pushed != null
	var riding := rides()
	is_low = _wants_low() and not pushing and not riding
	_ride_left -= delta
	_hop_left -= delta
	if game.is_loaded:
		_meet_carts(pushed, riding)
	_jump_asked = JUMP_EARLY if Input.is_action_just_pressed("jump") else _jump_asked - delta
	if pushing or riding:
		_jump_asked = 0.0  # no jumping with a trolley
	if _mount_asked and _ride_left <= 0.0 and not is_down and _can_play() and (riding or _can_hop_on(pushed)):
		_mount_asked = false
		_ride_left = 0.4
		if riding:
			_hop_off(_way_off())
		else:
			game.hands.request_ride(true)
		riding = rides()
	var gets_off := _jump_asked > 0.0 or _mount_asked
	_mount_asked = false
	_play_on(toy())
	if _toy != null:
		if gets_off or is_down:
			_jump_asked = 0.0
			_get_off()
		if not _toy.rolls:
			velocity = Vector3.ZERO
			_send(delta)
			return
	if riding:
		_ride(delta)
		_send(delta)
		return
	if hand_view.strains():
		_step_to_sink(delta)
		_send(delta)
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * (FALLING if velocity.y < 0.0 else 1.0) * delta
		_fall = -velocity.y
	else:
		if _fall > 1.5:
			_dip = 1.0
		_fall = 0.0
		if game.in_game and not pushing and Controls.has_mouse() and _jump_asked > 0.0 and not is_down:
			_jump_asked = 0.0
			velocity.y = JUMP
	var input := _walks()
	if is_down:
		input = Vector2.ZERO
	var wet: int = game.messes.spill_at(position) if game.is_loaded and _is_down_there() else 0
	var spill := _is_down_there() and _on_spill() or wet > 0
	_watch_step(spill, wet, delta)
	var goal := transform.basis * Vector3(input.x, 0, input.y).normalized() * (CROUCHED if is_low else SPRINT if Input.is_action_pressed("sprint") else SPEED) * (IN_SPILL if wet > 0 else 1.0)
	var grip := _stops if is_down else ON_SPILL if spill else ACCELERATION if goal != Vector3.ZERO else STOPPING
	if _toy != null and _hop_left <= 0.0:
		velocity = Scooter.speed(velocity, -basis.z, input, delta)
	elif _hop_left <= 0.0:
		velocity.x = move_toward(velocity.x, goal.x, grip * delta)
		velocity.z = move_toward(velocity.z, goal.z, grip * delta)
	var lunge: Vector3 = _job.lunge() if _job != null else Vector3.ZERO
	if lunge != Vector3.ZERO:
		velocity.x = lunge.x
		velocity.z = lunge.z
	var before := position
	if pushing:
		_make_room(pushed)
	move_and_slide()
	if pushing:
		_make_room(pushed)
	_get_unstuck(before, delta)
	_send(delta)


## They crouch as long as the key is held, and stand up to jump.
func _wants_low() -> bool:
	return Input.is_action_pressed("crouch") and _can_play() and not is_down and _toy == null and not hand_view.strains() \
		and not Items.is_type(game.hands.of(peer_id), "broom") and (is_on_floor() or is_low and velocity.y <= 0.0)


## Where the keys send them.
func _walks() -> Vector2:
	if not game.in_game or game.layout.is_building() or game.order_screen.visible or game.handbook.visible or game.robot_screen.visible or game.shop_screen.visible or game.day_intro.visible:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


## In front of the sink, looking in it, until the pasta is strained.
func _step_to_sink(delta: float) -> void:
	var sink: Node3D = game.stations.sink
	var way: Vector3 = sink.stand() - position
	velocity = (Vector3(way.x, 0, way.z) / maxf(delta, 0.001)).limit_length(TO_SINK) + Vector3(0, -2.0, 0)
	move_and_slide()
	rotation.y = lerp_angle(rotation.y, sink.global_rotation.y + PI, minf(1.0, 9.0 * delta))
	_camera.rotation.x = lerpf(_camera.rotation.x, LOOKS_IN, minf(1.0, 9.0 * delta))


## Over the sink, level whatever the view does.
func _hold_over_sink() -> void:
	var share: float = hand_view.over_sink()
	var size := hand_view.scale
	hand_view.pours_to = game.stations.sink.global_position.y - 0.19
	hand_view.global_position = hand_view.global_position.lerp(game.stations.sink.over(), share)
	hand_view.global_basis = Basis(hand_view.global_basis.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, global_rotation.y), share)).scaled(size)


## Fallen in a gap too narrow for them, beside a table: back up to where they jumped from.
func _get_unstuck(before: Vector3, delta: float) -> void:
	var stands := is_on_floor() and not test_move(global_transform, Vector3.UP * FREE)  # squeezed, they can't even jump
	_firm = _firm + delta if stands else 0.0
	if _firm > FIRM:
		_safe = position
	_wedged = _wedged + delta if not stands and position.distance_to(before) < 0.01 else maxf(0.0, _wedged - delta)
	if _wedged > WEDGED and _safe != Vector3.ZERO:
		_wedged = 0.0
		position = _safe
		velocity = Vector3.ZERO


func _send(delta: float) -> void:
	_send_in -= delta
	if game.network.online and _send_in <= 0.0:
		_send_in = SEND_EVERY
		game.network.sync_player.rpc(position, rotation.y, is_down, get_real_velocity() if not rides() and (_toy == null or _toy.rolls) else Vector3.ZERO, is_low)


## News of a friend.
func hear(at: Vector3, yaw: float, down: bool, speed: Vector3, low := false) -> void:
	net_pos = at
	_net_turn = clampf(angle_difference(net_yaw, yaw) / maxf(_heard, SEND_EVERY), -4.0, 4.0)
	net_yaw = yaw
	is_down = down
	is_low = low
	net_speed = Vector3(speed.x, 0, speed.z)
	_heard = 0.0


## Where they are seen. They move 60 times a second, and many screens show more pictures than that:
## in between, the view and what they push are between two places.
func seen() -> Vector3:
	return _was.lerp(position, Engine.get_physics_interpolation_fraction()) if is_local and _was.distance_to(position) < LEAP else position


# --- On the flat trolley ---

func rides() -> bool:
	return game.is_loaded and peer_id in game.stations.dolly.riders


# --- In the playground ---

## The swing, the scooter… they are on, or null.
func toy() -> Node3D:
	if game.is_loaded:
		for it: Node3D in get_tree().get_nodes_in_group("toys"):
			if peer_id in it.riders:
				return it
	return null


func _play_on(it: Node3D) -> void:
	if it == _toy:
		return
	if _toy != null and (it == null or not it.rolls):
		position = _toy.way_off(self)
		_was = position
		velocity = Vector3.ZERO
	_toy = it
	for bumper: CollisionShape3D in _bumpers:
		bumper.disabled = _toy == null or not _toy.rolls
	if _toy != null:
		_toy.begin(self)
		_ride_left = 0.4


func _get_off() -> void:
	if _ride_left <= 0.0:
		_ride_left = 0.4
		game.hands.request_get_off()


## With each picture: the game they play on takes them along.
func _carry(delta: float) -> void:
	if not _toy.carry(self, delta, _walks()):
		_get_off()
	_was = position


func _can_play() -> bool:
	return game.in_game and Controls.has_mouse() and not game.order_screen.visible and not game.layout.editing


func _can_hop_on(pushed: Node3D) -> bool:
	var cart: Node3D = game.stations.dolly
	var away := cart.position - position
	away.y = 0.0
	return cart.is_free() and (pushed == cart or game.hands.of(peer_id) == null and away.length() < Dolly.HOP_REACH)


## Holding the empty trolley, or in front of it: the throw key gets on it.
func can_mount() -> bool:
	if not game.is_loaded or is_down or _toy != null or not game.service.started or game.layout.editing or rides():
		return false
	var pushed: Node3D = game.hands.pushed_by(peer_id)
	var away: Vector3 = game.stations.dolly.position - position
	return _can_hop_on(pushed) and (pushed != null or -basis.z.dot(Vector3(away.x, 0, away.z).normalized()) > 0.6)


## What the second key does with what they look at, "" = nothing special.
func second_prompt() -> String:
	var off := _words_to_unload()
	return off if off != "" else "Pousser" if can_push() else "Éteindre" if _hot() != "" else "Fermer" if _open_door() != "" else "Monter" if can_mount() else ""


func _can_use_second() -> bool:
	return game.is_loaded and not is_down and _toy == null and game.service.started and not game.layout.editing and not rides()


## With the broom, a friend in front of them.
func can_push() -> bool:
	return _can_use_second() and game.hands.can_push(peer_id) != 0


## The machine they look at, when what is done in it would burn, or "".
func _hot() -> String:
	if not _can_use_second() or game.hands.pushes_cart(peer_id) or _sprays():
		return ""
	var l := look()
	return l.station.kind if l.has("station") and l.station.has_method("can_be_shut") and l.station.can_be_shut() else ""


## The fridge or the freezer they look at, when its door is open, or "".
func _open_door() -> String:
	if not _can_use_second() or game.hands.pushes_cart(peer_id):
		return ""
	var l := look()
	return l.station.kind if l.has("station") and l.station.has_method("is_open") and l.station.is_open() else ""


## With something in their hands, in front of a trolley: the key that takes things off it never throws them.
func _faces_trolley() -> bool:
	var hand = game.hands.of(peer_id)
	if hand == null or game.layout.editing or game.hands.pushes_cart(peer_id) or _sprays():
		return false
	var l := look()
	return l.has("station") and l.station.kind in Items.CARTS


## Off the trolley they look at, "" = nothing.
func _words_to_unload() -> String:
	if not _can_use_second():
		return ""
	var l := look()
	return game.hands.words_to_unload(peer_id, l.station.kind, l.good) if l.has("station") else ""


## A trolley never pushes back the cook who holds it, rides it, or just left it.
func _meet_carts(pushed: Node3D, riding: bool) -> void:
	var reach: float = pushed.reach() if pushed != null else 0.0
	_trolley.disabled = reach == 0.0
	if reach > 0.0:
		_trolley.shape.size = Vector3(pushed.bulk().x, 0.7, pushed.bulk().z)
		_trolley.position = Vector3(0, 0.55, -reach)
	_ray.target_position.z = -SEES_OVER if pushed != null else -SEES
	_meet_secret_way(riding or pushed == game.stations.dolly)
	for cart: Node3D in Items.CARTS.map(func(kind): return game.stations[kind]):
		var away := cart.position - position
		away.y = 0.0
		if cart == pushed or riding and cart == game.stations.dolly:
			if not cart in _through:
				_through.append(cart)
				add_collision_exception_with(cart)
		elif cart in _through and away.length() > CLEAR_OF_CART:
			_through.erase(cart)
			remove_collision_exception_with(cart)


## Taken against a wall, or turned to it, a trolley would be in the wall: they step back, or aside. Where there is no room
## for that, they cannot turn.
func _make_room(pushed: Node3D) -> void:
	if pushed.fits(position, rotation.y):
		_fits_at = rotation.y
		return
	var was := _trolley.disabled
	_trolley.disabled = true
	for far in range(1, 21):
		for way: Vector3 in [Vector3.BACK, Vector3(-0.7, 0, 0.7), Vector3(0.7, 0, 0.7), Vector3.LEFT, Vector3.RIGHT]:
			var step := basis * way * far * ROOM_STEP
			if pushed.fits(position + step, rotation.y) and not test_move(global_transform, step):
				position += step.limit_length(ROOM_SPEED)
				_trolley.disabled = was
				return
	_trolley.disabled = was
	rotation.y = _fits_at if pushed.fits(position, _fits_at) else rotation.y


## The wall behind the painting lets the flat trolley through, pushed or ridden, and whoever is behind it come out.
func _meet_secret_way(with_cart: bool) -> void:
	var gate: StaticBody3D = get_tree().get_first_node_in_group("secret_way")
	var open := with_cart or position.x > gate.global_position.x - CLEAR_OF_WALL and position.z < 0.0 and gate in _through
	if open and not gate in _through:
		_through.append(gate)
		add_collision_exception_with(gate)
	elif not open and gate in _through:
		_through.erase(gate)
		remove_collision_exception_with(gate)


## Carried along; it turns them with it.
func _ride(delta: float) -> void:
	velocity.y = 0.0
	var cart: Node3D = game.stations.dolly
	var seat: Vector3 = cart.seat_of(peer_id)
	velocity = ((seat - position) / maxf(delta, 0.001)).limit_length(SPEED)
	velocity.y = 0.0


## With each picture, just after the trolley itself: its bumps would show otherwise.
func _ride_along() -> void:
	var cart: Node3D = game.stations.dolly
	var seat: Vector3 = cart.seat_of(peer_id)
	position = Vector3(seat.x, position.y, seat.z)
	_was = position
	if _on_cart > 0.0:
		rotate_y(angle_difference(_cart_yaw, cart.rotation.y))
	_cart_yaw = cart.rotation.y


## They land in front of the trolley, or where they walk.
func _way_off() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return basis * Vector3(input.x, 0, input.y) if input != Vector2.ZERO else -basis.z


func _hop_off(way: Vector3) -> void:
	game.hands.request_ride(false)
	velocity = way.normalized() * HOP_OFF + Vector3(0, HOP_UP, 0)
	_hop_left = HOP_OFF_TIME


## On the floor itself, not on a table.
func _is_down_there() -> bool:
	return is_on_floor() and position.y < LOW


func _on_spill() -> bool:
	return game.in_game and game.is_loaded and (game.messes.is_near(position) or game.stations.fountain.is_wet(position))


## The middle of what is on the floor here.
func _slipped_on() -> Vector3:
	var best := position - basis.z * 0.3
	var near := 1.2
	for at: Vector3 in game.messes.all.values() + game.messes.spills.values().map(func(it): return it[0]) + ([game.stations.fountain.last_puddle()] if game.stations.fountain.is_wet(position) else []):
		var far := Vector2(at.x - position.x, at.z - position.z).length()
		if far < near:
			near = far
			best = at
	return best


## Running through a spill ends on the floor, and so does what was held.
func be_pushed(from: Vector3) -> void:
	_pushed_from = from
	_pushed_in = Job.PUSH_HITS * Job.TOOLS.push


## The broom is on them: they slide back a little and fall, toward where there is room to lie.
func _fall_back() -> void:
	if is_down or game.hands.pushes_cart(peer_id) or _toy != null or rides():
		return
	var away := ((position - _pushed_from) * Vector3(1, 0, 1)).normalized()
	if away == Vector3.ZERO:
		away = basis.z
	var best := -1.0
	var way := away
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var room := _room_to(away.rotated(Vector3.UP, turn))
		if room > best + 0.05:
			best = room
			way = away.rotated(Vector3.UP, turn)
		if room >= LIES_LONG + PUSHED_FAR:
			break
	is_down = true
	_down_left = DOWN_TIME
	_falls_to = atan2(way.x, way.z)
	var far := clampf(best - LIES_LONG, 0.0, PUSHED_FAR)
	velocity = way * far * 2.0 / SLIDES
	_stops = far * 2.0 / SLIDES / SLIDES
	game.hands.request_drop()


## Free floor that way, up to what they need.
func _room_to(way: Vector3) -> float:
	var most := LIES_LONG + PUSHED_FAR
	for side: float in [-0.25, 0.0, 0.25]:
		for high: float in [0.25, 0.7]:
			var from := global_position + Vector3(0, high, 0) + way.cross(Vector3.UP) * side
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * (LIES_LONG + PUSHED_FAR), 1, [get_rid()]))
			if hit:
				most = minf(most, from.distance_to(hit.position))
	return most


func _watch_step(spill: bool, wet: int, delta: float) -> void:
	if _pushed_in > 0.0:
		_pushed_in -= delta
		if _pushed_in <= 0.0:
			_fall_back()
	if is_down and is_finite(_falls_to):
		rotation.y = lerp_angle(rotation.y, _falls_to, 1.0 - exp(-16.0 * delta))
	_down_left -= delta
	_steady_left -= delta
	if is_down and _down_left <= 0.0:
		is_down = false
		_falls_to = INF
		_steady_left = STEADY_TIME
	elif spill and not is_down and _steady_left <= 0.0 and Vector2(velocity.x, velocity.z).length() > (BIG_FALL if wet >= Config.SPILL_BIG else SPEED + 0.8) and not game.hands.pushes_cart(peer_id):
		is_down = true
		_down_left = DOWN_TIME
		# Their middle ends on it, and not farther.
		var way: Vector3 = (_slipped_on() - position - basis.z * 0.35) * Vector3(1, 0, 1)
		velocity = way * 2.0 / SLIDES + Vector3(0, velocity.y, 0)
		_stops = way.length() * 2.0 / SLIDES / SLIDES
		game.hands.request_drop()


## `way`: 1 long = as hard as a cook can.
func _throw(way: Vector3) -> void:
	if Throws.can_throw(game.hands.of(peer_id)):
		game.throws.request(_camera.global_position + way * 0.3, way)


## Moves a friend's cook before the trolley or the scooter that goes with them: later, it would trail behind their hands.
class Mover extends Node:
	var _cook: Node3D

	func _init(cook: Node3D) -> void:
		_cook = cook
		process_priority = -1

	func _process(delta: float) -> void:
		_cook.catch_up(delta)


## Where this friend is now, from the last news.
func catch_up(delta: float) -> void:
	_heard += delta
	position = position.lerp(net_pos + net_speed * minf(_heard, GUESS), 1.0 - exp(-FOLLOW * delta))
	_turning_to = lerp_angle(_turning_to, net_yaw + _net_turn * minf(_heard, GUESS), 1.0 - exp(-TURN * delta))  # twice, or it would show when each piece of news comes
	rotation.y = lerp_angle(rotation.y, _turning_to, 1.0 - exp(-TURN * delta))


func _process(delta: float) -> void:
	if is_local:
		_keep_spraying()
		if rides():
			_ride_along()
		elif _toy != null and not _toy.rolls:
			_carry(delta)
		# Seen from inside: the view and the hands move a little with each step.
		var behind := basis.inverse() * (seen() - position)
		_climb(delta)
		_walk.update(seen(), delta)
		_dip = move_toward(_dip, 0.0, delta * 4.5)
		# Down at each landing, and from one foot to the other: a flat figure of eight.
		var beat := _walk.phase()
		var on := smoothstep(0.0, 1.0, _walk.amount)
		var side := sin(beat) * on
		var drop := pow(0.5 + 0.5 * cos(2.0 * beat), 1.6) * on  # quick when the foot lands, then slowly up again
		_camera.position = Vector3(-lerpf(STEP_ASIDE.x, STEP_ASIDE.y, _walk.run) * side, EYES - drop * lerpf(STEP_DOWN.x, STEP_DOWN.y, _walk.run) - 0.07 * sin(_dip * PI), 0)
		_low = move_toward(_low, 1.0 if is_low else 0.0, delta * CROUCHES)
		_camera.position.y += _on_cart * Dolly.RIDE_HEIGHT - SITS_LOWER * smoothstep(0.0, 1.0, _sitting) - EYES_LOWER * smoothstep(0.0, 1.0, _low)
		_lying = move_toward(_lying, 1.0 if is_down else 0.0, delta * (FALLS if is_down else RISES))
		var fallen := smoothstep(0.0, 1.0, _lying)
		_camera.position.y = lerpf(_camera.position.y, LYING, fallen)
		_camera.position += behind
		_leaning = lerpf(_leaning, _room_ahead(_job.leans_in()) if _job != null and not is_down else 0.0, 1.0 - exp(-7.0 * delta))
		_aside = lerpf(_aside, _job.steps_aside() * OWN_STEP if _job != null and not is_down else 0.0, 1.0 - exp(-5.0 * delta))
		_camera.position += Vector3(_aside, 0, -_leaning)
		_ray.position = _camera.basis.inverse() * Vector3(-_aside, 0, _leaning)  # what they aim at stays the same
		_cart_hands.position = behind
		_camera.rotation.z = STEP_ROLL * side + 0.32 * fallen
		_camera.fov = lerpf(_camera.fov, Settings.field_of_view() + SPRINT_WIDER * _walk.run, minf(1.0, 8.0 * delta))
		if game.layout.editing:
			game.layout.follow(_camera.global_transform)
		# The hands swing a little wider, and a little later.
		var late := sin(beat - 0.5) * on
		var held: Array = HOLDS.get(hand_view.hold(), [])
		hand_view.position = (held[0] if not held.is_empty() else BOTH_IN_VIEW if hand_view.with_both() else HAND_IN_VIEW - hand_view.grip() * hand_view.scale) + Vector3(-0.024 * late, -0.024 * (0.5 + 0.5 * cos(2.0 * beat - 0.9)) * on - 0.02 * _walk.run, 0.02 * _walk.run)
		hand_view.rotation = Vector3(0.02 * drop + (held[2] if not held.is_empty() else 0.0), 0, 0.03 * late)
		if hand_view.strains():
			_hold_over_sink()
		var pushed: Node3D = game.hands.pushed_by(peer_id)
		var rolling: bool = pushed == null and _toy != null and _toy.rolls  # on what swings or turns, their own arms would only be in the way
		_cart_hands.follow(delta, pushed.grips() if pushed != null else _toy.grips(self) if rolling else [], _toy.thumbs() if rolling else [])
		_hands = _work(delta, _camera.global_position, NEAR_EYES)
		_own_hands.open = _hands[2]
		if not _hands[0].is_empty():
			_own_hands.under = hand_view.global_basis.y if hand_view.hold() in ["under", "edge", "handle"] and _job == null else Vector3.ZERO
			_own_hands.is_round = hand_view.is_round()
			_own_hands.is_flat = hand_view.is_flat()
			_own_hands.holds_dish = hand_view.hold() == "edge"
			_own_hands.along = hand_view.hold() == "handle" and _job == null
			_own_hands.sides = hand_view.hold() in ["sides", "edge"] and _job == null
		_own_hands.follow(delta, _hands[0], _hands[1])
	else:
		var rolls := (position - _was).length() / maxf(delta, 0.001)
		_was = position
		if rides():
			var seat: Vector3 = game.stations.dolly.seat_of(peer_id)
			position = Vector3(seat.x, position.y, seat.z)
		_toy = toy()
		var place: Variant = _toy.seat_of(peer_id) if _toy != null else null
		if place != null:
			position = place
		var turned: Variant = _toy.facing(self) if _toy != null else null
		if turned != null:  # they look around, their body stays
			var to: Quaternion = global_basis.get_rotation_quaternion().inverse() * turned
			_body.quaternion = to if _body.quaternion.angle_to(to) < 0.2 else _body.quaternion.slerp(to, minf(1.0, 14.0 * delta))
		else:
			_body.rotation.x = 0.0
			_body.rotation.z = 0.0
			_body.rotation.y = lerp_angle(_body.rotation.y, game.stations.dolly.rotation.y - rotation.y if rides() else 0.0, minf(1.0, 12.0 * delta))
		var pose: int = _toy.pose_at(position) if _toy != null else 0
		_body.is_carried = _toy != null
		_body.show_shadow(_toy == null or not _toy.has_shade())
		_body.kick = _toy.kick() if _toy != null else 1.0
		_body.ride(delta, game.stations.dolly.seats.find(peer_id) if rides() else 0 if pose == 1 else 2 if pose == 2 else -1, rolls)
		_climb(delta)
		_walk.update(position, delta)
		var pushed: Node3D = game.hands.pushed_by(peer_id)
		var pushing := pushed != null
		var grips: Array = pushed.grips() if pushing else _toy.grips(self) if _toy != null else []
		_body.hold_bar(delta, not grips.is_empty(), grips, _toy.thumbs() if not pushing and _toy != null else [])
		_body.hold(_hands[0], _hands[1], _hands[2])
		_body.stretch = _job.lean if _job != null and not _job.moves_tool() else 0.0
		# Where a machine keeps them from coming closer, they bend over it.
		_body.bend = lerpf(_body.bend, clampf((_job.steps_in() + _back) / 0.5, 0.0, _job.bends_most()) + _bends_more if _body.stretch > 0.0 else 0.0, 1.0 - exp(-FOLLOW * delta))
		_low = move_toward(_low, 1.0 if is_low and _job == null else 0.0, delta * CROUCHES)  # to work on a counter, they stand
		_body.low = smoothstep(0.0, 1.0, _low)
		_body.animate(delta, _walk, hand_view.reach, height())
		var high := _on_cart * Dolly.RIDE_HEIGHT
		hand_view.position = _held_at() + Vector3(0, _body.lift() + high, 0)
		if hand_view.strains():
			hand_view.pours_to = game.stations.sink.global_position.y - 0.19
			hand_view.position = hand_view.position.lerp(STRAINS_AT, hand_view.over_sink())
		var soon := 1.0 - exp(-FOLLOW * delta)
		var sweeps: bool = Items.is_type(game.hands.of(peer_id), "broom")
		var back: float = maxf(0.0, BAR_FROM_BELLY - pushed.bar_ahead(self)) if pushing else 0.0 if rides() or _toy != null or is_down or hand_view.strains() else _in_the_way(_job.steps_in() if _job != null else 0.0)
		if _job != null and _job.what == "push":
			back = _job.pushes_from()
		_tilted = lerpf(_tilted, UPRIGHT if sweeps and back > 0.1 else 0.0, soon)
		hand_view.rotation = Vector3(_tilted, 0, 0)
		_back = lerpf(_back, minf(back, BROOM_BACK) if sweeps else back, soon if _job == null or _job.what != "push" else 1.0 - exp(-18.0 * delta))
		_body.position.z = _back
		hand_view.position.z += _back
		_aside = lerpf(_aside, _job.steps_aside() if _job != null and not is_down else 0.0, 1.0 - exp(-8.0 * delta))
		_body.position.x = _aside
		if _job == null:
			hand_view.position.x += _aside
		_hands = _work(delta, global_transform * Vector3(_aside, SHOULDERS + high - _body.lowers(), _back), 0.8 if _job != null and _job.has_hands() else NEAR_BODY)  # at work, their arms say how far
		_lying = move_toward(_lying, 1.0 if is_down else 0.0, delta * (FALLS if is_down else RISES))
		_body.fall = _lying
		_body.is_falling = is_down
		_body.regrip(_hands[0], _hands[1])
		_reach_more(delta)
		if _job != null and _job.keeps_hold() or _job == null and not grips.size() and hand_view.with_both() and not hand_view.strains():
			_keep_in_hands()
		if sweeps and not is_down and (_job == null or _job.what != "push") and _tilted < 0.2:
			hand_view.rest_broom(global_position.y - height())
			_body.regrip(hand_view.grips(), hand_view.thumbs())
		_body.position.y = high + (_toy.lifts if _toy != null else 0.0)
		_body.show_head_to(get_viewport().get_camera_3d())


## Arms are only so long: a friend's cook bends until their hands are on what they work with.
func _reach_more(delta: float) -> void:
	if _job == null or not _job.has_hands() or _job.lean < 0.5:
		_bends_more = move_toward(_bends_more, 0.0, delta)
		return
	var short: float = (global_basis.inverse() * _body.misses(_hands[0])).z
	_bends_more = clampf(_bends_more + short * 14.0 * delta, 0.0, BENDS_MORE)


## Arms are only so long: what they hold stays in their hands, and never floats past them.
func _keep_in_hands() -> void:
	for again in 2:
		var off: Vector3 = _body.misses(_hands[0])
		if off.length() < 0.004:
			return
		hand_view.global_position += off
		_hands[0] = _hands[0].map(func(place): return place + off if place != null else null)
		_body.regrip(_hands[0], _hands[1])


## Where a friend's cook holds things: close to the belly, or hanging from one hand.
func _held_at() -> Vector3:
	if hand_view.with_both():
		return HELD_AT + Vector3(0, 0, HandView.NOT_NEAR - hand_view.deep)
	return HAND_AT - hand_view.grip()


## How far back a friend's cook has to be for them, and what they carry, not to go into a counter, a
## machine or its open door. Less than 0: `closer` to it, as far as there is room, to work there.
func _in_the_way(closer: float) -> float:
	var from_feet := {0.35: BELLY, 0.87: BELLY, 1.35: HEAD + _body.leans_over()}  # height -> how far they come forward there; tables are open under their top
	var held: AABB = hand_view.bounds() if _job == null or not _job.holds_out() else AABB()
	var wide := 0.2
	if held.size != Vector3.ZERO:
		var holds_at := _held_at()
		var steps := clampi(ceili(held.size.y / THIN), 1, 8)  # or the top of a table would be between two of them
		for i in steps + 1:
			from_feet[clampf(holds_at.y + lerpf(held.position.y + 0.01, held.end.y, i / float(steps)), 0.15, 1.3)] = -holds_at.z - held.position.z
		wide = clampf(held.size.x / 2.0, 0.2, 0.3)
	var space := get_world_3d().direct_space_state
	var ahead := -global_basis.z
	var most := -closer
	for high: float in from_feet:
		for aside: float in [-wide, 0.0, wide]:
			var from := global_position + Vector3(0, high, 0) + global_basis.x * aside
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * 1.6, 1, [get_rid()]))
			if hit:
				var out: float = hit.collider.sticks_out(hit.collider.to_local(global_position).x) if hit.collider.has_method("sticks_out") else 0.0
				if high > 1.3 and hit.collider.has_method("lets_heads_in"):
					out -= hit.collider.lets_heads_in()
				most = maxf(most, from_feet[high] + (CLEAR if closer <= 0.0 else 0.02) + out - from.distance_to(hit.position))
	if most <= 0.0:
		return most
	var behind := global_position + Vector3(0, 0.5, 0)  # but not into what is behind
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(behind, behind - ahead * (STEPS_BACK + BELLY), 1, [get_rid()]))
	return minf(most, maxf(0.0, behind.distance_to(wall.position) - BELLY) if wall else STEPS_BACK)


## Up on the trolley or down again; feet don't walk up there.
func _climb(delta: float) -> void:
	var riding := rides()
	_on_cart = move_toward(_on_cart, 1.0 if riding else 0.0, 5.0 * delta)
	var sits: bool = riding and game.stations.dolly.seats[0] == peer_id or _toy != null and _toy.pose_at(position) == 1
	_sitting = move_toward(_sitting, 1.0 if sits else 0.0, 5.0 * delta)
	if riding or _toy != null:
		_walk.stand(seen())


## A click acts like E, a right click throws. Taken here, before the cards on screen can catch it.
func _input(event: InputEvent) -> void:
	if is_local and game.in_game and Controls.has_mouse() and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		get_viewport().set_input_as_handled()
		if hand_view.strains():
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_act()
		else:
			_throw_ahead()


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or not game.in_game or hand_view.strains():
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		# Ignore the jump some systems send when the mouse gets captured.
		if event.relative.length() < 300.0:
			var turn: Vector2 = event.relative * Settings.look_factor()
			rotate_y(-turn.x)
			_camera.rotation.x = clampf(_camera.rotation.x - turn.y, -1.3, 1.3)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not captured and not game.on_a_screen():
		Controls.capture_mouse()
	elif event.is_action_pressed("interact"):
		_act()
	elif event.is_action_pressed("throw"):
		if _words_to_unload() != "":
			var l := look()
			game.hands.request_unload(l.station.kind, l.good)
		elif can_push():
			game.hands.request_push()
		elif _hot() != "":
			game.hands.request_shut(_hot())
		elif _open_door() != "":
			game.hands.request_shut(_open_door())
		elif rides() or can_mount():
			_mount_asked = true
		elif not _faces_trolley():
			_throw_ahead()


## Machines may appear where the cook stands: back to a free place then.
func step_out() -> void:
	for station in game.stations.values():
		if station.is_in_group("toys"):
			continue
		var at: Vector3 = station.to_local(global_position)
		if station.visible and absf(at.x) < station.size.x / 2.0 + 0.3 and absf(at.z) < station.size.z / 2.0 + 0.3:
			position = SAFE
			return


# --- Hands at work ---


## How far eyes can go forward, up to `wanted`, and stay out of what is in front.
func _room_ahead(wanted: float) -> float:
	if wanted <= 0.0:
		return wanted
	var from := global_position + Vector3(0, EYES - EYES_LOWER * _low, 0)
	for low: float in [0.0, 0.12]:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from - Vector3(0, low, 0), from - Vector3(0, low, 0) - global_basis.z * (wanted + NOSE), 1, [get_rid()]))
		if hit:
			wanted = minf(wanted, maxf(0.0, from.distance_to(hit.position) - NOSE))
	return wanted


func _start_job(news: Array, puts = null) -> void:
	var fresh := _held_for < LET_GO and not _held.is_empty()
	_job = Job.new(self, news, _held[0] if fresh else [], _held[1] if fresh else [], puts)
	_job.view = _camera


## `hand`: what they hold, null = nothing. What they put down stays in their hands until it is there.
func show_held(hand) -> void:
	var news: Array = game.hands.jobs.get(peer_id, [0, ""])
	if news[0] != _job_seen:
		_job_seen = news[0]
		if news[1] in Job.SHOWN and not is_down and not rides() and _toy == null and game.hands.pushed_by(peer_id) == null:
			_start_job(news, hand_view.shown() if hand == null else null)
	if _job != null and Job.NEEDS.has(_job.what) and not Items.is_type(hand, Job.NEEDS[_job.what]):  # put away meanwhile
		_job = null
	hand_view.show_hand(hand if _job == null or is_down else _job.had if _job.holds_on() else hand)


## Where both hands are now: [places, thumbs, open], and what they hold with them. No farther than `far` from `eye`.
func _work(delta: float, eye: Vector3, far: float) -> Array:
	_held_for += delta
	hand_view.visible = true
	hand_view.scale = Vector3.ONE * ((HOLDS[hand_view.hold()][1] if HOLDS.has(hand_view.hold()) else IN_VIEW) if is_local else 1.0)
	if _job != null and (is_down or not _job.step(delta)):
		_job = null
	var out := []
	if _job == null:
		if hand_view.slides != 0.0:
			hand_view.stop_aiming()
		out = [hand_view.grips(), hand_view.thumbs(), [false, false]]
	else:
		hand_view.be_still()
		_job.move_item(hand_view, eye, far)
		out = [_job.places(eye, far, hand_view.grips()), _job.thumbs() if _job.has_hands() else hand_view.thumbs(), _job.open if _job.has_hands() else [false, false]]
	if not out[0].is_empty():
		_held = out
		_held_for = 0.0
	return out


# --- For the sounds ---

func steps() -> int:
	return int(_walk.phase() / PI)


## 0 walking, 1 running.
func running() -> float:
	return _walk.run


## In m/s.
func speed() -> float:
	return _walk.speed()


## Above what is under their feet: the floor, a table…
func height() -> float:
	var least := 2.0
	for foot: Vector3 in [Vector3.ZERO, Vector3(0.25, 0, 0), Vector3(-0.25, 0, 0), Vector3(0, 0, 0.25), Vector3(0, 0, -0.25)]:
		var from := global_position + foot + Vector3(0, 0.3, 0)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 2.3, 0), 1, [get_rid()]))
		if hit:
			least = minf(least, maxf(0.0, global_position.y - hit.position.y))
	return least if least < 2.0 else 0.0


# --- Acting on what the crosshair is on ---

## What the crosshair is on.
func target() -> Node:
	return _ray.get_collider() if _ray.is_colliding() else null


## {"station", "good": what is aimed at in a fridge}, {"drop": id}, {"mess": id}, {"kid"}, {"cook"}, {"counter": point}, {"floor": point} or {}.
func look() -> Dictionary:
	var hit = target()
	if _aims_at_pass(hit):
		return {"station": game.stations.pass, "good": ""}
	var washer := _faces_washer(hit)
	if washer != null:
		return {"station": washer, "good": ""}
	if hit == null:
		return {}
	if hit.has_method("use"):
		return {"station": hit, "good": hit.look_in(_camera.global_position, -_camera.global_basis.z, game.hands.of(peer_id)) if hit.has_method("look_in") else ""}
	if hit.has_meta("puddle_of"):
		var fountain: Node = hit.get_meta("puddle_of")
		return {"station": fountain, "good": fountain.look_at_puddle()}
	if hit.has_meta("drop_id"):
		return {"drop": hit.get_meta("drop_id")}
	if hit.has_meta("mess_id"):
		return {"mess": hit.get_meta("mess_id")}
	if hit.has_meta("kid"):
		return {"kid": hit.get_meta("kid")}
	if hit.has_meta("cook"):
		return {"cook": hit}
	if hit is WorkCounter:
		return {"counter": _ray.get_collision_point()}
	if _ray.get_collision_point().y < FLOOR_BELOW and _ray.get_collision_normal().y > 0.9:
		return {"floor": _ray.get_collision_point()}
	return {}


## Behind a trolley with trays, whatever they look at: facing the place where they are washed is enough.
func _faces_washer(hit: Node) -> Node:
	var cart: Node3D = game.hands.pushed_by(peer_id)
	if cart == null or not cart.kind in Items.TRAY_CARTS or hit != null and hit.has_method("use") and hit != cart and hit.prompt(game.hands.of(peer_id)) != "":
		return null
	var best: Node3D = null
	var most := NEAR_TRAYS.y
	for washer: Node3D in game.layout.washers().map(func(kind): return game.stations[kind]) + [game.stations.sink]:
		var way := (washer.global_position - global_position) * Vector3(1, 0, 1)
		var faces := -global_basis.z.dot(way.normalized())
		if way.length() < NEAR_TRAYS.x and faces > most and washer.prompt(game.hands.of(peer_id)).begins_with("E : "):
			most = faces
			best = washer
	return best


## The first kid in line, a little farther than arms reach, is as good as the counter in front of them.
## What the crosshair is on comes first, if it is of any use.
func _aims_at_pass(hit: Node) -> bool:
	var hand = game.hands.of(peer_id)
	if hit != null and (hit.has_meta("drop_id") or hit.has_meta("cook") or hit.has_method("use") and hit.prompt_for(hand).begins_with("E : ")) or not game.stations.pass.concerns(hand):
		return false
	var kid: Node3D = game.kids.front()
	var eye := _camera.global_position
	var way := -_camera.global_basis.z
	if game.stations.pass.is_looked_at(eye, way):
		return true
	for height: float in [0.5, 0.8, 1.15]:  # the legs, the tray, the face
		var to := kid.global_position + Vector3(0, height, 0) - eye
		if to.length() < SEES_KID and to.dot(way) > 0.0 and to.cross(way).length() < NEAR_KID:
			return true
	return false


func _throw_ahead() -> void:
	if not is_down and not game.layout.editing and game.hands.pushed_by(peer_id) == game.stations.dolly:
		game.hands.request_shove(-basis.z)
		return
	if not is_down and _sprays():
		_press_lever()
	elif not is_down and not game.layout.editing:
		_throw(-_camera.global_basis.z)


func _act() -> void:
	if is_down:
		return
	if game.layout.editing:
		game.layout.act(target())
		return
	if _toy != null:
		_get_off()
		return
	var l := look()
	if _sprays() and (_faces_fire() or not prompt().begins_with("E : ")):
		_press_lever()
	elif _loads_trays(l):
		game.hands.request_pick(l.drop)
	elif game.hands.pushes_cart(peer_id) and not _cart_goes_to(l):
		game.hands.request_let_go()
	elif l.has("station") and l.station.has_method("open_screen"):
		l.station.open_screen()
	elif l.has("station"):
		game.hands.request_interact(l.station.kind, l.good)
	elif l.has("drop"):
		game.hands.request_pick(l.drop)
	elif l.has("mess"):
		game.messes.request_sweep(l.mess)
	elif l.has("kid") and _can_heal(l.kid):
		game.hands.request_heal(l.kid.kid_id)
	elif l.has("kid") and l.kid.state == "fight":
		game.kids.request_calm(l.kid.kid_id)
	elif l.has("kid"):
		read_glass(l.kid)
	elif l.has("cook"):
		game.hands.request_exchange(l.cook.peer_id)
	elif l.has("counter") and game.hands.of(peer_id) != null:
		game.hands.request_put(l.counter)
	elif l.has("floor") and game.hands.can_lay(game.hands.of(peer_id)):
		game.hands.request_lay(l.floor)


func _sprays() -> bool:
	return not game.layout.editing and Items.is_type(game.hands.of(peer_id), "extinguisher")


## It blows until the key or the button is let go.
func _press_lever() -> void:
	_lever_pressed = true
	_spray()


func _keep_spraying() -> void:
	if not _lever_pressed:
		return
	_lever_pressed = _sprays() and not is_down and _can_play() and (Input.is_action_pressed("interact") or Input.is_action_pressed("throw")
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	if _lever_pressed:
		_spray()


## The machine on fire they aim at, or null: its flames count as much as the machine under them.
func _fire_ahead() -> Node3D:
	var eye := _camera.global_position
	var way := -_camera.global_basis.z
	var best: Node3D = null
	var near := NEAR_FIRE
	for station: Node3D in game.stations.values():
		if station.state != "fire":
			continue
		var low: Vector3 = station.to_global(station.fire_at) - eye
		if low.length() > FIRE_REACH or low.dot(way) < 0.0:
			continue
		for high: float in [-0.5, 0.0, 0.35, 0.7]:
			var away := (low + Vector3(0, high, 0)).cross(way).length()
			if away < near:
				near = away
				best = station
	return best


func _faces_fire() -> bool:
	return _fire_ahead() != null


func _spray() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _sprayed >= SPRAY_AGAIN:
		_sprayed = now
		var fire := _fire_ahead()
		if fire != null:
			game.hands.request_interact(fire.kind, "")
		var from := _camera.global_transform * NOZZLE
		var to := _camera.global_transform * Vector3(0, 0, -SPRAYS_AT)
		if fire != null:
			to = fire.to_global(fire.fire_at)
		game.hands.request_spray(from, to - from)


func _cart_goes_to(l: Dictionary) -> bool:
	var hand = game.hands.of(peer_id)
	return l.has("station") and hand.t in l.station.takes and l.station.prompt(hand) != ""


## Do the dirty trays they look at go on the trolley they push?
func _loads_trays(l: Dictionary) -> bool:
	var cart: Node3D = game.hands.pushed_by(peer_id)
	return cart != null and cart.kind in Items.TRAY_CARTS and l.has("drop") and game.hands.drops.has(l.drop) and game.hands.drops[l.drop].h.t == "dirty" and cart.count < Config.TROLLEY_MAX and cart.crates.is_empty()


## The text under the crosshair.
func prompt() -> String:
	if game.layout.editing:
		return game.layout.prompt(target())
	if _toy != null:
		return ""
	var hand = game.hands.of(peer_id)
	if _sprays() and _faces_fire():
		return "E : éteindre"
	var l := look()
	if _loads_trays(l):
		return "E : charger les plateaux"
	if game.hands.pushes_cart(peer_id) and not _cart_goes_to(l):
		return "E : lâcher le chariot"
	if l.has("station"):
		var words: String = l.station.prompt_for(hand)
		return words if words != "" or hand == null or not l.station.cooks_or_serves() else Together.left(hand, game.service.all_foods())
	if l.has("drop") and game.hands.drops.has(l.drop):
		var thing: Dictionary = game.hands.drops[l.drop].h
		var both: Dictionary = game.hands.joined(l.drop, hand)
		if not both.is_empty():
			return BurgerTray.words(Together.unpacked(hand), thing) if both.t == "burger_tray" else Together.words(hand)
		if game.hands.adds_to(l.drop, hand) > 0:
			return "E : ajouter au plat"
		var food: String = game.hands.served_from(l.drop, hand)
		if food != "":
			return "E : servir " + Menu.FOODS[food].name
		if hand == null and BurgerTray.is_full(thing):
			return BurgerTray.words_to_close(thing)
		if Items.is_type(hand, "cheese") and Items.is_type(thing, "burger_tray") and not "grated_cheese" in thing.in:
			return "Fromage à couper"
		if hand == null and thing.t == "dirty" and game.hands.trays_around(l.drop).size() > 1:
			return "E : prendre les plateaux"
		return "E : prendre " + Items.describe(thing) if hand == null or Items.can_pile(hand, thing) else ""
	if l.has("mess"):
		return game.messes.prompt(hand, l.mess)
	if l.has("kid") and _can_heal(l.kid):
		return "E : mettre un pansement"
	if l.has("kid") and l.kid.state == "fight":
		return "E : séparer"
	if l.has("kid"):
		return "E : regarder sous son verre" if can_read_glass(l.kid) else ""
	if l.has("cook"):
		var theirs = game.hands.of(l.cook.peer_id)
		if hand == null:
			return "E : prendre " + Items.describe(theirs) if theirs != null else ""
		return "E : donner" if theirs == null or Items.can_pile(theirs, hand) else "E : échanger"
	if l.has("counter") and hand != null:
		return "E : poser ici" if game.hands.free_spot(l.counter) != null else ""
	if l.has("floor") and game.hands.can_lay(hand):
		return "E : poser " + Items.describe(hand)
	return ""


func _can_heal(kid: Node3D) -> bool:
	return kid.state == "hurt" and Items.is_type(game.hands.of(peer_id), "medikit")


## Every glass has a number moulded underneath. Kids say it's their age.
## It can be read while they sit at their table.
func can_read_glass(kid: Node3D) -> bool:
	return kid.glass_no > 0 and kid.state == "eating"


func read_glass(kid: Node3D) -> void:
	if can_read_glass(kid):
		glass_view.show_number(kid.glass_no)

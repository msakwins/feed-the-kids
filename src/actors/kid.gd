extends Node3D
## A kid: where they go, what they carry, how long they still wait.
## kids.gd decides what each one does next. On friends' games a kid is a
## "mirror" that only follows what the host sends.

signal step_done(kid: Node3D)

const KidBody = preload("res://src/actors/kid_body.gd")
const WaitBubble = preload("res://src/actors/wait_bubble.gd")
const Steam = preload("res://src/stations/steam.gd")
const Characters = preload("res://src/game/characters.gd")
const Config = preload("res://src/game/config.gd")

const SPEED := 2.2
const WILD_SPEED := 1.75  # times faster
const IN_MESS := 0.4  # how much slower through food on the floor
const MIND_CHANGES := 0.8  # patience left when an undecided kid asks for something else
const SULKS_FOR := 1.5  # seconds with a sad bubble after a wrong plate
const MIND_TAKES := 0.1  # and how much of it goes by first, once they have ordered
const DUST := Color(0.86, 0.76, 0.62)
const NOWHERE := Vector3.INF
# Moods.
const WAITING := 0
const HAPPY := 1
const HUNGRY := 2

var kid_id := 0
var mirror := false
## queue, maybe strike, wild or fight, choosing, maybe fall (then queue again), no_seat, to_seat, then maybe fetching, to_tap, filling and bringing
## (the water), eating, maybe hurt, then back_in_line or to_trolley_N (or to_table, without a trolley), maybe to_toilets, in_toilets, to_sink and washing, leaving.
var state := "queue"
var mood := WAITING
var wants: Array = []:  # the foods they ask for
	set(value):
		if value != wants:
			wants = value
			_ask()
var wants_bag := false  # it is a picnic day: no tray, and they leave with their meal
var character := ""  # see characters.gd
var allergy := ""  # the food they must not eat…
var choice: Array = []  # …when they take any other one of these
var meal: Array = []  # what they were served
var has_decided := false  # host: to go wild, or to stay in line
var paid := 0  # host: what their meal brought
var was_right := false  # host: the meal was
var has_fallen := false  # host
var on_mess := false  # host: walking through one
var had_seconds := false  # in line for a second plate, or done with it
var keeps_plate := false:  # there is already a plate on their tray
	set(value):
		if value != keeps_plate:
			keeps_plate = value
			_ask()
var carafe := -1  # glasses in the one they carry, -1 = none
var tray_at := NOWHERE  # where their tray waits while they fetch water
var has_plaster := false
var is_king := false  # found the charm in the galette
var cabin := 0  # host: which of the toilets
var lacked := false  # host: there was no paper or no soap left
var hurts_in := 0.0  # host: seconds of eating left after they cut a finger (0 = they won't)
var shelf := 0  # host: the starters or the desserts, while choosing
var extras: Array = []  # the starter and the dessert they took
var patience := 70.0  # seconds, for the first in line
var in_line := false  # host: they reached the line, and their wait began
var has_ordered := false  # they know what they want, and show it
var mind_changes_at := MIND_CHANGES  # host: patience left when an undecided one does
var _wait_time := 70.0  # the same with the kids who were ahead of them
var patience_left := 1.0  # 1 = just arrived, 0 = gives up
var slot := 0  # host: their place in the line
var facing := 0.0  # where to look when standing still (0 = the counter)
var has_tray := false  # they take one by the line, and give it back
var has_cutlery := false
var takes := ""  # "tray", "cutlery" or "glass", while they reach for it
var take_left := 0.0  # host: seconds until they are done with it
var has_been_by_trays := false  # host: the tray they took waits for them, whatever they do meanwhile
var has_food := false
var stays := 0.0  # seconds before they walk: their plate is on its way
var _fed_for := 9.0  # seconds since they were given a plate, and since theirs was taken
var _gave_for := 9.0
var _had := [false, false]
var _was_served := false  # since they were last in line
var has_eaten := false
var glass_no := 0  # the number under the glass on the tray (0 = no glass)

var body: Node3D
var _bubble: Node3D
var _dust: CPUParticles3D  # only once they fight
var _path: Array = []
var _wait := 0.0  # how long to stay at the end of the path
var _net_pos := Vector3.ZERO
var _before := []


func _ready() -> void:
	_net_pos = position
	body = KidBody.new()
	body.build(kid_id, position, character)
	add_child(body)
	_bubble = WaitBubble.new()
	_bubble.position.y = 1.98
	add_child(_bubble)
	_ask()
	_add_glass_reader()


## Walk along `path`, then stay there for `seconds`; `step_done` follows.
func go(new_state: String, path: Array, seconds := 0.0) -> void:
	state = new_state
	_path = path.duplicate()
	_wait = seconds
	stays = 0.0
	if not state in ["eating", "hurt", "fight", "fall"]:
		facing = 0.0


## Further, once they are there.
func go_on(path: Array) -> void:
	_path.append_array(path)


func has_arrived() -> bool:
	return _path.is_empty() or (_path.size() == 1 and position.distance_to(_path[0]) < 0.3)


## How much of what they asked for is on a plate, 0 to 1 (1 = that and nothing else).
func how_right(foods: Array) -> float:
	var needed := wants.size()
	var right := wants.filter(func(food): return food in foods).size()
	if not choice.is_empty():  # any one of these will do
		needed += 1
		right += mini(1, choice.filter(func(food): return food in foods).size())
	return right / float(needed + foods.size() - right)


func receive_meal(foods: Array) -> void:
	meal = foods.duplicate()
	keeps_plate = false
	has_food = true
	has_eaten = false


func order() -> void:
	has_ordered = true
	mind_changes_at = minf(MIND_CHANGES, patience_left - MIND_TAKES)


## Everything is on the floor.
func drop_meal() -> void:
	has_tray = false
	has_been_by_trays = false
	has_cutlery = false
	has_food = false
	meal = []
	extras = []
	glass_no = 0


## Back in line with the same plate, for one more helping.
func ask_for_more() -> void:
	had_seconds = true
	keeps_plate = true
	has_food = false
	has_eaten = false
	extras = []
	var hot := meal.filter(func(food): return food != "bread")
	if not meal.is_empty():
		wants = [hot[0] if not hot.is_empty() else meal[0]]
	mood = WAITING
	patience *= Config.SECONDS_PATIENCE
	patience_left = 1.0
	in_line = false
	has_ordered = false


func _ask() -> void:
	if _bubble != null:
		_bubble.ask(wants, allergy, character, keeps_plate, wants_bag)


## For the sounds, in every game.
func _tell_changes() -> void:
	var now := [state == "hurt", has_plaster, wants, state == "wild", state == "fight", state == "fall"]
	if not _before.is_empty() and now != _before:
		if now[0] and not _before[0]:
			get_parent().changed.emit(self, "hurt")
		elif now[1] and not _before[1]:
			get_parent().changed.emit(self, "healed")
		elif now[2] != _before[2]:
			get_parent().changed.emit(self, "undecided")
			_bubble.hop()
		elif now[3] and not _before[3]:
			get_parent().changed.emit(self, "wild")
		elif now[4] and not _before[4]:
			get_parent().changed.emit(self, "fight")
		elif now[5] and not _before[5]:
			get_parent().changed.emit(self, "fall")
	_before = now


func _process(delta: float) -> void:
	_tell_changes()
	if mirror:
		position = position.lerp(_net_pos, minf(1.0, 10.0 * delta))
	else:
		_live(delta)
	_show_tray(delta)
	_show_dust()
	_was_served = has_food or (_was_served and state != "queue")
	_bubble.visible = state in ["queue", "fight", "hurt"] or (mood == HUNGRY and (not _was_served or _fed_for < SULKS_FOR))
	_bubble.thinking = mood == WAITING and not has_ordered
	_bubble.asking = mood == WAITING
	_bubble.hurt = state == "hurt"
	_bubble.show_wait(patience_left, KidBody.smile_for(mood, patience_left), delta)
	body.show_sign(get_parent().game.service.strike if state == "strike" else "", kid_id % 3 == 2)
	body.show_carafe(carafe)
	body.tray_at = tray_at
	body.take(takes)
	body.show_plaster(has_plaster)
	body.show_crown(is_king)
	body.animate(delta, position, "queue" if _is_served() else state, mood, patience_left)
	var heading = body.heading()
	rotation.y = lerp_angle(rotation.y, _faces() if heading == null else heading, minf(1.0, 9.0 * delta))


## Puffs around those who fight.
func _show_dust() -> void:
	if _dust == null and state == "fight":
		_dust = Steam.new(Vector2(0.5, 0.4), 12)
		_dust.position.y = 0.5
		_dust.color = DUST
		add_child(_dust)
	if _dust != null:
		_dust.emitting = state == "fight"


## Host only.
func _live(delta: float) -> void:
	if state == "queue" and not in_line and has_arrived():
		in_line = true
		_wait_time = patience + Config.TURN_PATIENCE * maxi(0, get_parent().queue.find(self))
	if in_line and state in ["queue", "wild", "fight"]:
		patience_left = maxf(0.0, patience_left - delta / _wait_time * (Config.FIGHT_ANGER if state == "fight" else 1.0))
	elif state == "hurt":
		patience_left = clampf(_wait / Config.HURT_PATIENCE, 0.0, 1.0)
	if stays > 0.0:
		stays -= delta
	elif not _path.is_empty():
		position = position.move_toward(_path[0], _pace() * delta)
		if position.is_equal_approx(_path[0]):
			_path.remove_at(0)
	elif state != "queue":
		_wait -= delta
		if _wait <= 0.0:
			step_done.emit(self)


func _pace() -> float:
	var slowed: bool = get_parent().game.messes.is_near(position)
	return SPEED * Characters.PACE.get(character, 1.0) * (WILD_SPEED if state == "wild" else IN_MESS if slowed else 1.0)


func _faces() -> float:
	return 0.0 if stays > 0.0 and state != "to_sink" or _is_served() else facing


## Is their plate on its way? They stay at the counter, their tray on its rails.
func _is_served() -> bool:
	return has_food and _fed_for < Config.GET_TIME + 0.1


func _show_tray(delta: float) -> void:
	_fed_for = 0.0 if has_food and not _had[0] else _fed_for + delta
	_gave_for = 0.0 if _had[1] and not keeps_plate and not has_food else _gave_for + delta
	_had = [has_food, keeps_plate]
	body.gets = clampf(_fed_for / Config.GET_TIME, 0.0, 1.0)
	body.meal.tray.visible = has_tray
	body.show_bag(meal if wants_bag and has_food else null)
	body.meal.plate.visible = has_food and not wants_bag or keeps_plate or _gave_for < Config.TAKE_TIME / 2.0
	body.meal.glass.visible = glass_no > 0
	body.meal.cutlery.visible = has_cutlery
	body.meal.food.visible = has_food and not has_eaten and not wants_bag
	body.show_meal(meal)
	body.show_extras([] if has_eaten else extras)


## A body the cooks' crosshair can find (layer 8), to read the number under the glass.
func _add_glass_reader() -> void:
	var reader := StaticBody3D.new()
	reader.collision_layer = 8
	reader.collision_mask = 0
	reader.set_meta("kid", self)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.4
	shape.shape = capsule
	shape.position.y = 0.7
	reader.add_child(shape)
	add_child(reader)


# --- Snapshots: host -> friends ---

func snapshot() -> Array:
	return [kid_id, position, state, mood, patience_left, _faces(), has_tray, has_food, has_eaten, glass_no, wants, extras,
		character, allergy, meal, keeps_plate, carafe, tray_at, has_plaster, is_king, has_cutlery, takes, has_ordered, wants_bag]


func apply_snapshot(data: Array) -> void:
	_net_pos = data[1]
	state = data[2]
	mood = data[3]
	patience_left = data[4]
	facing = data[5]
	has_tray = data[6]
	has_food = data[7]
	has_eaten = data[8]
	glass_no = data[9]
	extras = data[11]
	character = data[12]
	allergy = data[13]
	meal = data[14]
	keeps_plate = data[15]
	carafe = data[16]
	tray_at = data[17]
	has_plaster = data[18]
	is_king = data[19]
	has_cutlery = data[20]
	takes = data[21]
	has_ordered = data[22]
	wants = data[10]

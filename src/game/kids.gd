extends Node3D
## The kids, from the door to the door: they wait in line, take their meal,
## sit down, fetch water for their table if its carafe is empty, eat, and put
## their tray on a trolley. When the trolleys
## are full they leave it on the table, and that seat stays taken.
## The host runs them; friends' games show mirrors of them.

const Config = preload("res://src/game/config.gd")
const Menu = preload("res://src/game/menu.gd")
const Messes = preload("res://src/game/messes.gd")
const Items = preload("res://src/game/items.gd")
const Seats = preload("res://src/game/seats.gd")
const Kid = preload("res://src/actors/kid.gd")
const Characters = preload("res://src/game/characters.gd")
const Ways = preload("res://src/game/ways.gd")

const OUT := Config.PLAYGROUND  # where those who leave go

var _galette_slices := 0
var _charm_in := randi() % Config.CROWN_EVERY

signal changed(kid: Node3D, what: String)  # "hurt", "healed", "undecided", "wild", "fight" or "fall", in every game

## The places in the line where they help themselves, like what is on the counter there (serving_line.gd).
const BY_TRAYS := 2
const BY_CUTLERY := 1  # and the glasses
const ROW := 7  # kids in each row of the line
const APART := 0.75  # metres between them
const ORDERS := 3  # how many at the front of the line show what they want; the others still think
const REACH := 0.75  # from the middle of a trolley to the kid who uses it
const AWAY := -1  # a kid went to get a carafe
const NONE := -2  # no carafe
const FILL_TIME := 1.6
const CHOOSE_TIME := 0.5  # at the starters, and at the desserts
## Where wild kids run: around the hall, and between the tables.
const LAP := [Vector3(0.3, 0, -8.2), Vector3(4.2, 0, -8.2), Vector3(0.3, 0, -8.2), Vector3(-0.6, 0, -11.2), Vector3(-5.0, 0, -9.4), Vector3(-5.0, 0, -6.4)]
const AT_COUNTER := -3.9  # their belly close to the rails
const FAR := 1.5  # a shorter walk is a step in the line, straight
const IN_CABIN := ["to_toilets", "in_toilets"]
const DOOR_OPENS := 0.4

var game: Node
var queue: Array = []  # waiting for a meal, the front one first
var fight: Array = []  # the two who fight in the line
var wild: Array = []  # out of the line, running around
var fallen: Array = []  # on the floor, their meal too
var seats := Seats.new()
var mirrors := {}  # kid id -> mirror kid (friends' games)
var ways := Ways.new()
var carafes := []  # glasses of water left on each table, or AWAY, or NONE
var _used := {}  # table -> the empty carafe left there
var _tables: Array = []  # those of the hall that are there
var _next_id := 1
var _fight_in := 0.0


## The tables were bought or moved. `taken`: the floor under everything in the hall.
func furnish(tables: Array, taken: Array) -> void:
	_tables = tables
	seats.furnish(tables.map(func(table): return table.global_transform))
	ways.furnish(taken)
	_empty_carafes()


func _empty_carafes() -> void:
	carafes = _tables.map(func(_table): return NONE)
	_used.clear()


func reset() -> void:
	_empty_carafes()
	queue.clear()
	wild.clear()
	fallen.clear()
	fight.clear()
	_fight_in = Config.FIGHT_EVERY.y / game.service.often("fights")
	seats.reset()
	for kid in get_children():
		kid.set_process(false)  # still there until the end of the frame, without a seat
		kid.queue_free()


## `who`: from characters.gd; nothing = a kid like any other.
func spawn(patience: float, wants: Array, who := {}) -> void:
	var kid := Kid.new()
	kid.kid_id = _next_id
	_next_id += 1
	kid.character = who.get("trait", "")
	kid.allergy = who.get("allergy", "")
	kid.choice = who.get("choice", [])
	kid.patience = patience * Characters.PATIENCE.get(kid.character, 1.0)
	kid.wants = wants
	kid.wants_bag = who.get("bag", false)
	kid.position = Config.PLAYGROUND
	kid.step_done.connect(_next_step)
	add_child(kid)
	queue.append(kid)
	_line_up()


## A tray first, then cutlery and a glass on their way to the counter. Without any glass left they go on.
func _help_themselves(delta: float) -> void:
	for kid in queue:
		if kid.takes != "":
			_go_on_taking(kid, delta)
		elif kid.state == "queue" and kid.has_arrived():
			kid.takes = _what_next(kid)
			kid.take_left = Config.TAKE_TIME


func _what_next(kid: Node3D) -> String:
	if kid.wants_bag:
		return ""
	if not kid.has_been_by_trays:
		return "tray" if kid.slot == BY_TRAYS and trays_left() > 0 else ""
	if not kid.has_cutlery:
		return "cutlery" if kid.slot == BY_CUTLERY else ""
	return "glass" if kid.glass_no == 0 and kid.slot <= BY_CUTLERY and game.stations.glasses.count > 0 else ""


## Halfway, it is in their hands.
func _go_on_taking(kid: Node3D, delta: float) -> void:
	var before: float = kid.take_left
	kid.take_left -= delta
	if kid.state != "queue":
		kid.takes = ""
	elif before > Config.TAKE_TIME / 2.0 and kid.take_left <= Config.TAKE_TIME / 2.0:
		match kid.takes:
			"tray":
				kid.has_been_by_trays = true
				kid.has_tray = true
			"cutlery":
				kid.has_cutlery = true
			"glass":
				if game.stations.glasses.take_one():
					kid.glass_no = randi_range(1, 40)  # the number moulded under every glass
	elif kid.take_left <= 0.0:
		kid.takes = ""
		_line_up()


## Clean ones, by the line: all but those that kids have, and those somewhere to be washed or put away.
func trays_left() -> int:
	var used: int = game.stations.dishwasher.count + game.stations.sink.plates + game.stations.drainer.count + Items.TRAY_CARTS.reduce(func(sum, kind): return sum + game.stations[kind].count, 0)
	for hand in game.hands.held.values() + game.hands.drops.values().map(func(drop): return drop.h):
		if Items.is_type(hand, "dirty") or Items.is_type(hand, "clean"):
			used += hand.n
	for kid in get_children():
		if kid is Kid and (kid.has_tray or kid.has_been_by_trays and kid in queue):
			used += 1
	return maxi(0, game.layout.how_many("trays") - used)


## How far they can go in the line, with what they still have to take.
func _stop_of(kid: Node3D) -> int:
	if kid.state != "queue" or game.service.striking or kid.wants_bag:
		return 0
	return BY_TRAYS if not kid.has_been_by_trays else BY_CUTLERY if not kid.has_cutlery or kid.takes == "glass" or _what_next(kid) == "glass" else 0


## The kid at the counter, or null. Friends' games go by where kids stand.
func front():
	if not mirrors.is_empty():
		for kid in mirrors.values():
			if kid.state == "queue" and kid.position.distance_to(Vector3(Config.PASS_X, 0, AT_COUNTER)) < 0.3:
				return kid
		return null
	return queue[0] if queue.size() > 0 and queue[0].slot == 0 and queue[0].state == "queue" and queue[0].has_arrived() else null


func _take_orders() -> void:
	for kid in queue.slice(0, ORDERS):
		if kid.in_line and not kid.has_ordered and kid.state == "queue":
			kid.order()


## An undecided kid asks for something else, once.
func _change_minds() -> void:
	for kid in queue:
		if kid.has_ordered and kid.character == Characters.UNDECIDED and kid.patience_left < kid.mind_changes_at:
			var options := Characters.options(game.service.rules(), kid.wants[0])
			var others := options.filter(func(food): return not food in kid.wants)
			kid.character = ""  # this time they are sure
			if not others.is_empty():
				var new_choice: String = others.pick_random()
				kid.wants = kid.wants.map(func(food): return new_choice if food in options else food)


## Everyone who has no meal yet.
func waiting() -> Array:
	return queue + wild + fallen


# --- Strike (host) ---

## Those who reach their place in the line put their tray away and hold a sign.
func _join_strike() -> void:
	for kid in queue:
		if game.service.striking:
			if kid.state == "queue" and kid.has_arrived():
				kid.has_tray = false
				kid.go("strike", [], INF)
			continue
		if kid.state == "strike":
			kid.go("queue", [])
			kid.has_tray = kid.has_been_by_trays
			_line_up()


## They change their minds with the menu.
func go_on_strike() -> void:
	for kid in waiting():
		kid.allergy = ""
		kid.choice = []
		kid.wants = [game.service.strike] if kid.had_seconds else Menu.pick(game.service.rules())
		kid.patience_left = maxf(kid.patience_left, 0.6)


# --- Wild kids (host) ---

## Waiting for too long, some leave the line and run, one at a time (two once cooks are used to it).
func _let_loose() -> void:
	if not _surprises("wild"):
		return
	var is_due: bool = game.service.is_due("wild")
	for kid in queue.slice(1):  # not the one at the counter
		if kid.state == "queue" and kid.patience_left < (Config.WILD_SOON if is_due else Config.WILD_FROM) and (is_due or not kid.has_decided):
			kid.has_decided = true
			if (is_due or randf() < Config.WILD_CHANCE * game.service.often("wild")) and wild.size() < game.service.how_many("wild"):
				_go_wild(kid)
				return


func _go_wild(kid: Node3D) -> void:
	game.service.met("wild")
	queue.erase(kid)
	wild.append(kid)
	kid.has_tray = false
	kid.mood = Kid.HAPPY
	_walk(kid, "wild", _lap())
	_line_up()


## Back in line, right behind the first one.
func _calm(kid: Node3D) -> void:
	wild.erase(kid)
	kid.has_tray = kid.has_been_by_trays
	kid.mood = Kid.WAITING
	kid.patience_left = minf(1.0, kid.patience_left + Config.CALMED)
	queue.insert(mini(1, queue.size()), kid)
	_line_up()


func request_calm(kid_id: int) -> void:
	_ask_calm.rpc_id(1, kid_id)


@rpc("any_peer", "call_local", "reliable")
func _ask_calm(kid_id: int) -> void:
	var asks := multiplayer.get_remote_sender_id()
	for kid: Node3D in wild + fight:
		if kid.kid_id == kid_id:
			game.hands.did(asks if asks != 0 else multiplayer.get_unique_id(), "calm", "", kid.position)
	for kid in wild.duplicate():
		if kid.kid_id == kid_id:
			_calm(kid)
	if fight.any(func(kid): return kid.kid_id == kid_id):
		_part_fighters()


## Food in the face: it stops a wild kid, and annoys the others.
func hit(kid: Node3D) -> void:
	if kid in wild:
		_calm(kid)
	elif kid in fight:
		_part_fighters()
	elif kid.state == "queue":
		kid.patience_left -= Config.HIT_ANGER


# --- Fights in the line (host) ---

## Now and then, two neighbours who wait far from the counter start to fight. Nobody behind them moves on.
func _pick_fights(delta: float) -> void:
	_fight_in -= delta
	if _fight_in > 0.0 or not fight.is_empty() or not _surprises("fights") or not game.service.is_serving():
		return
	var ready := range(1, queue.size() - 1).filter(func(i): return _can_fight(queue[i]) and _can_fight(queue[i + 1]) and absf(queue[i].position.z - queue[i + 1].position.z) < 0.3)
	if ready.is_empty():
		return
	_fight_in = randf_range(Config.FIGHT_EVERY.x, Config.FIGHT_EVERY.y) / game.service.often("fights")
	game.service.met("fights")
	var first: int = ready.pick_random()
	fight = [queue[first], queue[first + 1]]
	for i in 2:
		var way: Vector3 = fight[1 - i].position - fight[i].position
		fight[i].has_tray = false
		fight[i].go("fight", [], Config.FIGHT_TIME)
		fight[i].facing = atan2(way.x, way.z)
	game.network.announce("Bagarre dans la file")


func _can_fight(kid: Node3D) -> bool:
	return kid.state == "queue" and kid.has_arrived() and kid.character != Characters.POLITE


## A cook came between them.
func _part_fighters() -> void:
	for kid in fight:
		kid.patience_left = minf(1.0, kid.patience_left + Config.CALMED)
	_end_fight()


func _end_fight() -> void:
	for kid in fight:
		kid.has_tray = kid.has_been_by_trays
		kid.state = "queue"
		kid.facing = 0.0
	fight.clear()
	_line_up()


## The line snakes in rows behind the serving counter. Who has no tray yet stops by them, and so on.
func _line_up() -> void:
	var last := -1
	for i in queue.size():
		if queue[i].state == "fight":  # they stay, and those behind them too
			last = queue[i].slot
			continue
		last = maxi(maxi(i, last + 1), _stop_of(queue[i]))
		queue[i].slot = last
		var row := int(last / float(ROW))
		var col := last % ROW if row % 2 == 0 else ROW - 1 - last % ROW
		var place := Vector3(Config.PASS_X - col * APART, 0, AT_COUNTER - row * 1.3)
		if queue[i].state == "strike" and queue[i].position.distance_to(place) < 0.35:
			continue
		if queue[i].position.distance_to(place) < FAR:
			queue[i].go("queue", [place])
		else:
			_walk(queue[i], "queue", [place])


## Not into the right wall of a small hall.
func _lap() -> Array:
	return LAP.map(func(at): return Vector3(minf(at.x, game.layout.hall_right() - 1.0), 0, at.z))


## Sends a kid from place to place, around the tables. `last`: a seat, where furniture stands.
func _walk(kid: Node3D, state: String, places: Array, seconds := 0.0, last := Vector3.INF) -> void:
	var path: Array[Vector3] = []
	var here := kid.position
	if here.z < -12.0:  # still outside: through the doors first
		path.assign([Config.DOORSTEP, Config.ENTRANCE] if here.z < Config.DOORSTEP.z else [Config.ENTRANCE])
		here = Config.ENTRANCE
	for place: Vector3 in places:
		path.append_array(ways.route(here, place))
		here = path[-1]
	if last == OUT:
		path.append(Config.DOORSTEP)
	if last != Vector3.INF:
		path.append(last)
	kid.go(state, path, seconds)


func _walk_to_seat(kid: Node3D, state: String, seat: Dictionary) -> void:
	_walk(kid, state, [Seats.floor_spot(seat)], 0.0, seat.at)


# --- Falls (host) ---

## A kid who carries a meal through something on the floor may slip, once at each mess.
func _watch_steps() -> void:
	if not game.service.is_serving() or not _surprises("messes"):
		return
	for kid in get_children():
		if not kid.state in ["choosing", "no_seat", "to_seat"] or kid.has_fallen:
			continue
		var slippery: bool = game.messes.is_near(kid.position) or game.stations.fountain.is_wet(kid.position)
		if slippery and not kid.on_mess:
			var chance := Config.SLIP_CLUMSY if kid.character in [Characters.CLUMSY, Characters.HURRIED] else Config.SLIP_CHANCE
			if randf() < chance:
				fall(kid)
		kid.on_mess = slippery


## The meal is on the floor and the tray with it. Then the kid comes back for another plate.
func fall(kid: Node3D) -> void:
	kid.has_fallen = true
	var seat := seats.seat_of(kid.kid_id)
	if not seat.is_empty():
		seat.kid = 0
	var ahead: Vector3 = kid.basis.z * 1.0
	var aside: Vector3 = kid.basis.x * 0.3
	game.messes.add(_free_spot(kid.position, kid.position + ahead + aside))
	game.hands.put_down(Items.dirty_trays(1), _free_spot(kid.position, kid.position + ahead - aside))
	game.service.meal_lost(kid)
	kid.drop_meal()
	kid.mood = Kid.HUNGRY
	kid.facing = kid.rotation.y
	kid.go("fall", [], Config.FALL_TIME)
	fallen.append(kid)


## On the floor, not under a table.
func _free_spot(from: Vector3, to: Vector3) -> Vector3:
	var at: Vector3 = ways.route(from, to)[-1]
	return Vector3(at.x, 0.01, at.z)


## Right behind the first one.
func _come_back(kid: Node3D) -> void:
	fallen.erase(kid)
	kid.mood = Kid.WAITING
	kid.patience_left = 1.0
	kid.in_line = false
	queue.insert(mini(1, queue.size()), kid)
	_line_up()


# --- After the line (host) ---

func leave_hungry(kid: Node3D) -> void:
	if kid in fight:
		_end_fight()
	queue.erase(kid)
	wild.erase(kid)
	fallen.erase(kid)
	if kid.keeps_plate:
		game.stations.trolley_1.add_tray()
	elif kid.glass_no > 0:
		game.stations.glasses.put_back(1)
		kid.glass_no = 0
	kid.mood = Kid.HUNGRY
	kid.has_tray = false
	_walk(kid, "leaving", [Config.ENTRANCE], 0.0, OUT)
	_line_up()


## A served kid: a starter and a dessert if there are any, then a seat. Sad when the plate is wrong. With a bag, they are off to their picnic.
func go_eat(kid: Node3D, happy := true) -> void:
	queue.erase(kid)
	kid.mood = Kid.HAPPY if happy else Kid.HUNGRY
	if kid.wants_bag:
		_walk(kid, "leaving", [Config.ENTRANCE], 0.0, OUT)
	elif kid.had_seconds:
		_find_seat(kid)
	else:
		_go_and_choose(kid, 0)
	_line_up()
	kid.stays = Config.GET_TIME + 0.1
	for i in queue.size():  # one after the other
		if queue[i].state == "queue":
			queue[i].stays = kid.stays + 0.25 * (i + 1)


## To the starters, then to the desserts, when there are any left.
func _go_and_choose(kid: Node3D, first: int) -> void:
	for shelf in range(first, 2):
		if game.stations["cold_%d" % shelf].count > 0:
			kid.shelf = shelf
			_walk(kid, "choosing", [game.layout.buffet_stop(shelf, randf_range(-0.2, 0.2))], CHOOSE_TIME)
			kid.facing = game.stations["cold_%d" % shelf].rotation.y
			return
	_find_seat(kid)


func _take_extra(kid: Node3D) -> void:
	var shelf: Node3D = game.stations["cold_%d" % kid.shelf]
	if shelf.take_one():
		kid.extras = kid.extras + [shelf.food()]
		game.service.extra_taken()


## The first at a table without a carafe takes one and fills it at the fountain, if there
## is water; the tray waits on the table. A used one must be cleared away before.
func _sit_down(kid: Node3D) -> void:
	var seat := seats.seat_of(kid.kid_id)
	var is_free: bool = carafes[seat.table] == NONE and not game.hands.drops.has(_used.get(seat.table, 0))
	if is_free and game.stations.carafes.count > 0 and game.stations.fountain.count > 0:
		carafes[seat.table] = AWAY
		kid.tray_at = Seats.tray_spot(seat)
		_walk(kid, "fetching", [Seats.floor_spot(seat), game.layout.in_front("water", Config.CARAFE_RACK)])
	else:
		_start_eating(kid, seat)


func _bring_water(kid: Node3D) -> void:
	var seat := seats.seat_of(kid.kid_id)
	carafes[seat.table] = kid.carafe if kid.carafe > 0 else NONE
	kid.carafe = -1
	kid.tray_at = Kid.NOWHERE
	_start_eating(kid, seat)


func _start_eating(kid: Node3D, seat: Dictionary) -> void:
	if carafes[seat.table] > 0:
		carafes[seat.table] -= 1
		if carafes[seat.table] == 0:
			carafes[seat.table] = NONE
			_used[seat.table] = game.hands.put_down(Items.used_carafe(), _tables[seat.table].global_position + Vector3(0, Config.TABLE_TOP - 0.03, 0))
	kid.facing = Seats.facing(seat)
	if "galette" in kid.extras and not kid.is_king:
		_look_for_charm(kid)
	var service: Node = game.service
	var hurts: bool = _surprises("cuts") and (service.is_due("cuts") or randf() < Config.HURT_CHANCE * service.often("cuts")) and not get_children().any(func(other): return other.state == "hurt")
	if hurts:
		service.met("cuts")
	kid.hurts_in = Config.EAT_TIME * randf_range(0.3, 0.7) if hurts else 0.0
	kid.go("eating", [], Config.EAT_TIME - kid.hurts_in)


## In every galette, one slice hides a charm: who finds it is king.
func _look_for_charm(kid: Node3D) -> void:
	_galette_slices += 1
	if _galette_slices % Config.CROWN_EVERY == _charm_in:
		kid.is_king = true
		game.service.kid_crowned()


func _surprises(what: String) -> bool:
	return game.service.happens(what)


## A cook brought the medikit: the kid finishes the meal.
func heal(kid_id: int) -> void:
	for kid in get_children():
		if kid.kid_id == kid_id and kid.state == "hurt":
			kid.mood = Kid.HAPPY
			kid.has_plaster = true
			kid.go("eating", [], kid.hurts_in)
			kid.hurts_in = 0.0
			game.service.kid_healed()


func _process(delta: float) -> void:
	if game.is_loaded and game.network.is_host():
		_join_strike()
		_help_themselves(delta)
		_take_orders()
		_change_minds()
		_let_loose()
		_pick_fights(delta)
		_watch_steps()
	for i in mini(_tables.size(), carafes.size()):
		_tables[i].carafe.visible = carafes[i] > 0
		_tables[i].carafe.show_water(carafes[i])
	for kid in get_children():
		if kid.state == "no_seat" and not kid.mirror:
			_find_seat(kid)


## Called when a kid is done with what it was doing.
func _next_step(kid: Node3D) -> void:
	match kid.state:
		"choosing":
			_take_extra(kid)
			_go_and_choose(kid, kid.shelf + 1)
		"to_seat":
			_sit_down(kid)
		"fetching":
			if game.stations.carafes.take_one():
				kid.carafe = 0
				kid.go("to_tap", [game.layout.in_front("water", Config.TAP)])
			else:
				_walk_to_seat(kid, "bringing", seats.seat_of(kid.kid_id))
		"to_tap":
			kid.go("filling", [], FILL_TIME)
		"filling":
			kid.carafe = game.stations.fountain.pour()
			if kid.carafe == 0:  # no water left: the carafe goes back
				game.stations.carafes.put_back(1)
				kid.carafe = -1
			_walk_to_seat(kid, "bringing", seats.seat_of(kid.kid_id))
		"bringing":
			_bring_water(kid)
		"eating":
			if kid.hurts_in > 0.0:
				kid.mood = Kid.HUNGRY
				kid.go("hurt", [], Config.HURT_PATIENCE)
			else:
				_finish_meal(kid)
		"hurt":
			_go_to_nurse(kid)
		"back_in_line":
			_line_up_again(kid)
		"no_seat":
			game.service.pay_back_meal()
			kid.mood = Kid.HUNGRY
			_bring_tray_back(kid, [], 0)
		"to_trolley_1", "to_trolley_2":
			_drop_on_trolley(kid)
		"to_table":
			var seat := seats.seat_of(kid.kid_id)
			seat.kid = 0
			_leave_tray_on_table(kid, seat)
			_head_out(kid)
		"wild":
			if randf() < Config.WILD_MESS:
				game.messes.add(kid.position)
			_walk(kid, "wild", _lap())
		"fight":
			if kid in fight:
				game.messes.add((fight[0].position + fight[1].position) / 2.0)
				_end_fight()
		"fall":
			_come_back(kid)
		"to_toilets":
			_shut_door(kid)
		"in_toilets":
			_leave_cabin(kid)
		"to_sink":
			_wash_hands(kid)
		"washing":
			_leave_toilets(kid)
		"leaving":
			kid.queue_free()


func _find_seat(kid: Node3D) -> void:
	var seat := seats.take(kid.kid_id, game.hands.drops, game.messes.all)
	if not seat.is_empty():
		_walk_to_seat(kid, "to_seat", seat)
	elif kid.state != "no_seat":
		_walk(kid, "no_seat", [Config.NO_SEAT + Vector3(randf_range(-0.6, 0.3), 0, randf_range(-1.0, 1.0))], Config.SEAT_PATIENCE)


func _finish_meal(kid: Node3D) -> void:
	kid.has_eaten = true
	var seat := seats.seat_of(kid.kid_id)
	var way_out := [Seats.floor_spot(seat)]
	seat.kid = 0
	if seats.is_clean(seat.table, game.hands.drops, game.messes.all):
		game.service.ate_at_clean_table()
	if _surprises("messes") and (kid.character == Characters.CLUMSY or randf() < Config.MESS_CHANCE):
		seat.mess = game.messes.add(Seats.floor_spot(seat))
	if kid.character == Characters.HUNGRY and not kid.had_seconds and game.service.is_serving():
		_walk(kid, "back_in_line", way_out)
		return
	var near := range(Config.TROLLEYS.size()).filter(func(i): return _trolley(i).has_room())
	near.sort_custom(func(a, b): return _trolley(a).position.distance_to(kid.position) < _trolley(b).position.distance_to(kid.position))
	if not near.is_empty():
		_bring_tray_back(kid, way_out, near[0])
		return
	_leave_tray_on_table(kid, seat)
	_head_out(kid, way_out)


func _line_up_again(kid: Node3D) -> void:
	if not game.service.is_serving():  # too late
		_bring_tray_back(kid, [], 0)
		return
	kid.ask_for_more()
	queue.append(kid)
	_line_up()


## Too long without a plaster: the tray stays on the table.
func _go_to_nurse(kid: Node3D) -> void:
	var seat := seats.seat_of(kid.kid_id)
	seat.kid = 0
	_leave_tray_on_table(kid, seat)
	_walk(kid, "leaving", [Seats.floor_spot(seat), Config.ENTRANCE], 0.0, OUT)
	game.service.hurt_kid_left()


func _bring_tray_back(kid: Node3D, way_out: Array, trolley: int) -> void:
	_walk(kid, "to_trolley_%d" % (trolley + 1), way_out + [_by_trolley(trolley)], 0.5)


## Where a kid stands to slide a tray in: on the side of its bar, or on another one when furniture is in the way.
## While it is out of the hall, where it usually is.
func _by_trolley(i: int) -> Vector3:
	var it: Node3D = _trolley(i)
	if not it.is_here():
		return Config.TROLLEYS[i] + Vector3(0.1, 0, REACH)
	var spots := [Vector3(0.1, 0, REACH), Vector3(0.1, 0, -REACH), Vector3(REACH, 0, 0), Vector3(-REACH, 0, 0)].map(func(at): return it.position + it.basis.orthonormalized() * at)
	for spot: Vector3 in spots:
		if ways.can_reach(Config.ENTRANCE, spot):
			return Vector3(spot.x, 0, spot.z)
	return Vector3(spots[0].x, 0, spots[0].z)


## Someone may have filled the trolley or taken it away meanwhile: then the kid tries the other
## one, or takes the tray back to a table. With no room there either, it goes on a full trolley,
## or the kid waits for one.
func _drop_on_trolley(kid: Node3D) -> void:
	var mine := 0 if kid.state == "to_trolley_1" else 1
	if not _trolley(mine).has_room():
		if _trolley(1 - mine).has_room():
			_bring_tray_back(kid, [], 1 - mine)
			return
		var seat := seats.take(kid.kid_id, game.hands.drops, game.messes.all)
		if not seat.is_empty():
			_walk(kid, "to_table", [Seats.floor_spot(seat)], 0.5, seat.at)
			return
	if not _trolley(mine).is_here():
		if _trolley(1 - mine).is_here():
			_bring_tray_back(kid, [], 1 - mine)
		else:
			kid.go(kid.state, [], 0.5)
		return
	if kid.position.distance_to(ways.route(kid.position, _by_trolley(mine))[-1]) > 0.3:  # it was moved
		_bring_tray_back(kid, [], mine)
		return
	_trolley(mine).add_tray()
	kid.has_tray = false
	_head_out(kid)


# --- The toilets (host) ---

## Off they go, some by the toilets when a cabin is free.
func _head_out(kid: Node3D, way_out := []) -> void:
	var free := range(2).filter(func(i): return not get_children().any(func(other): return other.state in IN_CABIN and other.cabin == i))
	if not game.service.surprises or not kid.has_eaten or free.is_empty() or randf() >= Config.TOILET_CHANCE:
		_walk(kid, "leaving", way_out + [Config.ENTRANCE], 0.0, OUT)
		return
	kid.cabin = free.pick_random()
	_walk(kid, "to_toilets", way_out + [_toilets().outside()])
	kid.go_on([_toilets().inside()] + _toilets().to_cabin(kid.cabin))


func _toilets() -> Node3D:
	return game.canteen.hall.toilets


## They face the room, and its door shuts (toilets.gd).
func _shut_door(kid: Node3D) -> void:
	kid.go("in_toilets", [], randf_range(Config.TOILET_TIME.x, Config.TOILET_TIME.y))
	kid.facing = -PI / 2.0


## They wait for the door to open.
func _leave_cabin(kid: Node3D) -> void:
	_use_up(kid, "paper_%d" % (kid.cabin + 1))
	if _surprises("messes") and randf() < Config.TOILET_MESS:
		game.messes.add(_toilets().by_cabin(kid.cabin))
	kid.go("to_sink", _toilets().to_sink(kid.cabin))
	kid.facing = -PI / 2.0
	kid.stays = DOOR_OPENS


## Without any left, they are not happy.
func _use_up(kid: Node3D, kind: String) -> void:
	if _surprises("toilets") and not game.stations[kind].help():
		kid.lacked = true
		kid.mood = Kid.HUNGRY


func _wash_hands(kid: Node3D) -> void:
	_use_up(kid, "soap")
	kid.go("washing", [], Config.WASH_TIME)
	kid.facing = PI


## A coin when nothing was missing and the floor is clean.
func _leave_toilets(kid: Node3D) -> void:
	var is_dirty: bool = game.messes.all.values().any(func(at): return _toilets().holds(at))
	if not kid.lacked and not is_dirty:
		game.service.ate_at_clean_table()
	if _surprises("messes") and randf() < Config.TOILET_MESS:
		game.messes.add(_toilets().by_sink())
	kid.go("leaving", [_toilets().inside(), _toilets().outside()] + ways.route(_toilets().outside(), Config.ENTRANCE) + [Config.DOORSTEP, OUT])


## Without paper or soap.
func toilets_lack() -> Array:
	return ["paper_1", "paper_2", "soap"].filter(func(kind): return game.stations[kind].used_today() and game.stations[kind].count == 0)


func _leave_tray_on_table(kid: Node3D, seat: Dictionary) -> void:
	kid.has_tray = false
	seat.drop = game.hands.put_down(Items.dirty_trays(1), Seats.tray_spot(seat))


func is_empty() -> bool:
	return get_children().all(func(kid): return kid.is_queued_for_deletion())


## How many things there are to clean in the hall: trays and used carafes on the tables or on the floor, food, water, and what is missing in the toilets.
func dirt() -> int:
	var trays: Array = game.hands.drops.values().filter(func(drop): return drop.h.t in ["dirty", "used_carafe"] and drop.p.z < Messes.KITCHEN)
	return trays.size() + game.messes.all.size() + game.stations.fountain.puddles + toilets_lack().size()


func _trolley(i: int) -> Node:
	return game.stations["trolley_%d" % (i + 1)]


# --- Snapshots: host -> friends ---

func snapshot() -> Array:
	var out := []
	for kid in get_children():
		if not kid.is_queued_for_deletion():
			out.append(kid.snapshot())
	return out


func apply_snapshot(list: Array) -> void:
	var seen := {}
	for data in list:
		var id: int = data[0]
		seen[id] = true
		if not mirrors.has(id):
			var kid := Kid.new()
			kid.mirror = true
			kid.kid_id = id
			kid.position = data[1]
			kid.wants = data[10]
			kid.character = data[12]
			kid.allergy = data[13]
			kid.wants_bag = data[23]
			add_child(kid)
			mirrors[id] = kid
		mirrors[id].apply_snapshot(data)
	for id in mirrors.keys():
		if not seen.has(id):
			mirrors[id].queue_free()
			mirrors.erase(id)

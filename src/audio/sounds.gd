extends Node
## Everything that is heard. It watches the game and plays what goes with it, so
## the kitchen doesn't know about sounds, and friends hear the same as the host.
## The files are made by tools/make_sounds.mjs, make_more_sounds.mjs, make_music.mjs, make_day_music.mjs and make_bell.mjs.

const Items = preload("res://src/game/items.gd")

const FOLDER := "res://assets/sounds/%s.wav"
const SAVE := "user://sound.cfg"
const ALL := "Général"
const MUSIC := "Musique"
const EFFECTS := "Sons"
const START_VOLUMES := {ALL: 1.0, MUSIC: 0.5, EFFECTS: 0.8}
const QUIETER := 0.5  # all of it, when the volumes are at their highest
const BLOWS := 0.45  # seconds the extinguisher is still heard after a cloud
const BLOWS_AT := 3.5  # how far from a cloud the cook who made it can be
const STEPS := 8  # different footsteps…
const SQUISHES := 4  # …and in what was spilled
const WADES := Vector2(2.4, 4.6)  # m/s in it: the splash is the softest, then the loudest
const SPLASH := Vector2(0.5, 1.25)  # how loud it is then
const CHOPS := 6  # a hand never cuts twice the same
const ROLLS_AT := 5.6  # m/s: a trolley is as loud as it gets
const TUNES := ["music_calm", "music_service", "music_rush"]
const RUSH := 40.0  # the last seconds of the service, when the music hurries
const Config = preload("res://src/game/config.gd")
const FADE := 1.2  # seconds from one tune to the other
const LOOPING := TUNES + ["fire", "roll", "sizzle", "fry", "boil", "wash", "oven", "peel", "spray"]
const DOOR_CLOSES := 1.65  # seconds after it began to open, when it is shut again, see station.gd

## What is heard when a cook does something at a station.
const USED := {
	"oven": "oven_door", "bin": "bin", "yard_bins": "bag_away", "truck": "take",
	"glasses": "glass", "drainer": "plate",
	"pantry": "rustle", "pantry_2": "rustle", "pantry_3": "rustle", "pantry_4": "rustle", "prep_board": "pat", "fountain": "water", "sink": "water", "soap": "water", "cart": "wheels", "dolly": "wheels", "big_box": "open", "breaker": "lever", "medikit": "open", "broom": "tool", "extinguisher": "tool", "wrench": "tool", "ball": "step_1",
	"dish_0": "serve", "dish_1": "serve", "dish_2": "serve", "dish_3": "serve", "cold_0": "plate", "cold_1": "fridge",
}
const DOORS := ["cold_1", "oven"]  # those that open when they are used
const TRUCK := {"coming": "truck", "leaving": "truck_go"}
## When a batch starts, and while it cooks.
const STARTS := {"grill": "sizzle_in", "fryer": "sizzle_in", "pot": "splash"}
const WORKING := {"grill": "sizzle", "fryer": "fry", "pot": "boil", "oven": "oven", "dishwasher": "wash", "peeler": "peel", "mixer": "peel"}
const LEAVES := 1.5  # metres a second upward: a jump, not a step
const STANDS := 0.3
const LANDED := 0.03  # seconds without rising or falling

var game: Node
var volumes := START_VOLUMES.duplicate()

var _tunes := {}  # name -> its player. One is heard, the others wait
var _radio := 1.0  # 0 when the power is cut
var _streams := {}
var _loops := {}  # station -> the player of the sound it makes at work
var _fires := {}  # station -> the player of its flames
var _states := {}  # station -> its state last time
var _broken := {}  # station -> the turns of the wrench it needed last time
var _carts := {}  # trolley -> [the player of its wheels, where it was]
var _puddles := 0
var _held := {}  # cook -> what they held last time
var _steps := {}  # cook -> how many steps they had made
var _last_step := 0
var _down := {}  # cook -> true once they slipped
var _blowing := {}  # cook -> [the player of their extinguisher, seconds it still blows]
var _in_air := {}  # cook -> [true while jumping, how high they were, seconds since they stopped rising or falling]
var _score := {}  # what the service counts, last time


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # the menus make sounds during a pause
	for bus: String in [MUSIC, EFFECTS]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var file := ConfigFile.new()
	file.load(SAVE)
	for bus: String in volumes:
		_apply(bus, file.get_value("volumes", bus, volumes[bus]))
	get_tree().node_added.connect(_on_node_added)
	for tune: String in TUNES:
		var player := AudioStreamPlayer.new()
		player.stream = _stream(tune)
		player.bus = MUSIC
		player.volume_linear = 1.0 if tune == TUNES[0] else 0.0
		add_child(player)
		player.play()
		player.stream_paused = tune != TUNES[0]
		_tunes[tune] = player
	for each in ResourceLoader.list_directory(FOLDER.get_base_dir()):  # or the first of each would come late
		_stream(each.get_basename())
	game.loaded.connect(_listen)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _tunes.values():
		player.stop()
		player.stream = null
	_streams.clear()


## `volume`: 0 to 1.
func set_volume(bus: String, volume: float) -> void:
	_apply(bus, volume)
	var file := ConfigFile.new()
	for each: String in volumes:
		file.set_value("volumes", each, volumes[each])
	file.save(SAVE)


func _apply(bus: String, volume: float) -> void:
	volumes[bus] = volume
	var index := 0 if bus == ALL else AudioServer.get_bus_index(bus)  # 0: what all others go through
	AudioServer.set_bus_volume_linear(index, volume * volume * (QUIETER if bus == ALL else 1.0))  # feels even along the slider
	AudioServer.set_bus_mute(index, volume <= 0.0)


# --- Playing ---

## Heard the same everywhere.
func play(sound: String, loudness := 1.0, pitch := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.pitch_scale = pitch
	player.volume_linear = loudness
	_start(player, self, sound)


## Heard from where it happens. Never twice quite the same.
func play_at(where: Node3D, sound: String, loudness := 1.0) -> void:
	var player := _player_3d(loudness)
	player.pitch_scale = randf_range(0.94, 1.06)
	_start(player, where, sound)


func _start(player: Node, parent: Node, sound: String) -> void:
	player.stream = _stream(sound)
	player.bus = EFFECTS
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.play()


func _player_3d(loudness: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.unit_size = 5.0
	player.max_distance = 30.0
	player.volume_linear = loudness
	player.bus = EFFECTS
	return player


func _stream(sound: String) -> AudioStreamWAV:
	if not _streams.has(sound):
		var stream: AudioStreamWAV = load(FOLDER % sound)
		if sound in LOOPING:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		_streams[sound] = stream
	return _streams[sound]


# --- Watching the game ---

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(play.bind("click"))


func _listen() -> void:
	for kind: String in game.stations:
		var station: Node3D = game.stations[kind]
		station.used.connect(_on_used.bind(station))
		if station.has_signal("door_moved"):
			station.door_moved.connect(func(open: bool): play_at(station, kind if open else "close", 0.8))
		_states[kind] = station.state
		if WORKING.has(Config.model(kind)):
			var player := _player_3d(0.0)
			player.stream = _stream(WORKING[Config.model(kind)])
			player.process_mode = PROCESS_MODE_PAUSABLE
			station.add_child(player)
			_loops[kind] = player
	for kind: String in Items.CARTS:
		var wheels := _player_3d(0.0)
		wheels.stream = _stream("roll")
		wheels.process_mode = PROCESS_MODE_PAUSABLE
		game.stations[kind].add_child(wheels)
		_carts[kind] = [wheels, game.stations[kind].position]
	game.service.opened.connect(play.bind("school_bell", 0.7))
	game.service.rang.connect(play.bind("school_bell", 0.7))
	game.service.power_changed.connect(_on_power_changed)
	game.service.strike_changed.connect(func():
		if game.service.striking or game.service.started and not game.service.closing and game.service.strike != "":
			play("strike" if game.service.striking else "cheer", 0.8))
	game.messes.dropped.connect(func(at: Vector3): play_at(_spot(at), "drop"))
	game.messes.spilled.connect(func(at: Vector3): play_at(_spot(at), "splash", 0.5))
	game.messes.swept.connect(func(at: Vector3): play_at(_spot(at), "sweep"))
	game.kids.changed.connect(_on_kid_changed)
	_score = _count()


func _process(delta: float) -> void:
	if not game.is_loaded:
		return
	for kind: String in _states:
		_watch_station(game.stations[kind], delta)
	for kind: String in _carts:
		_watch_wheels(kind, delta)
	for peer: int in game.network.players:
		_watch_cook(game.network.players[peer], delta)
	if _blowing.has(game.robots.firefighter()):
		_watch_extinguisher(game.robots.firefighter(), delta)
	_watch_service()
	_watch_tunes(delta)


## The radio in the kitchen goes quiet too.
func _on_power_changed(on: bool) -> void:
	if game.service.started or not on:
		play("power_on" if on else "power_off")
	create_tween().tween_property(self, "_radio", 1.0 if on else 0.0, 0.8 if on else 0.25)


func _tune() -> String:
	var service: Node = game.service
	if not service.started or service.preparing or service.first_kid_in > 0.0 or service.closing:
		return "music_calm"
	return "music_rush" if service.time_left() < RUSH else "music_service"


## Each one starts from its beginning, while the one before fades.
func _watch_tunes(delta: float) -> void:
	var now := _tune()
	for tune: String in _tunes:
		var player: AudioStreamPlayer = _tunes[tune]
		var share: float = move_toward(player.get_meta("share", 1.0 if tune == TUNES[0] else 0.0), 1.0 if tune == now else 0.0, delta / FADE)
		if share > 0.0 and player.stream_paused:
			player.stream_paused = false
			player.seek(0.0)
		elif share <= 0.0 and not player.stream_paused:
			player.stream_paused = true
		player.set_meta("share", share)
		player.volume_linear = share * _radio


func _on_kid_changed(kid: Node3D, what: String) -> void:
	play_at(kid, {"hurt": "ouch", "healed": "plaster", "undecided": "take", "fight": "ouch", "fall": "ouch"}[what])


## Someone's extinguisher makes a cloud near this place: it is heard without a break as long as clouds follow.
func spray(at: Vector3) -> void:
	for peer: int in game.network.players:
		var cook: Node3D = game.network.players[peer]
		if Items.is_type(game.hands.of(peer), "extinguisher") and cook.global_position.distance_to(at) < BLOWS_AT:
			blow(cook)
			return


## Goes on blowing for a moment. `who`: a cook or a robot.
func blow(who: Node3D) -> void:
	if not _blowing.has(who):
		var player := _player_3d(0.0)
		player.process_mode = PROCESS_MODE_PAUSABLE
		_start(player, who, "spray")
		_blowing[who] = [player, 0.0]
	_blowing[who][1] = BLOWS


func _watch_extinguisher(cook: Node3D, delta: float) -> void:
	var it: Array = _blowing[cook]
	it[1] -= delta
	it[0].volume_linear = move_toward(it[0].volume_linear, 0.8 if it[1] > 0.0 else 0.0, delta * (12.0 if it[1] > 0.0 else 5.0))
	if it[1] <= 0.0 and it[0].volume_linear <= 0.0:
		it[0].queue_free()
		_blowing.erase(cook)


## A place in the room, for a sound that nothing there can carry.
func _spot(at: Vector3) -> Node3D:
	var spot := Node3D.new()
	spot.position = at
	add_child(spot)
	get_tree().create_timer(2.0).timeout.connect(spot.queue_free)
	return spot


func _on_used(station: Node3D) -> void:
	if station.kind == "fountain":
		play_at(station, "mop" if station.puddles < _puddles else "water")
	elif _fires.has(station.kind):
		spray(station.global_position)
	elif _broken.get(station.kind, 0) > station.broken_turns():
		play_at(station, "wrench")
	elif USED.has(Config.model(station.kind)) and not (station.kind == "bin" and station.count == 0):  # its bag is heard in the hands
		play_at(station, USED[Config.model(station.kind)])
	if station.kind in DOORS:
		await get_tree().create_timer(DOOR_CLOSES, false).timeout
		play_at(station, "close", 0.8)


func _watch_station(station: Node3D, delta: float) -> void:
	var kind: String = station.kind
	if kind == "fountain":
		_puddles = station.puddles
	if _states[kind] != station.state:
		_states[kind] = station.state
		if kind == "truck" and TRUCK.has(station.state):
			play_at(station, TRUCK[station.state])
		match station.state:
			"cooking":
				if STARTS.has(Config.model(kind)):
					play_at(station, STARTS[Config.model(kind)])
			"ready", "sliced":
				play_at(station, "ding")
			"burnt":
				play_at(station, "burnt")
			"fire":
				play_at(station, "catch_fire")
				_fires[kind] = _player_3d(0.9)
				_fires[kind].process_mode = PROCESS_MODE_PAUSABLE
				_start(_fires[kind], station, "fire")
		if station.state != "fire" and _fires.has(kind):
			_fires[kind].queue_free()
			_fires.erase(kind)
	if station.broken_turns() != _broken.get(kind, 0):
		if _broken.get(kind, 0) == 0:
			play_at(station, "break")
		elif station.broken_turns() == 0:
			play_at(station, "ding")
		_broken[kind] = station.broken_turns()
	if Config.model(kind) == "cutter" and station.state == "cooking":
		_watch_blade(station)
	if _loops.has(kind):
		var player: AudioStreamPlayer3D = _loops[kind]
		var goal := 0.7 if station.is_running() else 0.0
		player.volume_linear = move_toward(player.volume_linear, goal, delta * 2.0)
		if player.playing != (player.volume_linear > 0.0):
			player.playing = not player.playing


## The faster it rolls, the louder and higher.
func _watch_wheels(kind: String, delta: float) -> void:
	var wheels: AudioStreamPlayer3D = _carts[kind][0]
	var at: Vector3 = game.stations[kind].position
	var speed: float = at.distance_to(_carts[kind][1]) / maxf(delta, 0.001)
	_carts[kind][1] = at
	var share := minf(1.0, speed / ROLLS_AT)
	wheels.volume_linear = move_toward(wheels.volume_linear, 0.5 * share, delta * 3.0)
	wheels.pitch_scale = lerpf(wheels.pitch_scale, lerpf(0.8, 1.1, share), minf(1.0, 6.0 * delta))
	if wheels.playing != (wheels.volume_linear > 0.0):
		wheels.playing = not wheels.playing


## One knock each time the blade comes down.
func _watch_blade(cutter: Node3D) -> void:
	var stroke: int = cutter.strokes_done()
	if stroke > _steps.get(cutter, 0):
		play_at(cutter, "chop_%d" % randi_range(1, CHOPS))
	_steps[cutter] = stroke


## One sound when they leave the ground, one when they are back on something: what they fly over does not count.
func _is_jumping(cook: Node3D, delta: float) -> bool:
	var was: Array = _in_air.get(cook, [false, cook.position.y, 0.0])
	var rises: float = (cook.position.y - was[1]) / maxf(delta, 0.001)
	var up: bool = was[0]
	var still: float = was[2] + delta if absf(rises) < STANDS else 0.0
	if cook.toy() != null or cook.rides():
		up = false
	elif not up and rises > LEAVES and cook.height() > 0.08:
		up = true
		play_at(cook, "jump", 0.7)
	elif up and still > LANDED and cook.height() < 0.08:
		up = false
		play_at(cook, "land", 0.7)
	_in_air[cook] = [up, cook.position.y, still]
	return up


func _watch_cook(cook: Node3D, delta: float) -> void:
	if _blowing.has(cook):
		_watch_extinguisher(cook, delta)
	if cook.is_down != _down.get(cook, false):
		_down[cook] = cook.is_down
		if cook.is_down:
			play_at(cook, "slip")
	var up := _is_jumping(cook, delta)
	var steps: int = cook.steps()
	if steps != _steps.get(cook, steps) and not up:
		_last_step = (_last_step + randi_range(1, STEPS - 1)) % STEPS  # never the same twice in a row
		var in_it: bool = game.messes.spill_at(cook.position) > 0
		var loud := (0.24 if cook.is_local else 0.4) * randf_range(0.8, 1.0) * lerpf(1.0, 1.5, cook.running())
		if in_it:
			loud *= remap(clampf(cook.speed(), WADES.x, WADES.y), WADES.x, WADES.y, SPLASH.x, SPLASH.y)
		play_at(cook, "squish_%d" % randi_range(1, SQUISHES) if in_it else "step_%d" % (_last_step + 1), loud)
	_steps[cook] = steps
	var hand = game.hands.of(cook.peer_id)
	var kind: String = "" if hand == null else hand.t
	var before: String = _held.get(cook, "")
	if kind != before:
		_held[cook] = kind
		if kind in ["plate", "dirty", "clean"] or before in ["plate", "dirty", "clean"]:
			play_at(cook, "plate", 0.8)
		elif kind in Items.CARAFES or before in Items.CARAFES:
			play_at(cook, "glass", 0.5)
		elif kind == "rubbish":
			play_at(cook, "bag", 0.8)
		elif not kind in Items.CARTS and not before in Items.CARTS:
			play_at(cook, "put" if kind == "" else "take", 0.6)


func _count() -> Dictionary:
	var service: Node = game.service
	return {"served": service.served + service.seconds, "extras": service.extras, "missed": service.missed + service.mistakes, "vans": service.deliveries.size(), "over": service.over or service.closing, "open": service.started and not service.preparing}


func _watch_service() -> void:
	var now := _count()
	if now == _score:
		return
	var before := _score
	_score = now
	if now.over:
		if not before.over:
			play("end")
		return
	if not game.service.started or before.over:
		return
	if now.open and not before.open:
		play("day_start", 0.45)
	if now.served > before.served:
		play("coin")
	if now.extras > before.extras:
		play("small_coin")
	if now.missed > before.missed:
		play("sad")
	if now.vans > before.vans:
		play("order")

extends "res://src/stations/station.gd"
## A machine that turns what is in it into something else: cooks fill it, in one or several times,
## start it when they want, full or not, wait for the green lamp, and take the result out.

const Menu = preload("res://src/game/menu.gd")
const Together = preload("res://src/game/together.gd")
const Steam = preload("res://src/stations/steam.gd")
const Fire = preload("res://src/art/fire.gd")
const Damage = preload("res://src/stations/damage.gd")
const FloatCard = preload("res://src/stations/float_card.gd")

const RING_ABOVE := 0.42  # the time left before food burns, over what stands on the machine

const PIPS := 10
const LAMP_COLORS := {
	"idle": Color(0.5, 0.5, 0.5), "cooking": Color(1.0, 0.6, 0.1),
	"ready": Color(0.3, 1.0, 0.4), "burnt": Color(1.0, 0.2, 0.2), "fire": Color(1.0, 0.2, 0.2),
}

# Set by each machine.
var recipes := {}  # what goes in -> what comes out
var cook_time := 8.0
var burn_time := 0.0  # seconds before it burns once ready (0 = never)
var load_text := ""  # to put things in…
var start_text := ""  # …to start
var take_text := "tout prendre"  # …and to take the food out
var fire_at := Vector3.ZERO  # where flames come out…
var fire_size := 1.0  # …and how big they are
var sign_above := 0.0  # more room under what floats over it, for what stands on it: nothing of the machine is behind it

var what := ""  # what went in
var is_kept := false  # done, and turned off by a cook or by the robot: it does not burn
var broken := 0  # turns of the wrench it still needs; 0 = it works
var batches := {}  # what goes in -> its eight pieces, for machines where it shows
var _lamp: MeshInstance3D
var _pips: Array[MeshInstance3D] = []  # around the lamp: one more lights up as it cooks
var _knobs: Array[Node3D] = []
var _pulse := 0.0
var _on_for := 0.0  # seconds since it was switched on
var _usual_time := 0.0  # to cook, before any improvement
var _steam: CPUParticles3D  # only on hot machines
var _fire: Node3D  # only where food can burn…
var _ring: FloatCard  # …and so the time left
var _damage: Damage  # only on machines that break down
var _loose: Array[Node3D] = []  # the parts of the door that comes off…
var _loose_at := []  # …where it is, and its size


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	from_crates = Config.BATCH


## How much of `put` it takes at once: more once the shop improved it.
func holds(_put := what) -> int:
	return _improved().get("holds", Config.BATCH)


## What the shop did last to it, see Config.UPGRADES.
func _improved() -> Dictionary:
	var times: int = game.layout.upgrades.get(kind, 0)
	return Config.UPGRADES[kind].levels[times - 1] if times > 0 and Config.UPGRADES.has(kind) else {}


func equip() -> void:
	if _usual_time == 0.0:
		_usual_time = cook_time
	cook_time = _improved().get("time", _usual_time)
	super()


## `n` more of the same. It does not start yet.
func load_up(put: String, n: int) -> void:
	if state == "idle":
		what = put
		count = 0
		timer = 0.0
		state = "loaded"
	count += n


func start_batch(put: String, n: int) -> void:
	what = put
	count = n
	state = "cooking"
	timer = 0.0


func _ready() -> void:
	super()
	if burn_time > 0.0:
		_fire = Fire.new()
		_fire.position = fire_at
		_fire.scale = Vector3.ONE * fire_size
		add_child(_fire)
		_ring = FloatCard.new()
		_ring.position = Vector3(0, top + sign_above + RING_ABOVE, 0)
		add_child(_ring)
	if kind in Config.BREAKABLE:
		_damage = Damage.new(_loose_at, _loose_knob(), front, top + sign_above)
		add_child(_damage)
		_damage.hang(self, _loose)


func reset() -> void:
	broken = 0
	super()


## In order, and with power.
func works() -> bool:
	return broken == 0 and game.service.has_power(kind)


func broken_turns() -> int:
	return broken


## Does what stays in it burn?
func can_burn() -> bool:
	return burn_time > 0.0 and not is_kept


## Can what is done only wait in it?
func has_to_stay() -> bool:
	return false


## Done, and still on fire: a cook can turn it off with the second key.
func can_be_shut() -> bool:
	return state == "ready" and can_burn() and works()


func shut() -> void:
	if can_be_shut():
		turn_off()


## Host: what is done waits there.
func turn_off() -> void:
	is_kept = true
	refresh()


## Seconds once ready.
func _burns_in() -> float:
	return burn_time * game.service.pace().burn


## How far it is from being burnt, 0 to 1…
func gone() -> float:
	return timer / _burns_in()


## …and in how many seconds: never when nothing would.
func burns_in() -> float:
	return _burns_in() - timer if state == "ready" and can_burn() and works() else INF


## Host: the robot takes out as much as a cook would.
func rescue() -> Dictionary:
	var all := count
	count = mini(all, Config.BATCH)
	var out := _output()
	count = all - count
	if count == 0:
		state = "idle"
	_uses += 1
	refresh()
	return out


## Host: something against the fire, as many sprays.
func put_out(sprays: float) -> void:
	timer -= sprays
	if timer <= 0.0:
		reset()


## Cooking, and not stopped.
func is_running() -> bool:
	return state == "cooking" and works()


## Started, whether the food is done or not.
func is_on() -> bool:
	return not is_kept and not state in ["idle", "loaded"]


## Host only. What is inside waits.
func break_down() -> void:
	broken = Config.REPAIR_TURNS
	refresh()


## What is inside is lost.
func is_burnt() -> bool:
	return state in ["burnt", "fire"]


## How far the cooking is, 0 to 1.
func progress() -> float:
	match state:
		"idle", "loaded":
			return 0.0
		"cooking":
			return timer / cook_time
	return 1.0


func _process(delta: float) -> void:
	_pulse += delta
	_lamp.scale = Vector3.ONE * (1.0 + 0.16 * maxf(0.0, sin(_pulse * 6.0)) if state in ["ready", "burnt", "fire"] and works() else 1.0)
	_on_for = _on_for + delta if is_on() else 0.0
	var turned := -PI / 2.0 if is_on() else 0.0
	for knob in _knobs:
		knob.rotation.z = lerp_angle(knob.rotation.z, turned, minf(1.0, 9.0 * delta))
	_show_fire()
	if _ring != null:
		_ring.visible = state == "ready" and can_burn() and works()
		if _ring.visible:
			_ring.show_time(1.0 - timer / _burns_in())
	if not game.network.is_host():
		return
	if state != "ready":
		is_kept = false
	if state == "fire":
		timer = minf(Config.FIRE_SPRAYS, timer + Config.FIRE_GROWS * delta)
	if not works():
		return
	if state == "cooking":
		timer += delta
		if timer >= cook_time:
			state = "ready"
			timer = 0.0
	elif state == "ready" and burn_time > 0.0:
		timer += delta
		if can_burn() and timer >= _burns_in():
			state = "burnt"
			timer = 0.0
	elif state == "burnt" and game.service.happens("fire"):
		timer += delta
		if timer >= Config.FIRE_AFTER * game.service.pace().burn:
			catch_fire()


## Host only.
func catch_fire() -> void:
	state = "fire"
	timer = Config.FIRE_SPRAYS


## While there is a fire, `timer` is how many sprays it still takes.
func _show_fire() -> void:
	if _fire == null:
		return
	var strength := timer / Config.FIRE_SPRAYS if state == "fire" else 0.0
	if strength < _fire.strength - 0.05:
		_fire.spray()
	_fire.strength = strength


func prompt(hand) -> String:
	if broken > 0 and Items.is_type(hand, "wrench"):
		return "E : réparer"
	match state:
		"idle":
			if broken > 0:
				return "En panne"
			return "E : " + load_text if _accepts(hand) else ""
		"loaded":
			if broken > 0:
				return "En panne"
			if _adds(hand):
				return "E : ajouter" + _how_full()
			return "E : " + start_text + _how_full() if game.service.has_power(kind) else "Pas de courant"
		"cooking":
			return "En panne" if broken > 0 else ""
		"ready":
			return "E : " + take_text if hand == null or _tops_up(hand) else ""
		"burnt":
			return "E : retirer (brûlé)" if hand == null else ""
		"fire":
			return "E : éteindre" if Items.is_type(hand, "extinguisher") else ""
	return ""


func _use(peer: int, hand) -> void:
	if broken > 0 and Items.is_type(hand, "wrench"):
		broken -= 1
		return
	match state:
		"idle":
			if _accepts(hand) and broken == 0:
				_put_in(peer, hand)
				_drip()
		"loaded":
			if broken > 0:
				return
			if _adds(hand):
				_put_in(peer, hand)
			elif works() and peer > 0:  # nothing thrown at it can start it
				state = "cooking"
				timer = 0.0
		"ready", "burnt":
			if hand == null or _tops_up(hand):
				var all := count
				var had: int = 0 if hand == null else hand.n
				if state == "ready":  # a cook carries only so many: the rest waits
					count = mini(count, Config.BATCH - had) + had
				game.hands.give(peer, {"t": "burnt", "n": count, "of": _was_to_be()} if state == "burnt" else _output())
				count = all - (count - had)
				if count == 0:
					state = "idle"
				_drip()
		"fire":
			if Items.is_type(hand, "extinguisher"):
				put_out(1.0)


func _put_in(peer: int, hand: Dictionary) -> void:
	var n := mini(hand.n, holds(hand.t) - (count if state == "loaded" else 0))
	load_up(hand.t, n)
	hand.n -= n
	if hand.n <= 0:
		game.hands.empty(peer)


## Is there room for some of what is held, with what is already in?
func _adds(hand) -> bool:
	return state == "loaded" and _accepts(hand) and _is_the_same(hand) and (count + hand.n <= holds() if what in Items.ONE else count < holds())


func _is_the_same(hand: Dictionary) -> bool:
	return hand.t == what


func _how_full() -> String:
	if what in Items.ONE:  # whole dishes
		return " · 1 / 2" if holds() > Config.BATCH and count <= Config.BATCH else ""
	return " · %d / %d" % [count, holds()] if count < holds() else ""


## Oil or water may end up on the floor, somewhere around.
func _drip() -> void:
	if Config.DRIPS.has(kind):
		game.messes.drip(to_global(Vector3(0, 0, front - 0.6)), kind)


## Can what is ready go with what is held?
func _tops_up(_hand) -> bool:
	return false


func cooks_or_serves() -> bool:
	return true


## Can what is held go in?
func _accepts(hand) -> bool:
	return hand != null and recipes.has(hand.t) and Menu.is_of_use(recipes[hand.t], game.service.rules()) and Together.begins(hand, game.service.all_foods()) == ""


## What is burnt still looks like it.
func _was_to_be() -> String:
	return recipes[what]


func _output() -> Dictionary:
	return {"t": recipes[what], "n": count}


func _look() -> Array:
	return [state, what, count, int(timer * 4.0) if state == "cooking" else 0, holds(), game.service.has_power(kind), broken, is_kept]


func _update_look() -> void:
	if _damage != null:
		_damage.broken = broken > 0
		if broken > 0 and broken < Config.REPAIR_TURNS:
			_damage.hit()
	var shown := state if works() and is_on() else "idle"  # the lamps go out in a power cut
	var light: Color = LAMP_COLORS[shown]
	_lamp.material_override.albedo_color = light
	_lamp.material_override.emission = light * (0.0 if shown == "idle" else 1.5)
	for i in PIPS:
		var lit := shown != "idle" and i < ceili(progress() * PIPS)
		_pips[i].material_override = _pip_material(state if lit else "idle")
	if _steam != null:
		_steam.emitting = shown != "idle"
		_steam.color = Color(0.3, 0.28, 0.27) if is_burnt() else Color.WHITE
	for put: String in batches:
		units = batches[put]
		show_units(count if put == what else 0)
	if batches.has(what):
		units = batches[what]


func snapshot() -> Array:
	return super() + [what, broken, is_kept]


func apply_snapshot(data: Array) -> void:
	super(data)
	what = data[4]
	broken = data[5]
	is_kept = data[6]


func _add_steam(at: Vector3, area: Vector2) -> void:
	_steam = Steam.new(area)
	_steam.position = at
	add_child(_steam)


## The first door of a machine is the one that comes off.
func _door(at: Vector2, door: Vector2) -> void:
	super(at, door)
	if _loose.is_empty():
		_come_off(get_child(-1), at, door)


func _door_handle(at: Vector2, door: Vector2, length: float, side := 0.0) -> void:
	super(at, door, length, side)
	if at == _loose_at[0]:
		_loose.append(get_child(-1))


func _come_off(part: Node3D, at: Vector2, door: Vector2) -> void:
	_loose.append(part)
	_loose_at = [at, door]


## The first one on the right of the lamp.
func _loose_knob() -> Node3D:
	var right := _knobs.filter(func(knob): return knob.position.x > 0.0)
	right.sort_custom(func(a, b): return a.position.x < b.position.x)
	return right[0]


## The coloured strip along the front, with round knobs and the lamp in the middle. `s`: smaller, for what stands on a counter.
func _control_band(knobs: Array, y := top - 0.12, s := 1.0) -> void:
	Shapes.rbox(self, Vector3(size.x - 0.03, 0.17 * s, 0.05), Vector3(0, y - 0.005, front - 0.004), accent, 0.024, "enamel")
	for x: float in knobs:
		_knobs.append(Fittings.knob(self, Vector3(x, y, front - 0.027)))
		_knobs[-1].scale = Vector3.ONE * s
	Shapes.cylinder(self, 0.072 * s, 0.02, Vector3(0, y, front - 0.03), Palette.DARK).rotation.x = PI / 2.0
	for i in PIPS:  # clockwise from the top, seen from the front
		var a := i * TAU / PIPS
		_pips.append(Shapes.sphere(self, 0.0115 * s, 0.023 * s, Vector3(-sin(a), cos(a), 0) * 0.055 * s + Vector3(0, y, front - 0.039), Color.WHITE))
	_lamp = Shapes.sphere(self, 0.032 * s, 0.064 * s, Vector3(0, y, front - 0.038), LAMP_COLORS.idle)
	_lamp.material_override = Materials.glowing(LAMP_COLORS.idle, Color.BLACK)


static var _pip_materials := {}


static func _pip_material(of_state: String) -> StandardMaterial3D:
	if not _pip_materials.has(of_state):
		var color: Color = LAMP_COLORS[of_state]
		_pip_materials[of_state] = Materials.glowing(color, Color.BLACK if of_state == "idle" else color, 1.2)
	return _pip_materials[of_state]


# --- Hands at work ---

func job(before, after, was: String) -> String:
	if "fire" in [was, state]:
		return ""  # the extinguisher has its own way
	return "fix" if Items.is_type(before, "wrench") and Items.is_type(after, "wrench") else super(before, after, was)


func tool_at(what_for: String) -> Vector3:
	return to_global(_loose_knob().position + Vector3(0, 0, -0.05)) if what_for == "fix" else super(what_for)

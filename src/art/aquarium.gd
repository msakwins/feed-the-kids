extends Node3D
## The aquarium: `build` makes the tank on its cupboard with all that stays still; the node itself is the fish that swim to
## and fro, and a few bubbles.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Bits = preload("res://src/stations/bits.gd")

const CREAM := Color(0.97, 0.93, 0.85)
const OAK := Color(0.87, 0.68, 0.45)
const BLUE := Color(0.16, 0.5, 0.8)
const WHITE := Color(0.99, 0.97, 0.94)
const ORANGE := Color(0.97, 0.52, 0.18)
const YELLOW := Color(0.99, 0.83, 0.28)
const STRIPE := Color(0.3, 0.24, 0.28)
const WATER := Color(0.6, 0.84, 0.95, 0.28)
const HALF := Vector2(0.46, 0.17)  # of the sand
const SAND := 0.775  # its height
const DEEP := 0.5  # from there to the lid
const TURNS := 0.35  # how long a fish takes to turn around: a share of its way
## How each kind looks: length, height, [where a colour ends, from the tail to the head, and which one], fins, long fins.
const LOOKS := {
	"clown": [0.15, 0.085, [[0.2, ORANGE], [0.3, WHITE], [0.52, ORANGE], [0.64, WHITE], [1.0, ORANGE]], Color(0.89, 0.46, 0.15), false],
	"blue": [0.16, 0.1, [[0.22, YELLOW], [1.0, Color(0.2, 0.45, 0.85)]], YELLOW, false],
	"angel": [0.11, 0.11, [[0.28, YELLOW], [0.4, STRIPE], [0.64, YELLOW], [0.76, STRIPE], [1.0, YELLOW]], YELLOW, true],
	"small": [0.09, 0.045, [[0.5, Color(0.95, 0.45, 0.5)], [1.0, Color(0.55, 0.8, 0.9)]], Color(0.95, 0.5, 0.55), false],
}
## Who swims there: kind, height over the sand, depth, how far from the middle it turns back, speed, where it starts.
const FISH := [["clown", 0.33, 0.1, 0.32, 0.5, 0.0], ["clown", 0.2, 0.04, 0.3, 0.42, 3.3], ["blue", 0.28, -0.02, 0.33, 0.36, 2.0], ["angel", 0.38, -0.07, 0.26, 0.28, 4.4], ["small", 0.12, 0.12, 0.35, 0.62, 1.2]]

var _fish: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _clock := 0.0


func _ready() -> void:
	for it: Array in FISH:
		var one := Shapes.pivot(self)
		var body := Shapes.pivot(one)
		_body(body, LOOKS[it[0]])
		Shapes.merge(body, "aquarium_" + it[0])
		var tail := Shapes.pivot(one, Vector3(-LOOKS[it[0]][0] * 0.43, 0, 0))
		_tail(tail, LOOKS[it[0]])
		Shapes.merge(tail, "aquarium_tail_" + it[0])
		_fish.append(one)
		_tails.append(tail)
		for piece: GeometryInstance3D in one.find_children("*", "GeometryInstance3D", true, false):
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bubbles := Bits.new(Bits.ball(0.009), Color(0.92, 0.98, 1.0), Vector2(0.03, 0.03), 7, 2.4, 0.19)
	bubbles.position = Vector3(-0.02, SAND + 0.02, -0.02)
	add_child(bubbles)
	bubbles.emitting = true


func _process(delta: float) -> void:
	_clock += delta
	for i in _fish.size():
		var it: Array = FISH[i]
		var turn: float = _clock * it[4] + it[5]
		_fish[i].position = Vector3(sin(turn) * it[3], SAND + it[1] + 0.018 * sin(_clock * 0.8 + it[5]), it[2])
		_fish[i].rotation.y = PI * smoothstep(TURNS, -TURNS, cos(turn))  # it turns around at each end
		_tails[i].rotation.y = 0.5 * sin(_clock * 7.0 + i * 2.0)


## Its head looks to +x.
static func _body(to: Node3D, look: Array) -> void:
	var long: float = look[0]
	var high: float = look[1]
	var skin := Shapes.pivot(to)
	skin.rotation.z = -PI / 2.0
	skin.scale = Vector3(1, 1, 0.5)
	var from := 0.0
	for band: Array in look[2]:
		var line := []
		for i in 13:
			var t := lerpf(from, band[0], i / 12.0)
			line.append(Vector2(high / 2.0 * sqrt(maxf(0.0, 1.0 - pow(2.0 * t - 1.0, 2.0))) * (0.62 + 0.38 * t), (t - 0.5) * long))
		Shapes.part(skin, Shapes.turned(line), Vector3.ZERO, band[1], "smooth")
		from = band[0]
	var fin: Color = look[3]
	if look[4]:
		for up: float in [-1.0, 1.0]:
			_egg(to, Vector3(long * 0.3, high * 0.85, 0.007), Vector3(-long * 0.2, up * high * 0.52, 0), fin, Vector3(0, 0, up * 0.45))
	else:
		_egg(to, Vector3(long * 0.5, high * 0.38, 0.007), Vector3(-long * 0.05, high * 0.43, 0), fin, Vector3(0, 0, 0.12))
		_egg(to, Vector3(long * 0.26, high * 0.3, 0.007), Vector3(-long * 0.12, -high * 0.42, 0), fin, Vector3(0, 0, -0.2))
	for side: float in [-1.0, 1.0]:
		_egg(to, Vector3(long * 0.2, high * 0.22, 0.008), Vector3(long * 0.06, -high * 0.06, side * high * 0.27), fin, Vector3(0, side * 0.5, -0.3))
		Shapes.sphere(to, high * 0.085, high * 0.17, Vector3(long * 0.31, high * 0.1, side * high * 0.165), Color.WHITE, "smooth")
		Shapes.sphere(to, high * 0.055, high * 0.11, Vector3(long * 0.325, high * 0.1, side * high * 0.2), Palette.DARK, "smooth")


static func _tail(to: Node3D, look: Array) -> void:
	for up: float in [-1.0, 1.0]:
		_egg(to, Vector3(look[0] * 0.24, look[1] * 0.5, 0.007), Vector3(-look[0] * 0.12, up * look[1] * 0.17, 0), look[3], Vector3(0, 0, -up * 0.5))


static func build(to: Node3D) -> void:
	Shapes.rbox(to, Vector3(1.04, 0.72, 0.44), Vector3(0, 0.36, 0), OAK, 0.03, "wood")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(to, Vector3(0.46, 0.58, 0.02), Vector3(side * 0.255, 0.36, 0.225), OAK.lightened(0.13), 0.012, "wood")
		Shapes.sphere(to, 0.018, 0.036, Vector3(side * 0.05, 0.45, 0.245), BLUE, "smooth")
	Shapes.rbox(to, Vector3(1.04, 0.05, 0.44), Vector3(0, 0.745, 0), CREAM, 0.02, "smooth")
	Shapes.rbox(to, Vector3(1.04, 0.07, 0.44), Vector3(0, 1.35, 0), CREAM, 0.03, "smooth")
	for i in 60:
		_egg(to, Vector3(0.05, 0.024, 0.042), Vector3(HALF.x * 0.93 * sin(i * 2.4), SAND + 0.01, HALF.y * 0.9 * cos(i * 3.7)), [Color(0.95, 0.87, 0.68), Color(0.88, 0.77, 0.56), Color(0.98, 0.93, 0.8)][i % 3], Vector3(0, i, 0))
	for i in 7:  # an arch of stones
		var a := PI * i / 6.0
		_egg(to, Vector3(0.062, 0.05, 0.07), Vector3(-0.193 + cos(a) * 0.075, SAND + 0.02 + sin(a) * 0.1, -0.042), Color(0.66, 0.6, 0.62).lightened(0.06 * (i % 3)), Vector3(0, 0, a))
	for i in 7:  # coral
		var a := (i - 3) * 0.3
		var top := Vector3(0.193 + sin(a) * 0.12, SAND + 0.05 + cos(a) * 0.1, -0.034 + 0.03 * (i % 2))
		Shapes.rod(to, Vector3(0.193, SAND + 0.01, -0.034), top, 0.011, Color(0.95, 0.5, 0.5), "smooth")
		Shapes.sphere(to, 0.017, 0.034, top, Color(0.98, 0.64, 0.6), "smooth")
	var weeds := [[-0.86, 0.8, 0.1], [-0.76, 0.6, -0.1], [-0.68, 0.72, 0.05], [0.8, 0.7, -0.1], [0.88, 0.85, 0.05], [0.7, 0.5, 0.12], [0.08, 0.42, -0.08], [0.15, 0.55, 0.08]]
	for i in weeds.size():
		_weed(to, Vector3(weeds[i][0] * HALF.x, SAND, -0.077), DEEP * weeds[i][1], Color(0.36, 0.66, 0.36) if i % 2 else Color(0.5, 0.74, 0.34), weeds[i][2])
	Shapes.rbox(to, Vector3(0.98, 0.56, 0.385), Vector3(0, 1.05, 0), WATER, 0.02)


static func _weed(to: Node3D, at: Vector3, high: float, color: Color, lean: float) -> void:
	for i in 5:
		var t := i / 5.0
		_egg(to, Vector3(0.022 - 0.002 * i, high / 3.6, 0.008), at + Vector3(0.018 * sin(t * 7.0 + lean * 9.0) + lean * t * 0.1, high * (t + 0.1), 0), color.lightened(0.05 * i), Vector3(0, 0, -0.25 * cos(t * 7.0 + lean * 9.0)))


static func _egg(to: Node3D, size: Vector3, pos: Vector3, color: Color, turn := Vector3.ZERO) -> void:
	var it := Shapes.sphere(to, 0.5, 1.0, pos, color, "smooth")
	it.scale = size
	it.rotation = turn

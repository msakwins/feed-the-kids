extends "res://src/stations/station.gd"
## The desk in the electrical room where cooks shop. Its computer shows today's ingredients and how many
## are left, in red when there are none; E opens the order (src/ui/order_screen.gd).

const Menu = preload("res://src/game/menu.gd")
const Kit = preload("res://src/ui/kit.gd")
const Desk = preload("res://src/art/desk.gd")

const SHOWS := Desk.SCREEN * 0.93  # what the ingredients share
const CHAIR := Vector3(0.2, 0, -0.86)  # from the wall
const CHAIR_TURNED := 0.35
const CHAIR_SIZE := Vector3(0.42, 0.88, 0.44)

var _computer: Node3D
var _screen: MeshInstance3D
var _goods_shown: Node3D  # on the screen
var _numbers: Array[Label3D] = []
var _goods := []


func prompt(_hand) -> String:
	return "E : commander des ingrédients" if _can_order() else ""


## Called in the game of the cook who presses E, instead of `use`.
func open_screen() -> void:
	if _can_order():
		game.order_screen.open()


## Once the day has started, until it ends: what is ordered after the last kid is for the next days.
## Not during a power cut: the screen is dark then.
func _can_order() -> bool:
	return game.service.started and not game.service.preparing and game.service.has_power(kind)


func outlined() -> Array:
	return [_computer]


func _build() -> void:
	var floor_there := Shapes.pivot(self, Vector3(0, -top, -front))
	Desk.build(floor_there)
	Shapes.wall_shadow(floor_there, Vector2(0.4, 0.26), Vector3(0.08, 0.98, 0.004), 0.22, 0.3).rotation.y = PI  # behind the screen
	var chair := Shapes.pivot(floor_there, CHAIR)
	chair.rotation.y = CHAIR_TURNED
	Desk.chair(chair)
	_computer = Shapes.pivot(floor_there, Vector3(0, Desk.SIZE.y, 0))
	Desk.keyboard(_computer)
	_screen = Desk.computer(Shapes.pivot(_computer, Vector3(0.08, 0, -0.26)))
	_goods_shown = Shapes.pivot(_screen, Vector3(0, 0, -0.0125))
	# Cooks bump into the chair, and may aim at it too.
	var solid := CollisionShape3D.new()
	solid.shape = BoxShape3D.new()
	solid.shape.size = CHAIR_SIZE
	solid.position = floor_there.position + CHAIR + Vector3(0, CHAIR_SIZE.y / 2.0, 0)
	solid.rotation.y = CHAIR_TURNED
	add_child(solid)


func _look() -> Array:
	var service: Node = game.service
	return [] if not service.has_power(kind) else service.goods_in_sight().map(func(good): return [good, Menu.units(good, service.stock[good])])


func _update_look() -> void:
	var look := _look()
	var goods := look.map(func(it): return it[0])
	if goods != _goods:
		_lay_out(goods)
	_screen.material_override = Materials.of(Palette.DARK if look.is_empty() else Palette.PAPER, "smooth")
	for i in look.size():
		_numbers[i].text = str(look[i][1])
		_numbers[i].modulate = Kit.RED if look[i][1] == 0 else Kit.INK


## Each ingredient and how many are left, as big as they can be.
func _lay_out(goods: Array) -> void:
	_goods = goods
	_numbers.clear()
	for old in _goods_shown.get_children():
		_goods_shown.remove_child(old)
		old.queue_free()
	var columns := 2
	var one := 0.0  # how big
	for n in range(2, 5):
		var fits := _fits(n, goods.size())
		if fits > one + 0.001:
			columns = n
			one = fits
	var cell := SHOWS / Vector2(columns, maxi(2, ceili(goods.size() / float(columns))))
	for i in goods.size():
		var row := int(i / float(columns))
		var rows := ceili(goods.size() / float(columns))
		var at := Vector3(((columns - 1) / 2.0 - i % columns) * cell.x, ((rows - 1) / 2.0 - row) * cell.y, 0)
		Fittings.picture(_goods_shown, goods[i], at + Vector3(cell.x * 0.2, 0, 0), one * 0.86)
		var number := Fittings.count_text(one * 0.85)
		number.font = Kit.TITLE_FONT
		number.position = at + Vector3(-cell.x * 0.25, 0, -0.001)
		_goods_shown.add_child(number)
		_numbers.append(number)
	for piece: GeometryInstance3D in _goods_shown.get_children():
		piece.layers = _screen.layers


## How big `count` pictures can be in that many columns, each with its number beside it.
static func _fits(columns: int, count: int) -> float:
	return minf(SHOWS.x / columns / 2.0, SHOWS.y / maxi(2, ceili(count / float(columns))))

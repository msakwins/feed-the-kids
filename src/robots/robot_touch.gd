extends StaticBody3D
## What the crosshair finds of the cook robot: E opens its panel (src/ui/robot_screen.gd). Cooks walk through it.

const SEEN := Vector3(0.5, 0.95, 0.5)

var kind := "cook_robot"
var _robot: Node3D


func _init(robot: Node3D) -> void:
	_robot = robot
	collision_layer = 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = SEEN
	shape.position.y = SEEN.y / 2.0
	add_child(shape)


func _process(_delta: float) -> void:
	collision_layer = 4 if _robot.visible and not _robot.is_asleep() else 0  # like things put down (hands.gd)


func prompt(_hand) -> String:
	return "E : choisir un plat"


func prompt_for(hand) -> String:
	return prompt(hand)


func cooks_or_serves() -> bool:
	return false


func outlined() -> Array:
	return [_robot]


## Called in the game of the cook who presses E.
func open_screen() -> void:
	_robot.game.robot_screen.open()


func use(_peer: int) -> void:
	pass

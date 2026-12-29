extends "res://src/stations/station.gd"
## The door of a cabin in the kids' toilets. Cooks open and shut it, and it stays as they leave it;
## toilets.gd moves it, and lets kids by.

const WORDS := {"idle": "E : ouvrir", "open": "E : fermer"}


func used_today() -> bool:
	return true


func prompt(_hand) -> String:
	return "Occupé" if _is_taken() else WORDS[state]


func _use(_peer: int, _hand) -> void:
	if not _is_taken():
		state = "open" if state == "idle" else "idle"


func _is_taken() -> bool:
	return game.canteen.hall.toilets.who_is_in(kind.to_int() - 1) != null


func _build() -> void:
	game.canteen.hall.toilets.build_door(self)

extends RefCounted
## The seats in the dining hall: four per table. A seat is taken by the kid
## who eats there, by the dirty tray they left behind, or by food on the floor.

const Config = preload("res://src/game/config.gd")
const BEHIND := 0.5  # where a kid stands before sitting down

var _seats: Array[Dictionary] = []  # {"at", "out": away from the table, "table", "kid", "drop", "mess"}


## `tables`: where each one stands.
func furnish(tables: Array) -> void:
	_seats.clear()
	# The nearest seats of each table first, one table after the other.
	for x: float in [-Config.SEAT_X, Config.SEAT_X]:
		for side: float in [1.0, -1.0]:
			for i in tables.size():
				var table: Transform3D = tables[i]
				_seats.append({"at": table * Vector3(x, 0, side * Config.BENCH_Z), "out": table.basis * Vector3(0, 0, side), "table": i, "kid": 0, "drop": 0, "mess": 0})


func reset() -> void:
	for seat in _seats:
		seat.kid = 0
		seat.drop = 0
		seat.mess = 0


func all() -> Array[Dictionary]:
	return _seats


## A free seat for this kid, or {} when every seat is taken. `drops` = what is
## put down, `messes` = what is on the floor.
func take(kid_id: int, drops: Dictionary, messes := {}) -> Dictionary:
	for seat in _seats:
		if seat.kid == 0 and not drops.has(seat.drop) and not messes.has(seat.mess):
			seat.kid = kid_id
			seat.drop = 0
			seat.mess = 0
			return seat
	return {}


func seat_of(kid_id: int) -> Dictionary:
	for seat in _seats:
		if seat.kid == kid_id:
			return seat
	return {}


## No tray left on this table, no food on the floor around it.
func is_clean(table: int, drops: Dictionary, messes: Dictionary) -> bool:
	return not _seats.any(func(seat): return seat.table == table and (drops.has(seat.drop) or messes.has(seat.mess)))


## Which way a kid on this seat looks (toward the table).
static func facing(seat: Dictionary) -> float:
	return atan2(-seat.out.x, -seat.out.z)


## The floor behind the bench: kids sit down from there, and clumsy ones drop things.
static func floor_spot(seat: Dictionary) -> Vector3:
	return seat.at + seat.out * BEHIND


## Where the tray lies on the table.
static func tray_spot(seat: Dictionary) -> Vector3:
	return seat.at - seat.out * 0.44 + Vector3(0, Config.TABLE_TOP, 0)

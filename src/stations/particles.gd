extends CPUParticles3D
## What steam.gd and bits.gd share. The engine can draw the first new particles
## as a black dot, so each time they start they stay hidden for a moment.

const HIDDEN_UPDATES := 4

var _updates := 0
var _off := 0.0


func _ready() -> void:
	layers = 0


func _process(delta: float) -> void:
	if emitting:
		_updates += 1
		_off = 0.0
		if _updates > HIDDEN_UPDATES:
			layers = 1
		return
	_off += delta
	if _off > lifetime:  # the last ones are gone
		_updates = 0
		layers = 0

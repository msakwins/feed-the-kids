extends "res://src/ui/loading_screen.gd"
## The same page while a bigger school is being built, for everyone: with friends, all of them see it change at once.

const FADE := 0.25
const MOST := 10.0  # seconds: it never stays longer, whatever happens to the others
const STILL := 4  # images that are quick to draw in a row: all of the new school was shown once behind the page…
const QUICK := 0.05
const WAITS := 3.0  # …or this many seconds are over

var is_over := false


func _ready() -> void:
	super()
	stamp.stay()
	_back.modulate.a = 0.0
	create_tween().tween_property(_back, "modulate:a", 1.0, FADE)
	show_progress(0.15)
	expect(0.85, 1.6)
	get_tree().create_timer(MOST).timeout.connect(finish)


func finish() -> void:
	if is_over:
		return
	is_over = true
	var quick := 0
	var since := Time.get_ticks_msec()
	while quick < STILL and Time.get_ticks_msec() - since < WAITS * 1000.0:
		await get_tree().process_frame
		quick = quick + 1 if get_process_delta_time() < QUICK else 0
	show_progress(1.0)
	while _share < 1.0:
		await get_tree().process_frame
	var fade := create_tween()
	fade.tween_property(_back, "modulate:a", 0.0, FADE)
	await fade.finished
	queue_free()

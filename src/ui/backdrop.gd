extends Control
## What is behind the full-screen menus: a page of a French exercise book, with
## its red margin, and maybe a food sticker in each corner.

const Icon = preload("res://src/ui/icon.gd")

const PAPER := Color(0.992, 0.973, 0.925)
const FINE := Color(0.77, 0.86, 0.93)
const STRONG := Color(0.71, 0.66, 0.85)
const UPRIGHT := Color(0.83, 0.79, 0.91)
const MARGIN := Color(0.94, 0.56, 0.52)
const LINE := 20.0  # between two lines; every fourth is a strong one
const MARGIN_AT := 110.0
## Food, its corner, how far its middle is from it, its size and its tilt.
const STICKERS := [
	["apples", Vector2(0, 1), Vector2(112, -92), 116.0, -0.24], ["fries", Vector2(1, 1), Vector2(-118, -96), 120.0, 0.2],
	["pizza", Vector2(0, 0), Vector2(112, 92), 100.0, 0.25], ["raw_carrots", Vector2(1, 0), Vector2(-112, 92), 104.0, -0.12],
]


func _init(with_stickers := true) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	for sticker: Array in STICKERS if with_stickers else []:
		var px: float = sticker[3]
		var picture := Icon.new(sticker[0], px)
		picture.anchor_left = sticker[1].x
		picture.anchor_right = sticker[1].x
		picture.anchor_top = sticker[1].y
		picture.anchor_bottom = sticker[1].y
		picture.offset_left = sticker[2].x - px / 2.0
		picture.offset_right = sticker[2].x + px / 2.0
		picture.offset_top = sticker[2].y - px / 2.0
		picture.offset_bottom = sticker[2].y + px / 2.0
		picture.pivot_offset = Vector2.ONE * px / 2.0
		picture.rotation = sticker[4]
		add_child(picture)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	for i in ceili(size.y / LINE):
		if i % 4 != 0:
			draw_rect(Rect2(0, (i + 1) * LINE, size.x, 1.5), FINE)
	for i in ceili(size.x / (LINE * 4.0)):
		draw_rect(Rect2(MARGIN_AT + (i + 1) * LINE * 4.0, 0, 1.5, size.y), UPRIGHT)
	for i in ceili(size.y / (LINE * 4.0)):
		draw_rect(Rect2(0, LINE + i * LINE * 4.0, size.x, 2), STRONG)
	draw_rect(Rect2(MARGIN_AT, 0, 3, size.y), MARGIN)

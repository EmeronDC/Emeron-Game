class_name ShapeRow
extends Control
## The six shapes of The Avenger in the corner of the screen. The one in his hand is bright.

const SIZE := 16.0
const STEP := 17.0

@export var pictures: Texture2D

var _now: int = 0


func show_shape(index: int) -> void:
	_now = index
	show()
	queue_redraw()


func _draw() -> void:
	for i in 6:
		var place := Rect2(i * STEP, 0.0, SIZE, SIZE)
		var chosen := i == _now
		draw_rect(place, Color(0.03, 0.12, 0.08, 0.75 if chosen else 0.4))
		draw_texture_rect_region(pictures, place, Rect2(i * SIZE, 0.0, SIZE, SIZE), Color(1, 1, 1, 1.0 if chosen else 0.4))
		if chosen:
			draw_rect(place.grow(-0.5), Color(0.56, 1.0, 0.68), false, 1.0)

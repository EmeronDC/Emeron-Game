class_name StunVisual
extends Node2D
## Little stars circling above a stunned fighter's head. Placeholder art.

var _angle: float = 0.0


func _process(delta: float) -> void:
	_angle += delta * 6.0
	queue_redraw()


func _draw() -> void:
	for i in 3:
		var around := _angle + TAU * i / 3.0
		var spot := Vector2(cos(around) * 8.0, sin(around) * 3.0).round()
		draw_rect(Rect2(spot - Vector2(1, 0), Vector2(3, 1)), Color("ffe066"))
		draw_rect(Rect2(spot - Vector2(0, 1), Vector2(1, 3)), Color("ffe066"))

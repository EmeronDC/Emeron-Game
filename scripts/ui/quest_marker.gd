class_name QuestMarker
extends Control
## Points to the goal of the quest: a small arrow above it, or at the edge of the
## screen when the goal is out of view.

const COLOR := Color("f2d06b")
const OUTLINE := Color("14161c")
## Space kept free at the edges: left, top, right, bottom.
const MARGIN := [14.0, 50.0, 14.0, 34.0]

## What to point at. Null hides the arrow.
var goal: Node2D
## How high above the goal's feet the arrow floats.
var height: float = 34.0

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(goal):
		return
	var spot := goal.get_global_transform_with_canvas().origin + Vector2(0, -height)
	var inside := Rect2(MARGIN[0], MARGIN[1], size.x - MARGIN[0] - MARGIN[2], size.y - MARGIN[1] - MARGIN[3])
	var angle := PI / 2.0
	if goal is Enemy and Rect2(Vector2.ZERO, size).has_point(spot + Vector2(0, height)):
		return # It can be seen, and the arrow would cover its health bar.
	if inside.has_point(spot):
		spot.y += roundf(sin(_time * 4.0) * 2.0)
	else:
		angle = (spot - size / 2.0).angle()
		spot = spot.clamp(inside.position, inside.end)
	draw_set_transform(spot.round(), angle)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -7), Vector2(7, 0), Vector2(-5, 7)]), OUTLINE)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, -4), Vector2(4, 0), Vector2(-3, 4)]), COLOR)

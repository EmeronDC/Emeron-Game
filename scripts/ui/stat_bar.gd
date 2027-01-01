class_name StatBar
extends Control
## A small bar for health or stamina. A pale strip shows what was just lost.

@export var fill_color: Color = Color("c8403a")
@export var loss_color: Color = Color("f2d9a0")
@export var back_color: Color = Color("1b1d26")

## On for bars that fill up during the fight instead of emptying.
@export var starts_empty: bool = false

var _shown: float = 1.0
var _trail: float = 1.0
var _alert_left: float = 0.0


func _ready() -> void:
	if starts_empty:
		_shown = 0.0
		_trail = 0.0


func show_value(value: float, maximum: float) -> void:
	_shown = value / maximum
	_trail = maxf(_trail, _shown)
	queue_redraw()


## Blink, for example when there is not enough stamina.
func alert() -> void:
	_alert_left = 0.35


func _process(delta: float) -> void:
	if _trail <= _shown and _alert_left <= 0.0:
		return
	_trail = move_toward(_trail, _shown, delta * 0.6)
	_alert_left -= delta
	queue_redraw()


func _draw() -> void:
	var blinking := _alert_left > 0.0 and fmod(_alert_left, 0.14) > 0.07
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE if blinking else back_color)
	var inside := size - Vector2(2, 2)
	draw_rect(Rect2(1, 1, roundf(inside.x * _trail), inside.y), loss_color)
	draw_rect(Rect2(1, 1, roundf(inside.x * _shown), inside.y), fill_color)

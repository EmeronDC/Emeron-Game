class_name Health
extends Node
## Hit points for anything that can be hurt.

signal changed(value: float, maximum: float)
signal died

@export var maximum: float = 100.0

## Damage never brings it below this. Above 0, for a fight that the story decides.
var lowest: float = 0.0

var value: float


func _ready() -> void:
	value = maximum


func take_damage(amount: float) -> void:
	if is_dead():
		return
	value = clampf(value - amount, minf(lowest, value), maximum)
	changed.emit(value, maximum)
	if is_dead():
		died.emit()


func heal(amount: float) -> void:
	if not is_dead() and value < maximum:
		value = minf(value + amount, maximum)
		changed.emit(value, maximum)


## Back to full health, also after dying.
func restore() -> void:
	value = maximum
	changed.emit(value, maximum)


## Keeps the same share of health, so that changing clothes never heals or hurts.
func set_maximum(amount: float) -> void:
	value = value / maximum * amount
	maximum = amount
	changed.emit(value, maximum)


func is_dead() -> bool:
	return value <= 0.0

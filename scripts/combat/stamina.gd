class_name Stamina
extends Node
## Energy for combat actions. It refills by itself after a short rest.

signal changed(value: float, maximum: float)
## Sent when an action was refused because there was not enough stamina.
signal refused

@export var maximum: float = 100.0
## Stamina regained per second.
@export var regeneration: float = 35.0
## Seconds after the last action before it starts to refill.
@export var regeneration_delay: float = 0.4

var value: float
## True while the owner is attacking or dodging. Nothing refills then.
var busy: bool = false

var _rest_left: float = 0.0


func _ready() -> void:
	value = maximum


func _physics_process(delta: float) -> void:
	if busy:
		_rest_left = regeneration_delay
	elif _rest_left > 0.0:
		_rest_left -= delta
	elif value < maximum:
		value = minf(value + regeneration * delta, maximum)
		changed.emit(value, maximum)


func set_maximum(amount: float) -> void:
	value = value / maximum * amount
	maximum = amount
	changed.emit(value, maximum)


func restore() -> void:
	value = maximum
	changed.emit(value, maximum)


func gain(amount: float) -> void:
	value = minf(value + amount, maximum)
	changed.emit(value, maximum)


## Takes up to this amount. Returns false once nothing is left.
func drain(amount: float) -> bool:
	value = maxf(value - amount, 0.0)
	_rest_left = regeneration_delay
	changed.emit(value, maximum)
	return value > 0.0


## Takes the cost and returns true, or takes nothing and returns false.
func try_spend(cost: float) -> bool:
	if value < cost:
		refused.emit()
		return false
	value -= cost
	_rest_left = regeneration_delay
	changed.emit(value, maximum)
	return true

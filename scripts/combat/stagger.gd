class_name Stagger
extends Node
## Fills up when a fighter is hit, blocked or parried. When full, the fighter is stunned.

signal changed(value: float, maximum: float)
signal stunned
signal recovered

@export var maximum: float = 100.0
@export var stun_time: float = 2.5
## Damage taken while stunned is multiplied by this.
@export var stun_damage: float = 1.5
## Seconds without new stagger before the bar starts to drop.
@export var drop_delay: float = 2.5
@export var drop_speed: float = 15.0
## After a stun, new stagger counts for less during this time, so that the fighter
## can't be stunned over and over.
@export var resist_time: float = 4.0
@export_range(0.0, 1.0, 0.05) var resist_factor: float = 0.4

var value: float = 0.0

var _stun_left: float = 0.0
var _resist_left: float = 0.0
var _quiet_for: float = 0.0


func add(amount: float) -> void:
	if is_stunned() or amount <= 0.0:
		return
	_quiet_for = 0.0
	value = minf(value + amount * (resist_factor if _resist_left > 0.0 else 1.0), maximum)
	changed.emit(value, maximum)
	if value >= maximum:
		_stun_left = stun_time
		stunned.emit()


func is_stunned() -> bool:
	return _stun_left > 0.0


## Something stronger wakes him up.
func end_stun() -> void:
	if not is_stunned():
		return
	_stun_left = 0.0
	value = 0.0
	_resist_left = resist_time
	changed.emit(value, maximum)
	recovered.emit()


func advance(delta: float) -> void:
	if is_stunned():
		_stun_left -= delta
		if not is_stunned():
			value = 0.0
			_resist_left = resist_time
			changed.emit(value, maximum)
			recovered.emit()
		return
	_resist_left -= delta
	_quiet_for += delta
	if value > 0.0 and _quiet_for > drop_delay:
		value = maxf(value - drop_speed * delta, 0.0)
		changed.emit(value, maximum)

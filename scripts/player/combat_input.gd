class_name CombatInput
extends Node
## Remembers the last combat button for a moment, so that a press slightly too early
## still counts. Without this, fast fights feel as if buttons were being ignored.

const ACTIONS: Array[StringName] = [
	&"attack_light", &"attack_heavy", &"dodge", &"guard", &"switch_weapon"]

## How long a press is remembered, in seconds.
@export var remember_time: float = 0.2

var _action: StringName = &""
var _time_left: float = 0.0
var _from_mouse: bool = false


func _unhandled_input(event: InputEvent) -> void:
	for action in ACTIONS:
		if event.is_action_pressed(action):
			_action = action
			_time_left = remember_time
			_from_mouse = event is InputEventMouseButton


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_action = &""


## The waiting action, or an empty name.
func waiting() -> StringName:
	return _action


func clear() -> void:
	_action = &""


## Mouse clicks aim at the pointer. Keys and gamepad aim where the hunter is going.
func aim_direction(from: Node2D, walking: Vector2, facing: Vector2) -> Vector2:
	if _from_mouse:
		var to_pointer := from.get_global_mouse_position() - from.global_position
		if to_pointer.length() > 1.0:
			return to_pointer.normalized()
	return walking if walking != Vector2.ZERO else facing

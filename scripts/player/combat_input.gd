class_name CombatInput
extends Node
## Remembers the last combat button for a moment, so that a press slightly too early
## still counts. Without this, fast fights feel as if buttons were being ignored.
##
## The left mouse button has two attacks: a click is a light one, holding it is a heavy one.
## The light one therefore starts when the button is let go.

const ACTIONS: Array[StringName] = [
	&"attack_light", &"attack_heavy", &"dodge", &"guard", &"switch_weapon", &"spectral",
	&"shape_1", &"shape_2", &"shape_3", &"shape_4", &"shape_5", &"shape_6"]
## One key for each shape of The Avenger.
const SHAPES: Array[StringName] = [&"shape_1", &"shape_2", &"shape_3", &"shape_4", &"shape_5", &"shape_6"]
## Everything that puts another weapon into his hand.
const SWITCHES: Array[StringName] = [&"switch_weapon", &"switch_back",
	&"shape_1", &"shape_2", &"shape_3", &"shape_4", &"shape_5", &"shape_6"]

## How long a press is remembered, in seconds.
@export var remember_time: float = 0.2
## Holding the left mouse button this long, in seconds, starts a heavy attack.
@export var hold_time: float = 0.2

var _action: StringName = &""
var _time_left: float = 0.0
var _from_mouse: bool = false
## The left mouse button is down and has not become an attack yet.
var _choosing: bool = false
var _held_for: float = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_action(&"attack_light"):
		if event.is_pressed():
			_choosing = true
			_held_for = 0.0
		elif _choosing:
			_choosing = false
			_remember(&"attack_light", true)
		return
	for action in ACTIONS:
		if event.is_action_pressed(action):
			var wheel := event as InputEventMouseButton
			if action == &"switch_weapon" and wheel and wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
				_remember(&"switch_back", false)
				continue
			# The power key aims at the pointer, unless the hunter is played with a gamepad.
			_remember(action, event is InputEventMouseButton or (action == &"spectral" and event is InputEventKey))


func _physics_process(delta: float) -> void:
	var held := Input.is_action_pressed(&"attack_light")
	# A heavy attack that is still being held waits until the hunter is ready.
	if not (held and _from_mouse and _action == &"attack_heavy"):
		_time_left -= delta
	if _time_left <= 0.0:
		_action = &""
	if not _choosing:
		return
	if not held:
		_choosing = false # Let go while the game was paused.
		return
	_held_for += delta
	if _held_for >= hold_time:
		_choosing = false
		_remember(&"attack_heavy", true)


func _remember(action: StringName, from_mouse: bool) -> void:
	_action = action
	_time_left = remember_time
	_from_mouse = from_mouse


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

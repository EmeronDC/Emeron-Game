class_name FireBurst
extends Node2D
## Fire that breaks out of the ground, or arrows that fall from the sky. First a circle warns where it
## will be, then it hurts everybody who stands there once. Nobody can block it.

## How long the flame is seen afterwards.
const BURNING := 0.9

@export var attack: AttackData
## Seconds between the warning and the fire. A large circle needs more, so that there is time to get out.
@export var warning_time: float = 0.95
## The colour of the circle that warns, inside and at its edge.
@export var warning_fill: Color = Color(1.0, 0.5, 0.1, 0.3)
@export var warning_edge: Color = Color(1.0, 0.75, 0.3, 0.7)

var _attacker: WeaponAttack
var _time: float = 0.0
var _is_burning: bool = false

@onready var _flame: AnimatedSprite2D = $Flame
@onready var _light: PointLight2D = $Light
@onready var _sound: AudioStreamPlayer = $Sound


## Call after adding it to the level. later: how many seconds it waits before the warning begins.
func begin(attacker: WeaponAttack, place: Vector2, later: float = 0.0) -> void:
	_attacker = attacker
	global_position = place
	_time = -later
	_flame.hide()
	_light.hide()


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if not _is_burning and _time >= warning_time:
		_break_out()
	elif _is_burning:
		var left := 1.0 - (_time - warning_time) / BURNING
		_flame.modulate.a = clampf(left * 2.0, 0.0, 1.0)
		_light.energy = maxf(left, 0.0)
		if left <= 0.0:
			queue_free()


func _break_out() -> void:
	_is_burning = true
	_flame.show()
	_flame.play()
	for flame: AnimatedSprite2D in _flame.get_children(): # A large fire has several.
		flame.play()
	_light.show()
	_sound.play()
	if not is_instance_valid(_attacker):
		return
	for target in _attacker.targets_within(global_position, attack.reach):
		_attacker.report_hit(attack, target, global_position.direction_to(target.global_position))


func _draw() -> void:
	if _time < 0.0 or _is_burning:
		return
	# The circle is flat on the ground, so it is drawn a little lower than wide.
	for size: float in [1.0, _time / warning_time]:
		draw_circle(Vector2.ZERO, attack.reach * size, warning_fill)
	draw_arc(Vector2.ZERO, attack.reach, 0.0, TAU, 32, warning_edge, 1.0)

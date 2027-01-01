class_name HitReaction
extends Node2D
## Everything that shows a fighter was hit: white flash, freeze, push back, sparks, sound.

## How quickly a push back slows down, in pixels per second, each second.
@export var friction: float = 600.0
@export var flash_time: float = 0.12
@export var sprite: CanvasItem

## Add this to the fighter's velocity.
var push: Vector2 = Vector2.ZERO
## Seconds left in which the fighter is interrupted and can't act.
var flinch_left: float = 0.0

var _freeze_left: float = 0.0
var _flash_left: float = 0.0

@onready var _sparks: CPUParticles2D = $Sparks
@onready var _sound: AudioStreamPlayer = $HitSound
@onready var _block_sound: AudioStreamPlayer = $BlockSound
@onready var _parry_sound: AudioStreamPlayer = $ParrySound


func react(attack: AttackData, direction: Vector2) -> void:
	push = direction * attack.knockback
	flinch_left = maxf(flinch_left, attack.flinch_time)
	_flash_left = flash_time
	freeze(attack.hit_stop)
	_sparks.direction = direction
	_sparks.restart()
	_sound.play()


## A blocked hit: a dull sound and a small push. A parried one: a bright clang.
func react_guarded(attack: AttackData, direction: Vector2, parried: bool) -> void:
	_sparks.direction = -direction
	_sparks.restart()
	if parried:
		freeze(0.14)
		_parry_sound.play()
	else:
		push = direction * attack.knockback * 0.4
		freeze(0.05)
		_block_sound.play()


## Stop moving for a moment. Both sides of a hit do this.
func freeze(seconds: float) -> void:
	_freeze_left = maxf(_freeze_left, seconds)


## Call once per physics frame. Returns true while the fighter must hold still.
func advance(delta: float) -> bool:
	_flash_left -= delta
	(sprite.material as ShaderMaterial).set_shader_parameter("amount", 1.0 if _flash_left > 0.0 else 0.0)
	if _freeze_left > 0.0:
		_freeze_left -= delta
		return true
	push = push.move_toward(Vector2.ZERO, friction * delta)
	flinch_left = maxf(flinch_left - delta, 0.0)
	return false

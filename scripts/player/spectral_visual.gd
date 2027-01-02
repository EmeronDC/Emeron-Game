class_name SpectralVisual
extends Node2D
## Shows the crystal's power: glowing eyes, green sparks when the bar is full, and green light around him
## while he releases it.

const RELEASE_LIGHT := 0.55
## How quickly the light fades afterwards, per second.
const FADE := 4.0

@onready var _player: Player = get_parent()
@onready var _power: SpectralPower = $"../Spectral"
@onready var _sparks: CPUParticles2D = $Sparks
@onready var _burst: CPUParticles2D = $Burst
@onready var _light: PointLight2D = $Light
@onready var _eyes: AnimatedSprite2D = $"../Sprite/Eyes"
@onready var _sprite: AnimatedSprite2D = $"../Sprite"
@onready var _sound: AudioStreamPlayer = $Sound
@onready var _shape_sound: AudioStreamPlayer = $ShapeSound


func _ready() -> void:
	_power.released.connect(_on_released)
	_power.unlocked.connect(func() -> void: _burst.restart())
	_player.shape_taken.connect(_on_shape_taken)


func _process(delta: float) -> void:
	var full := _power.is_full() and not _player.health.is_dead()
	_sparks.emitting = full
	var least := 0.45 if full else 0.0
	_light.energy = RELEASE_LIGHT if _is_releasing() else maxf(_light.energy - FADE * delta, least)
	_light.visible = _light.energy > 0.0
	# The eyes only exist for the walking pictures.
	_eyes.visible = _power.is_unlocked and _eyes.sprite_frames.has_animation(_sprite.animation)
	if _eyes.visible:
		_eyes.animation = _sprite.animation
		_eyes.frame = _sprite.frame
	_eyes.modulate.a = 1.0 if full else 0.75


func _is_releasing() -> bool:
	return (_player.state == Player.State.ATTACK and _player.attacker.attack.is_spectral
			and _player.attacker.phase == WeaponAttack.Phase.ACTIVE)


## The Avenger melts into another shape.
func _on_shape_taken(_shape: WeaponData) -> void:
	_light.energy = RELEASE_LIGHT
	_burst.restart()
	_shape_sound.play()


func _on_released(_weapon: WeaponData) -> void:
	_sound.play()
	_burst.restart()

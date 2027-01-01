class_name SpectralVisual
extends Node2D
## Shows the crystal's power: glowing eyes, green sparks when the bar is full, and the wave of the sword.

## The wave is drawn a little longer than it hurts, so that it can fade.
const WAVE_TIME := 0.4
const WAVE_LIGHT := 2.2

var _wave_left: float = 0.0

@onready var _player: Player = get_parent()
@onready var _power: SpectralPower = $"../Spectral"
@onready var _sparks: CPUParticles2D = $Sparks
@onready var _burst: CPUParticles2D = $Burst
@onready var _wave: Sprite2D = $Wave
@onready var _light: PointLight2D = $Light
@onready var _eyes: AnimatedSprite2D = $"../Sprite/Eyes"
@onready var _sprite: AnimatedSprite2D = $"../Sprite"
@onready var _sound: AudioStreamPlayer = $Sound


func _ready() -> void:
	_power.released.connect(_on_released)
	_power.unlocked.connect(func() -> void: _burst.restart())


func _process(delta: float) -> void:
	var full := _power.is_full() and not _player.health.is_dead()
	_sparks.emitting = full
	_wave_left = maxf(_wave_left - delta, 0.0)
	_wave.visible = _wave_left > 0.0
	_wave.frame = clampi(int((1.0 - _wave_left / WAVE_TIME) * _wave.hframes), 0, _wave.hframes - 1)
	_light.energy = maxf(_wave_left / WAVE_TIME * WAVE_LIGHT, 0.45 if full else 0.0)
	_light.visible = _light.energy > 0.0
	# The eyes only exist for the walking pictures.
	_eyes.visible = _power.is_unlocked and _eyes.sprite_frames.has_animation(_sprite.animation)
	if _eyes.visible:
		_eyes.animation = _sprite.animation
		_eyes.frame = _sprite.frame
	_eyes.modulate.a = 1.0 if full else 0.75


func _on_released(weapon: WeaponData) -> void:
	_sound.play()
	if weapon.spectral_attack.all_around:
		await get_tree().create_timer(weapon.spectral_attack.windup, false).timeout
		_wave_left = WAVE_TIME
	else:
		_burst.restart()

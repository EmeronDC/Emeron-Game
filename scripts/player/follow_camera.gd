class_name FollowCamera
extends Camera2D
## Follows its parent smoothly while staying on whole pixels.
##
## Godot's built-in smoothing is switched off on purpose. It rounds the camera and
## the player separately, which makes the player shake by one pixel. Here the camera
## is always "player position minus a whole number of pixels", so they move together.

## How quickly the camera catches up. Higher is tighter. 0 locks it to the player.
@export_range(0.0, 30.0, 0.5) var follow_speed: float = 8.0

var _smooth_position: Vector2
var _shake: float = 0.0
var _pixel_lag: Vector2 # How far the camera trails behind, in whole pixels.

@onready var _target: Node2D = get_parent()


func _ready() -> void:
	jump_to_target()


func _physics_process(delta: float) -> void:
	var goal := _target.global_position
	if follow_speed <= 0.0:
		_smooth_position = goal
	else:
		_smooth_position = _smooth_position.lerp(goal, 1.0 - exp(-follow_speed * delta))

	var lag := goal - _smooth_position
	_pixel_lag.x = _steady_round(lag.x, _pixel_lag.x)
	_pixel_lag.y = _steady_round(lag.y, _pixel_lag.y)
	global_position = goal.round() - _pixel_lag
	_update_shake(delta)


## Shake the picture, for example when a hit lands. Strength is in pixels.
func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


## Shake whenever this fighter lands a hit or is blocked. A stronger hit shakes more.
func shake_with(fighter: WeaponAttack) -> void:
	fighter.hit_landed.connect(func(attack: AttackData) -> void: shake(attack.hit_stop * 25.0))
	fighter.defended.connect(func(result: Hurtbox.Result, _guard: Guard) -> void:
		shake(3.0 if result == Hurtbox.Result.PARRIED else 1.0))


func _update_shake(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, 14.0 * delta)
	offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()


## Rounds to a whole pixel, but keeps the current one until the value has clearly
## moved on. This stops a value like 10.5 from flickering between 10 and 11.
func _steady_round(value: float, current: float) -> float:
	return roundf(value) if absf(value - current) > 0.75 else current


## Move to the target at once, for example after a teleport or a level change.
func jump_to_target() -> void:
	_smooth_position = _target.global_position
	_pixel_lag = Vector2.ZERO
	global_position = _smooth_position.round()


## Stop the camera from showing anything outside this area (in pixels).
func set_limits(area: Rect2i) -> void:
	limit_left = area.position.x
	limit_top = area.position.y
	limit_right = area.end.x
	limit_bottom = area.end.y

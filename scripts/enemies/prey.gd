class_name Prey
extends Enemy
## An animal that never attacks. It stands still until the hunter is close or hits it,
## then runs away. It stays in its part of the forest, so that it can always be found.

## How long it runs after being startled, in seconds.
@export var run_time: float = 1.6
## How far from its first place it may run, in pixels.
@export var range_from_home: float = 130.0

var _run_left: float = 0.0
var _look_left: float = 0.0

@onready var _home: Vector2 = global_position


func _ready() -> void:
	super()
	_hurtbox.struck.connect(func(_attack: AttackData, _direction: Vector2, _result: Hurtbox.Result) -> void:
		_run_left = run_time * 1.5)


func _think(delta: float) -> Vector2:
	if target == null:
		return Vector2.ZERO
	var away := global_position - target.global_position
	if away.length() <= data.sight_distance and not target.health.is_dead():
		_run_left = maxf(_run_left, run_time)
	_run_left -= delta
	if _run_left <= 0.0:
		state = State.WAIT
		_look_around(delta)
		return Vector2.ZERO

	state = State.CHASE # The walking pictures.
	var direction := away.normalized()
	var to_home := _home - global_position
	# Near the border of its area it turns aside, but never straight back at the hunter.
	if to_home.length() > range_from_home:
		var side := direction.orthogonal()
		direction = (side if side.dot(to_home) > 0.0 else -side) + to_home.normalized() * 0.5
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		direction = direction.rotated(PI / 2.0 * _sidestep_side)
	facing = direction.normalized()
	return facing * data.move_speed


func _look_around(delta: float) -> void:
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = randf_range(1.5, 4.0)
		facing = [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN].pick_random()

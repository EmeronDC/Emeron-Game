class_name HomingArrow
extends Arrow
## An arrow of green light. It rises into the air, turns around and finds its enemy by itself.
## It flies above walls and above everybody else.

## It rises for this long before it starts to turn, in seconds.
const RISE_TIME := 0.16
## How quickly it turns, in radians per second. It turns faster the longer it flies, so it always arrives.
const TURN := 4.0
const TURN_MORE := 16.0
const HIT_DISTANCE := 7.0
const LONGEST_FLIGHT := 3.0
## Without an enemy it goes out in the air.
const LOST_FLIGHT := 0.7
## The shadow lies further below while the arrow is high.
const HIGH_SHADOW := 30.0

## The enemy it is after. Null when nobody is there.
var prey: Hurtbox

var _age: float = 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(_shooter) or _age > LONGEST_FLIGHT:
		queue_free()
		return
	if not _is_alive(prey):
		prey = _next_prey()
	if prey == null and _age > LOST_FLIGHT:
		queue_free()
		return
	var step := _attack.arrow_speed * delta
	var height := 1.0
	if prey:
		var way := prey.global_position - _position
		if way.length() <= maxf(HIT_DISTANCE, step):
			_shooter.report_hit(_attack, prey, _direction)
			queue_free()
			return
		if _age > RISE_TIME:
			var turn := (TURN + TURN_MORE * (_age - RISE_TIME)) * delta
			_direction = _direction.rotated(clampf(_direction.angle_to(way), -turn, turn))
		height = clampf(way.length() / 90.0, 0.0, 1.0)
	_position += _direction * step
	global_position = _position.round()
	show()
	_turn_picture()
	_shadow.position.y = 9.0 + HIGH_SHADOW * height * minf(_age / RISE_TIME, 1.0)


func _is_alive(target: Variant) -> bool:
	return is_instance_valid(target) and (target as Hurtbox).is_inside_tree() and (target as Hurtbox).monitorable \
			and not (target as Hurtbox).invincible and (target as Hurtbox).collision_layer != 0


## Its enemy fell before it arrived.
func _next_prey() -> Hurtbox:
	var others := _shooter.targets_within(_position, _attack.arrow_range)
	return others[0] if not others.is_empty() else null

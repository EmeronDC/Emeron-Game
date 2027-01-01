class_name RoamingAlly
extends Ally
## A friend with his own way through the map. He does not follow the hunter, but he fights every
## soldier on his way who attacks somebody.

## The places he walks to, one after the other, and then from the start again.
@export var route: PackedVector2Array = []
## Off: at the end of his way he is gone.
@export var starts_again: bool = true

var _next: int = 0


## Nobody has to wait for him.
func rejoin() -> void:
	pass


## Comes from this place, helps, and goes back to it.
func come_to_help(from: Vector2, fight: Vector2) -> void:
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	global_position = from
	foe = null
	route = [fight, from]
	starts_again = false
	_next = 0
	_get_up()
	health.restore()


func _keep_up() -> void:
	pass


func _find_foe() -> CharacterBody2D:
	var best: Enemy = null
	for monster: Enemy in get_tree().get_nodes_in_group(Glossary.MONSTERS):
		if (monster.target and monster.state != State.WAIT and _can_fight(monster)
				and _distance_to(monster) < GUARD_DISTANCE
				and (best == null or _distance_to(monster) < _distance_to(best))):
			best = monster
	return best


func _follow(delta: float) -> Vector2:
	_is_following = _next < route.size()
	if not _is_following:
		return Vector2.ZERO
	var way := route[_next] + _offset() - global_position
	if way.length() < 8.0:
		_next += 1
		if _next >= route.size() and starts_again:
			_next = 0
		elif _next >= route.size():
			_leave.call_deferred() # Not in the middle of a step.
		return Vector2.ZERO
	facing = way.normalized()
	var direction := facing
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		direction = direction.rotated(PI / 2.0 * _sidestep_side)
	# On patrol he takes his time. Somebody who comes to help runs.
	return direction * data.move_speed * (0.5 if starts_again else 1.0)


## Beside the others, not in the same spot.
func _offset() -> Vector2:
	return place


func _leave() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED

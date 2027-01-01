class_name Ally
extends Enemy
## A friend who fights beside the hunter. He walks and strikes like an enemy does, but against the
## king's soldiers. He can't die: when he is beaten, he goes down for a while and gets up again.

const GROUP := &"ally"
## He attacks soldiers this close to the hunter, in pixels. He never runs ahead alone.
const GUARD_DISTANCE := 190.0
## Further away than this he catches up, out of sight.
const LOST_DISTANCE := 330.0
const DOWN_TIME := 7.0
## The share of his health that he has after getting up.
const NEW_HEALTH := 0.6

## His place behind the hunter: how far back, and how far to the side.
@export var place: Vector2 = Vector2(26, 14)

## The hunter. The main scene sets this.
var leader: Player

var _down_left: float = 0.0
## Where the hunter was going last.
var _leader_way: Vector2 = Vector2.RIGHT
var _is_following: bool = false


func _ready() -> void:
	super()
	remove_from_group(Glossary.MONSTERS)
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_down_left -= delta
		if _down_left <= 0.0:
			_get_up()
	super(delta)


## Joins the hunter again, in good health.
func rejoin() -> void:
	attacker.cancel()
	foe = null
	global_position = leader.global_position + _offset()
	_get_up()
	health.restore()


func _think(delta: float) -> Vector2:
	if leader == null:
		return Vector2.ZERO
	if leader.velocity.length() > 20.0:
		_leader_way = leader.velocity.normalized()
	_keep_up()
	var walk := super(delta)
	if state == State.WAIT:
		return _follow(delta) if foe == null else Vector2.ZERO
	return walk


## A friend who got lost is beside the hunter again.
func _keep_up() -> void:
	if state != State.ATTACK and global_position.distance_to(leader.global_position) > LOST_DISTANCE:
		global_position = leader.global_position + _offset()


## The nearest soldier who is after the hunter.
func _find_foe() -> CharacterBody2D:
	var best: Enemy = null
	if leader == null or leader.health.is_dead():
		return null
	for monster: Enemy in get_tree().get_nodes_in_group(Glossary.MONSTERS):
		if (monster.target and _can_fight(monster)
				and monster.global_position.distance_to(leader.global_position) < GUARD_DISTANCE
				and (best == null or _distance_to(monster) < _distance_to(best))):
			best = monster
	return best


func _distance_to(monster: Enemy) -> float:
	return global_position.distance_to(monster.global_position)


func _offset() -> Vector2:
	return -_leader_way * place.x + _leader_way.orthogonal() * place.y


func _follow(delta: float) -> Vector2:
	var way := leader.global_position + _offset() - global_position
	# He starts walking a little later than he stops, so that he does not tremble on the spot.
	_is_following = way.length() > (5.0 if _is_following else 18.0)
	if not _is_following:
		return Vector2.ZERO
	facing = way.normalized()
	var direction := facing
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		direction = direction.rotated(PI / 2.0 * _sidestep_side)
	return direction * data.move_speed * (1.25 if way.length() > 60.0 else 1.0)


func _check_if_stuck(wanted: Vector2) -> void:
	if wanted != Vector2.ZERO and get_real_velocity().length() < data.move_speed * 0.3:
		_sidestep_side = -_sidestep_side
		_sidestep_left = SIDESTEP_TIME


func _update_sprite(walking: bool) -> void:
	super(walking or (state == State.WAIT and _is_following))


func _on_died() -> void:
	attacker.cancel()
	state = State.DEAD
	_down_left = DOWN_TIME
	_hurtbox.invincible = true
	_bar.hide()
	_stagger_bar.hide()
	_stun_visual.hide()
	_sprite.rotation = PI / 2.0


func _get_up() -> void:
	if state == State.DEAD:
		health.restore()
		health.take_damage(health.maximum * (1.0 - NEW_HEALTH))
	state = State.WAIT
	_hurtbox.invincible = false
	_bar.show()
	_stagger_bar.show()
	_sprite.rotation = 0.0

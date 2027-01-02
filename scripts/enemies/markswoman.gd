class_name Markswoman
extends General
## General Quill. Her bow reaches everybody, but she can't bear it when somebody is close:
## - Whoever gets close is struck with the bow. Then she leaps away. A parry stops that, and she is open.
## - An arrow that is parried flies back to her. It breaks off her row, and she stumbles.
## - From time to time she draws the bow all the way. Nobody can parry that arrow, but it doesn't go through stone.
##   Afterwards she is open.
## - From the second phase on, some of her arrows are thrown back by the walls.
## - The less health she has left, the shorter all her pauses are, and the more often she does everything.
## - In the second phase, she lands with three arrows on the string.
## - In the last phase, every leap ends with arrows in all directions, and she draws the bow twice.

## Closer than this is too close for her.
const CLOSE := 36.0
const LEAP_TIME := 0.42
const LEAP_SPEED := 300.0
## How high the leap is, in pixels. This is only the picture.
const LEAP_HEIGHT := 16.0
## Seconds from one leap to the next. Until then the hunter can stay close to her.
const LEAP_EVERY := 2.8
## A leap passes the hunter at this distance, as long as there is another way.
const LEAP_ROOM := 24.0
const HEAVY_EVERY := 9.0
## How long she stumbles when her own arrow hits her, in seconds.
const STUMBLE := 0.9
## The name of the arrow that flies back, so that she knows it again.
const RETURNED := "returned"

## All her times are multiplied by this when she is nearly dead. At full health it is 1.
const LAST_HURRY := 0.5

## The blow with the bow.
@export var strike: AttackData
## The arrow that only stone can stop.
@export var heavy: AttackData
## The arrows in all directions after a leap in the last phase.
@export var ring: AttackData
## The arrows after a leap in the second phase.
@export var landing: AttackData
## What a parried arrow does to her.
@export var returned: AttackData

var _leap_left: float = 0.0
var _leap_way: Vector2
var _since_leap: float = LEAP_EVERY
var _since_heavy: float = 0.0
var _has_drawn_again: bool = false
## He has just got the better of her. Next time she leaps away without a blow.
var _wants_away: bool = false
var _calm_pause: float
var _calm_tired: float
var _calm_call: float


func _ready() -> void:
	super()
	_calm_pause = data.attack_pause
	_calm_tired = tired_time
	_calm_call = call_every


## 1 at full health, and less and less until LAST_HURRY.
func hurry() -> float:
	return lerpf(LAST_HURRY, 1.0, clampf(health.value / health.maximum, 0.0, 1.0))


func _on_health_changed(value: float, maximum: float) -> void:
	super(value, maximum)
	data.attack_pause = _calm_pause * hurry()
	tired_time = _calm_tired * hurry()
	call_every = _calm_call * hurry()


func _think(delta: float) -> Vector2:
	_since_leap += delta
	_since_heavy += delta
	if _leap_left > 0.0:
		_leap_left -= delta
		if _leap_left <= 0.0:
			_land()
			return Vector2.ZERO
		return _leap_way * LEAP_SPEED
	if state == State.CHASE and _pause_left <= 0.0 and _tired_left <= 0.0 and not is_gathering() and _can_fight(foe):
		facing = global_position.direction_to(foe.global_position)
		if _is_foe_close():
			if _wants_away:
				_leap()
			if _leap_left <= 0.0:
				_start_attack(strike)
			return Vector2.ZERO
		if _since_heavy >= HEAVY_EVERY * hurry() and _has_clear_shot():
			_start_attack(heavy)
			return Vector2.ZERO
	return super(delta)


func _is_foe_close() -> bool:
	return _can_fight(foe) and global_position.distance_to(foe.global_position) < CLOSE


func _start_attack(attack: AttackData) -> void:
	super(attack)
	if attack in [strike, heavy, ring, landing]:
		_next_in_row = row.size() # These stand alone.
	if attack == heavy:
		_since_heavy = 0.0


func _on_attack_finished() -> void:
	var attack := attacker.attack
	if attack in [strike, ring, landing]:
		state = State.CHASE
		_pause_left = data.attack_pause
		if attack == strike:
			_leap()
		return
	if attack == heavy and phase == 3 and not _has_drawn_again and _can_fight(foe):
		_has_drawn_again = true
		facing = global_position.direction_to(foe.global_position)
		_start_attack(heavy)
		return
	_has_drawn_again = false
	if _next_in_row < row.size() and _is_foe_close():
		facing = global_position.direction_to(foe.global_position)
		_start_attack(strike)
		return
	super()


## Away from him. With her back to the wall, she leaps over his head.
func _leap() -> void:
	if _since_leap < LEAP_EVERY * hurry() or not _can_fight(foe):
		return
	var way := _way_out(false)
	if way == Vector2.ZERO:
		way = _way_out(true)
	if way == Vector2.ZERO:
		return
	_leap_way = way
	_wants_away = false
	_leap_left = LEAP_TIME
	_since_leap = 0.0
	_set_in_air(true)


## The direction with the most room behind it. Zero when there is none.
func _way_out(over_him: bool) -> Vector2:
	var best := Vector2.ZERO
	var most := 0.0
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		var goal := global_position + way * LEAP_SPEED * LEAP_TIME
		var nearest := Geometry2D.get_closest_point_to_segment(foe.global_position, global_position + way * 8.0, goal)
		var is_past := nearest.distance_to(foe.global_position) > minf(LEAP_ROOM, _gap())
		var distance := goal.distance_to(foe.global_position)
		if distance > most and (is_past or over_him) and _is_way_free(goal):
			best = way
			most = distance
	return best


func _gap() -> float:
	return global_position.distance_to(foe.global_position)


func _is_way_free(goal: Vector2) -> bool:
	var up := Vector2(0, -3)
	var ray := PhysicsRayQueryParameters2D.create(global_position + up, goal + up, WeaponAttack.WALLS)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## Nothing touches her up there, and she touches nobody. Only walls still stop her.
func _set_in_air(in_air: bool) -> void:
	_hurtbox.invincible = in_air
	collision_layer = 0 if in_air else 4
	set_collision_mask_value(2, not in_air)


func _land() -> void:
	_leap_left = 0.0
	_set_in_air(false)
	if not _can_fight(foe):
		return
	facing = global_position.direction_to(foe.global_position)
	if phase == 3:
		_start_attack(ring)
	elif phase == 2 and _has_clear_shot():
		_start_attack(landing)


## She has nothing that could stop a sword.
func _judge(_attack: AttackData, _direction: Vector2) -> Hurtbox.Result:
	return Hurtbox.Result.HIT


func _on_defended(result: Hurtbox.Result, guard: Guard) -> void:
	if attacker.attack == strike and attacker.phase == WeaponAttack.Phase.ACTIVE:
		_wants_away = result == Hurtbox.Result.PARRIED
		super(result, guard)
	elif result == Hurtbox.Result.PARRIED and foe is Player:
		_send_back.call_deferred(foe as Player)


func _send_back(hunter: Player) -> void:
	if state == State.DEAD:
		return
	var arrow: Arrow = (load(WeaponAttack.ARROW_SCENE) as PackedScene).instantiate()
	get_parent().add_child(arrow)
	var from := hunter.attacker.global_position
	arrow.launch(hunter.attacker, returned, from, from.direction_to(attacker.global_position))


func _on_struck(attack: AttackData, direction: Vector2, result: Hurtbox.Result) -> void:
	if attack.resource_name == RETURNED and state != State.STUNNED:
		_interrupt()
		_next_in_row = row.size()
		_reaction.flinch_left = STUMBLE
		_wants_away = true
	super(attack, direction, result)


func _begin_phase() -> void:
	if state == State.DEAD:
		return
	_leap_left = 0.0
	_set_in_air(false)
	_has_drawn_again = false
	super()
	_since_heavy = HEAVY_EVERY * hurry() - 4.0
	_since_call = 0.0


func _on_stunned() -> void:
	_leap_left = 0.0
	_set_in_air(false)
	super()


func _update_sprite(walking: bool) -> void:
	super(walking)
	if _leap_left > 0.0:
		_sprite.global_position.y -= roundf(sin(PI * _leap_left / LEAP_TIME) * LEAP_HEIGHT)

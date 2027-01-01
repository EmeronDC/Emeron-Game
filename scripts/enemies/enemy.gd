class_name Enemy
extends CharacterBody2D
## An enemy: waits, chases, warns, strikes or shoots, then leaves an opening.
## Shieldbearer, Assassin, Captain and Ally add their own skills to this.

signal died

enum State { WAIT, CHASE, ATTACK, STUNNED, DEAD }

## How long a sidestep around an obstacle lasts, in seconds.
const SIDESTEP_TIME := 0.35
## An archer follows the hunter with his bow for this share of the warning. Then the line stays.
const AIM_SHARE := 0.75
## How often it looks again for the nearest opponent, in seconds.
const CHOOSE_TIME := 0.8
## Next to his friends, the hunter still draws most of the attention: he counts as this much closer.
const HUNTER_PULL := 0.7

@export var data: EnemyData
## Animals roll onto their back when they die. People fall sideways.
@export var falls_on_back: bool = false

var state: State = State.WAIT
## The hunter it is after. The main scene sets this. Null means that it leaves everybody alone.
var target: Player
## It knows where the hunter is from the start, and it never gives up.
var hunts: bool = false
## Whom it fights right now: the hunter, or one of his friends.
var foe: CharacterBody2D
var facing: Vector2 = Vector2.DOWN

var _pause_left: float = 0.0
var _sidestep_left: float = 0.0
var _sidestep_side: float = 1.0
var _choose_left: float = 0.0

@onready var health: Health = $Health
@onready var attacker: WeaponAttack = $Attacker
@onready var stagger: Stagger = $Stagger
@onready var _reaction: HitReaction = $Reaction
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _bar: StatBar = $HealthBar
@onready var _stagger_bar: StatBar = $StaggerBar
@onready var _stun_visual: StunVisual = $StunVisual
@onready var _stun_sound: AudioStreamPlayer = $StunSound
@onready var _warning_sound: AudioStreamPlayer = $WarningSound


func _ready() -> void:
	add_to_group(Glossary.MONSTERS)
	health.maximum = data.max_health
	health.value = data.max_health
	health.changed.connect(_bar.show_value)
	health.died.connect(_on_died)
	stagger.maximum = data.stagger_limit
	stagger.stun_time = data.stun_time
	stagger.changed.connect(_stagger_bar.show_value)
	stagger.stunned.connect(_on_stunned)
	stagger.recovered.connect(_on_recovered)
	_hurtbox.struck.connect(_on_struck)
	attacker.defended.connect(_on_defended)
	attacker.finished.connect(_on_attack_finished)
	attacker.hit_landed.connect(func(attack: AttackData) -> void: _reaction.freeze(attack.hit_stop))


func _physics_process(delta: float) -> void:
	if _reaction.advance(delta):
		return # Frozen for a moment by a hit.

	var walk_velocity := Vector2.ZERO
	if state != State.DEAD:
		stagger.advance(delta)
	if state != State.DEAD and state != State.STUNNED and _reaction.flinch_left <= 0.0:
		_pause_left -= delta
		walk_velocity = _think(delta)

	velocity = walk_velocity + _reaction.push
	move_and_slide()
	_check_if_stuck(walk_velocity)
	_update_sprite(walk_velocity != Vector2.ZERO and state == State.CHASE)


## Decides what to do and returns how to move this frame.
func _think(delta: float) -> Vector2:
	_choose_left -= delta
	if _choose_left <= 0.0 or not _can_fight(foe):
		_choose_left = CHOOSE_TIME
		foe = _find_foe()
	if state == State.ATTACK:
		var lunging := attacker.phase == WeaponAttack.Phase.ACTIVE
		var forward := attacker.direction * attacker.attack.lunge_speed if lunging else Vector2.ZERO
		if attacker.attack.is_ranged() and foe and attacker.phase == WeaponAttack.Phase.WINDUP \
				and attacker.progress() < AIM_SHARE:
			facing = global_position.direction_to(foe.global_position)
			attacker.direction = facing
		attacker.advance(delta)
		return forward

	if foe == null:
		state = State.WAIT
		return Vector2.ZERO

	var to_target := foe.global_position - global_position
	var distance := to_target.length()
	if state == State.WAIT:
		if hunts or distance <= data.sight_distance:
			state = State.CHASE
		return Vector2.ZERO
	if distance > data.lose_distance and not hunts:
		state = State.WAIT
		return Vector2.ZERO

	facing = to_target.normalized()
	if _pause_left <= 0.0:
		for attack in data.attacks:
			if (distance >= attack.min_distance and distance <= attack.max_distance
					and (not attack.is_ranged() or _has_clear_shot())):
				_start_attack(attack)
				return Vector2.ZERO
	return _walk(distance, delta)


## The nearest opponent.
func _find_foe() -> CharacterBody2D:
	if target == null:
		return null
	var best: CharacterBody2D = target if _can_fight(target) else null
	var least := global_position.distance_to(target.global_position) * HUNTER_PULL if best else INF
	for ally: CharacterBody2D in get_tree().get_nodes_in_group(Ally.GROUP):
		var distance := global_position.distance_to(ally.global_position)
		if distance < least and _can_fight(ally):
			best = ally
			least = distance
	return best


## The opponent may be gone from the game, so it is checked before anything else.
func _can_fight(fighter: Variant) -> bool:
	return (is_instance_valid(fighter) and fighter.is_visible_in_tree()
			and not (fighter.get_node("Health") as Health).is_dead())


## How to move between two attacks.
func _walk(distance: float, delta: float) -> Vector2:
	var way := facing
	if distance < data.retreat_distance:
		way = -facing
	elif distance <= data.stop_distance and (data.stop_distance < 60.0 or _has_clear_shot()):
		return Vector2.ZERO # Close enough. It does not push against the hunter.
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		way = way.rotated(PI / 2.0 * _sidestep_side)
	return way * data.move_speed


## Nothing solid stands between it and the hunter.
func _has_clear_shot() -> bool:
	var up := Vector2(0, -3)
	var ray := PhysicsRayQueryParameters2D.create(global_position + up, foe.global_position + up, WeaponAttack.WALLS)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## Walks around small things like a tree trunk. If one side does not work, the next
## try goes to the other side. Long walls would need real path finding.
func _check_if_stuck(wanted: Vector2) -> void:
	if state != State.CHASE or wanted == Vector2.ZERO:
		return
	if get_real_velocity().length() < data.move_speed * 0.3:
		_sidestep_side = -_sidestep_side
		_sidestep_left = SIDESTEP_TIME


func _start_attack(attack: AttackData) -> void:
	# The direction is fixed from here on. That is what makes sidestepping work.
	state = State.ATTACK
	attacker.start(attack, facing)
	_warning_sound.play()


func _on_attack_finished() -> void:
	state = State.CHASE
	_pause_left = data.attack_pause


## The hunter blocked or parried this enemy's attack.
func _on_defended(result: Hurtbox.Result, guard: Guard) -> void:
	if attacker.attack.is_ranged():
		return # He stands too far away to feel it.
	if result == Hurtbox.Result.BLOCKED:
		_reaction.freeze(0.05)
		if guard: # A shieldbearer has none.
			stagger.add(guard.block_stagger)
		return
	_interrupt()
	_reaction.freeze(0.14)
	_reaction.flinch_left = guard.parry_opening
	# Only a small step back, so that he stays within reach of a counter-attack.
	_reaction.push = -facing * 50.0
	stagger.add(guard.parry_stagger)


func _interrupt() -> void:
	attacker.cancel()
	if state == State.ATTACK:
		state = State.CHASE


func _on_stunned() -> void:
	attacker.cancel()
	state = State.STUNNED
	_stun_visual.show()
	_stun_sound.play()


func _on_recovered() -> void:
	state = State.CHASE
	_pause_left = data.attack_pause
	_stun_visual.hide()


func _on_struck(attack: AttackData, direction: Vector2, result: Hurtbox.Result) -> void:
	if result == Hurtbox.Result.BLOCKED:
		_reaction.react_guarded(attack, direction, false)
		if state == State.WAIT:
			state = State.CHASE
		return
	_reaction.react(attack, direction)
	if state == State.WAIT:
		state = State.CHASE
	if attack.flinch_time > 0.0:
		_interrupt()
	var extra := stagger.stun_damage if stagger.is_stunned() else 1.0
	health.take_damage(attack.damage * extra)
	if state != State.DEAD:
		stagger.add(attack.stagger)


func _on_died() -> void:
	attacker.cancel()
	state = State.DEAD
	_hurtbox.invincible = true
	_bar.hide()
	_stagger_bar.hide()
	_stun_visual.hide()
	# Stop blocking the way. Walls still stop the body while it is pushed back.
	collision_layer = 0
	if falls_on_back:
		_sprite.flip_v = true
	else:
		_sprite.rotation = PI / 2.0
	died.emit()
	create_tween().tween_property(_sprite, "modulate:a", 0.0, 0.8).set_delay(1.2)


## Stops fighting, for a scene in the story.
func stand_down() -> void:
	attacker.cancel()
	target = null
	foe = null
	state = State.WAIT
	_hurtbox.invincible = true
	_bar.hide()
	_stagger_bar.hide()
	_stun_visual.hide()


func face(place: Vector2) -> void:
	facing = global_position.direction_to(place)


func _update_sprite(walking: bool) -> void:
	_sprite.global_position = global_position.round()
	# A yellow tint means: open, strike now.
	_sprite.self_modulate = Color(1.0, 0.9, 0.45) if _is_open() and state != State.DEAD else Color.WHITE
	if state == State.ATTACK and attacker.attack.drawings and _sprite is FighterSprite:
		(_sprite as FighterSprite).show_attack(attacker, false, _attack_drawings())
		return
	var side := "down" if facing.y > 0.0 else "up"
	if absf(facing.x) >= absf(facing.y) * 0.6:
		side = "right" if facing.x > 0.0 else "left"
	var title := "%s_%s" % ["walk" if walking else "idle", side]
	if _sprite is FighterSprite:
		(_sprite as FighterSprite).show_plain(title)
	else:
		_sprite.play(title)


func _attack_drawings() -> ActionDrawings:
	return attacker.attack.drawings


## Stunned, or open after a parry.
func is_helpless() -> bool:
	return state == State.STUNNED or _reaction.flinch_left > 0.0


## Whether it can't defend itself right now.
func _is_open() -> bool:
	return state == State.STUNNED or _reaction.flinch_left > 0.0

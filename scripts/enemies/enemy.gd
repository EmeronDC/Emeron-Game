class_name Enemy
extends CharacterBody2D
## A melee enemy: waits, chases, warns, strikes, then leaves an opening.

signal died

enum State { WAIT, CHASE, ATTACK, DEAD }

## How long a sidestep around an obstacle lasts, in seconds.
const SIDESTEP_TIME := 0.35

@export var data: EnemyData

var state: State = State.WAIT
## Who to fight. The main scene sets this.
var target: Player
var facing: Vector2 = Vector2.DOWN

var _pause_left: float = 0.0
var _sidestep_left: float = 0.0
var _sidestep_side: float = 1.0

@onready var health: Health = $Health
@onready var melee: MeleeAttack = $Melee
@onready var _reaction: HitReaction = $Reaction
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _bar: StatBar = $HealthBar
@onready var _warning_sound: AudioStreamPlayer = $WarningSound


func _ready() -> void:
	health.maximum = data.max_health
	health.value = data.max_health
	health.changed.connect(_bar.show_value)
	health.died.connect(_on_died)
	_hurtbox.struck.connect(_on_struck)
	melee.finished.connect(_on_attack_finished)
	melee.hit_landed.connect(func(attack: AttackData) -> void: _reaction.freeze(attack.hit_stop))


func _physics_process(delta: float) -> void:
	if _reaction.advance(delta):
		return # Frozen for a moment by a hit.

	var walk_velocity := Vector2.ZERO
	if state != State.DEAD and _reaction.flinch_left <= 0.0:
		_pause_left -= delta
		walk_velocity = _think(delta)

	velocity = walk_velocity + _reaction.push
	move_and_slide()
	_check_if_stuck(walk_velocity)
	_update_sprite(walk_velocity != Vector2.ZERO and state == State.CHASE)


## Decides what to do and returns how to move this frame.
func _think(delta: float) -> Vector2:
	if state == State.ATTACK:
		var lunging := melee.phase == MeleeAttack.Phase.ACTIVE
		var forward := melee.direction * melee.attack.lunge_speed if lunging else Vector2.ZERO
		melee.advance(delta)
		return forward

	if target == null or target.health.is_dead():
		state = State.WAIT
		return Vector2.ZERO

	var to_target := target.global_position - global_position
	var distance := to_target.length()
	if state == State.WAIT:
		if distance <= data.sight_distance:
			state = State.CHASE
		return Vector2.ZERO
	if distance > data.lose_distance:
		state = State.WAIT
		return Vector2.ZERO

	facing = to_target.normalized()
	if _pause_left <= 0.0:
		for attack in data.attacks:
			if distance >= attack.min_distance and distance <= attack.max_distance:
				_start_attack(attack)
				return Vector2.ZERO
	# Close enough to touch: stand still instead of pushing against the hunter.
	if distance <= 20.0:
		return Vector2.ZERO
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		return facing.rotated(PI / 2.0 * _sidestep_side) * data.move_speed
	return facing * data.move_speed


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
	melee.start(attack, facing)
	_warning_sound.play()


func _on_attack_finished() -> void:
	state = State.CHASE
	_pause_left = data.attack_pause


func _on_struck(attack: AttackData, direction: Vector2) -> void:
	_reaction.react(attack, direction)
	if state == State.WAIT:
		state = State.CHASE
	if attack.flinch_time > 0.0 and state == State.ATTACK:
		melee.cancel()
		state = State.CHASE
	health.take_damage(attack.damage)


func _on_died() -> void:
	melee.cancel()
	state = State.DEAD
	_hurtbox.invincible = true
	_bar.hide()
	# Stop blocking the way. Walls still stop the body while it is pushed back.
	collision_layer = 0
	_sprite.rotation = PI / 2.0
	died.emit()
	create_tween().tween_property(_sprite, "modulate:a", 0.0, 0.8).set_delay(1.2)


func _update_sprite(walking: bool) -> void:
	_sprite.global_position = global_position.round()
	var side := "down" if facing.y > 0.0 else "up"
	if absf(facing.x) >= absf(facing.y) * 0.6:
		side = "right" if facing.x > 0.0 else "left"
	_sprite.play("%s_%s" % ["walk" if walking else "idle", side])

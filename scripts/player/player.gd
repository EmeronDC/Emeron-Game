class_name Player
extends CharacterBody2D
## The hunter: walking, attacking, dodging, being hit and dying.
##
## Only one of the states below is active at a time. The details live in child nodes:
## Health, Stamina, Melee (the sword swing), Reaction (being hit) and CombatInput.

signal died

enum State { FREE, ATTACK, DODGE, DEAD }

# Numbers of the physics layers, as named in the project settings.
const PLAYER_LAYER := 2
const ENEMY_LAYER := 3

## Walking speed in pixels per second. One tile is 16 pixels.
@export var move_speed: float = 90.0
@export var weapon: WeaponData

@export_group("Dodge")
@export var dodge_speed: float = 230.0
@export var dodge_time: float = 0.28
## Nothing can hurt the hunter during this first part of the dodge.
@export var dodge_invincible_time: float = 0.22
@export var dodge_stamina: float = 22.0

@export_group("Being hit")
## Seconds of safety after being hit, so that one mistake is not two hits.
@export var safe_time_after_hit: float = 0.5

var state: State = State.FREE
## The last direction walked or attacked in.
var facing: Vector2 = Vector2.DOWN

var _last_direction: Vector2 = Vector2.ZERO
var _dodge_direction: Vector2 = Vector2.ZERO
var _dodge_elapsed: float = 0.0
var _safe_left: float = 0.0

@onready var health: Health = $Health
@onready var stamina: Stamina = $Stamina
@onready var melee: MeleeAttack = $Melee
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var _reaction: HitReaction = $Reaction
@onready var _input: CombatInput = $CombatInput
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _dodge_sound: AudioStreamPlayer = $DodgeSound


func _ready() -> void:
	hurtbox.struck.connect(_on_struck)
	health.died.connect(_on_died)
	melee.finished.connect(_on_attack_finished)
	melee.hit_landed.connect(func(attack: AttackData) -> void: _reaction.freeze(attack.hit_stop))


func _physics_process(delta: float) -> void:
	if _reaction.advance(delta):
		return # Frozen for a moment by a hit.
	_safe_left -= delta

	var direction := Vector2.ZERO
	if state != State.DEAD and _reaction.flinch_left <= 0.0:
		direction = _read_direction()
		_start_waiting_action(direction)

	var walk_velocity := Vector2.ZERO
	match state:
		State.FREE:
			_align_diagonal_start(direction)
			# direction always has length 1 (or 0), so diagonals are not faster.
			walk_velocity = direction * move_speed
			if direction != Vector2.ZERO:
				facing = direction
		State.ATTACK:
			walk_velocity = direction * move_speed * melee.attack.move_factor
			if melee.phase == MeleeAttack.Phase.ACTIVE:
				walk_velocity += melee.direction * melee.attack.lunge_speed
			melee.advance(delta)
		State.DODGE:
			walk_velocity = _dodge_direction * dodge_speed
			_dodge_elapsed += delta
			if _dodge_elapsed >= dodge_time:
				_end_dodge()

	velocity = walk_velocity + _reaction.push
	move_and_slide()

	stamina.busy = state == State.ATTACK or state == State.DODGE
	hurtbox.invincible = (state == State.DEAD or _safe_left > 0.0
			or (state == State.DODGE and _dodge_elapsed < dodge_invincible_time))
	_update_sprite(direction)


## Begins the attack or dodge the player asked for, if the hunter is able to.
func _start_waiting_action(walking: Vector2) -> void:
	var action := _input.waiting()
	if action == &"":
		return
	# A dodge may cut short the pause after a swing, but not the swing itself.
	var can_dodge := state == State.FREE or (
			state == State.ATTACK and melee.phase == MeleeAttack.Phase.RECOVERY)
	if action == &"dodge":
		if can_dodge:
			_input.clear()
			if stamina.try_spend(dodge_stamina):
				_start_dodge(walking if walking != Vector2.ZERO else facing)
	elif state == State.FREE:
		_input.clear()
		var attack := weapon.light_attack if action == &"attack_light" else weapon.heavy_attack
		if stamina.try_spend(attack.stamina_cost):
			facing = _input.aim_direction(melee, walking, facing)
			state = State.ATTACK
			melee.start(attack, facing, weapon.attack_speed)


func _start_dodge(direction: Vector2) -> void:
	melee.cancel()
	state = State.DODGE
	_dodge_direction = direction.normalized()
	_dodge_elapsed = 0.0
	facing = _dodge_direction
	_set_solid_for_enemies(false)
	_dodge_sound.play()


func _end_dodge() -> void:
	state = State.FREE
	_set_solid_for_enemies(true)


## Off during a dodge, so that the hunter can roll past an enemy.
func _set_solid_for_enemies(solid: bool) -> void:
	set_collision_layer_value(PLAYER_LAYER, solid)
	set_collision_mask_value(ENEMY_LAYER, solid)


func _on_attack_finished() -> void:
	state = State.FREE


func _on_struck(attack: AttackData, direction: Vector2) -> void:
	_reaction.react(attack, direction)
	_safe_left = safe_time_after_hit
	hurtbox.invincible = true
	if attack.flinch_time > 0.0:
		melee.cancel()
		if state == State.DODGE:
			_end_dodge()
		state = State.FREE
	health.take_damage(attack.damage)


func _on_died() -> void:
	melee.cancel()
	state = State.DEAD
	_sprite.rotation = PI / 2.0
	died.emit()


## Returns one of eight directions with length 1, or zero when standing still.
## A gamepad stick is snapped to the nearest of the same eight directions.
func _read_direction() -> Vector2:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input == Vector2.ZERO:
		return Vector2.ZERO
	var snapped_direction := Vector2.from_angle(snappedf(input.angle(), PI / 4.0))
	# Rounding removes tiny leftovers (0.00000004 instead of 0), which would make
	# the hunter drift sideways when he walks straight into a wall.
	return snapped_direction.round().normalized()


## Start each diagonal walk on a whole pixel. Otherwise x and y reach their next
## pixel on different frames, which looks like a shaky staircase.
func _align_diagonal_start(direction: Vector2) -> void:
	if direction == _last_direction:
		return
	_last_direction = direction
	if not is_zero_approx(direction.x) and not is_zero_approx(direction.y):
		global_position = global_position.round()


func _update_sprite(direction: Vector2) -> void:
	# The body moves in fractions of a pixel, but the picture is drawn on whole ones.
	_sprite.global_position = global_position.round()

	# See-through while dodging, so that the safe moment is visible.
	_sprite.modulate.a = 0.5 if state == State.DODGE and hurtbox.invincible else 1.0
	var action := "idle" if direction == Vector2.ZERO or state == State.DEAD else "walk"
	_sprite.play("%s_%s" % [action, _facing_name()])


## There are four drawings for eight directions, so diagonals use the side view.
func _facing_name() -> String:
	if absf(facing.x) > 0.1 and absf(facing.x) >= absf(facing.y) * 0.6:
		return "right" if facing.x > 0.0 else "left"
	return "down" if facing.y > 0.0 else "up"

class_name Player
extends CharacterBody2D
## The hunter: walking, attacking, dodging, being hit and dying.
##
## Only one of the states below is active at a time. The details live in child nodes:
## Health, Stamina, Attacker (sword and bow), Guard (block and parry), Reaction (being hit) and CombatInput.

signal died
signal weapon_changed(weapon: WeaponData)
## The Avenger took another shape in his hand.
signal shape_taken(shape: WeaponData)

enum State { FREE, ATTACK, DODGE, GUARD, DEAD }

# Numbers of the physics layers, as named in the project settings.
const PLAYER_LAYER := 2
const ENEMY_LAYER := 3

## Walking speed in pixels per second. One tile is 16 pixels.
@export var move_speed: float = 90.0
@export var melee_weapon: WeaponData
@export var ranged_weapon: WeaponData
## The shapes of The Avenger, in the order of the keys 1 to 6. He has them only after the end of the story.
@export var avenger_shapes: Array[WeaponData]
## Walking speed while blocking. 1 is normal speed.
@export_range(0.0, 1.0, 0.05) var guard_move_factor: float = 0.4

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
## The weapon in hand.
var weapon: WeaponData
## Off until the hunter has taken his weapons. He can still walk and dodge.
var armed: bool = true
## The Avenger has replaced his old weapons.
var has_avenger: bool = false
## The last direction walked or attacked in.
var facing: Vector2 = Vector2.DOWN

var _last_direction: Vector2 = Vector2.ZERO
var _dodge_direction: Vector2 = Vector2.ZERO
var _dodge_elapsed: float = 0.0
var _safe_left: float = 0.0
## One dodge fills the green bar only once.
var _dodge_counted: bool = false

@onready var health: Health = $Health
@onready var stamina: Stamina = $Stamina
@onready var attacker: WeaponAttack = $Attacker
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var guard: Guard = $Guard
@onready var belongings: Belongings = $Belongings
@onready var spectral: SpectralPower = $Spectral
@onready var progress: Progress = $Progress
@onready var _reaction: HitReaction = $Reaction
@onready var _input: CombatInput = $CombatInput
@onready var _sprite: HunterSprite = $Sprite
@onready var _dodge_sound: AudioStreamPlayer = $DodgeSound


func _ready() -> void:
	weapon = melee_weapon
	hurtbox.struck.connect(_on_struck)
	health.died.connect(_on_died)
	attacker.finished.connect(_on_attack_finished)
	attacker.hit_landed.connect(func(attack: AttackData) -> void: _reaction.freeze(attack.hit_stop))
	attacker.defended.connect(_on_attack_blocked)
	attacker.hit_landed.connect(_on_hit_landed)
	hurtbox.passed_through.connect(_on_passed_through)


func _physics_process(delta: float) -> void:
	if _reaction.advance(delta):
		return # Frozen for a moment by a hit.
	_safe_left -= delta
	guard.advance(delta)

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
			walk_velocity = direction * move_speed * attacker.attack.move_factor
			if attacker.phase == WeaponAttack.Phase.ACTIVE:
				walk_velocity += attacker.direction * attacker.attack.lunge_speed
			_keep_aiming_bow(direction)
			attacker.advance(delta)
		State.GUARD:
			walk_velocity = direction * move_speed * guard_move_factor
			if direction != Vector2.ZERO:
				facing = direction
				attacker.direction = facing
			_hold_guard(delta)
		State.DODGE:
			walk_velocity = _dodge_direction * dodge_speed
			_dodge_elapsed += delta
			if _dodge_elapsed >= dodge_time:
				_end_dodge()

	velocity = walk_velocity + _reaction.push
	move_and_slide()

	stamina.busy = state != State.FREE and state != State.DEAD
	hurtbox.invincible = (state == State.DEAD or _safe_left > 0.0 or _is_releasing()
			or (state == State.DODGE and _dodge_elapsed < dodge_invincible_time))
	_update_sprite(direction)


## Begins the attack or dodge the player asked for, if the hunter is able to.
func _start_waiting_action(walking: Vector2) -> void:
	var action := _input.waiting()
	if action == &"":
		return
	if not armed and action != &"dodge":
		_input.clear()
		return
	var ready_to_act := state == State.FREE or state == State.GUARD
	# Dodging or guarding may cut short the pause after an attack, but not the attack.
	var can_defend := ready_to_act or (
			state == State.ATTACK and attacker.phase == WeaponAttack.Phase.RECOVERY)
	if action == &"dodge":
		if can_defend:
			_input.clear()
			if stamina.try_spend(dodge_stamina * progress.dodge_cost()):
				_start_dodge(walking if walking != Vector2.ZERO else facing)
	elif action == &"guard":
		if can_defend and state != State.GUARD:
			_input.clear()
			_start_guard()
	elif action in CombatInput.SWITCHES:
		# The Avenger flows into its next shape right after a blow.
		if ready_to_act or (has_avenger and can_defend):
			_input.clear()
			_switch_weapon(action)
	elif action == &"spectral":
		if ready_to_act:
			_input.clear()
			_release_power(walking)
	elif ready_to_act:
		_input.clear()
		var attack := weapon.light_attack if action == &"attack_light" else weapon.heavy_attack
		if stamina.try_spend(attack.stamina_cost):
			facing = _input.aim_direction(attacker, walking, facing)
			guard.lower()
			state = State.ATTACK
			attacker.start(progress.prepared(attack), facing, weapon.attack_speed * progress.attack_speed())


## The power of the crystal, in the way of the weapon in his hand. It costs no stamina.
func _release_power(walking: Vector2) -> void:
	if not spectral.try_release(weapon):
		return
	facing = _input.aim_direction(attacker, walking, facing)
	guard.lower()
	state = State.ATTACK
	attacker.start(progress.prepared(weapon.spectral_attack), facing)


## Nothing can hurt or interrupt him meanwhile.
func _is_releasing() -> bool:
	return state == State.ATTACK and attacker.attack.is_spectral


func _on_hit_landed(attack: AttackData) -> void:
	progress.count_hit(attack)
	if not attack.is_spectral:
		spectral.gain(attack.damage * spectral.per_damage)


func _on_passed_through() -> void:
	if state == State.DODGE and not _dodge_counted:
		_dodge_counted = true
		spectral.gain(spectral.dodge)


## Arms the hunter with one melee and one ranged weapon.
func take_weapons(melee: WeaponData, ranged: WeaponData, uses_ranged: bool = false) -> void:
	melee_weapon = melee
	ranged_weapon = ranged
	armed = true
	weapon = ranged if uses_ranged else melee
	weapon_changed.emit(weapon)


## From now on he carries The Avenger, in this shape.
func take_avenger(shape: WeaponData = avenger_shapes[0]) -> void:
	has_avenger = true
	armed = true
	weapon = shape
	weapon_changed.emit(weapon)


func _switch_weapon(action: StringName) -> void:
	if has_avenger:
		var now := avenger_shapes.find(weapon)
		var wanted := CombatInput.SHAPES.find(action)
		if wanted < 0:
			wanted = wrapi(now + (-1 if action == &"switch_back" else 1), 0, avenger_shapes.size())
		if wanted != now:
			_change_shape(avenger_shapes[wanted])
		return
	if action in CombatInput.SHAPES:
		return
	_lower_guard()
	weapon = ranged_weapon if weapon == melee_weapon else melee_weapon
	weapon_changed.emit(weapon)


func _change_shape(shape: WeaponData) -> void:
	attacker.cancel()
	guard.lower()
	state = State.FREE
	weapon = shape
	weapon_changed.emit(weapon)
	shape_taken.emit(weapon)


## The bow can still be turned while it is being drawn.
func _keep_aiming_bow(walking: Vector2) -> void:
	if attacker.attack.is_ranged() and attacker.phase == WeaponAttack.Phase.WINDUP:
		facing = _input.aim_direction(attacker, walking, facing)
		attacker.direction = facing


func _start_guard() -> void:
	# Only melee weapons can block.
	if not weapon.can_guard or not stamina.try_spend(guard.parry_stamina):
		return
	attacker.cancel()
	attacker.direction = facing
	state = State.GUARD
	guard.raise()


func _hold_guard(delta: float) -> void:
	# A quick tap still gets the whole parry moment.
	if guard.is_parrying():
		return
	if not Input.is_action_pressed("guard") or not stamina.drain(guard.hold_stamina * progress.guard_cost() * delta):
		_lower_guard()


func _lower_guard() -> void:
	guard.lower()
	if state == State.GUARD:
		state = State.FREE


func _start_dodge(direction: Vector2) -> void:
	attacker.cancel()
	guard.lower()
	state = State.DODGE
	_dodge_direction = direction.normalized()
	_dodge_elapsed = 0.0
	_dodge_counted = false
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


## The blade bounced off a shield.
func _on_attack_blocked(_result: Hurtbox.Result, _guard: Guard) -> void:
	# An arrow is already far away from him.
	if state == State.ATTACK and not attacker.attack.is_ranged():
		_reaction.freeze(0.06)
		_reaction.push = -attacker.direction * 70.0


func _on_struck(attack: AttackData, direction: Vector2, result: Hurtbox.Result) -> void:
	if result != Hurtbox.Result.HIT:
		_on_guarded(attack, direction, result == Hurtbox.Result.PARRIED)
		return
	_reaction.react(attack, direction)
	_safe_left = safe_time_after_hit
	hurtbox.invincible = true
	if attack.flinch_time > 0.0:
		attacker.cancel()
		if state == State.DODGE:
			_end_dodge()
		state = State.FREE
	health.take_damage(attack.damage)
	spectral.gain(spectral.being_hit)


## A hit met the raised guard. Guarding works from every side, so turn to face it.
func _on_guarded(attack: AttackData, direction: Vector2, parried: bool) -> void:
	facing = -direction
	attacker.direction = facing
	_reaction.react_guarded(attack, direction, parried)
	spectral.gain(spectral.parry if parried else spectral.block)
	if parried:
		progress.count_parry()
		_lower_guard() # Free to strike back at once.
		return
	health.take_damage(attack.damage * (1.0 - guard.block_reduction))
	if not stamina.drain(guard.block_stamina * attack.guard_weight * progress.guard_cost()):
		_lower_guard()


func _on_died() -> void:
	attacker.cancel()
	guard.lower()
	state = State.DEAD
	_sprite.rotation = PI / 2.0
	died.emit()


## Knocked out by the story. He lies on the ground, but he is not dead.
func collapse() -> void:
	attacker.cancel()
	guard.lower()
	state = State.DEAD
	_sprite.rotation = PI / 2.0


## Stand up again with full health, for example at the last safe place.
func revive(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	facing = Vector2.DOWN
	state = State.FREE
	_input.clear()
	_sprite.rotation = 0.0
	health.restore()
	stamina.restore()
	spectral.fill() # A helping hand for the next try.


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
	_sprite.modulate.a = 0.75 if state == State.DODGE and hurtbox.invincible else 1.0
	var walking := direction != Vector2.ZERO
	match state:
		State.ATTACK:
			_sprite.show_attack(attacker, walking)
		State.GUARD:
			_sprite.show_guard(facing, guard.is_parrying(), walking, weapon.guard_drawings)
		State.DODGE:
			_sprite.show_roll(_dodge_direction, _dodge_elapsed / dodge_time)
		State.DEAD:
			_sprite.show_walk(facing, false)
		_:
			_sprite.show_walk(facing, walking)

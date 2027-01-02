class_name Gatekeeper
extends General
## General Halvard. His spear reaches farther than anything else, but not what is close to him:
## - His thrusts go past somebody who stands right in front of him. Then he pushes him away with the shaft,
##   jumps back and thrusts again. A parry does not stop that.
## - From time to time he lowers the spear and runs. When he misses, he needs a moment to turn round.
## - In his last phase he turns round at once and runs a second time.

## Closer than this, the point of the spear is behind the hunter.
const CLOSE := 32.0
## How long he is open after a run that has hit nobody.
const MISSED_TIME := 2.2
## The jump back after the shove, in seconds and in pixels per second.
const JUMP_TIME := 0.26
const JUMP_SPEED := 230.0
## Seconds from one run to the next, and how much room he needs for it.
const CHARGE_EVERY := 9.0
const CHARGE_ROOM := 48.0

@export var shove: AttackData
## What he does after the jump back. The rest of the row follows.
@export var answer: AttackData
@export var charge: AttackData
@export var last_charge: AttackData

var _since_charge: float = 0.0
var _jump_left: float = 0.0
var _has_hit: bool = false
var _has_turned: bool = false


func _ready() -> void:
	super()
	attacker.hit_landed.connect(func(_attack: AttackData) -> void: _has_hit = true)


func _think(delta: float) -> Vector2:
	_since_charge += delta
	if _jump_left > 0.0 and _can_fight(foe):
		_jump_left -= delta
		facing = global_position.direction_to(foe.global_position)
		if _jump_left <= 0.0:
			_start_attack(answer)
			return Vector2.ZERO
		return -facing * JUMP_SPEED
	if (_since_charge >= CHARGE_EVERY and state == State.CHASE and _pause_left <= 0.0 and _tired_left <= 0.0
			and not is_gathering() and _can_fight(foe)
			and global_position.distance_to(foe.global_position) > CHARGE_ROOM):
		_run_at_foe()
		return Vector2.ZERO
	return super(delta)


func _run_at_foe() -> void:
	facing = global_position.direction_to(foe.global_position)
	_start_attack(charge if phase < 3 else last_charge)


func _start_attack(attack: AttackData) -> void:
	super(attack)
	_has_hit = false
	# Only a thrust begins a row.
	_next_in_row = 0 if attack.inner_reach > 0.0 else row.size()
	if _is_run(attack):
		_since_charge = 0.0


func _is_run(attack: AttackData) -> bool:
	return attack == charge or attack == last_charge


func _on_attack_finished() -> void:
	var attack := attacker.attack
	if attack == shove:
		_jump_back()
		return
	if _is_run(attack):
		if phase == 3 and not _has_hit and not _has_turned and _can_fight(foe):
			_has_turned = true
			_run_at_foe()
			return
		_has_turned = false
		super()
		if not _has_hit:
			_tired_left = MISSED_TIME
			_pause_left = MISSED_TIME + 0.2
		return
	if _next_in_row < row.size() and row[_next_in_row].inner_reach > 0.0 and _is_too_close():
		facing = global_position.direction_to(foe.global_position)
		_start_attack(shove)
		return
	super()


func _jump_back() -> void:
	state = State.CHASE
	_jump_left = JUMP_TIME


func _on_defended(result: Hurtbox.Result, guard: Guard) -> void:
	if result == Hurtbox.Result.PARRIED and attacker.attack == shove:
		attacker.cancel()
		_reaction.freeze(0.1)
		stagger.add(guard.parry_stagger * ROW_PARRY)
		if state != State.STUNNED: # The yellow bar may be full now.
			_jump_back()
		return
	super(result, guard)


func _on_stunned() -> void:
	_jump_left = 0.0
	super()


func _is_too_close() -> bool:
	return _can_fight(foe) and global_position.distance_to(foe.global_position) < CLOSE


func _begin_phase() -> void:
	super()
	_has_turned = false
	_jump_left = 0.0
	_since_charge = CHARGE_EVERY - 2.0

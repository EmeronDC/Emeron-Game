class_name Guard
extends Node
## Blocking and parrying with a melee weapon.
##
## Raising the guard starts with a short moment in which a hit is parried. After that,
## hits are blocked for as long as the guard stays up.

## Seconds after raising the guard in which a hit is parried.
@export var parry_window: float = 0.3
## Raising the guard again sooner than this only blocks. It stops lucky button mashing.
@export var parry_cooldown: float = 0.45

@export_group("Stamina")
@export var parry_stamina: float = 8.0
## Stamina lost per second while holding the guard.
@export var hold_stamina: float = 12.0
## Extra stamina lost for each blocked hit.
@export var block_stamina: float = 12.0

@export_group("Effect")
## The share of damage a block takes away. 0.8 is 80 percent.
@export_range(0.0, 1.0, 0.05) var block_reduction: float = 0.8
@export var block_stagger: float = 15.0
@export var parry_stagger: float = 50.0
## How long a parried attacker stays open, in seconds.
@export var parry_opening: float = 1.0

var raised: bool = false

var _raised_for: float = 0.0
var _since_last_raise: float = 100.0
var _can_parry: bool = false


func raise() -> void:
	_can_parry = _since_last_raise >= parry_cooldown
	_since_last_raise = 0.0
	_raised_for = 0.0
	raised = true


func lower() -> void:
	raised = false


func advance(delta: float) -> void:
	_raised_for += delta
	_since_last_raise += delta


func is_parrying() -> bool:
	return raised and _can_parry and _raised_for < parry_window


## What happens to a hit that arrives now.
func judge() -> Hurtbox.Result:
	if is_parrying():
		return Hurtbox.Result.PARRIED
	return Hurtbox.Result.BLOCKED if raised else Hurtbox.Result.HIT

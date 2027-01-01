class_name Hurtbox
extends Area2D
## The part of a fighter that attacks can hit.

enum Result { MISSED, HIT, BLOCKED, PARRIED, EVADED }

signal struck(attack: AttackData, direction: Vector2, result: Result)
## The owner stepped aside in time.
signal evaded(direction: Vector2)
## An attack passed through, because the owner is invincible right now.
signal passed_through

## Optional. Lets the owner block and parry.
@export var guard: Guard

## Optional. Decides what happens to a hit instead of the guard. It gets the attack and its direction.
var judge: Callable

## While true, attacks pass through. Used by the dodge.
var invincible: bool = false
## Only for practising. Homing arrows leave it alone while real enemies are there.
var is_practice: bool = false


func receive(attack: AttackData, direction: Vector2) -> Result:
	if invincible:
		passed_through.emit()
		return Result.MISSED
	var result := Result.HIT
	if judge.is_valid():
		result = judge.call(attack, direction)
	elif guard and not attack.must_be_dodged:
		result = guard.judge()
	if result == Result.EVADED:
		evaded.emit(direction)
		return result
	struck.emit(attack, direction, result)
	return result

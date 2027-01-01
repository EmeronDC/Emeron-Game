class_name Hurtbox
extends Area2D
## The part of a fighter that attacks can hit.

enum Result { MISSED, HIT, BLOCKED, PARRIED }

signal struck(attack: AttackData, direction: Vector2, result: Result)

## Optional. Lets the owner block and parry.
@export var guard: Guard

## While true, attacks pass through. Used by the dodge.
var invincible: bool = false


func receive(attack: AttackData, direction: Vector2) -> Result:
	if invincible:
		return Result.MISSED
	var result: Result = guard.judge() if guard else Result.HIT
	struck.emit(attack, direction, result)
	return result

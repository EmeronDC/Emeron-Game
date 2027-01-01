class_name Hurtbox
extends Area2D
## The part of a fighter that attacks can hit.

signal struck(attack: AttackData, direction: Vector2)

## While true, attacks pass through. Used by the dodge.
var invincible: bool = false


## Returns true if the hit counted.
func receive(attack: AttackData, direction: Vector2) -> bool:
	if invincible:
		return false
	struck.emit(attack, direction)
	return true

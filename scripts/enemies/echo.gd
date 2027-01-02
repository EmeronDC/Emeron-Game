class_name Echo
extends Shade
## The fear of King Malgrave: a red shape that looks like him and uses one weapon. One blow or one parry is enough for it.

var _moves: Array[AttackData] = []


func begin_row(moves: Array[AttackData], opponent: CharacterBody2D, damage: float) -> void:
	for move in moves:
		var weaker := move.duplicate() as AttackData
		weaker.damage *= damage
		_moves.append(weaker)
	begin(_moves.pop_front(), opponent)


func _on_attack_finished() -> void:
	if _moves.is_empty() or not _can_fight(foe):
		dissolve()
		return
	facing = global_position.direction_to(foe.global_position)
	_start_attack(_moves.pop_front())


## As quick as the king himself is at full health.
func _start_attack(attack: AttackData) -> void:
	super(attack)
	attacker.start(attack, facing, King.QUICKNESS)


func _think(delta: float) -> Vector2:
	var way := super(delta)
	return way * King.QUICKNESS if state == State.ATTACK else way

class_name HunterSprite
extends FighterSprite
## Shows what the hunter is doing. It only follows the game and never decides anything.

@export var guard_drawings: ActionDrawings
@export var roll_drawings: ActionDrawings


func show_walk(facing: Vector2, walking: bool) -> void:
	show_plain("%s_%s" % ["walk" if walking else "idle", _facing_name(facing)])


func show_guard(direction: Vector2, parrying: bool, walking: bool, drawings: ActionDrawings = null) -> void:
	_show(drawings if drawings else guard_drawings, direction, 0 if parrying else 1, walking)


## progress goes from 0 to 1 during the roll.
func show_roll(direction: Vector2, progress: float) -> void:
	var last := roll_drawings.columns() - 1
	_show(roll_drawings, direction, clampi(int(progress * (last + 1)), 0, last), false)


## There are four walking drawings for eight directions, so diagonals use the side view.
func _facing_name(facing: Vector2) -> String:
	if absf(facing.x) > 0.1 and absf(facing.x) >= absf(facing.y) * 0.6:
		return "right" if facing.x > 0.0 else "left"
	return "down" if facing.y > 0.0 else "up"

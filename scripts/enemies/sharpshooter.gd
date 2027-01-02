class_name Sharpshooter
extends Enemy
## General Quill at the far end of a long room. She never moves, and nothing reaches her. She aims at the hunter as
## soon as she sees him, so he runs from one pillar to the next. The story shows her and lets her disappear.

const GROUP := &"sharpshooter"
## The closer he gets, the faster she shoots. Farther away than this she takes her time.
const CALM_DISTANCE := 420.0
const FASTEST := 1.35


func _ready() -> void:
	super()
	add_to_group(GROUP)
	# She is part of the place, not of a fight.
	remove_from_group(Glossary.MONSTERS)
	hunts = true
	_hurtbox.invincible = true
	_bar.hide()
	_stagger_bar.hide()


func _walk(_distance: float, _delta: float) -> Vector2:
	return Vector2.ZERO


func _start_attack(attack: AttackData) -> void:
	super(attack)
	var near := 1.0 - clampf(global_position.distance_to(foe.global_position) / CALM_DISTANCE, 0.0, 1.0)
	attacker.start(attack, facing, lerpf(1.0, FASTEST, near))

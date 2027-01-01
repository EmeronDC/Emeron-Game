class_name StrawMan
extends Enemy
## For practising. It takes every hit, never falls over and never strikes back.


func _ready() -> void:
	super()
	remove_from_group(Glossary.MONSTERS)
	health.lowest = 1.0
	_hurtbox.is_practice = true
	_bar.hide()
	_stagger_bar.hide()


func _physics_process(delta: float) -> void:
	_reaction.advance(delta)
	_reaction.push = Vector2.ZERO


func _on_struck(attack: AttackData, direction: Vector2, _result: Hurtbox.Result) -> void:
	_reaction.react(attack, direction)

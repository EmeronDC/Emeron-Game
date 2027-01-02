class_name Shade
extends Enemy
## A shape of mist that looks like General Crake. It strikes once and is gone. It has no shadow,
## and one blow or one parry is enough for it.


func _ready() -> void:
	super()
	remove_from_group(Glossary.MONSTERS) # Nobody writes about mist.
	_bar.hide()
	_stagger_bar.hide()


func begin(attack: AttackData, opponent: CharacterBody2D) -> void:
	foe = opponent
	facing = global_position.direction_to(foe.global_position)
	_start_attack(attack)
	var full := _sprite.modulate.a
	_sprite.modulate.a = 0.0
	create_tween().tween_property(_sprite, "modulate:a", full, Listener.FADE)


func _on_attack_finished() -> void:
	dissolve()


func _on_defended(result: Hurtbox.Result, _guard: Guard) -> void:
	if result == Hurtbox.Result.PARRIED:
		dissolve()


func _on_struck(_attack: AttackData, _direction: Vector2, _result: Hurtbox.Result) -> void:
	dissolve()


func _on_died() -> void:
	dissolve()


func dissolve() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	attacker.cancel()
	_hurtbox.invincible = true
	var fade := create_tween().set_parallel()
	fade.tween_property(_sprite, "modulate:a", 0.0, 0.3)
	fade.tween_property(_sprite, "scale", Vector2(1.5, 1.2), 0.3)
	fade.chain().tween_callback(queue_free)

class_name Assassin
extends Enemy
## Fast and fragile. He steps aside from most swords and arrows. Only a parry makes him stand still.

## Speed of the step aside, in pixels per second.
const STEP_ASIDE := 230.0
const GHOST_TIME := 0.35

## The side on which he circles around the hunter.
var _circle_side: float = 1.0

@onready var _evade_sound: AudioStreamPlayer = $EvadeSound


func _ready() -> void:
	super()
	_hurtbox.judge = _judge
	_hurtbox.evaded.connect(_on_evaded)


func _judge(attack: AttackData, _direction: Vector2) -> Hurtbox.Result:
	if attack.is_spectral or _is_open() or randf() >= data.evasion:
		return Hurtbox.Result.HIT
	return Hurtbox.Result.EVADED


func _on_evaded(direction: Vector2) -> void:
	_evade_sound.play()
	_leave_ghost()
	if state == State.ATTACK:
		return # He twists out of the way without losing his aim.
	if state == State.WAIT:
		state = State.CHASE
	_circle_side = -_circle_side
	_reaction.push = direction.orthogonal() * _circle_side * STEP_ASIDE


## He never stands still: between two attacks he circles around the hunter.
func _walk(distance: float, delta: float) -> Vector2:
	if distance > data.stop_distance or _sidestep_left > 0.0:
		return super(distance, delta)
	var around := facing.orthogonal() * _circle_side
	if distance < data.retreat_distance:
		around -= facing
	return around.normalized() * data.move_speed * 0.7


## A fading picture of where he just stood shows that the hit went through the air.
func _leave_ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	ghost.offset = _sprite.offset
	ghost.modulate = Color(0.7, 0.75, 1.0, 0.6)
	get_parent().add_child(ghost)
	ghost.global_position = _sprite.global_position
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, GHOST_TIME)
	fade.tween_callback(ghost.queue_free)

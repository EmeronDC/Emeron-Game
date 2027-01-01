class_name Shieldbearer
extends Enemy
## A soldier behind a tall shield. It stops every arrow and every light attack. A heavy attack
## with a melee weapon knocks it aside for a while. A stunned shieldbearer can't hold it up either.

## How long he struggles when the shield is knocked aside, in seconds.
const SHOCK_TIME := 0.7

## The pictures for the time without the shield in front of him.
@export var open_frames: SpriteFrames
@export var open_drawings: ActionDrawings

var _down_left: float = 0.0
var _closed_frames: SpriteFrames
var _shown_open: bool = false


func _ready() -> void:
	super()
	_hurtbox.judge = _judge
	open_frames = open_frames.duplicate()
	_closed_frames = _sprite.sprite_frames


func _physics_process(delta: float) -> void:
	_down_left -= delta
	super(delta)


func has_shield_up() -> bool:
	return _down_left <= 0.0 and not stagger.is_stunned() and state != State.DEAD


func _judge(attack: AttackData, _direction: Vector2) -> Hurtbox.Result:
	if not has_shield_up():
		return Hurtbox.Result.HIT
	if not attack.breaks_shields:
		return Hurtbox.Result.BLOCKED
	_down_left = data.shield_down_time
	_reaction.flinch_left = SHOCK_TIME
	_stun_sound.play()
	return Hurtbox.Result.HIT


func _update_sprite(walking: bool) -> void:
	var open := not has_shield_up()
	if open != _shown_open:
		_shown_open = open
		_sprite.sprite_frames = open_frames if open else _closed_frames
	super(walking)


func _attack_drawings() -> ActionDrawings:
	return super() if has_shield_up() else open_drawings


## After a parry he is slow, but the shield still covers him.
func _is_open() -> bool:
	return not has_shield_up() and state != State.DEAD

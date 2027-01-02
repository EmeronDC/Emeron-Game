class_name Captain
extends Enemy
## Captain Varrek. Between two attacks his sword stops every light attack. He strikes several times in
## a row, and after the last strike he is out of breath. Below half of his health he strikes more often.

const ANGRY_BELOW := 0.5

## The strikes that follow the first one. The last of them is the slow one.
@export var row: Array[AttackData] = []
## How close the hunter must be for the next strike of a row, in pixels.
@export var row_distance: float = 62.0
## How long he is out of breath after the last strike, in seconds.
@export var tired_time: float = 1.6

var _next_in_row: int = 0
var _tired_left: float = 0.0


func _ready() -> void:
	super()
	_hurtbox.judge = _judge


func _physics_process(delta: float) -> void:
	_tired_left -= delta
	super(delta)


func is_angry() -> bool:
	return health.value < health.maximum * ANGRY_BELOW


func _judge(attack: AttackData, _direction: Vector2) -> Hurtbox.Result:
	if attack.breaks_shields or _is_open() or state == State.ATTACK or state == State.WAIT:
		return Hurtbox.Result.HIT
	return Hurtbox.Result.BLOCKED


func _start_attack(attack: AttackData) -> void:
	super(attack)
	# While he is calm, he goes straight from the first strike to the last one.
	_next_in_row = 0 if is_angry() else row.size() - 1


func _on_attack_finished() -> void:
	var was_last := _next_in_row >= row.size()
	super()
	if was_last:
		_tired_left = tired_time
		_pause_left = tired_time + 0.2
	elif foe and global_position.distance_to(foe.global_position) < row_distance:
		var following := row[_next_in_row]
		var number := _next_in_row + 1
		facing = global_position.direction_to(foe.global_position)
		super._start_attack(following)
		_next_in_row = number


func _walk(distance: float, delta: float) -> Vector2:
	return Vector2.ZERO if _tired_left > 0.0 else super(distance, delta)


func _is_open() -> bool:
	return super() or _tired_left > 0.0

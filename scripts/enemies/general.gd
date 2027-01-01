class_name General
extends Captain
## One of the king's five generals. What works against a captain is not enough here:
## - Nothing interrupts him while he strikes. A parry in the middle of a row only tires him, and the row goes on.
## - Some attacks have an orange warning. Those can't be blocked or parried.
## - He has three phases. In each one he strikes longer rows, and more fire breaks out of the ground.

signal phase_reached(number: int)

const FIRE_BURST := preload("res://scenes/weapons/fire_burst.tscn")
## Below these shares of his health, the second and the third phase begin.
const PHASES: Array[float] = [0.66, 0.33]
## How long he gathers himself before a new phase. Nothing hurts him then.
const GATHER_TIME := 1.4
## How much a parry in the middle of a row counts.
const ROW_PARRY := 0.5

## The rows of the second and the third phase. The first one is in "row".
@export var second_row: Array[AttackData] = []
@export var third_row: Array[AttackData] = []
## The attacks that he starts with in the later phases.
@export var second_attacks: Array[AttackData] = []
@export var third_attacks: Array[AttackData] = []

var phase: int = 1

var _first_attacks: Array[AttackData] = []
var _gather_left: float = 0.0


func _ready() -> void:
	super()
	# Each general changes his own copy. The file keeps the attacks of the first phase.
	data = data.duplicate()
	health.changed.connect(_on_health_changed)
	_bar.modulate.a = 0.0 # His health is shown large at the bottom of the screen.


func is_gathering() -> bool:
	return _gather_left > 0.0


func _physics_process(delta: float) -> void:
	if _gather_left > 0.0:
		_gather_left -= delta
		if _gather_left <= 0.0:
			_hurtbox.invincible = false
	super(delta)


func _think(delta: float) -> Vector2:
	if _gather_left > 0.0:
		if _can_fight(foe):
			facing = global_position.direction_to(foe.global_position)
		return Vector2.ZERO
	var before := attacker.phase
	var way := super(delta)
	if state == State.ATTACK and before == WeaponAttack.Phase.WINDUP and attacker.phase == WeaponAttack.Phase.ACTIVE:
		_call_fires(attacker.attack.fires)
	return way


## He always strikes the whole row.
func _start_attack(attack: AttackData) -> void:
	super(attack)
	# A charge or a slam from far away stands alone.
	_next_in_row = 0 if attack.max_distance <= ROW_DISTANCE else row.size()


func _on_defended(result: Hurtbox.Result, guard: Guard) -> void:
	if result == Hurtbox.Result.PARRIED and _next_in_row < row.size():
		_reaction.freeze(0.1)
		stagger.add(guard.parry_stagger * ROW_PARRY)
		return
	super(result, guard)


func _on_struck(attack: AttackData, direction: Vector2, result: Hurtbox.Result) -> void:
	if result == Hurtbox.Result.HIT and not _is_open():
		attack = attack.duplicate()
		attack.flinch_time = 0.0
		attack.knockback *= 0.25
	super(attack, direction, result)


func _on_health_changed(value: float, maximum: float) -> void:
	if phase > PHASES.size() or value <= 0.0 or value > maximum * PHASES[phase - 1]:
		return
	phase += 1
	row = second_row if phase == 2 else third_row
	data.attacks = second_attacks if phase == 2 else third_attacks
	_begin_phase.call_deferred() # After this hit is over.


func _begin_phase() -> void:
	if state == State.DEAD:
		return
	attacker.cancel()
	if state == State.STUNNED:
		stagger.end_stun()
	state = State.CHASE
	_reaction.flinch_left = 0.0
	_tired_left = 0.0
	_next_in_row = row.size()
	_gather_left = GATHER_TIME
	_pause_left = 0.3
	_hurtbox.invincible = true
	_warning_sound.play()
	# A ring of fire around him makes room.
	for i in 6:
		_light_fire(global_position + Vector2.from_angle(TAU * i / 6.0) * Vector2(52, 40), 0.0)
	phase_reached.emit(phase)


func _on_died() -> void:
	super()
	_gather_left = 0.0


## The first fire comes where the opponent stands, the others where he is going.
func _call_fires(count: int) -> void:
	if foe == null:
		return
	for i in count:
		var ahead := foe.velocity * 0.35 * i
		var aside := Vector2.from_angle(randf() * TAU) * 14.0 * i
		_light_fire(foe.global_position + ahead + aside, 0.28 * i)


func _light_fire(place: Vector2, later: float) -> void:
	var fire: FireBurst = FIRE_BURST.instantiate()
	get_parent().add_child(fire)
	fire.begin(attacker, place, later)

class_name Listener
extends General
## General Crake. Every few seconds he steps into the fog and comes back somewhere around the hunter.
## In his second phase, shapes of mist come back with him. Each of them strikes at another moment.
## In his last phase the bell rings. He can't hear any more, so he leaves the mist behind and only attacks.

## How long it takes to fade into the fog or out of it, in seconds.
const FADE := 0.25
## How long nobody can see him.
const HIDDEN_TIME := 1.0
const LAST_HIDDEN_TIME := 0.6
## How far from the hunter he comes back.
const NEAR := 50.0
## Seconds between two strikes when there are several of them. A bit longer than a parry needs.
const BETWEEN := 0.55
## He can't come back outside of this area around the middle of the fight.
const ROOM := Vector2(138, 88)
## Seconds from one step into the fog to the next.
const STEP_EVERY := 7.0
const LAST_STEP_EVERY := 5.0
## Whoever stays farther away than this brings him back sooner.
const FAR := 110.0
const MIST_DAMAGE := 0.6

## The strike out of the fog, and the faster one of the last phase.
@export var ambush: AttackData
@export var last_ambush: AttackData
@export var shade: PackedScene
## How many shapes of mist come back with him in the second phase.
@export var shades: int = 2

var _hidden_left: float = 0.0
var _until_step: float = 4.0

@onready var _step_sound: AudioStreamPlayer = $StepSound


func _ready() -> void:
	super()
	get_tree().call_group(Lighthouse.GROUP, &"go_dark")


func is_hidden() -> bool:
	return _hidden_left > 0.0


func _think(delta: float) -> Vector2:
	if is_hidden():
		_hidden_left -= delta
		if not is_hidden():
			_come_back()
		return Vector2.ZERO
	var way := super(delta)
	if is_gathering() or not _can_fight(foe):
		return way
	var is_far := global_position.distance_to(foe.global_position) > FAR
	_until_step -= delta * (2.0 if is_far else 1.0)
	if _until_step <= 0.0 and state == State.CHASE and _tired_left <= 0.0:
		_step_into_fog()
		return Vector2.ZERO
	return way


func _step_into_fog() -> void:
	_hidden_left = HIDDEN_TIME if phase < 3 else LAST_HIDDEN_TIME
	_set_there(false)
	_step_sound.play()


func _set_there(there: bool) -> void:
	_hurtbox.invincible = not there
	collision_layer = 4 if there else 0
	_stagger_bar.visible = there
	create_tween().tween_property(_sprite, "modulate:a", 1.0 if there else 0.0, FADE)


func _come_back() -> void:
	_until_step = STEP_EVERY if phase < 3 else LAST_STEP_EVERY
	_set_there(true)
	_step_sound.play()
	if not _can_fight(foe):
		return
	var number := 1 + (shades if phase == 2 else 0)
	var places := _places_around(number)
	if places.is_empty():
		places.append(global_position) # No room anywhere: he comes back where he was.
	var strike := ambush if phase < 3 else last_ambush
	# Nobody knows who strikes first.
	var moments := range(places.size())
	moments.shuffle()
	for i in places.size():
		var mine := strike.duplicate() as AttackData
		mine.windup += BETWEEN * moments[i]
		if i == 0:
			global_position = places[0]
			facing = global_position.direction_to(foe.global_position)
			_start_attack(mine)
		else:
			mine.damage *= MIST_DAMAGE
			_send_shade(places[i], mine)


func _send_shade(place: Vector2, strike: AttackData) -> void:
	var mist: Shade = shade.instantiate()
	get_parent().add_child(mist)
	mist.global_position = place
	_helpers.append(mist)
	mist.begin(strike, foe)


## Free places in a circle around the opponent. The first one is for himself.
func _places_around(number: int) -> Array[Vector2]:
	var best: Array[Vector2] = []
	for i in 12:
		var found: Array[Vector2] = []
		var first := randf() * TAU
		for k in number:
			var place := foe.global_position + Vector2.from_angle(first + TAU * k / number) * NEAR
			if _is_free(place):
				found.append(place)
		if found.size() > best.size():
			best = found
		if best.size() == number:
			break
	return best


func _is_free(place: Vector2) -> bool:
	if ((place - _middle) / ROOM).length() > 1.0:
		return false
	var up := Vector2(0, -3)
	var ray := PhysicsRayQueryParameters2D.create(foe.global_position + up, place + up, WeaponAttack.WALLS)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _begin_phase() -> void:
	if state == State.DEAD:
		return
	_hidden_left = 0.0
	_set_there(true)
	_for_helpers(func(helper: Enemy) -> void: helper.health.take_damage(helper.health.maximum))
	super()
	_until_step = 1.0 if phase == 2 else 3.0
	if phase == 3:
		get_tree().call_group(Lighthouse.GROUP, &"light_up")

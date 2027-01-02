class_name King
extends General
## King Malgrave. What he holds is a piece of the star, and it turns into all six weapons. He uses them in a
## random order, each one once before any of them comes again:
## - Orange, dodge it: the sword (a spin), the battleaxe (a wide cone) and the crossbow (a bolt that goes through every guard).
## - Red, parry it: the bow (arrows that find the hunter), the spear (many thrusts) and the daggers (he comes out of nowhere).
## At full health he rests after every weapon. Later he strings two together, each weapon does more, and all of it is faster.
## In his last phase his own fear steps out of him: an echo that uses another weapon at the same time.

enum Weapon { NONE, SWORD, BOW, AXE, SPEAR, DAGGERS, CROSSBOW }

## How close the hunter must be before he uses a weapon, in pixels.
const RANGE: Dictionary[Weapon, float] = {
	Weapon.SWORD: 58.0, Weapon.BOW: 330.0, Weapon.AXE: 80.0,
	Weapon.SPEAR: 110.0, Weapon.DAGGERS: 400.0, Weapon.CROSSBOW: 400.0,
}
## The weapons that work from any distance. He takes one of them when the hunter keeps running away.
const FAR_WEAPONS: Array[Weapon] = [Weapon.BOW, Weapon.DAGGERS, Weapon.CROSSBOW]
## What the echo can do. Arrows that fly around corners would be too much at once.
const ECHO_WEAPONS: Array[Weapon] = [Weapon.AXE, Weapon.SPEAR, Weapon.DAGGERS, Weapon.CROSSBOW]
## He follows the hunter for this long with a weapon that is too short, in seconds.
const FOLLOW_TIME := 1.6
## By phase: how many weapons he uses before he rests, and how long he rests, in seconds.
const BEFORE_REST: Array[int] = [1, 2, 3]
const REST: Array[float] = [1.8, 1.4, 1.2]
## By phase: how many thrusts come between the first and the last one, how many stabs, bolts and blows with the axe.
const THRUSTS: Array[int] = [2, 3, 4]
const STABS: Array[int] = [2, 3, 4]
const BOLTS: Array[int] = [1, 2, 2]
const BLOWS: Array[int] = [1, 1, 2]
## How much faster all his attacks are than they are written down, during the whole fight. 1 is as written.
const QUICKNESS := 1.2
## How much faster still everything is when he is almost dead.
const FASTEST := 1.25
## He steps into the dark and comes back next to the hunter.
const FADE := 0.16
const HIDDEN_TIME := 0.5
const NEAR := 46.0
## He can't come back outside of this area. Its middle lies a little south of the place where the fight begins.
const ROOM := Vector2(225, 290)
const ROOM_MIDDLE := Vector2(0, 80)
## Seconds from the beginning of a weapon to the echo, and from one echo to the next.
const ECHO_LATER := 0.35
const ECHO_AGAIN := 1.3
const ECHO_DAMAGE := 0.75
## How much a parried arrow of his own star fills the yellow bar.
const ARROW_PARRY := 12.0

@export var spin: AttackData
## The arrows, by phase.
@export var volleys: Array[AttackData] = []
@export var cone: AttackData
@export var first_thrust: AttackData
@export var next_thrust: AttackData
@export var last_thrust: AttackData
@export var stab: AttackData
@export var last_stab: AttackData
@export var bolt: AttackData
@export var echo: PackedScene

var weapon: Weapon = Weapon.NONE

var _bag: Array[Weapon] = []
var _last_weapon: Weapon = Weapon.NONE
## What is still to come with the weapon in his hand.
var _moves: Array[AttackData] = []
var _follow_left: float = 0.0
var _used: int = 0
var _hidden_left: float = 0.0
var _until_echo: float = 0.0
var _echo_weapon: Weapon = Weapon.NONE

@onready var _step_sound: AudioStreamPlayer = $StepSound
@onready var _light: PointLight2D = $Light


func is_hidden() -> bool:
	return _hidden_left > 0.0


func _think(delta: float) -> Vector2:
	_light.energy = move_toward(_light.energy, 0.35, delta * 2.5)
	_advance_echo(delta)
	if is_hidden():
		_hidden_left -= delta
		if not is_hidden():
			_come_back()
		return Vector2.ZERO
	if state == State.CHASE and _pause_left <= 0.0 and _tired_left <= 0.0 and not is_gathering() and _can_fight(foe):
		if weapon == Weapon.NONE:
			_take(_next_weapon())
		_follow_left -= delta
		if _is_in_range():
			facing = global_position.direction_to(foe.global_position)
			_use_weapon()
			return Vector2.ZERO
		if _follow_left <= 0.0:
			var too_short := weapon
			_take(_far_weapon())
			_bag.push_front(too_short) # Later, when he can reach the hunter with it.
	var way := super(delta)
	# A faster thrust takes less time, so he has to step faster to come just as far.
	return way * QUICKNESS if state == State.ATTACK else way


func _is_in_range() -> bool:
	return (global_position.distance_to(foe.global_position) <= RANGE[weapon]
			and (weapon in [Weapon.BOW, Weapon.DAGGERS] or _has_clear_shot()))


## Each weapon comes once before any of them comes again, and never the same one twice in a row.
func _next_weapon() -> Weapon:
	if _bag.is_empty():
		_bag.assign(RANGE.keys())
		_bag.shuffle()
		if _bag.back() == _last_weapon:
			_bag.reverse()
	return _bag.pop_back()


## Arrows and daggers find the hunter behind the fountain too, a bolt doesn't.
func _far_weapon() -> Weapon:
	var kinds := FAR_WEAPONS.filter(func(kind: Weapon) -> bool: return kind != weapon and (kind != Weapon.CROSSBOW or _has_clear_shot()))
	for kind in _bag:
		if kind in kinds:
			_bag.erase(kind)
			return kind
	return kinds.pick_random()


## The piece of the star changes its shape, and it flares up.
func _take(kind: Weapon) -> void:
	weapon = kind
	_last_weapon = kind
	_follow_left = FOLLOW_TIME
	_light.energy = 1.3


func _use_weapon() -> void:
	_moves = _moves_of(weapon)
	if phase == 3 and weapon != Weapon.BOW:
		_until_echo = ECHO_LATER
	if weapon == Weapon.DAGGERS:
		_step_away()
	else:
		_start_attack(_moves.pop_front())


## Everything that he does with one weapon, in order.
func _moves_of(kind: Weapon) -> Array[AttackData]:
	var moves: Array[AttackData] = []
	match kind:
		Weapon.SWORD:
			moves.append(spin)
		Weapon.BOW:
			moves.append(volleys[phase - 1])
		Weapon.AXE:
			for i in BLOWS[phase - 1]:
				moves.append(cone)
		Weapon.SPEAR:
			moves.append(first_thrust)
			for i in THRUSTS[phase - 1]:
				moves.append(next_thrust)
			moves.append(last_thrust)
		Weapon.DAGGERS:
			for i in STABS[phase - 1] - 1:
				moves.append(stab)
			moves.append(last_stab)
		Weapon.CROSSBOW:
			for i in BOLTS[phase - 1]:
				moves.append(bolt)
	return moves


func _start_attack(attack: AttackData) -> void:
	super(attack)
	attacker.start(attack, facing, pace())


## QUICKNESS at full health. The less he has left, the faster he is.
func pace() -> float:
	return QUICKNESS * lerpf(FASTEST, 1.0, health.value / health.maximum)


func _on_attack_finished() -> void:
	_go_on()


## The next blow with this weapon, or the end of it.
func _go_on() -> void:
	state = State.CHASE
	if _moves.is_empty() or not _can_fight(foe):
		_put_weapon_away()
	elif weapon == Weapon.DAGGERS:
		_step_away()
	else:
		facing = global_position.direction_to(foe.global_position)
		_start_attack(_moves.pop_front())


func _put_weapon_away() -> void:
	_moves.clear()
	weapon = Weapon.NONE
	_used += 1
	_pause_left = data.attack_pause / pace()
	if _used >= BEFORE_REST[phase - 1]:
		_used = 0
		_tired_left = REST[phase - 1]
		_pause_left = _tired_left + 0.2


## A parry in the middle only costs him strength. After the last blow with a weapon, it leaves him open.
func _on_defended(result: Hurtbox.Result, guard: Guard) -> void:
	if attacker.phase != WeaponAttack.Phase.ACTIVE or attacker.attack.is_ranged():
		if result == Hurtbox.Result.PARRIED: # One of his arrows, or a late one.
			stagger.add(ARROW_PARRY)
		return
	if result == Hurtbox.Result.PARRIED and not _moves.is_empty():
		_reaction.freeze(0.1)
		stagger.add(guard.parry_stagger * ROW_PARRY)
		return
	super(result, guard)
	if result == Hurtbox.Result.PARRIED and state != State.STUNNED:
		_put_weapon_away()


func _on_stunned() -> void:
	_moves.clear()
	weapon = Weapon.NONE
	_used = 0
	_appear()
	super()


# ---- The daggers

func _step_away() -> void:
	_hidden_left = HIDDEN_TIME / pace()
	_set_there(false)
	_step_sound.play()


func _set_there(there: bool) -> void:
	_hurtbox.invincible = not there
	collision_layer = 4 if there else 0
	_stagger_bar.visible = there
	create_tween().tween_property(_sprite, "modulate:a", 1.0 if there else 0.0, FADE)


func _appear() -> void:
	if is_hidden():
		_hidden_left = 0.0
		_set_there(true)


func _come_back() -> void:
	_set_there(true)
	if _moves.is_empty() or not _can_fight(foe):
		_put_weapon_away()
		return
	global_position = _place_near_foe(global_position)
	facing = global_position.direction_to(foe.global_position)
	_start_attack(_moves.pop_front())


## Somewhere around the hunter, and best behind his back.
func _place_near_foe(otherwise: Vector2) -> Vector2:
	var behind := -(foe as Player).facing if foe is Player else Vector2.DOWN
	for i in 14:
		var way := behind.rotated(randf_range(-1.0, 1.0) * (0.6 + i * 0.2))
		var place := foe.global_position + way.normalized() * NEAR
		if _is_free(place):
			return place
	return otherwise


func _is_free(place: Vector2) -> bool:
	if ((place - _middle - ROOM_MIDDLE) / ROOM).length() > 1.0:
		return false
	var up := Vector2(0, -3)
	var ray := PhysicsRayQueryParameters2D.create(foe.global_position + up, place + up, WeaponAttack.WALLS)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


# ---- The echo

func _advance_echo(delta: float) -> void:
	if _until_echo <= 0.0:
		return
	_until_echo -= delta
	if _until_echo > 0.0 or phase < 3 or state == State.STUNNED or _tired_left > 0.0 or not _can_fight(foe):
		return
	_until_echo = ECHO_AGAIN # As long as he keeps fighting.
	if not _has_echo():
		_send_echo()


func _has_echo() -> bool:
	return _helpers.any(func(helper: Variant) -> bool: return is_instance_valid(helper) and not (helper as Enemy).health.is_dead() and (helper as Enemy).state != State.DEAD)


func _send_echo() -> void:
	_helpers.assign(_helpers.filter(func(helper: Variant) -> bool: return is_instance_valid(helper)))
	var kinds := ECHO_WEAPONS.filter(func(kind: Weapon) -> bool: return kind != weapon and kind != _echo_weapon)
	_echo_weapon = kinds.pick_random()
	var moves: Array[AttackData] = []
	match _echo_weapon:
		Weapon.SPEAR:
			moves.assign([first_thrust, next_thrust, last_thrust])
		Weapon.DAGGERS:
			moves.assign([last_stab])
		_:
			moves.assign(_moves_of(_echo_weapon).slice(0, 1))
	var shape: Echo = echo.instantiate()
	get_parent().add_child(shape)
	# On the other side of the hunter.
	var place := foe.global_position + global_position.direction_to(foe.global_position) * (NEAR if _echo_weapon == Weapon.DAGGERS else NEAR * 1.5)
	shape.global_position = place if _is_free(place) else _place_near_foe(global_position)
	_helpers.append(shape)
	shape.begin_row(moves, foe, ECHO_DAMAGE)


func _begin_phase() -> void:
	if state == State.DEAD:
		return
	_appear()
	_moves.clear()
	weapon = Weapon.NONE
	_used = 0
	_until_echo = 0.0
	super()


func _on_died() -> void:
	_appear()
	super()

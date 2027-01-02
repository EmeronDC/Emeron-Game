class_name Progress
extends Node
## Experience, levels, attributes and skills. Every level gives one attribute point and one skill point.
## All points can be taken back at any time.

signal changed
signal unlocked
signal experience_gained(amount: int)
signal level_reached(level: int)
## A point was given to an attribute or a skill.
signal point_spent

enum Attribute { VITALITY, STRENGTH, DEXTERITY, INTELLIGENCE }

const ATTRIBUTE_NAMES: Array[String] = ["Vitality", "Strength", "Dexterity", "Intelligence"]
const ATTRIBUTE_TEXTS: Array[String] = [
	"Each point: +8 health. Out of danger, your wounds heal slowly.",
	"Each point: +3% weapon damage, +4% stagger, and a 2% chance of a critical hit with half as much damage again.",
	"Each point: +2% attack speed, +5 stamina, and stamina comes back 4% faster.",
	"Each point: the green bar fills 6% faster, and your powers do 6% more damage.",
]
const MOST_LEVELS := 30
## The first level takes this much experience, and each one after it a little more.
const FIRST_LEVEL := 100
const MORE_PER_LEVEL := 50
## Wounds only heal this long after the last one, in seconds.
const QUIET_TIME := 6.0
## How long the next hit is stronger after a parry, in seconds.
const RIPOSTE_TIME := 2.0
const FAR_AWAY := 120.0

@export var trees: Array[SkillTree] = []

## Off until the story teaches him. Before that, nothing here counts.
var is_unlocked: bool = false
var experience: int = 0
var attributes: Array[int] = [0, 0, 0, 0]
var skills: Array[StringName] = []

var _quiet_for: float = 0.0
var _riposte_left: float = 0.0
## Light hits in a row.
var _row: int = 0
var _last_health: float = 0.0

@onready var _player: Player = get_parent()
@onready var _bare_regeneration: float = _player.get_node("Stamina").regeneration


func _ready() -> void:
	_player.get_node("Health").changed.connect(_on_health_changed)
	(_player.get_node("Attacker") as WeaponAttack).adjust = adjusted


func _physics_process(delta: float) -> void:
	_riposte_left -= delta
	_quiet_for += delta
	if not is_unlocked or _player.state == Player.State.DEAD:
		return
	if _quiet_for > QUIET_TIME and attributes[Attribute.VITALITY] > 0:
		_player.health.heal(0.4 * attributes[Attribute.VITALITY] * delta)
	if has(&"green_heart"):
		_player.spectral.gain(1.5 * delta)


func unlock(starting_experience: int = 0) -> void:
	is_unlocked = true
	experience = maxi(experience, starting_experience)
	unlocked.emit()
	_apply()


func gain(amount: int) -> void:
	if not is_unlocked or amount <= 0:
		return
	var before := level()
	experience += amount
	experience_gained.emit(amount)
	if level() > before:
		level_reached.emit(level())
	changed.emit()


func level() -> int:
	var reached := 1
	while reached < MOST_LEVELS and experience >= needed_for(reached + 1):
		reached += 1
	return reached


## All the experience that it takes from the beginning to this level.
static func needed_for(wanted: int) -> int:
	var steps := wanted - 1
	@warning_ignore("integer_division")
	return steps * FIRST_LEVEL + MORE_PER_LEVEL * (steps * (steps - 1) / 2)


## How far he is on the way to the next level, from 0 to 1.
func way_to_next() -> float:
	var now := level()
	if now >= MOST_LEVELS:
		return 1.0
	return float(experience - needed_for(now)) / (needed_for(now + 1) - needed_for(now))


func attribute_points() -> int:
	return level() - 1 - attributes.reduce(func(sum: int, value: int) -> int: return sum + value, 0)


func skill_points() -> int:
	return level() - 1 - skills.size()


func has(skill: StringName) -> bool:
	return is_unlocked and skill in skills


func raise(attribute: Attribute) -> bool:
	if not is_unlocked or attribute_points() <= 0:
		return false
	attributes[attribute] += 1
	_apply()
	point_spent.emit()
	return true


func can_learn(tree: SkillTree, number: int) -> bool:
	return (is_unlocked and skill_points() > 0 and tree.skills[number].id not in skills
			and (number == 0 or tree.skills[number - 1].id in skills))


func learn(tree: SkillTree, number: int) -> bool:
	if not can_learn(tree, number):
		return false
	skills.append(tree.skills[number].id)
	_apply()
	point_spent.emit()
	return true


func take_back_everything() -> void:
	attributes = [0, 0, 0, 0]
	skills.clear()
	_apply()


func state() -> Dictionary:
	return {"unlocked": is_unlocked, "experience": experience, "attributes": attributes, "skills": skills}


## From a saved game. Points that he could not have are left out.
func restore(saved: Dictionary) -> void:
	if not saved.get("unlocked", false):
		return
	unlock(int(saved.get("experience", 0)))
	var wanted: Array = saved.get("attributes", [])
	for i in mini(wanted.size(), attributes.size()):
		attributes[i] = clampi(int(wanted[i]), 0, attribute_points())
	for tree in trees:
		for number in tree.skills.size():
			if tree.skills[number].id in saved.get("skills", []) and can_learn(tree, number):
				skills.append(tree.skills[number].id)
	_apply()


## How an attack is carried out: speed, reach and arrows.
func prepared(attack: AttackData) -> AttackData:
	if not is_unlocked:
		return attack
	var own := attack.duplicate() as AttackData
	if has(&"steady_hand") and _is_strong_shot(attack):
		own.windup *= 0.75
	if has(&"through_and_through") and _is_strong_shot(attack):
		own.pierces = true
	if has(&"wider_circle") and attack.is_spectral:
		own.reach *= 1.2
		own.arrow_range *= 1.2
		if own.volley > 0:
			own.volley += 2
	return own


func attack_speed() -> float:
	return 1.0 + 0.02 * attributes[Attribute.DEXTERITY] if is_unlocked else 1.0


## How hard it hits this target.
func adjusted(attack: AttackData, target: Hurtbox) -> AttackData:
	if not is_unlocked:
		return attack
	var own := attack.duplicate() as AttackData
	if attack.is_spectral:
		own.damage *= 1.0 + 0.06 * attributes[Attribute.INTELLIGENCE]
		return own
	var strength := attributes[Attribute.STRENGTH]
	own.damage *= 1.0 + 0.03 * strength
	own.stagger *= 1.0 + 0.04 * strength
	var is_light := not attack.breaks_shields and not attack.is_ranged()
	var enemy := target.get_parent() as Enemy
	if has(&"sharp_edge") and is_light:
		own.damage *= 1.15
	if has(&"third_strike") and is_light and _row % 3 == 2:
		own.damage *= 2.0
		own.hit_stop *= 1.6
	if has(&"no_mercy") and not attack.is_ranged() and enemy and enemy.is_helpless():
		own.damage *= 1.4
	if has(&"far_sight") and attack.is_ranged() and target.global_position.distance_to(_player.global_position) > FAR_AWAY:
		own.damage *= 1.3
	if _riposte_left > 0.0 and not attack.is_ranged():
		own.damage *= 2.0
		own.hit_stop *= 1.6
	elif randf() < 0.02 * strength:
		own.damage *= 1.5
		own.hit_stop *= 1.6
	return own


## Call when a hit of his landed.
func count_hit(attack: AttackData) -> void:
	if attack.is_spectral:
		if has(&"borrowed_life"):
			_player.health.heal(5.0)
		return
	_row = _row + 1 if not attack.breaks_shields and not attack.is_ranged() else 0
	if not attack.is_ranged():
		_riposte_left = 0.0


func count_parry() -> void:
	if has(&"riposte"):
		_riposte_left = RIPOSTE_TIME
		_player.stamina.gain(20.0)


func dodge_cost() -> float:
	return 0.7 if has(&"light_feet") else 1.0


## The share of stamina that holding the guard and blocking cost.
func guard_cost() -> float:
	return 0.6 if has(&"iron_arm") else 1.0


func _is_strong_shot(attack: AttackData) -> bool:
	return attack == (_player.weapon if _player.has_avenger else _player.ranged_weapon).heavy_attack and attack.is_ranged()


func _on_health_changed(value: float, _maximum: float) -> void:
	if value < _last_health:
		_quiet_for = 0.0
		_row = 0
	_last_health = value


func _apply() -> void:
	_player.belongings.extra_health = 8.0 * attributes[Attribute.VITALITY]
	_player.belongings.extra_stamina = 5.0 * attributes[Attribute.DEXTERITY]
	_player.belongings.update_bonuses()
	_player.stamina.regeneration = _bare_regeneration * (1.0 + 0.04 * attributes[Attribute.DEXTERITY])
	_player.spectral.filling = 1.0 + 0.06 * attributes[Attribute.INTELLIGENCE]
	changed.emit()

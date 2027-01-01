class_name WeaponAttack
extends Node2D
## Performs one sword or bow attack at a time: windup, active, recovery.
##
## The hunter and every enemy share this. The owner calls start() and then advance()
## on each physics frame, so that the owner can also pause it during a hit freeze.

signal hit_landed(attack: AttackData)
## The target blocked or parried. Its guard says what that does to the attacker.
signal defended(result: Hurtbox.Result, guard: Guard)
signal finished

enum Phase { NONE, WINDUP, ACTIVE, RECOVERY }

const WALLS := 1 # The "World" physics layer.
const ARROW_SCENE := "res://scenes/weapons/arrow.tscn"

## Which hurtboxes this can hit.
@export_flags_2d_physics var target_layers: int = 0

var phase: Phase = Phase.NONE
var attack: AttackData
var direction: Vector2 = Vector2.DOWN

var _speed: float = 1.0
var _time: float = 0.0
var _already_hit: Array[Hurtbox] = []

@onready var _swing_sound: AudioStreamPlayer = $SwingSound
@onready var _shot_sound: AudioStreamPlayer = $ShotSound


func start(new_attack: AttackData, new_direction: Vector2, speed: float = 1.0) -> void:
	attack = new_attack
	direction = new_direction.normalized()
	_speed = speed
	_time = 0.0
	_already_hit.clear()
	phase = Phase.WINDUP


func cancel() -> void:
	phase = Phase.NONE


func advance(delta: float) -> void:
	if phase == Phase.NONE:
		return
	_time += delta * _speed
	if phase == Phase.WINDUP and _time >= attack.windup:
		_time -= attack.windup
		phase = Phase.ACTIVE
		if attack.is_ranged():
			_shoot()
		else:
			_swing_sound.play()
	if phase == Phase.ACTIVE:
		if not attack.is_ranged():
			_hit_targets()
		# A parry cancels the attack, so check that it is still going.
		if phase == Phase.ACTIVE and _time >= attack.active:
			_time -= attack.active
			phase = Phase.RECOVERY
	if phase == Phase.RECOVERY and _time >= attack.recovery:
		phase = Phase.NONE
		finished.emit()


## How far the current phase has come, from 0 to 1.
func progress() -> float:
	var length := 0.0
	match phase:
		Phase.WINDUP: length = attack.windup
		Phase.ACTIVE: length = attack.active
		Phase.RECOVERY: length = attack.recovery
	return clampf(_time / length, 0.0, 1.0) if length > 0.0 else 1.0


## The area the blade covers, as a slice of a circle around this node.
func swing_shape() -> PackedVector2Array:
	if attack.all_around:
		var circle := PackedVector2Array()
		for i in 16:
			circle.append(Vector2.from_angle(TAU * i / 16.0) * attack.reach)
		return circle
	var points := PackedVector2Array([Vector2.ZERO])
	var half := deg_to_rad(attack.arc_degrees) / 2.0
	for i in 9:
		var angle := direction.angle() + lerpf(-half, half, i / 8.0)
		points.append(Vector2.from_angle(angle) * attack.reach)
	return points


func _hit_targets() -> void:
	var shape := ConvexPolygonShape2D.new()
	shape.points = swing_shape()
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = target_layers
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		var target := result["collider"] as Hurtbox
		# One swing hits each target only once.
		if target == null or target in _already_hit or _wall_between(target):
			continue
		var towards := direction
		if attack.all_around:
			towards = global_position.direction_to(target.global_position)
		if report_hit(attack, target, towards) != Hurtbox.Result.MISSED:
			_already_hit.append(target)
		if phase == Phase.NONE:
			return # Parried: the swing is over.


## Hits the target and tells the owner how it went.
func report_hit(used_attack: AttackData, target: Hurtbox, towards: Vector2) -> Hurtbox.Result:
	var result := target.receive(used_attack, towards)
	if result == Hurtbox.Result.HIT:
		hit_landed.emit(used_attack)
	elif result == Hurtbox.Result.BLOCKED or result == Hurtbox.Result.PARRIED:
		defended.emit(result, target.guard)
	return result


func _shoot() -> void:
	_shot_sound.play()
	var arrow: Arrow = (load(ARROW_SCENE) as PackedScene).instantiate()
	# The arrow belongs to the world, so it does not move along with the shooter.
	get_parent().get_parent().add_child(arrow)
	arrow.launch(self, attack, global_position, direction)


## Checked at ground level, because that is where walls are solid.
func _wall_between(target: Hurtbox) -> bool:
	var from: Vector2 = (get_parent() as Node2D).global_position + Vector2(0, -3)
	var to: Vector2 = (target.get_parent() as Node2D).global_position + Vector2(0, -3)
	var ray := PhysicsRayQueryParameters2D.create(from, to, WALLS)
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

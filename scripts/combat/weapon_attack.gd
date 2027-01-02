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
const HOMING_ARROW_SCENE := "res://scenes/weapons/homing_arrow.tscn"
## The arrows of a volley leave in a fan around straight up, this wide.
const FAN := PI * 0.7

## Which hurtboxes this can hit.
@export_flags_2d_physics var target_layers: int = 0

## Optional. Changes how hard an attack hits one target. It gets the attack and the target.
var adjust: Callable

var phase: Phase = Phase.NONE
var attack: AttackData
var direction: Vector2 = Vector2.DOWN

var _speed: float = 1.0
var _time: float = 0.0
var _already_hit: Array[Hurtbox] = []
## The enemy for each arrow of a volley that is still to come.
var _volley: Array[Hurtbox] = []
var _volley_size: int = 0

@onready var _swing_sound: AudioStreamPlayer = $SwingSound
@onready var _shot_sound: AudioStreamPlayer = $ShotSound


func start(new_attack: AttackData, new_direction: Vector2, speed: float = 1.0) -> void:
	attack = new_attack
	direction = new_direction.normalized()
	_speed = speed
	_time = 0.0
	_already_hit.clear()
	_volley.clear()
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
		if attack.volley > 0:
			_choose_volley()
		elif attack.is_ranged():
			_shoot()
		else:
			_swing_sound.play()
			if attack.breaks_ground:
				_break_ground()
	if phase == Phase.ACTIVE:
		if attack.volley > 0:
			_shoot_volley()
		elif not attack.is_ranged():
			_hit_targets()
		# A parry cancels the attack, so check that it is still going.
		if phase == Phase.ACTIVE and _time >= attack.active:
			_time -= attack.active
			phase = Phase.RECOVERY
	if phase == Phase.RECOVERY and _time >= attack.recovery:
		phase = Phase.NONE
		finished.emit()


func _break_ground() -> void:
	var cracks := GroundCracks.new()
	get_parent().get_parent().add_child(cracks)
	cracks.begin((get_parent() as Node2D).global_position, direction, attack)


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
	if attack.spins():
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
		if target == null or target in _already_hit or _wall_between(target) or _is_inside(target):
			continue
		var towards := direction
		if attack.spins():
			towards = global_position.direction_to(target.global_position)
			# The blade has to come round to him first.
			if fposmod(towards.angle() - direction.angle(), TAU) > progress() * attack.turns * TAU:
				continue
		if report_hit(attack, target, towards) != Hurtbox.Result.MISSED:
			_already_hit.append(target)
		if phase == Phase.NONE:
			return # Parried: the swing is over.


## Too close for the point of a long spear.
func _is_inside(target: Hurtbox) -> bool:
	var fighter := target.get_parent() as Node2D
	return attack.inner_reach > 0.0 and fighter.global_position.distance_to((get_parent() as Node2D).global_position) < attack.inner_reach


## Hits the target and tells the owner how it went.
func report_hit(used_attack: AttackData, target: Hurtbox, towards: Vector2) -> Hurtbox.Result:
	if adjust.is_valid():
		used_attack = adjust.call(used_attack, target)
	var result := target.receive(used_attack, towards)
	if result == Hurtbox.Result.HIT:
		hit_landed.emit(used_attack)
	elif result == Hurtbox.Result.BLOCKED or result == Hurtbox.Result.PARRIED:
		defended.emit(result, target.guard)
	return result


func _shoot() -> void:
	_shot_sound.play()
	for way in attack.arrow_directions(direction):
		var arrow: Arrow = (load(ARROW_SCENE) as PackedScene).instantiate()
		# The arrow belongs to the world, so it does not move along with the shooter.
		get_parent().get_parent().add_child(arrow)
		arrow.launch(self, attack, global_position, way)


## Shares the arrows among everybody who is there.
func _choose_volley() -> void:
	var targets := targets_within(global_position, attack.arrow_range)
	_volley_size = maxi(attack.volley, targets.size() * attack.volley_each)
	for i in _volley_size:
		_volley.append(targets[i % targets.size()] if not targets.is_empty() else null)


func _shoot_volley() -> void:
	while not _volley.is_empty() and _volley_size - _volley.size() <= progress() * _volley_size:
		var number := _volley_size - _volley.size()
		_shot_sound.play()
		var arrow: HomingArrow = (load(HOMING_ARROW_SCENE) as PackedScene).instantiate()
		get_parent().get_parent().add_child(arrow)
		# One to the left, one to the right, so that the sky fills evenly.
		var side := (1.0 if number % 2 == 0 else -1.0) * (number + 1.0) / (_volley_size + 1.0)
		arrow.launch(self, attack, global_position + Vector2(0, -8), Vector2.UP.rotated(side * FAN / 2.0))
		var target: Variant = _volley.pop_front()
		arrow.prey = target if is_instance_valid(target) else null


## Everybody who can be hit around this place, the nearest first.
func targets_within(place: Vector2, distance: float) -> Array[Hurtbox]:
	var circle := CircleShape2D.new()
	circle.radius = distance
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, place)
	query.collision_mask = target_layers
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Array[Hurtbox] = []
	for result: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var target := result["collider"] as Hurtbox
		if target and not target.invincible:
			found.append(target)
	var real := found.filter(func(target: Hurtbox) -> bool: return not target.is_practice)
	if not real.is_empty():
		found = real
	found.sort_custom(func(a: Hurtbox, b: Hurtbox) -> bool:
		return place.distance_squared_to(a.global_position) < place.distance_squared_to(b.global_position))
	return found


## Checked at ground level, because that is where walls are solid.
func _wall_between(target: Hurtbox) -> bool:
	var from: Vector2 = (get_parent() as Node2D).global_position + Vector2(0, -3)
	var to: Vector2 = (target.get_parent() as Node2D).global_position + Vector2(0, -3)
	var ray := PhysicsRayQueryParameters2D.create(from, to, WALLS)
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

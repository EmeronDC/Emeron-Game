class_name Arrow
extends Node2D
## Flies straight until it hits something solid, hits a target or runs out of range.

const WALLS := 1 # The "World" physics layer.
const THICKNESS := 3.0
## How far above the ground it flies. Walls are checked at ground level.
const HEIGHT := 6.0
const LONGEST_STEP := 5.0
## The arrow shows only after this many pixels, so that it is not drawn across the shooter.
const HIDDEN_AT_FIRST := 10.0
## How fast a thrown knife turns, in full circles per second.
const SPINS := 3.0

var _shooter: WeaponAttack
var _attack: AttackData
var _direction: Vector2
var _distance_left: float
var _position: Vector2 # The exact position. The picture sits on whole pixels.
var _shape := CircleShape2D.new()
var _passed: Array[Hurtbox] = []
## Only for an arrow that flies on after it meets a wall: the corners of its way that are still to come.
var _corners: PackedVector2Array = []

@onready var _picture: Sprite2D = $Picture
@onready var _shadow: Sprite2D = $Shadow
## The green light around an arrow with the power of the crystal.
@onready var _spectral: Node2D = $Spectral


## The way of an arrow that is thrown back by walls: the start, every corner, and the end.
static func way_of(world: World2D, attack: AttackData, from: Vector2, direction: Vector2) -> PackedVector2Array:
	var way := PackedVector2Array([from])
	var ground := Vector2(0, HEIGHT)
	var left := attack.arrow_range
	for i in attack.bounces + 1:
		var ray := PhysicsRayQueryParameters2D.create(from + ground, from + ground + direction * left, WALLS)
		var wall := world.direct_space_state.intersect_ray(ray)
		if wall.is_empty():
			way.append(from + direction * left)
			break
		var corner: Vector2 = (wall["position"] as Vector2) - ground - direction
		way.append(corner)
		left -= from.distance_to(corner)
		from = corner
		direction = direction.bounce(wall["normal"])
	return way


func launch(shooter: WeaponAttack, attack: AttackData, from: Vector2, direction: Vector2) -> void:
	_shooter = shooter
	_attack = attack
	_direction = direction
	_distance_left = attack.arrow_range
	_position = from
	_shape.radius = THICKNESS
	if attack.bounces > 0:
		_corners = way_of(get_world_2d(), attack, from, direction)
		_corners.remove_at(0)
	if attack.missile:
		for picture: Sprite2D in [_picture, _shadow]:
			picture.texture = attack.missile
			picture.hframes = 1
	else:
		_turn_picture()
	global_position = from.round()
	_spectral.visible = attack.is_spectral
	if attack.is_spectral:
		_color_light(attack.light)
	hide()


func _color_light(color: Color) -> void:
	var glow: Sprite2D = _spectral.get_node("Glow")
	glow.modulate = Color(color, glow.modulate.a)
	(_spectral.get_node("Light") as PointLight2D).color = color
	var trail: CPUParticles2D = _spectral.get_node("Trail")
	trail.color_ramp = trail.color_ramp.duplicate()
	trail.color_ramp.set_color(0, color.lightened(0.4))
	trail.color_ramp.set_color(1, Color(color.darkened(0.6), 0.0))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_shooter):
		queue_free() # The shooter was removed, for example after a retry.
		return
	var travel := minf(_attack.arrow_speed * delta, _distance_left)
	_distance_left -= travel
	# Small steps, so that a fast arrow can't jump over a thin target.
	while travel > 0.0:
		var step := minf(travel, LONGEST_STEP)
		travel -= step
		if not _corners.is_empty():
			if not _fly_to_corner(step):
				queue_free()
				return
		else:
			_position += _direction * step
			if _touches_wall():
				queue_free()
				return
		if _hits_target():
			queue_free()
			return
	if _attack.missile:
		_picture.rotation += TAU * SPINS * delta
		_shadow.rotation = _picture.rotation
	global_position = _position.round()
	visible = _distance_left < _attack.arrow_range - HIDDEN_AT_FIRST
	if _distance_left <= 0.0:
		queue_free()


## Returns false at the end of the way.
func _fly_to_corner(step: float) -> bool:
	_position = _position.move_toward(_corners[0], step)
	if _position.distance_to(_corners[0]) < 0.1:
		var corner := _corners[0]
		_corners.remove_at(0)
		if _corners.is_empty():
			return false
		_direction = corner.direction_to(_corners[0])
		_turn_picture()
	return true


## One of 32 drawings, so that the arrow keeps clean pixels at every angle.
func _turn_picture() -> void:
	var picture := wrapi(roundi(_direction.angle() / TAU * _picture.hframes), 0, _picture.hframes)
	_picture.frame = picture
	_shadow.frame = picture
	_spectral.rotation = _direction.angle()


func _touches_wall() -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = _position + Vector2(0, HEIGHT)
	query.collision_mask = WALLS
	return not get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _hits_target() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape
	query.transform = Transform2D(0.0, _position)
	query.collision_mask = _shooter.target_layers
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for found: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 4):
		var target := found["collider"] as Hurtbox
		if target == null or target in _passed:
			continue
		var result := _shooter.report_hit(_attack, target, _direction)
		if result == Hurtbox.Result.EVADED:
			_passed.append(target) # He stepped aside, and the arrow flies on.
		elif _attack.pierces and result != Hurtbox.Result.MISSED:
			_passed.append(target)
		elif result != Hurtbox.Result.MISSED:
			return true
	return false

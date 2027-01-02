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

@onready var _picture: Sprite2D = $Picture
@onready var _shadow: Sprite2D = $Shadow
## The green light around an arrow with the power of the crystal.
@onready var _spectral: Node2D = $Spectral


func launch(shooter: WeaponAttack, attack: AttackData, from: Vector2, direction: Vector2) -> void:
	_shooter = shooter
	_attack = attack
	_direction = direction
	_distance_left = attack.arrow_range
	_position = from
	_shape.radius = THICKNESS
	if attack.missile:
		for picture: Sprite2D in [_picture, _shadow]:
			picture.texture = attack.missile
			picture.hframes = 1
	else:
		_turn_picture()
	global_position = from.round()
	_spectral.visible = attack.is_spectral
	hide()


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
		_position += _direction * step
		if _touches_wall() or _hits_target():
			queue_free()
			return
	if _attack.missile:
		_picture.rotation += TAU * SPINS * delta
		_shadow.rotation = _picture.rotation
	global_position = _position.round()
	visible = _distance_left < _attack.arrow_range - HIDDEN_AT_FIRST
	if _distance_left <= 0.0:
		queue_free()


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

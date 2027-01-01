class_name Player
extends CharacterBody2D
## Moves the hunter in eight directions and plays the matching animation.

## Walking speed in pixels per second. One tile is 16 pixels.
@export var move_speed: float = 90.0

## The last direction walked in. Combat can use this later for aiming.
var facing: Vector2 = Vector2.DOWN

var _last_direction: Vector2 = Vector2.ZERO

@onready var _sprite: AnimatedSprite2D = $Sprite


func _physics_process(_delta: float) -> void:
	var direction := _read_direction()
	_align_diagonal_start(direction)

	# direction always has length 1 (or 0), so diagonals are not faster.
	velocity = direction * move_speed
	move_and_slide()

	_update_sprite(direction)


## Returns one of eight directions with length 1, or zero when standing still.
## A gamepad stick is snapped to the nearest of the same eight directions.
func _read_direction() -> Vector2:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input == Vector2.ZERO:
		return Vector2.ZERO
	var snapped_direction := Vector2.from_angle(snappedf(input.angle(), PI / 4.0))
	# Rounding removes tiny leftovers (0.00000004 instead of 0), which would make
	# the hunter drift sideways when he walks straight into a wall.
	return snapped_direction.round().normalized()


## Start each diagonal walk on a whole pixel. Otherwise x and y reach their next
## pixel on different frames, which looks like a shaky staircase.
func _align_diagonal_start(direction: Vector2) -> void:
	if direction == _last_direction:
		return
	_last_direction = direction
	if not is_zero_approx(direction.x) and not is_zero_approx(direction.y):
		global_position = global_position.round()


func _update_sprite(direction: Vector2) -> void:
	# The body moves in fractions of a pixel, but the picture is drawn on whole ones.
	_sprite.global_position = global_position.round()

	if direction != Vector2.ZERO:
		facing = direction
	var action := "idle" if direction == Vector2.ZERO else "walk"
	_sprite.play("%s_%s" % [action, _facing_name()])


## There are four drawings for eight directions, so diagonals use the side view.
func _facing_name() -> String:
	if absf(facing.x) > 0.1:
		return "right" if facing.x > 0.0 else "left"
	return "down" if facing.y > 0.0 else "up"

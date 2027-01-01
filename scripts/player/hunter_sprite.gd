class_name HunterSprite
extends AnimatedSprite2D
## Shows what the hunter is doing. It only follows the game and never decides anything.

## Steps per second while walking with a drawn bow or a raised sword.
const STEP_SPEED := 6.0

@export var guard_drawings: ActionDrawings
@export var roll_drawings: ActionDrawings

var _step_time: float = 0.0

@onready var _shine: Sprite2D = $Shine


func _ready() -> void:
	# Pictures are added to this copy when they are first needed.
	sprite_frames = sprite_frames.duplicate()


func show_walk(facing: Vector2, walking: bool) -> void:
	_shine.hide()
	play("%s_%s" % ["walk" if walking else "idle", _facing_name(facing)])


func show_attack(attacker: WeaponAttack, walking: bool) -> void:
	var drawings := attacker.attack.drawings
	_show(drawings, attacker.direction, drawings.moment(attacker), walking)


func show_guard(direction: Vector2, parrying: bool, walking: bool) -> void:
	_show(guard_drawings, direction, 0 if parrying else 1, walking)


## progress goes from 0 to 1 during the roll.
func show_roll(direction: Vector2, progress: float) -> void:
	var last := roll_drawings.columns() - 1
	_show(roll_drawings, direction, clampi(int(progress * (last + 1)), 0, last), false)


func _show(drawings: ActionDrawings, direction: Vector2, moment: int, walking: bool) -> void:
	var step := 0
	if drawings.walk_steps > 1:
		_step_time = _step_time + get_physics_process_delta_time() if walking else 0.0
		step = int(_step_time * STEP_SPEED) % drawings.walk_steps
	var row := drawings.row(direction)
	var column := moment * drawings.walk_steps + step
	var title := StringName("%s_%d" % [drawings.resource_path.get_file().get_basename(), row])
	if not sprite_frames.has_animation(title):
		_add_pictures(drawings, title, row)
	animation = title
	pause()
	frame = column

	_shine.visible = drawings.shine != null
	_shine.texture = drawings.shine
	_shine.region_rect = drawings.region(row, column)


func _add_pictures(drawings: ActionDrawings, title: StringName, row: int) -> void:
	sprite_frames.add_animation(title)
	for column in drawings.columns():
		var picture := AtlasTexture.new()
		picture.atlas = drawings.picture
		picture.region = drawings.region(row, column)
		sprite_frames.add_frame(title, picture)


## There are four walking drawings for eight directions, so diagonals use the side view.
func _facing_name(facing: Vector2) -> String:
	if absf(facing.x) > 0.1 and absf(facing.x) >= absf(facing.y) * 0.6:
		return "right" if facing.x > 0.0 else "left"
	return "down" if facing.y > 0.0 else "up"

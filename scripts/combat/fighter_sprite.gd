class_name FighterSprite
extends AnimatedSprite2D
## Shows a fighter who walks or uses a weapon. It only follows the game and never decides anything.

## Steps per second while walking with a drawn bow or a raised sword.
const STEP_SPEED := 6.0

var _step_time: float = 0.0

@onready var _shine: Sprite2D = $Shine


func _ready() -> void:
	# Pictures are added to this copy when they are first needed.
	sprite_frames = sprite_frames.duplicate()


## Shows one of the walking or standing pictures, such as "walk_down".
func show_plain(title: StringName) -> void:
	_shine.hide()
	play(title)


func show_attack(attacker: WeaponAttack, walking: bool, drawings: ActionDrawings = null) -> void:
	if drawings == null:
		drawings = attacker.attack.drawings
	_show(drawings, attacker.direction, drawings.moment(attacker), walking)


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

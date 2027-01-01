class_name ActionDrawings
extends Resource
## The pictures of one action, such as a sword swing. All of them are in one sheet, drawn by
## tools/art/draw_actions.py. Each row is a direction, starting to the right and going
## clockwise. Each column is a moment.

@export var picture: CanvasTexture
## What shines by itself, such as the trail of the blade. It has the same layout. Can be empty.
@export var shine: Texture2D
## Width and height of one picture, in pixels.
@export var size: int = 48
## How many rows the sheet has.
@export var directions: int = 16

@export_group("Number of moments")
@export var prepare: int = 1
@export var strike: int = 1
@export var recover: int = 1
## Above 1, every moment is drawn this many times, once for each step of the legs.
@export var walk_steps: int = 1


func columns() -> int:
	return picture.get_width() / size


## Which moment of an attack to show. It follows the attack's own clock.
func moment(attacker: WeaponAttack) -> int:
	match attacker.phase:
		WeaponAttack.Phase.WINDUP:
			return _part(prepare, attacker.progress())
		WeaponAttack.Phase.ACTIVE:
			return prepare + _part(strike, attacker.progress())
	return prepare + strike + _part(recover, attacker.progress())


func row(direction: Vector2) -> int:
	return wrapi(roundi(direction.angle() / TAU * directions), 0, directions)


func region(at_row: int, column: int) -> Rect2:
	return Rect2(column * size, at_row * size, size, size)


func _part(count: int, progress: float) -> int:
	return mini(int(progress * count), count - 1)

class_name FireLight
extends PointLight2D
## Light from a fire or lantern. It flickers, and the atmosphere decides how strong it is.

const GROUP := &"fire_light"

## Strength compared with a normal fire.
@export_range(0.0, 2.0, 0.05) var power: float = 1.0
## How far below this light the ground is. Used for the direction of shadows.
@export var height_above_ground: float = 8.0
@export var flickers: bool = true

## Set by the atmosphere.
var strength: float = 1.0
var _time: float = randf() * 10.0


func _ready() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	_time += delta
	var flicker := 1.0 + 0.1 * sin(_time * 9.0) + 0.07 * sin(_time * 23.0) if flickers else 1.0
	energy = power * strength * flicker


func foot() -> Vector2:
	return global_position + Vector2(0, height_above_ground)

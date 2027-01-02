class_name Spirit
extends AnimatedSprite2D
## Somebody from Reedwick who died, made of light. He fades in when a scene lets him appear, and he goes on
## moving while people talk. With leaves he goes up and disappears forever.

## Seconds for appearing and for leaving.
const FADE := 2.2
const LEAVING := 4.5

## He only appears in order to leave.
@export var leaves: bool = false
## This many seconds later than the scene.
@export var delay: float = 0.0

var _age: float = 0.0
var _foot: Vector2


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_foot = position
	modulate.a = 1.0 if leaves else 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_age = 0.0
		return
	_age += delta
	var since := maxf(_age - delay, 0.0)
	position = _foot + Vector2(0.0, roundf(sin(_age * 1.6 + delay * 3.0) * 1.5) - 1.0)
	if leaves:
		var gone := clampf(since / LEAVING, 0.0, 1.0)
		position.y -= roundf(gone * gone * 46.0)
		modulate.a = 1.0 - gone
	else:
		modulate.a = clampf(since / FADE, 0.0, 1.0)

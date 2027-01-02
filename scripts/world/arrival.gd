class_name Arrival
extends Interactable
## A person who walks to his place when a scene lets him appear.

const SPEED := 110.0

## Where he comes from, seen from his place in the level.
@export var comes_from: Vector2 = Vector2.ZERO
## Where he looks when he is there: "down", "up", "left" or "right".
@export var looks: String = "down"

@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	super()
	_show("idle_" + looks)


func seconds() -> float:
	return comes_from.length() / SPEED


## The rest of the game holds still meanwhile.
func walk_in() -> Tween:
	var goal := position
	position += comes_from
	process_mode = Node.PROCESS_MODE_ALWAYS
	var way := -comes_from
	var side := "down" if way.y > 0.0 else "up"
	if absf(way.x) > absf(way.y):
		side = "right" if way.x > 0.0 else "left"
	_show("walk_" + side)
	var walk := create_tween()
	walk.tween_property(self, "position", goal, seconds())
	walk.tween_callback(func() -> void:
		_show("idle_" + looks)
		process_mode = Node.PROCESS_MODE_INHERIT)
	return walk


## Some people of the villages are only drawn from the front.
func _show(title: String) -> void:
	_sprite.play(title if _sprite.sprite_frames.has_animation(title) else "idle_down")

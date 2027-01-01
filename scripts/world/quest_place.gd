class_name QuestPlace
extends Marker2D
## A place that completes a quest step when the hunter gets there.

const GROUP := &"quest_place"

## The name that quest steps use for it.
@export var id: StringName = &""
## How close he must come, in pixels.
@export var radius: float = 48.0


func _ready() -> void:
	add_to_group(GROUP)

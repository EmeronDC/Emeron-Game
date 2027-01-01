class_name QuestPlace
extends Marker2D
## A place that completes a quest step when the hunter gets there.

const GROUP := &"quest_place"

## The name that quest steps use for it.
@export var id: StringName = &""
## How close he must come, in pixels.
@export var radius: float = 48.0
## After dying, the hunter wakes up here instead of at the beginning of the map.
@export var retry_here: bool = false


func _ready() -> void:
	add_to_group(GROUP)

class_name Interactable
extends Node2D
## A person or thing in the level that the hunter can talk to or examine.

const GROUP := &"interactable"

## The name that quest steps use for it.
@export var id: StringName = &""
## The word next to the key when the hunter is close, for example "Examine".
@export var prompt: String = "Examine"
## Said when no quest step is about it right now. Leave empty to offer nothing then.
## Write each line as "Name: text".
@export_multiline var lines: PackedStringArray = []


func _ready() -> void:
	add_to_group(GROUP)


## Whether there is anything to do here when no quest step is about it.
func offers_something() -> bool:
	return not lines.is_empty()

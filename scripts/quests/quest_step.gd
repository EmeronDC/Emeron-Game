class_name QuestStep
extends Resource
## One step of a quest: what to do, with whom or what, and what is said then.

## Shown in the corner of the screen during this step.
@export var objective: String = ""
## The id of the person, place or monster in the level that completes this step.
@export var target: StringName = &""
## The word next to the key when the hunter is close, for example "Talk".
@export var prompt: String = "Talk"
## Said when the step is completed. Write each line as "Name: text".
@export_multiline var dialogue: PackedStringArray = []
## The mood of the world from this step on, for example night. Empty changes nothing.
@export var look: LookData

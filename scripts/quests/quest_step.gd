class_name QuestStep
extends Resource
## One step of a quest: what to do, with whom or what, and what is said then.

## Shown in the corner of the screen during this step.
@export var objective: String = ""
## A short lesson or tip under the objective. May be empty.
@export_multiline var hint: String = ""
## The id of the person, place, level or monster that completes this step.
@export var target: StringName = &""
## How many of them it takes, for example three deer.
@export var count: int = 1
## The word next to the key when the hunter is close, for example "Talk".
@export var prompt: String = "Talk"
## Said when the step is completed. Write each line as "Name: text".
@export_multiline var dialogue: PackedStringArray = []
## What the hunter receives when the step is completed.
@export var gives: Array[ItemData] = []

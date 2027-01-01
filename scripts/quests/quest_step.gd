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
## When empty, the person or thing says its own lines. Said when the step is completed. Write each line as "Name: text".
@export_multiline var dialogue: PackedStringArray = []
## Said when the enemy of this step has lost half of his health.
@export_multiline var halfway_dialogue: PackedStringArray = []
## What the hunter receives when the step is completed.
@export var gives: Array[ItemData] = []
## The hunter is at full health again when the step is completed.
@export var heals: bool = false
## The screen goes black and this many hours pass when the step is completed.
@export_range(0.0, 12.0, 0.25) var hours_pass: float = 0.0
## A fight that the hunter can't win. It ends when he is almost dead, or when his enemy has
## had enough. Then he is knocked out.
@export var is_hopeless: bool = false

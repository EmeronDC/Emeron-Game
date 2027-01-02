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
## Said when a general begins his last phase. His second phase begins with halfway_dialogue.
@export_multiline var last_phase_dialogue: PackedStringArray = []
## What the hunter receives when the step is completed.
@export var gives: Array[ItemData] = []
## What he learns from it.
@export var experience: int = 0
## Somebody teaches him. From now on he can give out points.
@export var unlocks_skills: bool = false
## The hunter is at full health again when the step is completed.
@export var heals: bool = false
## The screen goes black and this many hours pass when the step is completed.
@export_range(0.0, 12.0, 0.25) var hours_pass: float = 0.0
## The same, but until this hour of the day, for example 7 for the morning. Below zero: not used.
@export_range(-1.0, 23.75, 0.25) var rests_until: float = -1.0
## Green light floods the screen, and the hunter gets the power of the crystal.
@export var unlocks_power: bool = false
## Green light floods the screen, and the crystal becomes The Avenger in his hand.
@export var unlocks_avenger: bool = false
## Said afterwards, when the surroundings have changed or the night is over.
@export_multiline var dialogue_after: PackedStringArray = []
## A fight that the hunter can't win. It ends when he is almost dead, or when his enemy has
## had enough. Then he is knocked out.
@export var is_hopeless: bool = false


func lets_time_pass() -> bool:
	return hours_pass > 0.0 or rests_until >= 0.0


func hour_after(hour: float) -> float:
	return rests_until if rests_until >= 0.0 else fmod(hour + hours_pass, 24.0)

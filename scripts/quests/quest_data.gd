class_name QuestData
extends Resource
## A quest written as data: an opening, steps in a fixed order, and an ending.

@export var title: String = ""
## Shown when the quest begins. Write each line as "Name: text".
@export_multiline var opening: PackedStringArray = []
@export var steps: Array[QuestStep] = []

@export_group("Ending")
## Shown on a dark screen when the last step is done.
@export var ending_title: String = ""
@export_multiline var ending_text: String = ""

class_name QuestData
extends Resource
## A quest written as data: an opening, steps in a fixed order, and a reward.

@export var title: String = ""
## Shown when the quest begins. Write each line as "Name: text".
@export_multiline var opening: PackedStringArray = []
@export var steps: Array[QuestStep] = []

@export_group("Reward")
@export var coins: int = 0
@export var item: ItemData

class_name QuestData
extends Resource
## A quest written as data: an opening, steps in a fixed order, and an ending.

@export var title: String = ""
## Shown on the start menu and on the black screen before this part, for example "The attack".
@export var part_title: String = ""

@export_group("How it starts")
@export var level: PackedScene
## The name of the marker in that level where the hunter begins.
@export var arrive_at: String = "PlayerSpawn"
## The time of day.
@export_range(0.0, 24.0, 0.25) var hour: float = 7.0
## Off for a story that begins before the hunter has his weapons.
@export var armed: bool = true
## He lies on the ground and gets up after the opening.
@export var starts_lying: bool = false
## He already has the power of the crystal.
@export var has_power: bool = false
## He already carries The Avenger.
@export var has_avenger: bool = false
## He has already been taught to learn skills.
@export var has_skills: bool = false
## The experience that he has at least, once he can learn skills.
@export var experience: int = 0
## What earlier parts already changed in the maps, in order, for example "meadows/Objects/Ambush".
@export var already_happened: PackedStringArray = []
## What he wears when this part is chosen on the start menu. Coming from the part before, he keeps what he has.
@export var wears: Array[ItemData] = []

@export_group("Story")
## Shown when the quest begins. Write each line as "Name: text".
@export_multiline var opening: PackedStringArray = []
@export var steps: Array[QuestStep] = []

@export_group("Ending")
## The part that follows. It begins at once, or after the ending below when that has a title.
@export var next_part: QuestData
## Shown on a dark screen when the last step is done. Needed when no part follows.
@export var ending_title: String = ""
@export_multiline var ending_text: String = ""

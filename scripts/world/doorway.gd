class_name Doorway
extends Interactable
## A door to another level. Its lines are said while it can't be used yet.

@export_file("*.tscn") var level: String = ""
## The name of the marker in that level where the hunter arrives.
@export var arrive_at: String = "PlayerSpawn"
## The door can be used from this step of the quest on. The first step is 0.
@export var opens_at_step: int = 0

## The file name of the part of the story that the step belongs to. Empty means any part.
## In later parts the door stays closed too, unless they are added here.
@export var opens_in: PackedStringArray = []


func is_open(quest: QuestData, step: int) -> bool:
	if not opens_in.is_empty() and (quest == null or quest.resource_path.get_file().get_basename() not in opens_in):
		return false
	return step >= opens_at_step


func offers_something() -> bool:
	return true

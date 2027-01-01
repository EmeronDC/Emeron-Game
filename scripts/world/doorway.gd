class_name Doorway
extends Interactable
## A door to another level. Its lines are said while it can't be used yet.

@export_file("*.tscn") var level: String = ""
## The name of the marker in that level where the hunter arrives.
@export var arrive_at: String = "PlayerSpawn"
## The door can be used from this step of the quest on. The first step is 0.
@export var opens_at_step: int = 0


func offers_something() -> bool:
	return true

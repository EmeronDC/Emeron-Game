class_name TravelPost
extends Interactable
## A signpost from which the hunter can go to every other part of the land. It is there only after the war.

const POSTS := &"travel_post"
## The last step of the game has this target. Nothing is left to do, so no arrow points anywhere.
const NO_GOAL := &"free"


func _ready() -> void:
	super()
	_update()
	visibility_changed.connect(_update)


func offers_something() -> bool:
	return true


## Only one that is really there can show the way.
func _update() -> void:
	if is_visible_in_tree():
		add_to_group(POSTS)
	elif is_in_group(POSTS):
		remove_from_group(POSTS)

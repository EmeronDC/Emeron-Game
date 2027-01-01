class_name Interaction
extends Node
## Finds what the hunter stands next to, and notices when the talk key is pressed.

## What is in reach now. Null when there is nothing.
signal nearest_changed(thing: Interactable, prompt: String)
signal used(thing: Interactable)

## How close the hunter must be, in pixels.
@export var reach: float = 30.0

var player: Player
var quest_log: QuestLog

var _nearest: Interactable
var _prompt: String = ""


func _physics_process(_delta: float) -> void:
	var found: Interactable = null
	if player and player.state != Player.State.DEAD:
		var best := reach
		for thing: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
			if thing.happens_by_itself or not thing.is_visible_in_tree():
				continue
			var distance := thing.global_position.distance_to(player.global_position)
			if distance <= best and _offers_something(thing):
				best = distance
				found = thing
	var prompt := _prompt_for(found) if found else ""
	if found != _nearest or prompt != _prompt:
		_nearest = found
		_prompt = prompt
		nearest_changed.emit(_nearest, _prompt)


## Call when the level changes, because the old things are gone.
func forget() -> void:
	_nearest = null
	_prompt = ""
	nearest_changed.emit(null, "")


func _unhandled_input(event: InputEvent) -> void:
	if _nearest and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		used.emit(_nearest)


func _offers_something(thing: Interactable) -> bool:
	return quest_log.is_waiting_for(thing.id) or thing.offers_something()


func _prompt_for(thing: Interactable) -> String:
	return quest_log.current_step().prompt if quest_log.is_waiting_for(thing.id) else thing.prompt

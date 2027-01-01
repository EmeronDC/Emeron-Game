class_name Interactable
extends Node2D
## A person or thing in the level that the hunter can talk to or examine.

const GROUP := &"interactable"

## The name that quest steps use for it.
@export var id: StringName = &""
## The word next to the key when the hunter is close, for example "Examine".
@export var prompt: String = "Examine"
## Said when no quest step is about it right now. Leave empty to offer nothing then.
## Write each line as "Name: text".
@export_multiline var lines: PackedStringArray = []

## Nobody uses this by hand. It only changes the surroundings when the quest gets to a place or an
## event with the same id.
@export var happens_by_itself: bool = false
## What the hunter finds here, once, without any quest.
@export var gives: Array[ItemData] = []

## Whom the hunter knows after this. It opens a page in the glossary.
@export var tells_about: EnemyData

@export_group("Once the quest is done with it")
## These appear. They are hidden until then.
@export var shows: Array[NodePath] = []
## These disappear.
@export var hides: Array[NodePath] = []


func _ready() -> void:
	add_to_group(GROUP)
	for path in shows:
		_set_there(get_node(path), false)


## Whether there is anything to do here when no quest step is about it.
func offers_something() -> bool:
	return not lines.is_empty() and not happens_by_itself


## Call when a quest step about it is completed.
func change_surroundings() -> void:
	gives = []
	for path in shows:
		_set_there(get_node(path), true)
	for path in hides:
		_set_there(get_node(path), false)


## Something that is not there can't be seen, used or walked into.
func _set_there(thing: Node2D, there: bool) -> void:
	thing.visible = there
	# Switching a body off also takes it out of the physics.
	thing.process_mode = Node.PROCESS_MODE_INHERIT if there else Node.PROCESS_MODE_DISABLED

class_name QuestDisplay
extends CanvasLayer
## Everything about the quest on the screen: the task, the arrow, the talk key,
## what was received and the ending. It only shows, it never decides.

signal _again

@onready var marker: QuestMarker = $Marker
@onready var _task: Control = $Task
@onready var _title: Label = $Task/Title
@onready var _objective: Label = $Task/Objective
@onready var _hint: Label = $Task/Hint
@onready var _prompt: Label = $Prompt
@onready var _owned: Label = $Owned
@onready var _received: Label = $Received
@onready var _ending: Control = $Ending
@onready var _ending_title: Label = $Ending/Title
@onready var _ending_text: Label = $Ending/Text
@onready var _quest_sound: AudioStreamPlayer = $QuestSound
@onready var _reward_sound: AudioStreamPlayer = $RewardSound


func show_task(title: String, objective: String, hint: String = "") -> void:
	_title.text = title
	_objective.text = objective
	_hint.text = hint
	_hint.visible = hint != ""
	_task.show()
	_quest_sound.play()


func show_objective(objective: String) -> void:
	_objective.text = objective
	_quest_sound.play()


func show_prompt(_thing: Interactable, text: String) -> void:
	_prompt.text = "F: %s" % text
	_prompt.visible = text != ""


func show_belongings(belongings: Belongings) -> void:
	_owned.text = "%d coins" % belongings.coins if belongings.coins > 0 else ""


func show_received(items: Array[ItemData]) -> void:
	var names: PackedStringArray = []
	for item in items:
		names.append(item.display_name)
	_received.text = "Received: %s" % ", ".join(names)
	_received.modulate.a = 1.0
	_received.show()
	_reward_sound.play()
	var fade := create_tween()
	fade.tween_interval(4.0)
	fade.tween_property(_received, "modulate:a", 0.0, 1.0)


## Darkens the screen and waits until the player wants to play again.
func show_ending(quest: QuestData) -> bool:
	get_tree().paused = true
	_ending_title.text = quest.ending_title
	_ending_text.text = quest.ending_text
	_ending.modulate.a = 0.0
	_ending.show()
	create_tween().tween_property(_ending, "modulate:a", 1.0, 2.0)
	await _again
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _ending.visible and event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_again.emit()

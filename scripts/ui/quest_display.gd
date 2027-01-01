class_name QuestDisplay
extends CanvasLayer
## Everything about the quest on the screen: the task, the arrow, the talk key,
## what the hunter owns and the message at the end. It only shows, it never decides.

@onready var marker: QuestMarker = $Marker
@onready var _task: Control = $Task
@onready var _title: Label = $Task/Title
@onready var _objective: Label = $Task/Objective
@onready var _prompt: Label = $Prompt
@onready var _owned: Label = $Owned
@onready var _reward: Control = $Reward
@onready var _reward_text: Label = $Reward/Text
@onready var _quest_sound: AudioStreamPlayer = $QuestSound
@onready var _reward_sound: AudioStreamPlayer = $RewardSound


func show_task(title: String, objective: String) -> void:
	_title.text = title
	_objective.text = objective
	_task.show()
	_quest_sound.play()


func show_prompt(_thing: Interactable, text: String) -> void:
	_prompt.text = "F: %s" % text
	_prompt.visible = text != ""


func show_belongings(belongings: Belongings) -> void:
	var parts: PackedStringArray = ["%d coins" % belongings.coins]
	for item in belongings.items:
		parts.append(item.display_name)
	_owned.text = "\n".join(parts)


func show_reward(quest: QuestData) -> void:
	_reward_text.text = "%d coins" % quest.coins
	if quest.item:
		_reward_text.text += "\n%s: %s" % [quest.item.display_name, quest.item.description]
	_reward.show()
	_reward_sound.play()
	var fade := create_tween()
	fade.tween_interval(6.0)
	fade.tween_property(_reward, "modulate:a", 0.0, 1.0)

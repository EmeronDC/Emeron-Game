class_name QuestDisplay
extends CanvasLayer
## Everything about the quest on the screen: the task, the arrow, the talk key,
## what was received and the ending. It only shows, it never decides.

signal _again

const SPECTRAL_LIGHT := Color("b8ffcc")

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
@onready var _ending_hint: Label = $Ending/Again
@onready var _part: Control = $Part
@onready var _part_number: Label = $Part/Number
@onready var _part_title: Label = $Part/Title
@onready var _white: ColorRect = $White
@onready var _quest_sound: AudioStreamPlayer = $QuestSound
@onready var _reward_sound: AudioStreamPlayer = $RewardSound

var _received_fade: Tween


func show_task(title: String, objective: String, hint: String = "") -> void:
	_title.text = title
	_objective.text = objective
	_hint.text = hint
	_hint.visible = hint != ""
	_task.show()
	_quest_sound.play()


func hide_task() -> void:
	_task.hide()
	marker.goal = null


## The name of a part on black. Then the picture fades in. The game holds still.
func show_part(quest: QuestData) -> void:
	get_tree().paused = true
	_part_number.text = quest.title
	_part_title.text = quest.part_title
	_part.modulate.a = 1.0
	_part.show()
	var fade := create_tween()
	fade.tween_interval(2.0)
	fade.tween_property(_part, "modulate:a", 0.0, 1.0)
	await fade.finished
	_part.hide()
	get_tree().paused = false


## Black, while time passes. The game holds still until fade_in().
func fade_out() -> void:
	get_tree().paused = true
	_part_number.text = ""
	_part_title.text = ""
	_part.modulate.a = 0.0
	_part.show()
	var fade := create_tween()
	fade.tween_property(_part, "modulate:a", 1.0, 0.8)
	fade.tween_interval(0.6)
	await fade.finished


func fade_in() -> void:
	var fade := create_tween()
	fade.tween_property(_part, "modulate:a", 0.0, 0.8)
	await fade.finished
	_part.hide()
	get_tree().paused = false


## A white flash, for a blow that ends the fight.
func knock_out() -> void:
	_white.modulate.a = 1.0
	_white.show()
	create_tween().tween_property(_white, "modulate:a", 0.0, 1.2)


## The light of the crystal fills the screen. The game holds still until flash_out().
func flash_in() -> void:
	get_tree().paused = true
	_white.color = SPECTRAL_LIGHT
	_white.modulate.a = 0.0
	_white.show()
	var flash := create_tween()
	flash.tween_property(_white, "modulate:a", 1.0, 0.25)
	flash.tween_interval(0.5)
	await flash.finished


func flash_out() -> void:
	get_tree().paused = false
	var fade := create_tween()
	fade.tween_property(_white, "modulate:a", 0.0, 1.5)
	await fade.finished
	_white.hide()
	_white.modulate.a = 1.0
	_white.color = Color.WHITE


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
	_fade_received()


func _fade_received() -> void:
	if _received_fade:
		_received_fade.kill()
	_received.modulate.a = 1.0
	_received.show()
	_reward_sound.play()
	_received_fade = create_tween()
	_received_fade.tween_interval(4.0)
	_received_fade.tween_property(_received, "modulate:a", 0.0, 1.0)


func show_level(level: int) -> void:
	_received.text = "Level %d\nPress T to use your new points" % level
	_reward_sound.play()
	_fade_received()


## The name of a place that he sees for the first time.
func show_discovery(title: String, found: int, of: int) -> void:
	_received.text = "%s\nDiscovered, %d of %d places" % [title, found, of]
	_fade_received()


## Darkens the screen and waits until the player wants to play again.
func show_ending(quest: QuestData) -> bool:
	get_tree().paused = true
	_ending_title.text = quest.ending_title
	_ending_text.text = quest.ending_text
	_ending_hint.text = "Press R to go on" if quest.next_part else "Press R to play again"
	_ending.modulate.a = 0.0
	_ending.show()
	create_tween().tween_property(_ending, "modulate:a", 1.0, 2.0)
	await _again
	if quest.next_part:
		_ending.hide()
		get_tree().paused = false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _ending.visible and event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_again.emit()

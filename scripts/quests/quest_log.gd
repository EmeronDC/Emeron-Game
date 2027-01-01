class_name QuestLog
extends Node
## Remembers how far the hunter is in the quest. It knows nothing about the level or
## the screen. Others tell it what happened with report() and listen to its signals.

signal step_started(step: QuestStep)
signal completed(quest: QuestData)

var quest: QuestData
var step_index: int = -1


func begin(new_quest: QuestData) -> void:
	quest = new_quest
	step_index = 0
	step_started.emit(quest.steps[0])


## The step to do now, or null when there is no quest or it is finished.
func current_step() -> QuestStep:
	if quest == null or step_index >= quest.steps.size():
		return null
	return quest.steps[step_index]


func is_finished() -> bool:
	return quest != null and current_step() == null


func is_waiting_for(target: StringName) -> bool:
	var step := current_step()
	return step != null and step.target == target


## Something happened to this target: it was talked to, examined or killed.
func report(target: StringName) -> void:
	if not is_waiting_for(target):
		return
	step_index += 1
	if current_step():
		step_started.emit(current_step())
	else:
		completed.emit(quest)

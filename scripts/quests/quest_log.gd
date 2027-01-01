class_name QuestLog
extends Node
## Remembers how far the hunter is in the quest. It knows nothing about the level or
## the screen. Others tell it what happened with report() and listen to its signals.

signal step_started(step: QuestStep)
## Part of a step is done, for example one of three deer.
signal progressed(step: QuestStep)
signal step_completed(step: QuestStep)
signal completed(quest: QuestData)

var quest: QuestData
var step_index: int = -1
## How many of the current step's targets are done.
var done: int = 0


func begin(new_quest: QuestData) -> void:
	quest = new_quest
	step_index = 0
	done = 0
	step_started.emit(quest.steps[0])


## Goes on with a saved game in the middle of a quest.
func resume(saved_quest: QuestData, at_step: int, already_done: int) -> void:
	quest = saved_quest
	step_index = at_step
	done = already_done
	step_started.emit(quest.steps[step_index])


## Between two parts there is no quest.
func clear() -> void:
	quest = null
	step_index = -1
	done = 0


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


## Something happened to this target: it was talked to, examined, reached or killed.
func report(target: StringName) -> void:
	if not is_waiting_for(target):
		return
	var step := current_step()
	done += 1
	if done < step.count:
		progressed.emit(step)
		return
	step_index += 1
	done = 0
	step_completed.emit(step)
	if current_step():
		step_started.emit(current_step())
	else:
		completed.emit(quest)


## For example "Hunt deer (1 of 3)".
func objective_text() -> String:
	var step := current_step()
	if step == null:
		return ""
	return "%s (%d of %d)" % [step.objective, done, step.count] if step.count > 1 else step.objective

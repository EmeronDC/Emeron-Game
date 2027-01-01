class_name StartMenu
extends CanvasLayer
## The first screen: the name of the game, and where to begin.

signal _chosen(quest: QuestData)

@onready var _list: VBoxContainer = $List


func _ready() -> void:
	hide()


## Use it with await. It returns the part that was chosen.
func choose(parts: Array[QuestData]) -> QuestData:
	for part in parts:
		_add("%s: %s" % [part.title, part.part_title], func() -> void: _chosen.emit(part))
	_add("Quit", func() -> void: get_tree().quit())
	show()
	(_list.get_child(0) as Button).grab_focus()
	var quest: QuestData = await _chosen
	hide()
	return quest


func _add(text: String, action: Callable) -> void:
	var button := GameButton.make(text)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(action)
	_list.add_child(button)

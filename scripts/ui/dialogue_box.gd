class_name DialogueBox
extends CanvasLayer
## Shows lines of talk one at a time. The game holds still until the last one is read.

signal finished

const NEXT_ACTIONS: Array[StringName] = [&"interact", &"attack_light", &"dodge", &"ui_accept"]
## Presses are ignored for this long after a line appears, so that one hasty double
## click does not skip a line unread.
const SHORTEST_LINE_TIME := 0.15

var _lines: PackedStringArray = []
var _index: int = 0
var _shown_for: float = 0.0

@onready var _name: Label = $Panel/Name
@onready var _text: Label = $Panel/Text
@onready var _sound: AudioStreamPlayer = $TalkSound


func _ready() -> void:
	hide()


## Use it with await: the code after it continues when everything is read.
func play(lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_index = 0
	get_tree().paused = true
	show()
	_show_line()
	await finished


func _process(delta: float) -> void:
	_shown_for += delta


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for action in NEXT_ACTIONS:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			if _shown_for >= SHORTEST_LINE_TIME:
				_next()
			return


func _next() -> void:
	_index += 1
	if _index < _lines.size():
		_show_line()
		return
	hide()
	get_tree().paused = false
	finished.emit()


## "Name: text" shows the name in its own colour. A line without a name is narration.
func _show_line() -> void:
	_shown_for = 0.0
	var parts := _lines[_index].split(": ", true, 1)
	_name.text = parts[0] if parts.size() == 2 else ""
	_text.text = parts[parts.size() - 1]
	_sound.play()

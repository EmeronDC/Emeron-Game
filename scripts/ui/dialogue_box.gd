class_name DialogueBox
extends CanvasLayer
## A story box across the bottom of the screen: who speaks, his face, and what he says, letter by
## letter. A click or F shows the whole line, and then the next one. The game holds still meanwhile.

signal finished

const NEXT_ACTIONS: Array[StringName] = [&"interact", &"attack_light", &"dodge", &"ui_accept"]
## Presses are ignored for this long after a line appears, so that one hasty double
## click does not skip a line unread.
const SHORTEST_LINE_TIME := 0.15
const LETTERS_PER_SECOND := 50.0
## The head and shoulders in a walking picture, measured from its middle.
const FACE := Rect2(-9, -14, 18, 18)
## Where the text begins, with and without a face next to it.
const TEXT_LEFT := 98.0
const STORY_LEFT := 24.0

## The pictures of everybody who speaks, by name.
@export var faces: Dictionary[String, SpriteFrames] = {}

var _lines: PackedStringArray = []
var _index: int = 0
var _shown_for: float = 0.0

@onready var _face: TextureRect = $Panel/Face
@onready var _frame: Control = $Panel/Frame
@onready var _next_hint: Label = $Panel/Next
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
	if visible and _is_writing():
		_text.visible_characters = int(_shown_for * LETTERS_PER_SECOND)
		_next_hint.visible = not _is_writing()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for action in NEXT_ACTIONS:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			if _shown_for >= SHORTEST_LINE_TIME:
				if _is_writing():
					_text.visible_characters = -1
					_next_hint.show()
				else:
					_next()
			return


func _is_writing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _text.get_total_character_count()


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
	_text.visible_characters = 0
	_next_hint.hide()
	var has_face := _name.text in faces
	_face.visible = has_face
	_frame.visible = has_face
	if has_face:
		_face.texture = _face_of(faces[_name.text])
	for label: Label in [_name, _text]:
		label.offset_left = TEXT_LEFT if has_face else STORY_LEFT
	_sound.play()


func _face_of(frames: SpriteFrames) -> Texture2D:
	var standing := frames.get_frame_texture(&"idle_down", 0) as AtlasTexture
	var face := AtlasTexture.new()
	# The plain colours, without the light of the level.
	var sheet := standing.atlas as CanvasTexture
	face.atlas = sheet.diffuse_texture if sheet else standing.atlas
	var place := Rect2(standing.region.get_center() + FACE.position, FACE.size)
	face.region = place.intersection(standing.region)
	return face

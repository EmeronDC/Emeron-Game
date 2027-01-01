class_name MenuScreen
extends CanvasLayer
## A screen with a list of buttons that change from page to page. The start menu and the pause
## menu are made from it, and both have the same settings page.

const LABEL_WIDTH := 70.0

## What Esc does on the page that is shown. Empty on the first page of the start menu.
var _back: Callable

@onready var _list: VBoxContainer = $List
@onready var _help: Label = $Help


func _ready() -> void:
	hide()


func _input(event: InputEvent) -> void:
	if visible and _back.is_valid() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_back.call()


## Empties the list for a new page.
func _new_page(help: String, back: Callable = Callable()) -> void:
	for row in _list.get_children():
		_list.remove_child(row)
		row.queue_free()
	_help.text = help
	_back = back


func _add(text: String, action: Callable) -> void:
	var button := GameButton.make(text)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(action)
	_list.add_child(button)


## So that the arrow keys and a gamepad work at once.
func _focus_row(index: int = 0) -> void:
	var row := _list.get_child(index)
	(row if row is Button else row.get_child(1) as Control).grab_focus()


## back shows the page from which the settings were opened.
func _show_settings(back: Callable) -> void:
	var leave := func() -> void:
		GameSettings.store()
		back.call()
	_new_page("Your choices are kept for the next time", leave)
	_list.add_child(_volume_row())
	_add(_fullscreen_text(), func() -> void:
		GameSettings.set_fullscreen(not GameSettings.is_fullscreen())
		(_list.get_child(1) as Button).text = _fullscreen_text())
	_add("Back", leave)
	_focus_row()


func _fullscreen_text() -> String:
	return "Full screen (F11): %s" % ("on" if GameSettings.is_fullscreen() else "off")


func _volume_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 22.0
	var label := Label.new()
	label.custom_minimum_size.x = LABEL_WIDTH
	label.add_theme_font_size_override("font_size", 10)
	var slider := HSlider.new()
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = GameSettings.volume * 100.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var show_volume := func(value: float) -> void: label.text = "Volume: %d%%" % int(value)
	show_volume.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		GameSettings.set_volume(value / 100.0)
		show_volume.call(value)
		_play_sample())
	row.add_child(label)
	row.add_child(slider)
	return row


## A sound that shows how loud it is now.
func _play_sample() -> void:
	($Sample as AudioStreamPlayer).play()

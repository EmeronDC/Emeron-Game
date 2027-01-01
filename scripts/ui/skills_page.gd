class_name SkillsPage
extends Control
## Where the hunter gives his points to attributes and skills, and takes them back.

const LEARNED := Color("8fe0a4")

var _progress: Progress

@onready var _points: Label = $Points
@onready var _attributes: VBoxContainer = $Attributes
@onready var _trees: HBoxContainer = $Trees
@onready var _about: Label = $About
@onready var _take_back: GameButton = $TakeBack


func _ready() -> void:
	_take_back.pressed.connect(_change.bind(func() -> bool:
		_progress.take_back_everything()
		return true, "All points are free again."))


func watch(progress: Progress) -> void:
	_progress = progress


func fill(words: String = "Point at something to read about it.") -> void:
	_empty(_attributes)
	_empty(_trees)
	_about.text = words
	_points.text = "Level %d    Experience %d of %d" % [
			_progress.level(), _progress.experience, Progress.needed_for(_progress.level() + 1)]
	_take_back.disabled = _progress.attributes.max() == 0 and _progress.skills.is_empty()
	var best: Button = null
	_attributes.add_child(_title("Attribute points: %d" % _progress.attribute_points()))
	for attribute: Progress.Attribute in Progress.Attribute.values():
		var row := _button(_attributes, "%s  %d" % [Progress.ATTRIBUTE_NAMES[attribute], _progress.attributes[attribute]],
				Progress.ATTRIBUTE_TEXTS[attribute])
		if _progress.attribute_points() > 0:
			row.text += "  +"
			if best == null:
				best = row
		row.pressed.connect(_change.bind(_progress.raise.bind(attribute), Progress.ATTRIBUTE_TEXTS[attribute]))
	for tree in _progress.trees:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 3)
		_trees.add_child(column)
		column.add_child(_title(tree.title))
		for number in tree.skills.size():
			var skill := tree.skills[number]
			var state := "Click to learn it."
			var row := _button(column, skill.title, "")
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.custom_minimum_size.y = 32.0
			if skill.id in _progress.skills:
				state = "You know this."
				row.add_theme_color_override("font_color", LEARNED)
				row.add_theme_color_override("font_hover_color", LEARNED)
				row.add_theme_color_override("font_focus_color", LEARNED)
			elif not _progress.can_learn(tree, number):
				state = "It takes a free skill point." if number == 0 or tree.skills[number - 1].id in _progress.skills \
						else "It needs \"%s\" first." % tree.skills[number - 1].title
				row.modulate.a = 0.5
			_explain(row, "%s. %s %s" % [skill.title, skill.description, state])
			row.pressed.connect(_change.bind(_progress.learn.bind(tree, number), "%s. %s" % [skill.title, skill.description]))
	$SkillPoints.text = "Skill points: %d" % _progress.skill_points()
	(best if best else _attributes.get_child(1)).grab_focus()
	_about.text = words


## Redraws after the click is over, because the clicked button is replaced.
func _change(action: Callable, words: String) -> void:
	if action.call():
		fill.call_deferred(words)


func _title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", GameButton.GOLD)
	return label


func _button(list: Control, text: String, words: String) -> GameButton:
	var row := GameButton.make(text)
	list.add_child(row)
	_explain(row, words)
	return row


func _explain(row: Button, words: String) -> void:
	if words == "":
		return
	var tell := func() -> void: _about.text = words
	row.mouse_entered.connect(tell)
	row.focus_entered.connect(tell)


func _empty(list: Control) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
